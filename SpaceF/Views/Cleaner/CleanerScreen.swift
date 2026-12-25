import SwiftUI
import UIKit

/// Cleaner tab: Large Files Finder (configurable threshold), Safe-to-Clear Caches & Temp,
/// Empty Folders, and 0-Byte Files — all reusing the cached `DashboardIndexService` snapshot.
struct CleanerScreen: View {
    @Environment(ThemeManager.self) private var themeManager
    @Environment(AppRouter.self) private var router

    @Bindable var store: StorageAnalyzerStore

    @State private var section: CleanerSection = .largeFiles

    var body: some View {
        let palette = themeManager.palette

        NavigationStack {
            VStack(spacing: 0) {
                CleanerSummaryHeader(
                    snapshot: store.indexSnapshot,
                    largeCount: store.filteredLargeFiles.count,
                    isIndexing: store.isIndexing,
                    onRescan: store.rebuildIndex
                )

                Picker("Cleaner Section", selection: $section) {
                    ForEach(CleanerSection.allCases) { sec in
                        Text(sec.rawValue).tag(sec)
                    }
                }
                .pickerStyle(.segmented)
                .padding(.horizontal, DesignTokens.spaceM)
                .padding(.vertical, 10)

                if section == .largeFiles {
                    ThresholdChipRow(selected: $store.largeFileThreshold)
                }

                ScrollView {
                    LazyVStack(spacing: 0) {
                        switch section {
                        case .largeFiles:
                            largeFilesContent
                        case .junkCaches:
                            cachesContent
                        case .emptyItems:
                            emptyItemsContent
                        }
                    }
                    .padding(.bottom, 16)
                }
                .refreshable {
                    store.rebuildIndex()
                }
            }
            .background(palette.background)
            .navigationTitle("Cleaner")
            .navigationBarTitleDisplayMode(.inline)
            .task {
                store.startIndexIfNeeded()
            }
        }
    }

    @ViewBuilder
    private var largeFilesContent: some View {
        let files = store.filteredLargeFiles
        if files.isEmpty {
            emptyState(
                title: "No Large Files",
                systemImage: "checkmark.seal.fill",
                description: "No files larger than \(store.largeFileThreshold.label.replacingOccurrences(of: "> ", with: "")) were found."
            )
        } else {
            ForEach(files) { item in
                CleanerRow(
                    item: item,
                    subtitleText: item.path,
                    onTap: { router.preview(item) },
                    onDelete: { store.requestDelete([item]) },
                    onInfo: { store.showInfo(for: item) }
                )
            }
        }
    }

    @ViewBuilder
    private var cachesContent: some View {
        let caches = store.indexSnapshot.cacheDirectories
        if caches.isEmpty {
            emptyState(
                title: "No Caches Found",
                systemImage: "sparkles",
                description: store.isIndexing ? "Scanning for app caches and temp folders…" : "All scanned cache folders are clean."
            )
        } else {
            ForEach(caches) { item in
                CleanerRow(
                    item: item,
                    subtitleText: item.path,
                    onTap: { router.openInAnalyzer(path: item.path, store: store) },
                    onDelete: { store.requestDelete([item]) },
                    onInfo: { store.showInfo(for: item) }
                )
            }
        }
    }

    @ViewBuilder
    private var emptyItemsContent: some View {
        let combined = store.indexSnapshot.emptyDirectories + store.indexSnapshot.zeroByteFiles
        if combined.isEmpty {
            emptyState(
                title: "Nothing Empty Found",
                systemImage: "folder.badge.minus",
                description: store.isIndexing ? "Scanning for empty folders and 0-byte files…" : "No empty folders or 0-byte files detected."
            )
        } else {
            if !store.indexSnapshot.emptyDirectories.isEmpty {
                sectionBanner("Empty Folders (\(store.indexSnapshot.emptyDirectories.count))") {
                    store.requestDelete(store.indexSnapshot.emptyDirectories)
                }
                ForEach(store.indexSnapshot.emptyDirectories) { item in
                    CleanerRow(
                        item: item,
                        subtitleText: item.path,
                        onTap: { store.showInfo(for: item) },
                        onDelete: { store.requestDelete([item]) },
                        onInfo: { store.showInfo(for: item) }
                    )
                }
            }

            if !store.indexSnapshot.zeroByteFiles.isEmpty {
                sectionBanner("0-Byte Files (\(store.indexSnapshot.zeroByteFiles.count))") {
                    store.requestDelete(store.indexSnapshot.zeroByteFiles)
                }
                ForEach(store.indexSnapshot.zeroByteFiles) { item in
                    CleanerRow(
                        item: item,
                        subtitleText: item.path,
                        onTap: { store.showInfo(for: item) },
                        onDelete: { store.requestDelete([item]) },
                        onInfo: { store.showInfo(for: item) }
                    )
                }
            }
        }
    }

