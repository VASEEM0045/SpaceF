import Foundation
import Observation
import UIKit

/// Single `@Observable` state store for Storage Analyzer, Browse, Dashboard Index, and Cleaner.
@MainActor
@Observable
final class StorageAnalyzerStore {
    // MARK: - Published State

    let isUnsandboxed: Bool
    let availableRoots: [RootLocation]

    var currentPath: String
    var items: [StorageItem] = []
    var maxSiblingSize: Int64 = 0
    var deviceStats: DeviceStorageStats = .empty

    var isScanning: Bool = false
    var scanProgress: ScanProgress = .idle
    var errorMessage: String?

    var sortOption: SortOption = .size
    var sortAscending: Bool = false

    // Real-time search & filter chips (Browse / Analyzer)
    var searchQuery: String = ""
    var activeFilter: FileFilterChip = .all

    // Dashboard & Cleaner index state
    var indexSnapshot: StorageIndexSnapshot = .empty
    var isIndexing: Bool = false
    var indexScannedFiles: Int = 0
    var indexScannedBytes: Int64 = 0
    var indexCurrentFolder: String = ""
    var indexErrorMessage: String?
    var largeFileThreshold: LargeFileThreshold = .mb100

    var selectedPaths: Set<String> = []
    var presentedSheet: AnalyzerSheet?
    var presentedAlert: AnalyzerAlert?

    // MARK: - Private Services & Tasks

    private let scanner = StorageScanner()
    private let indexService = DashboardIndexService()
    private let fileOperations = FileOperationsService()
    private var scanTask: Task<Void, Never>?
    private var indexTask: Task<Void, Never>?
    private var lastProgressEmit: ContinuousClock.Instant?
    private var lastIndexEmit: ContinuousClock.Instant?
    private var directoryCache: [String: [StorageItem]] = [:]

    // MARK: - Derived Properties

    var currentTitle: String {
        PathSafety.displayTitle(for: currentPath)
    }

    var breadcrumbs: [BreadcrumbSegment] {
        PathSafety.breadcrumbs(for: currentPath)
    }

    var canNavigateBack: Bool {
        PathSafety.parentPath(of: currentPath) != nil
    }

    var filteredItems: [StorageItem] {
        let query = searchQuery.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        return items.filter { item in
            if activeFilter != .all && !activeFilter.matches(item) {
                return false
            }
            if !query.isEmpty {
                let nameMatch = item.displayName.lowercased().contains(query)
                    || item.name.lowercased().contains(query)
                    || (item.subtitle?.lowercased().contains(query) ?? false)
                if !nameMatch {
                    return false
                }
            }
            return true
        }
    }

    var selectedItems: [StorageItem] {
        items.filter { selectedPaths.contains($0.path) }
    }

    var selectedTotalBytes: Int64 {
        selectedItems.reduce(0) { $0 + $1.sizeBytes }
    }

    var isSelectionMode: Bool {
        !selectedPaths.isEmpty
    }

    var allSelected: Bool {
        !items.isEmpty && selectedPaths.count == items.count
    }

    var filteredLargeFiles: [StorageItem] {
        indexSnapshot.largeFiles.filter { $0.sizeBytes >= largeFileThreshold.rawValue }
    }

    // MARK: - Initialization

    init() {
        let unsandboxed = PathSafety.isUnsandboxed()
        self.isUnsandboxed = unsandboxed
        self.availableRoots = PathSafety.availableRoots(unsandboxed: unsandboxed)
        self.currentPath = PathSafety.defaultStartPath(unsandboxed: unsandboxed)
    }

    // MARK: - Navigation & Lifecycle

    func startInitialLoadIfNeeded() {
        Task {
            if deviceStats.totalBytes == 0 {
                deviceStats = await scanner.readDeviceStorageStats(for: currentPath)
            }
        }
        if items.isEmpty && !isScanning && errorMessage == nil {
            refresh(useCache: false)
        }
    }

    func startIndexIfNeeded() {
        guard indexSnapshot.scannedRoot.isEmpty && !isIndexing else { return }
        rebuildIndex()
    }

