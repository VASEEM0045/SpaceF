import SwiftUI

/// Standard fast file manager tab with live thumbnails, resolved app container names,
/// real-time search, extension filter chips, and QuickLook/Text preview.
struct BrowseScreen: View {
    @Environment(ThemeManager.self) private var themeManager
    @Environment(AppRouter.self) private var router

    @Bindable var store: StorageAnalyzerStore

    var body: some View {
        let palette = themeManager.palette
        let visibleItems = store.filteredItems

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

            SearchFilterBar(
                query: $store.searchQuery,
                selectedFilter: $store.activeFilter
            )

            if store.isScanning {
                ScanProgressBanner(
                    progress: store.scanProgress,
                    onCancel: store.cancelScan
                )
            }

            ScrollView {
                LazyVStack(spacing: 0) {
                    ForEach(visibleItems) { item in
                        BrowseItemRow(
                            item: item,
                            isSelected: store.selectedPaths.contains(item.path),
                            onTapRow: {
                                store.open(item) { file in
                                    router.preview(file)
                                }
                            },
                            onToggleSelect: { store.toggleSelection(for: item) },
                            onPreview: { router.preview(item) },
                            onInfo: { store.showInfo(for: item) },
                            onCopy: { store.requestTransfer(.copy, items: [item]) },
                            onMove: { store.requestTransfer(.move, items: [item]) },
                            onShare: { store.share([item]) },
                            onDelete: { store.requestDelete([item]) }
                        )
                    }
                }
                .padding(.bottom, 12)
            }
            .refreshable {
                store.refresh(useCache: false)
            }
            .overlay {
                if let error = store.errorMessage {
                    ContentUnavailableView("Cannot Open Folder", systemImage: "lock.slash", description: Text(error))
                } else if !store.isScanning && visibleItems.isEmpty {
                    ContentUnavailableView(
                        store.searchQuery.isEmpty && store.activeFilter == .all ? "Empty Folder" : "No Matches",
                        systemImage: store.searchQuery.isEmpty ? "folder" : "magnifyingglass",
                        description: Text(store.searchQuery.isEmpty ? store.currentPath : "Adjust your search or filter chips.")
                    )
                }
            }
        }
        .background(palette.background)
        .task {
            store.startInitialLoadIfNeeded()
        }
    }
}

private struct BrowseItemRow: View {
    @Environment(ThemeManager.self) private var themeManager

    let item: StorageItem
    let isSelected: Bool
    let onTapRow: () -> Void
    let onToggleSelect: () -> Void
    let onPreview: () -> Void
    let onInfo: () -> Void
    let onCopy: () -> Void
    let onMove: () -> Void
    let onShare: () -> Void
    let onDelete: () -> Void

    var body: some View {
        let palette = themeManager.palette

        HStack(spacing: 0) {
            Button(action: onTapRow) {
                HStack(spacing: 12) {
                    ItemIconView(item: item, showThumbnails: true, size: 42)

                    VStack(alignment: .leading, spacing: 3) {
                        Text(item.displayName)
                            .font(.body)
                            .foregroundStyle(palette.primaryText)
                            .lineLimit(1)
                            .truncationMode(.tail)

                        HStack(spacing: 6) {
                            if let subtitle = item.subtitle {
                                Text(subtitle)
                                    .font(.caption2)
                                    .foregroundStyle(palette.tertiaryText)
                                    .lineLimit(1)
                                    .truncationMode(.middle)
                            } else {
                                Text(item.formattedSize)
                                    .font(.caption.monospacedDigit())
                                    .foregroundStyle(palette.secondaryText)
                                if let date = item.modificationDate {
                                    Text("• \(SpaceFormatting.date(date))")
                                        .font(.caption)
                                        .foregroundStyle(palette.tertiaryText)
                                        .lineLimit(1)
                                }
                            }
                        }
                    }

                    Spacer(minLength: 4)

                    if item.isDirectory {
                        Text(item.formattedSize)
                            .font(.caption.monospacedDigit())
                            .foregroundStyle(palette.secondaryText)
                        Image(systemName: "chevron.right")
                            .font(.caption2.weight(.semibold))
                            .foregroundStyle(palette.tertiaryText)
                    }
                }
                .padding(.leading, DesignTokens.spaceSM)
                .padding(.trailing, 4)
                .padding(.vertical, 9)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            Button(action: onToggleSelect) {
                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 20))
                    .foregroundStyle(isSelected ? palette.accent : palette.tertiaryText)
                    .frame(width: DesignTokens.minTouchTarget, height: 54)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(isSelected ? "Deselect \(item.displayName)" : "Select \(item.displayName)")
        }
        .background(isSelected ? palette.rowSelectedFill.opacity(0.45) : palette.surface)
        .overlay(alignment: .bottom) {
            Rectangle().fill(palette.separator.opacity(0.6)).frame(height: 0.5)
        }
        .contextMenu {
            if !item.isDirectory {
                Button(action: onPreview) { Label("Quick Preview", systemImage: "eye") }
            }
            Button(action: onInfo) { Label("Info & Path", systemImage: "info.circle") }
            Button(action: onCopy) { Label("Copy", systemImage: "doc.on.doc") }
            Button(action: onMove) { Label("Move", systemImage: "folder") }
            Button(action: onShare) { Label("Share", systemImage: "square.and.arrow.up") }
            Divider()
            Button(role: .destructive, action: onDelete) {
                Label(item.isProtected ? "Delete (Protected)" : "Delete Permanently", systemImage: "trash")
            }
        }
    }
}
