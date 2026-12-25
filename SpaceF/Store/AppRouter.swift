import SwiftUI
import UIKit

/// Coordinates active tab switching, deep navigation across Analyzer / Browse / Cleaner,
/// and global sheet previews.
@MainActor
@Observable
final class AppRouter {
    var selectedTab: AppTab = .dashboard
    var selectedCategory: DashboardCategory?
    var previewTarget: PreviewTarget?

    func switchTab(_ tab: AppTab) {
        guard selectedTab != tab else { return }
        withAnimation(.spring(response: 0.30, dampingFraction: 0.80)) {
            selectedTab = tab
        }
        UISelectionFeedbackGenerator().selectionChanged()
    }

    func openInAnalyzer(path: String, store: StorageAnalyzerStore) {
        store.navigate(to: path)
        switchTab(.analyzer)
    }

    func openInBrowse(path: String, store: StorageAnalyzerStore) {
        store.navigate(to: path)
        switchTab(.browse)
    }

    func preview(_ item: StorageItem) {
        previewTarget = PreviewTarget(item)
    }
}