    func rebuildIndex() {
        indexTask?.cancel()
        isIndexing = true
        indexScannedFiles = 0
        indexScannedBytes = 0
        indexCurrentFolder = "Preparing…"
        indexErrorMessage = nil
        lastIndexEmit = nil

        let rootPath = PathSafety.defaultStartPath(unsandboxed: isUnsandboxed)
        indexTask = Task { [weak self] in
            guard let self else { return }
            let stats = await self.scanner.readDeviceStorageStats(for: rootPath)
            guard !Task.isCancelled else { return }
            self.deviceStats = stats

            do {
                let clock = ContinuousClock()
                let snapshot = try await self.indexService.buildIndex(
                    rootPath: rootPath,
                    totalDeviceBytes: stats.totalBytes,
                    onProgress: { [weak self] count, bytes, folder in
                        Task { @MainActor [weak self] in
                            guard let self else { return }
                            let now = clock.now
                            if let last = self.lastIndexEmit,
                               last.duration(to: now) < .milliseconds(120),
                               folder != "Done" {
                                return
                            }
                            self.lastIndexEmit = now
                            self.indexScannedFiles = count
                            self.indexScannedBytes = bytes
                            self.indexCurrentFolder = folder
                        }
                    }
                )
                guard !Task.isCancelled else { return }
                self.indexSnapshot = snapshot
                self.isIndexing = false
            } catch is CancellationError {
                self.isIndexing = false
            } catch {
                self.isIndexing = false
                self.indexErrorMessage = error.localizedDescription
            }
        }
    }

    func cancelIndex() {
        indexTask?.cancel()
        indexTask = nil
        isIndexing = false
    }

    func open(_ item: StorageItem, onOpenFile: ((StorageItem) -> Void)? = nil) {
        if item.isDirectory && !item.isSymlink {
            navigate(to: item.path)
        } else if let onOpenFile {
            onOpenFile(item)
        } else {
            presentedSheet = .itemInfo(item)
        }
    }

    func navigate(to path: String) {
        let normalized = PathSafety.normalize(path)
        guard normalized != currentPath else { return }
        selectedPaths.removeAll()
        searchQuery = ""
        activeFilter = .all
        currentPath = normalized
        refresh(useCache: true)
    }

    func navigateBack() {
        guard let parent = PathSafety.parentPath(of: currentPath) else { return }
        selectedPaths.removeAll()
        searchQuery = ""
        activeFilter = .all
        currentPath = parent
        refresh(useCache: true)
    }

    func refresh(useCache: Bool = false) {
        scanTask?.cancel()
        errorMessage = nil

        let targetPath = currentPath
        if useCache, let cached = directoryCache[targetPath] {
            applyItems(cached)
            isScanning = false
            scanProgress = .idle
            Task {
                deviceStats = await scanner.readDeviceStorageStats(for: targetPath)
            }
            return
        }

        isScanning = true
        scanProgress = .idle
        lastProgressEmit = nil

        scanTask = Task { [weak self] in
            guard let self else { return }
            let stats = await self.scanner.readDeviceStorageStats(for: targetPath)
            guard !Task.isCancelled, self.currentPath == targetPath else { return }
            self.deviceStats = stats

            do {
                let clock = ContinuousClock()
                let scanned = try await self.scanner.scanDirectory(
                    at: targetPath,
                    totalDeviceBytes: stats.totalBytes,
                    onProgress: { [weak self] progress in
                        Task { @MainActor [weak self] in
                            guard let self, self.currentPath == targetPath else { return }
                            let now = clock.now
                            if let last = self.lastProgressEmit,
                               last.duration(to: now) < .milliseconds(100),
                               progress.completedTopLevel < progress.totalTopLevel {
                                return
                            }
                            self.lastProgressEmit = now
                            self.scanProgress = progress
                        }
                    }
                )
                guard !Task.isCancelled, self.currentPath == targetPath else { return }
                self.directoryCache[targetPath] = scanned
                self.applyItems(scanned)
                self.isScanning = false
                self.scanProgress = .idle
            } catch is CancellationError {
                if self.currentPath == targetPath {
                    self.isScanning = false
                }
            } catch {
                if self.currentPath == targetPath {
                    self.isScanning = false
                    self.items = []
                    self.maxSiblingSize = 0
                    self.errorMessage = error.localizedDescription
                }
            }
        }
    }

    func cancelScan() {
        scanTask?.cancel()
        scanTask = nil
        isScanning = false
        scanProgress = .idle
    }

    // MARK: - Sorting

    func selectSort(_ option: SortOption) {
        if sortOption == option {
            sortAscending.toggle()
        } else {
            sortOption = option
            sortAscending = (option == .name || option == .type)
        }
        applyItems(items)
        UISelectionFeedbackGenerator().selectionChanged()
    }

