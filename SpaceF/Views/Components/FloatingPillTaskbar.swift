import SwiftUI

/// Custom floating pill-shaped taskbar (`Capsule()`) with glassmorphic blur,
/// subtle border, soft shadow, haptic feedback, and `matchedGeometryEffect` indicator.
struct FloatingPillTaskbar: View {
    @Environment(ThemeManager.self) private var themeManager
    @Namespace private var activePillNamespace

    let selectedTab: AppTab
    let onSelect: (AppTab) -> Void

    var body: some View {
        let palette = themeManager.palette

        HStack(spacing: 2) {
            ForEach(AppTab.allCases) { tab in
                let isSelected = tab == selectedTab

                Button {
                    onSelect(tab)
                } label: {
                    VStack(spacing: 3) {
                        Image(systemName: tab.systemImage)
                            .font(.system(size: 16, weight: isSelected ? .semibold : .medium))
                            .symbolEffect(.bounce.up, value: isSelected)

                        Text(tab.shortTitle)
                            .font(.system(size: 10, weight: isSelected ? .semibold : .medium))
                            .lineLimit(1)
                            .minimumScaleFactor(0.8)
                    }
                    .foregroundStyle(isSelected ? palette.pillActiveTint : palette.pillInactiveTint)
                    .frame(maxWidth: .infinity, minHeight: 50)
                    .background {
                        if isSelected {
                            Capsule(style: .continuous)
                                .fill(palette.pillActiveFill)
                                .overlay {
                                    if palette.usesNeonGlow {
                                        Capsule(style: .continuous)
                                            .strokeBorder(palette.accent.opacity(0.65), lineWidth: 1)
                                    }
                                }
                                .matchedGeometryEffect(id: "activeTabCapsule", in: activePillNamespace)
                                .padding(.vertical, 4)
                                .padding(.horizontal, 3)
                        }
                    }
                    .contentShape(Capsule())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(tab.title)
                .accessibilityAddTraits(isSelected ? .isSelected : [])
            }
        }
        .padding(.horizontal, 6)
        .padding(.vertical, 2)
        .background {
            if palette.usesGlassMaterial {
                Capsule(style: .continuous)
                    .fill(.ultraThinMaterial)
                    .overlay {
                        Capsule(style: .continuous)
                            .fill(palette.pillBackground)
                    }
            } else {
                Capsule(style: .continuous)
                    .fill(palette.pillBackground)
            }
        }
        .overlay {
            Capsule(style: .continuous)
                .strokeBorder(palette.pillBorder, lineWidth: 0.8)
        }
        .shadow(
            color: palette.usesNeonGlow
                ? palette.accent.opacity(0.28)
                : Color.black.opacity(palette.colorScheme == .dark ? 0.42 : 0.14),
            radius: palette.usesNeonGlow ? 18 : 14,
            x: 0,
            y: 6
        )
        .padding(.horizontal, DesignTokens.spaceM)
        .padding(.top, 6)
        .padding(.bottom, 6)
    }
}
