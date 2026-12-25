import SwiftUI

/// Filtered file list opened when tapping any Bento Category card on the Dashboard.
struct CategoryFilesScreen: View {
    @Environment(ThemeManager.self) private var themeManager
    @Environment(AppRouter.self) private var router

    let category: DashboardCategory
    @Bindable var store: StorageAnalyzerStore

    @State private var query = ""
    @State private var filter: FileFilterChip = .all

    private var files: [StorageItem] {
        let base = store.indexSnapshot.categories[category]?.topFiles ?? []
        let q = query.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        return base.filter { item in
            if filter != .all && !filter.matches(item) { return false }
            if !q.isEmpty && !item.name.lowercased().contains(q) && !item.path.lowercased().contains(q) {
                return false
            }
            return true
        }
    }

    var body: some View {
        let palette = themeManager.palette
        let currentFiles = files
        let maxBytes = currentFiles.first?.sizeBytes ?? 0

        VStack(spacing: 0) {
            SearchFilterBar(query: $query, selectedFilter: $filter)

            ScrollView {
                LazyVStack(spacing: 0) {
                    ForEach(currentFiles) { item in
                        StorageItemRow(
                            item: item,
                            maxSiblingSize: maxBytes,
                            isSelected: store.selectedPaths.contains(item.path),
                            onTapRow: { router.preview(item) },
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
            .overlay {
                if currentFiles.isEmpty {
                    ContentUnavailableView(
                        "No \(category.rawValue) Files",
                        systemImage: category.systemImage,
                        description: Text(store.isIndexing ? "Indexing in progress…" : "Try clearing filters or rescanning from the Dashboard.")
                    )
                }
            }
        }
        .background(palette.background)
        .navigationTitle(category.rawValue)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if !store.selectedPaths.isEmpty {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(role: .destructive) {
                        let targets = currentFiles.filter { store.selectedPaths.contains($0.path) }
                        store.requestDelete(targets)
                    } label: {
                        Label("Delete", systemImage: "trash")
                    }
                }
            }
        }
    }
}
