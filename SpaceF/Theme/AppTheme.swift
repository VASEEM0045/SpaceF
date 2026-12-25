import SwiftUI
import UIKit

/// Five distinct built-in SpaceF themes persisted across launches.
enum AppThemeID: String, CaseIterable, Identifiable, Sendable {
    case frostedGlass = "frosted_glass"
    case classicESBlue = "classic_es_blue"
    case midnightOLED = "midnight_oled"
    case minimalistPaper = "minimalist_paper"
    case cyberNeon = "cyber_neon"

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .frostedGlass: return "Frosted Glass"
        case .classicESBlue: return "Classic ES Blue"
        case .midnightOLED: return "Midnight OLED"
        case .minimalistPaper: return "Minimalist Paper"
        case .cyberNeon: return "Cyber Neon"
        }
    }

    var subtitle: String {
        switch self {
        case .frostedGlass: return "Minimalist dark glass & cyan/indigo"
        case .classicESBlue: return "White surface, bright blue bar & teal fills"
        case .midnightOLED: return "Pure #000000 black, emerald & amber"
        case .minimalistPaper: return "Warm off-white paper & soft slate"
        case .cyberNeon: return "Deep violet night, magenta & cyan glow"
        }
    }

    var palette: AppThemePalette {
        switch self {
        case .frostedGlass:
            return AppThemePalette(
                id: self,
                colorScheme: .dark,
                background: Color(hex: 0x0A0E17),
                ambientGlowPrimary: Color(hex: 0x22D3EE).opacity(0.18),
                ambientGlowSecondary: Color(hex: 0x6366F1).opacity(0.20),
                surface: Color(hex: 0x121826).opacity(0.78),
                elevatedSurface: Color(hex: 0x1A2236).opacity(0.84),
                headerBackground: Color(hex: 0x0F172A).opacity(0.92),
                headerForeground: .white,
                primaryText: Color(hex: 0xF8FAFC),
                secondaryText: Color(hex: 0x94A3B8),
                tertiaryText: Color(hex: 0x64748B),
                separator: Color.white.opacity(0.10),
                cardBorder: Color.white.opacity(0.14),
                accent: Color(hex: 0x22D3EE),
                secondaryAccent: Color(hex: 0x818CF8),
                rowAccentBar: Color(hex: 0x22D3EE),
                rowFill: Color(hex: 0x38BDF8).opacity(0.11),
                rowSelectedFill: Color(hex: 0x6366F1).opacity(0.28),
                storageTotal: Color(hex: 0xFBBF24),
                storageUsed: Color(hex: 0xF87171),
                storageAvailable: Color(hex: 0x34D399),
                pillBackground: Color(hex: 0x111827).opacity(0.72),
                pillBorder: Color.white.opacity(0.18),
                pillActiveFill: Color(hex: 0x22D3EE).opacity(0.22),
                pillActiveTint: Color(hex: 0x67E8F9),
                pillInactiveTint: Color(hex: 0x94A3B8),
                usesGlassMaterial: true,
                usesNeonGlow: false
            )

        case .classicESBlue:
            return AppThemePalette(
                id: self,
                colorScheme: .light,
                background: Color(hex: 0xF4F6F9),
                ambientGlowPrimary: .clear,
                ambientGlowSecondary: .clear,
                surface: Color.white,
                elevatedSurface: Color(hex: 0xF8FAFC),
                headerBackground: Color(hex: 0x0076EC),
                headerForeground: .white,
                primaryText: Color(hex: 0x111827),
                secondaryText: Color(hex: 0x4B5563),
                tertiaryText: Color(hex: 0x9CA3AF),
                separator: Color(hex: 0xD1D5DB),
                cardBorder: Color(hex: 0xE5E7EB),
                accent: Color(hex: 0x0076EC),
                secondaryAccent: Color(hex: 0x06B6D4),
                rowAccentBar: Color(hex: 0x40D4E6),
                rowFill: Color(hex: 0xE8EDF2),
                rowSelectedFill: Color(hex: 0x0076EC).opacity(0.12),
                storageTotal: Color(hex: 0xB46E00),
                storageUsed: Color(hex: 0xCC241F),
                storageAvailable: Color(hex: 0x1D852E),
                pillBackground: Color.white.opacity(0.90),
                pillBorder: Color(hex: 0xD1D5DB),
                pillActiveFill: Color(hex: 0x0076EC).opacity(0.13),
                pillActiveTint: Color(hex: 0x0076EC),
                pillInactiveTint: Color(hex: 0x6B7280),
                usesGlassMaterial: true,
                usesNeonGlow: false
            )

        case .midnightOLED:
            return AppThemePalette(
                id: self,
                colorScheme: .dark,
                background: Color.black,
                ambientGlowPrimary: .clear,
                ambientGlowSecondary: .clear,
                surface: Color(hex: 0x0A0A0C),
                elevatedSurface: Color(hex: 0x121216),
                headerBackground: Color.black,
                headerForeground: .white,
                primaryText: Color(hex: 0xF9FAFB),
                secondaryText: Color(hex: 0x9CA3AF),
                tertiaryText: Color(hex: 0x6B7280),
                separator: Color.white.opacity(0.12),
                cardBorder: Color.white.opacity(0.12),
                accent: Color(hex: 0x10B981),
                secondaryAccent: Color(hex: 0xF59E0B),
                rowAccentBar: Color(hex: 0x10B981),
                rowFill: Color(hex: 0x10B981).opacity(0.12),
                rowSelectedFill: Color(hex: 0xF59E0B).opacity(0.22),
                storageTotal: Color(hex: 0xF59E0B),
                storageUsed: Color(hex: 0xEF4444),
                storageAvailable: Color(hex: 0x10B981),
                pillBackground: Color(hex: 0x0D0D10).opacity(0.94),
                pillBorder: Color.white.opacity(0.16),
                pillActiveFill: Color(hex: 0x10B981).opacity(0.20),
                pillActiveTint: Color(hex: 0x34D399),
                pillInactiveTint: Color(hex: 0x9CA3AF),
                usesGlassMaterial: false,
                usesNeonGlow: false
            )

        case .minimalistPaper:
            return AppThemePalette(
                id: self,
                colorScheme: .light,
                background: Color(hex: 0xF6F5F0),
                ambientGlowPrimary: .clear,
                ambientGlowSecondary: .clear,
                surface: Color(hex: 0xFFFFFF),
                elevatedSurface: Color(hex: 0xFCFCF9),
                headerBackground: Color(hex: 0xF6F5F0),
                headerForeground: Color(hex: 0x1E293B),
                primaryText: Color(hex: 0x1E293B),
                secondaryText: Color(hex: 0x475569),
                tertiaryText: Color(hex: 0x94A3B8),
                separator: Color(hex: 0xE2E0D8),
                cardBorder: Color(hex: 0xE2E0D8),
                accent: Color(hex: 0x334155),
                secondaryAccent: Color(hex: 0x0F766E),
                rowAccentBar: Color(hex: 0x0F766E),
                rowFill: Color(hex: 0xEDEBE4),
                rowSelectedFill: Color(hex: 0x334155).opacity(0.10),
                storageTotal: Color(hex: 0x9A6700),
                storageUsed: Color(hex: 0xB91C1C),
                storageAvailable: Color(hex: 0x0F766E),
                pillBackground: Color(hex: 0xFFFFFF).opacity(0.92),
                pillBorder: Color(hex: 0xD8D5CC),
                pillActiveFill: Color(hex: 0x334155).opacity(0.10),
                pillActiveTint: Color(hex: 0x0F172A),
                pillInactiveTint: Color(hex: 0x64748B),
                usesGlassMaterial: true,
                usesNeonGlow: false
            )

        case .cyberNeon:
            return AppThemePalette(
                id: self,
                colorScheme: .dark,
                background: Color(hex: 0x090518),
                ambientGlowPrimary: Color(hex: 0xEC4899).opacity(0.22),
                ambientGlowSecondary: Color(hex: 0x06B6D4).opacity(0.20),
                surface: Color(hex: 0x120B2B).opacity(0.86),
                elevatedSurface: Color(hex: 0x1B123F).opacity(0.90),
                headerBackground: Color(hex: 0x100826),
                headerForeground: Color(hex: 0xF8FAFC),
                primaryText: Color(hex: 0xF5F3FF),
                secondaryText: Color(hex: 0xA78BFA),
                tertiaryText: Color(hex: 0x6D5A9E),
                separator: Color(hex: 0x7C3AED).opacity(0.28),
                cardBorder: Color(hex: 0x22D3EE).opacity(0.25),
                accent: Color(hex: 0xEC4899),
                secondaryAccent: Color(hex: 0x22D3EE),
                rowAccentBar: Color(hex: 0xEC4899),
                rowFill: Color(hex: 0x22D3EE).opacity(0.13),
                rowSelectedFill: Color(hex: 0xEC4899).opacity(0.26),
                storageTotal: Color(hex: 0xFBBF24),
                storageUsed: Color(hex: 0xFB7185),
                storageAvailable: Color(hex: 0x22D3EE),
                pillBackground: Color(hex: 0x120A2A).opacity(0.86),
                pillBorder: Color(hex: 0xEC4899).opacity(0.35),
                pillActiveFill: Color(hex: 0xEC4899).opacity(0.24),
                pillActiveTint: Color(hex: 0xF472B6),
                pillInactiveTint: Color(hex: 0xA78BFA),
                usesGlassMaterial: true,
                usesNeonGlow: true
            )
        }
    }
}