    private func sectionBanner(_ title: String, onClearAll: @escaping () -> Void) -> some View {
        let palette = themeManager.palette
        return HStack {
            Text(title)
                .font(.caption.weight(.semibold))
                .foregroundStyle(palette.secondaryText)
            Spacer()
            Button("Clean All", role: .destructive, action: onClearAll)
                .font(.caption.weight(.semibold))
                .foregroundStyle(palette.storageUsed)
        }
        .padding(.horizontal, DesignTokens.spaceM)
        .padding(.vertical, 8)
        .background(palette.elevatedSurface)
    }

    private func emptyState(title: String, systemImage: String, description: String) -> some View {
        ContentUnavailableView(title, systemImage: systemImage, description: Text(description))
            .padding(.top, 48)
    }
}

private struct CleanerSummaryHeader: View {
    @Environment(ThemeManager.self) private var themeManager

    let snapshot: StorageIndexSnapshot
    let largeCount: Int
    let isIndexing: Bool
    let onRescan: () -> Void

    var body: some View {
        let palette = themeManager.palette

        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 3) {
                Text(isIndexing ? "Scanning Storage…" : "Reclaimable Overview")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(palette.primaryText)

                Text("\(largeCount) large • \(SpaceFormatting.byteCount(snapshot.totalCacheBytes)) caches • \(snapshot.emptyDirectories.count + snapshot.zeroByteFiles.count) empty")
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(palette.secondaryText)
                    .lineLimit(1)
            }

            Spacer()

            Button(action: onRescan) {
                if isIndexing {
                    ProgressView().tint(palette.accent)
                } else {
                    Image(systemName: "arrow.clockwise")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(palette.accent)
                }
            }
            .frame(width: 38, height: 38)
            .background(palette.accent.opacity(0.14), in: Circle())
            .accessibilityLabel("Rescan cleaner")
        }
        .padding(DesignTokens.spaceSM)
        .background(palette.surface, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .strokeBorder(palette.cardBorder, lineWidth: 0.7)
        }
        .padding(.horizontal, DesignTokens.spaceM)
        .padding(.top, DesignTokens.spaceS)
    }
}

private struct ThresholdChipRow: View {
    @Environment(ThemeManager.self) private var themeManager
    @Binding var selected: LargeFileThreshold

    var body: some View {
        let palette = themeManager.palette

        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 6) {
                ForEach(LargeFileThreshold.allCases) { option in
                    let isActive = option == selected
                    Button {
                        selected = option
                        UISelectionFeedbackGenerator().selectionChanged()
                    } label: {
                        Text(option.label)
                            .font(.caption.weight(isActive ? .semibold : .medium))
                            .foregroundStyle(isActive ? palette.headerForeground : palette.secondaryText)
                            .padding(.horizontal, 12)
                            .frame(height: 28)
                            .background(isActive ? palette.accent : palette.elevatedSurface, in: Capsule())
                            .overlay {
                                if !isActive {
                                    Capsule().strokeBorder(palette.cardBorder, lineWidth: 0.7)
                                }
                            }
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, DesignTokens.spaceM)
            .padding(.bottom, 8)
        }
    }
}

private struct CleanerRow: View {
    @Environment(ThemeManager.self) private var themeManager

    let item: StorageItem
    let subtitleText: String
    let onTap: () -> Void
    let onDelete: () -> Void
    let onInfo: () -> Void

    var body: some View {
        let palette = themeManager.palette

        HStack(spacing: 10) {
            Button(action: onTap) {
                HStack(spacing: 10) {
                    ItemIconView(item: item, showThumbnails: true, size: 40)

                    VStack(alignment: .leading, spacing: 2) {
                        Text(item.displayName)
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(palette.primaryText)
                            .lineLimit(1)
                            .truncationMode(.tail)

                        Text(subtitleText)
                            .font(.caption2.monospaced())
                            .foregroundStyle(palette.tertiaryText)
                            .lineLimit(1)
                            .truncationMode(.middle)
                    }

                    Spacer(minLength: 4)

                    Text(item.formattedSize)
                        .font(.footnote.weight(.semibold).monospacedDigit())
                        .foregroundStyle(item.sizeBytes > 0 ? palette.storageUsed : palette.secondaryText)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            Button(role: .destructive, action: onDelete) {
                Image(systemName: item.isProtected ? "lock.fill" : "trash")
                    .font(.system(size: 15, weight: .medium))
                    .foregroundStyle(item.isProtected ? palette.storageTotal : palette.storageUsed)
                    .frame(width: 40, height: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Delete \(item.displayName)")
        }
        .padding(.leading, DesignTokens.spaceSM)
        .padding(.trailing, 4)
        .padding(.vertical, 8)
        .background(palette.surface)
        .overlay(alignment: .bottom) {
            Rectangle().fill(palette.separator.opacity(0.6)).frame(height: 0.5)
        }
        .contextMenu {
            Button(action: onInfo) { Label("Info & Path", systemImage: "info.circle") }
            Button(role: .destructive, action: onDelete) { Label("Delete Permanently", systemImage: "trash") }
        }
    }
}