    // MARK: - Selection

    func toggleSelection(for item: StorageItem) {
        if selectedPaths.contains(item.path) {
            selectedPaths.remove(item.path)
        } else {
            selectedPaths.insert(item.path)
        }
        UISelectionFeedbackGenerator().selectionChanged()
    }

    func toggleSelectAll() {
        if allSelected {
            selectedPaths.removeAll()
        } else {
            selectedPaths = Set(items.map(\.path))
        }
        UISelectionFeedbackGenerator().selectionChanged()
    }

    func clearSelection() {
        selectedPaths.removeAll()
    }

    // MARK: - Batch & Context Actions

    func requestDelete(_ targets: [StorageItem]) {
        guard !targets.isEmpty else { return }
        let blocked = targets.filter { $0.isProtected }
        if !blocked.isEmpty {
            let reason = PathSafety.deletionBlockReason(for: blocked[0].path)
                ?? "Critical iOS system paths cannot be deleted."
            presentedAlert = .protectedPath(
                title: "Protected System Path",
                message: blocked.count == 1
                    ? reason
                    : "\(blocked.count) selected item(s) are protected system paths and cannot be deleted. \(reason)"
            )
            UINotificationFeedbackGenerator().notificationOccurred(.warning)
            return
        }

        let total = targets.reduce(0) { $0 + $1.sizeBytes }
        presentedAlert = .confirmPermanentDelete(
            items: targets,
            totalSize: SpaceFormatting.byteCount(total)
        )
    }

    func executePermanentDelete(_ targets: [StorageItem]) {
        Task {
            let report = await fileOperations.deletePermanently(targets)
            let deletedSet = Set(targets.map(\.path))
            invalidateCaches(includingAncestorsOf: currentPath)
            selectedPaths.removeAll()

            // Immediately prune deleted items from the live Dashboard/Cleaner index snapshot.
            if !indexSnapshot.scannedRoot.isEmpty {
                removePathsFromSnapshot(deletedSet)
            }

            if !report.blockedEntries.isEmpty {
                UINotificationFeedbackGenerator().notificationOccurred(.warning)
                presentedAlert = .protectedPath(
                    title: "Protected System Path",
                    message: report.blockedEntries[0].reason
                )
            } else if !report.failedEntries.isEmpty {
                UINotificationFeedbackGenerator().notificationOccurred(.error)
                let firstErr = report.failedEntries[0].reason
                presentedAlert = .operationResult(
                    title: "Delete Partially Failed",
                    message: "Deleted \(report.succeededCount) item(s). \(report.failedEntries.count) failed: \(firstErr)"
                )
            } else {
                UINotificationFeedbackGenerator().notificationOccurred(.success)
            }

            refresh(useCache: false)
        }
    }

    func requestTransfer(_ operation: TransferOperation, items targets: [StorageItem]) {
        guard !targets.isEmpty else { return }
        if operation == .move {
            let blocked = targets.filter { $0.isProtected }
            if !blocked.isEmpty {
                let reason = PathSafety.deletionBlockReason(for: blocked[0].path)
                    ?? "Protected system paths cannot be moved."
                presentedAlert = .protectedPath(
                    title: "Protected System Path",
                    message: reason
                )
                UINotificationFeedbackGenerator().notificationOccurred(.warning)
                return
            }
        }
        presentedSheet = .transferDestination(operation, targets)
    }

    func executeTransfer(
        _ targets: [StorageItem],
        to destinationPath: String,
        operation: TransferOperation
    ) {
        Task {
            let report = await fileOperations.transfer(
                targets,
                to: destinationPath,
                operation: operation
            )
            invalidateCaches(includingAncestorsOf: currentPath)
            invalidateCaches(includingAncestorsOf: destinationPath)
            selectedPaths.removeAll()

            if !report.blockedEntries.isEmpty {
                UINotificationFeedbackGenerator().notificationOccurred(.warning)
                presentedAlert = .protectedPath(
                    title: "Protected System Path",
                    message: report.blockedEntries[0].reason
                )
            } else if !report.failedEntries.isEmpty {
                UINotificationFeedbackGenerator().notificationOccurred(.error)
                let firstErr = report.failedEntries[0].reason
                presentedAlert = .operationResult(
                    title: "\(operation.rawValue) Incomplete",
                    message: "Completed \(report.succeededCount) item(s). \(report.failedEntries.count) failed: \(firstErr)"
                )
            } else {
                UINotificationFeedbackGenerator().notificationOccurred(.success)
                presentedAlert = .operationResult(
                    title: "\(operation.rawValue) Complete",
                    message: "\(operation.rawValue == "Copy" ? "Copied" : "Moved") \(report.succeededCount) item(s) to \(PathSafety.displayTitle(for: destinationPath))."
                )
            }

            refresh(useCache: false)
        }
    }