/// Complete resolved color & surface token set for the active theme.
struct AppThemePalette: Equatable, Sendable {
    let id: AppThemeID
    let colorScheme: ColorScheme
    let background: Color
    let ambientGlowPrimary: Color
    let ambientGlowSecondary: Color
    let surface: Color
    let elevatedSurface: Color
    let headerBackground: Color
    let headerForeground: Color
    let primaryText: Color
    let secondaryText: Color
    let tertiaryText: Color
    let separator: Color
    let cardBorder: Color
    let accent: Color
    let secondaryAccent: Color
    let rowAccentBar: Color
    let rowFill: Color
    let rowSelectedFill: Color
    let storageTotal: Color
    let storageUsed: Color
    let storageAvailable: Color
    let pillBackground: Color
    let pillBorder: Color
    let pillActiveFill: Color
    let pillActiveTint: Color
    let pillInactiveTint: Color
    let usesGlassMaterial: Bool
    let usesNeonGlow: Bool
}

extension Color {
    init(hex: UInt32, opacity: Double = 1.0) {
        let r = Double((hex >> 16) & 0xFF) / 255.0
        let g = Double((hex >> 8) & 0xFF) / 255.0
        let b = Double(hex & 0xFF) / 255.0
        self.init(.sRGB, red: r, green: g, blue: b, opacity: opacity)
    }
}
