import SwiftUI
import UIKit

/// Observable theme manager persisted via `UserDefaults` (`spacef.selectedTheme`),
/// synced cleanly with `@AppStorage` in the root view.
@MainActor
@Observable
final class ThemeManager {
    static let storageKey = "spacef.selectedTheme"

    var selectedTheme: AppThemeID {
        didSet {
            UserDefaults.standard.set(selectedTheme.rawValue, forKey: Self.storageKey)
        }
    }

    var palette: AppThemePalette {
        selectedTheme.palette
    }

    init() {
        let stored = UserDefaults.standard.string(forKey: Self.storageKey) ?? ""
        self.selectedTheme = AppThemeID(rawValue: stored) ?? .frostedGlass
    }

    func select(_ theme: AppThemeID) {
        guard selectedTheme != theme else { return }
        withAnimation(.easeInOut(duration: 0.25)) {
            selectedTheme = theme
        }
        UISelectionFeedbackGenerator().selectionChanged()
    }
}
