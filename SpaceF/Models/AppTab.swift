import SwiftUI

/// Primary destinations inside the floating pill-shaped taskbar.
enum AppTab: String, CaseIterable, Identifiable, Sendable {
    case dashboard
    case analyzer
    case browse
    case cleaner
    case settings

    var id: String { rawValue }

    var title: String {
        switch self {
        case .dashboard: return "Dashboard"
        case .analyzer: return "Analyzer"
        case .browse: return "Browse"
        case .cleaner: return "Cleaner"
        case .settings: return "Settings"
        }
    }

    var shortTitle: String {
        switch self {
        case .dashboard: return "Home"
        case .analyzer: return "Analyze"
        case .browse: return "Browse"
        case .cleaner: return "Clean"
        case .settings: return "Settings"
        }
    }

    var systemImage: String {
        switch self {
        case .dashboard: return "square.grid.2x2.fill"
        case .analyzer: return "chart.bar.doc.horizontal.fill"
        case .browse: return "folder.fill"
        case .cleaner: return "sparkles"
        case .settings: return "gearshape.fill"
        }
    }
}
