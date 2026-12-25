import SwiftUI

/// Primary ES File Explorer-style Storage Analyzer screen.
/// Its sticky `Total / Used / Avail` bar sits cleanly above the floating pill taskbar
/// via nested `.safeAreaInset(edge: .bottom)` — zero overlap on every iPhone size.
struct AnalyzerScreen: View {
    @Environment(ThemeManager.self) private var themeManager
    @Environment(AppRouter.self) private var router

    @Bindable var store: StorageAnalyzerStore

    var body: some View {
        let palette = themeManager.palette

        VStack(spacing: 0) {
            AnalyzerHeaderBar(
                title: store.currentTitle,
                canGoBack: store.canNavigateBack,
                isUnsandboxed: store.isUnsandboxed,
                isScanning: store.isScanning,
                isSelectionMode: store.isSelectionMode,
                selectedCount: store.selectedPaths.count,
                allSelected: store.allSelected,
                sortOption: store.sortOption,
                sortAscending: store.sortAscending,
                availableRoots: store.availableRoots,
                onBack: store.navigateBack,
                onSelectRoot: store.navigate,
                onSelectSort: store.selectSort,
                onRefresh: { store.refresh(useCache: false) },
                onToggleSelectAll: store.toggleSelectAll,
                onClearSelection: store.clearSelection
            )

            BreadcrumbBar(
                segments: store.breadcrumbs,
                onSelectSegment: store.navigate
            )

            ColumnHeaderBar(
                sortOption: store.sortOption,
                sortAscending: store.sortAscending,
                onTapSize: { store.selectSort(.size) },
                onTapPercentage: { store.selectSort(.size) },
                onTapName: { store.selectSort(.name) }
            )

            if store.isScanning {
                ScanProgressBanner(
                    progress: store.scanProgress,
                    onCancel: store.cancelScan
                )
            }

            AnalyzerDirectoryContent(store: store) { file in
                router.preview(file)
            }
        }
        .background(palette.background)
        .safeAreaInset(edge: .bottom, spacing: 0) {
            BottomStorageBar(
                stats: store.deviceStats,
                selectedCount: store.selectedPaths.count,
                selectedTotalSize: SpaceFormatting.byteCount(store.selectedTotalBytes),
                onDelete: { store.requestDelete(store.selectedItems) },
                onMove: { store.requestTransfer(.move, items: store.selectedItems) },
                onCopy: { store.requestTransfer(.copy, items: store.selectedItems) },
                onInfo: {
                    if let first = store.selectedItems.first {
                        store.showInfo(for: first)
                    }
                },
                onShare: { store.share(store.selectedItems) }
            )
        }
        .task {
            store.startInitialLoadIfNeeded()
        }
    }
}

private struct AnalyzerDirectoryContent: View {
    let store: StorageAnalyzerStore
    let onPreviewFile: (StorageItem) -> Void

    var body: some View {
        ScrollView {
            LazyVStack(spacing: 0) {
                ForEach(store.items) { item in
                    StorageItemRow(
                        item: item,
                        maxSiblingSize: store.maxSiblingSize,
                        isSelected: store.selectedPaths.contains(item.path),
                        onTapRow: {
                            store.open(item, onOpenFile: onPreviewFile)
                        },
                        onToggleSelect: { store.toggleSelection(for: item) },
                        onPreview: { onPreviewFile(item) },
                        onInfo: { store.showInfo(for: item) },
                        onCopy: { store.requestTransfer(.copy, items: [item]) },
                        onMove: { store.requestTransfer(.move, items: [item]) },
                        onShare: { store.share([item]) },
                        onDelete: { store.requestDelete([item]) }
                    )
                }
            }
        }
        .refreshable {
            store.refresh(useCache: false)
        }
        .overlay {
            emptyOrErrorOverlay
        }
    }

    @ViewBuilder
    private var emptyOrErrorOverlay: some View {
        if let error = store.errorMessage {
            ContentUnavailableView {
                Label("Cannot Open Folder", systemImage: "lock.slash")
            } description: {
                Text(error)
            } actions: {
                Button("Retry") {
                    store.refresh(useCache: false)
                }
                .buttonStyle(.borderedProminent)
            }
        } else if !store.isScanning && store.items.isEmpty {
            ContentUnavailableView {
                Label("Empty Folder", systemImage: "folder")
            } description: {
                Text("No files or folders were found at \(store.currentPath).")
            } actions: {
                Button("Rescan") {
                    store.refresh(useCache: false)
                }
            }
        }
    }
}
