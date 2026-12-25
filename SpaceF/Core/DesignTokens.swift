import SwiftUI
import UIKit

/// Centralized design tokens following an 8pt grid, semantic Dark/Light adaptation,
/// and ES File Explorer Analyzer visual fidelity.
enum DesignTokens {
    // MARK: - Brand & Semantic Colors

    /// Crisp ES-inspired header blue that preserves >= 4.5:1 contrast with white text
    /// in both Light and Dark appearances.
    static let headerBackground = Color(uiColor: UIColor { trait in
        trait.userInterfaceStyle == .dark
            ? UIColor(red: 0.04, green: 0.38, blue: 0.78, alpha: 1.0)
            : UIColor(red: 0.00, green: 0.45, blue: 0.93, alpha: 1.0)
    })

    /// Thin left proportional indicator accent bar on analyzer rows.
    static let rowAccentBar = Color(uiColor: UIColor { trait in
        trait.userInterfaceStyle == .dark
            ? UIColor(red: 0.19, green: 0.77, blue: 0.87, alpha: 1.0)
            : UIColor(red: 0.25, green: 0.83, blue: 0.90, alpha: 1.0)
    })

    /// Subtle horizontal proportional fill behind each analyzer row.
    static let rowFillBackground = Color(uiColor: UIColor { trait in
        trait.userInterfaceStyle == .dark
            ? UIColor(white: 1.0, alpha: 0.075)
            : UIColor(red: 0.91, green: 0.93, blue: 0.95, alpha: 0.92)
    })

    static let rowSelectedBackground = Color(uiColor: UIColor { trait in
        trait.userInterfaceStyle == .dark
            ? UIColor(red: 0.09, green: 0.36, blue: 0.68, alpha: 0.35)
            : UIColor(red: 0.00, green: 0.45, blue: 0.93, alpha: 0.10)
    })

    static let primarySurface = Color(.systemBackground)
    static let secondarySurface = Color(.secondarySystemBackground)
    static let tertiarySurface = Color(.tertiarySystemBackground)
    static let separator = Color(.separator)

    static let textPrimary = Color(.label)
    static let textSecondary = Color(.secondaryLabel)
    static let textTertiary = Color(.tertiaryLabel)

    /// Bottom storage bar semantic readout colors (WCAG-legible in both modes).
    static let storageTotal = Color(uiColor: UIColor { trait in
        trait.userInterfaceStyle == .dark
            ? UIColor(red: 0.98, green: 0.70, blue: 0.24, alpha: 1.0)
            : UIColor(red: 0.71, green: 0.43, blue: 0.00, alpha: 1.0)
    })

    static let storageUsed = Color(uiColor: UIColor { trait in
        trait.userInterfaceStyle == .dark
            ? UIColor(red: 1.00, green: 0.38, blue: 0.36, alpha: 1.0)
            : UIColor(red: 0.80, green: 0.14, blue: 0.12, alpha: 1.0)
    })

    static let storageAvailable = Color(uiColor: UIColor { trait in
        trait.userInterfaceStyle == .dark
            ? UIColor(red: 0.32, green: 0.84, blue: 0.44, alpha: 1.0)
            : UIColor(red: 0.11, green: 0.52, blue: 0.18, alpha: 1.0)
    })

    static let folderTint = Color(uiColor: UIColor { trait in
        trait.userInterfaceStyle == .dark
            ? UIColor(red: 0.36, green: 0.68, blue: 1.00, alpha: 1.0)
            : UIColor(red: 0.26, green: 0.62, blue: 0.98, alpha: 1.0)
    })

    static let archiveTint = Color(uiColor: UIColor { trait in
        trait.userInterfaceStyle == .dark
            ? UIColor(red: 0.40, green: 0.66, blue: 0.98, alpha: 1.0)
            : UIColor(red: 0.22, green: 0.56, blue: 0.95, alpha: 1.0)
    })

    static let destructive = Color(.systemRed)

    // MARK: - Spacing Scale (8pt grid)

    static let spaceXS: CGFloat = 4
    static let spaceS: CGFloat = 8
    static let spaceSM: CGFloat = 12
    static let spaceM: CGFloat = 16
    static let spaceL: CGFloat = 24
    static let spaceXL: CGFloat = 32

    // MARK: - Sizing & Metrics

    static let minTouchTarget: CGFloat = 44
    static let rowIconSize: CGFloat = 40
    static let accentBarWidth: CGFloat = 3.5
    static let radiusS: CGFloat = 8
    static let radiusM: CGFloat = 12
}