    func showInfo(for item: StorageItem) {
        presentedSheet = .itemInfo(item)
    }

    func share(_ targets: [StorageItem]) {
        let urls = targets.map(\.url)
        guard !urls.isEmpty else { return }
        presentedSheet = .share(urls)
    }

    func listSubdirectories(at path: String) async throws -> [String] {
        try await scanner.listSubdirectories(at: path)
    }

    // MARK: - Helpers

    private func applyItems(_ raw: [StorageItem]) {
        let sorted = sortItems(raw)
        items = sorted
        maxSiblingSize = sorted.reduce(Int64(0)) { max($0, $1.sizeBytes) }
    }

    private func sortItems(_ raw: [StorageItem]) -> [StorageItem] {
        raw.sorted { lhs, rhs in
            let ascending = sortAscending
            let result: Bool
            switch sortOption {
            case .size:
                if lhs.sizeBytes == rhs.sizeBytes {
                    return lhs.displayName.localizedStandardCompare(rhs.displayName) == .orderedAscending
                }
                result = lhs.sizeBytes < rhs.sizeBytes
            case .name:
                let cmp = lhs.displayName.localizedStandardCompare(rhs.displayName)
                if cmp == .orderedSame {
                    return lhs.sizeBytes > rhs.sizeBytes
                }
                result = cmp == .orderedAscending
            case .date:
                let d1 = lhs.modificationDate ?? .distantPast
                let d2 = rhs.modificationDate ?? .distantPast
                if d1 == d2 {
                    return lhs.displayName.localizedStandardCompare(rhs.displayName) == .orderedAscending
                }
                result = d1 < d2
            case .type:
                if lhs.category == rhs.category {
                    let extCmp = lhs.fileExtension.localizedStandardCompare(rhs.fileExtension)
                    if extCmp == .orderedSame {
                        return lhs.sizeBytes > rhs.sizeBytes
                    }
                    result = extCmp == .orderedAscending
                } else {
                    result = lhs.category < rhs.category
                }
            }
            return ascending ? result : !result
        }
    }

    private func removePathsFromSnapshot(_ deleted: Set<String>) {
        var updatedCategories: [DashboardCategory: CategorySummary] = [:]
        for (cat, summary) in indexSnapshot.categories {
            let kept = summary.topFiles.filter { !deleted.contains($0.path) }
            let removedBytes = summary.topFiles
                .filter { deleted.contains($0.path) }
                .reduce(Int64(0)) { $0 + $1.sizeBytes }
            updatedCategories[cat] = CategorySummary(
                category: cat,
                totalBytes: max(0, summary.totalBytes - removedBytes),
                fileCount: max(0, summary.fileCount - (summary.topFiles.count - kept.count)),
                topFiles: kept
            )
        }

        indexSnapshot = StorageIndexSnapshot(
            scannedRoot: indexSnapshot.scannedRoot,
            scannedAt: indexSnapshot.scannedAt,
            totalIndexedBytes: indexSnapshot.totalIndexedBytes,
            totalFilesScanned: indexSnapshot.totalFilesScanned,
            categories: updatedCategories,
            largeFiles: indexSnapshot.largeFiles.filter { !deleted.contains($0.path) },
            cacheDirectories: indexSnapshot.cacheDirectories.filter { !deleted.contains($0.path) },
            emptyDirectories: indexSnapshot.emptyDirectories.filter { !deleted.contains($0.path) },
            zeroByteFiles: indexSnapshot.zeroByteFiles.filter { !deleted.contains($0.path) }
        )
    }

    private func invalidateCaches(includingAncestorsOf path: String) {
        let normalized = PathSafety.normalize(path)
        directoryCache.removeValue(forKey: normalized)
        for seg in PathSafety.breadcrumbs(for: normalized) {
            directoryCache.removeValue(forKey: seg.path)
        }
    }
}
