import SwiftUI

/// Settings tab featuring the live 5-Theme picker with visual mini-swatches,
/// unsandboxed shortcut reference, and TrollStore 2 entitlement diagnostics.
struct SettingsScreen: View {
    @Environment(ThemeManager.self) private var themeManager
    @Environment(AppRouter.self) private var router

    let store: StorageAnalyzerStore

    var body: some View {
        let palette = themeManager.palette

        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: DesignTokens.spaceM) {
                    sectionTitle("Appearance Themes", subtitle: "Applied live everywhere", palette: palette)

                    VStack(spacing: 10) {
                        ForEach(AppThemeID.allCases) { theme in
                            ThemePreviewCard(
                                theme: theme,
                                isSelected: themeManager.selectedTheme == theme
                            ) {
                                themeManager.select(theme)
                            }
                        }
                    }

                    sectionTitle("Shortcuts", subtitle: "Jump directly to root", palette: palette)

                    VStack(spacing: 0) {
                        ForEach(Array(store.availableRoots.enumerated()), id: \.element.id) { index, root in
                            Button {
                                router.openInBrowse(path: root.path, store: store)
                            } label: {
                                HStack(spacing: 12) {
                                    Image(systemName: root.systemImage)
                                        .foregroundStyle(palette.accent)
                                        .frame(width: 24)
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(root.title)
                                            .font(.subheadline.weight(.medium))
                                            .foregroundStyle(palette.primaryText)
                                        Text(root.subtitle)
                                            .font(.caption2.monospaced())
                                            .foregroundStyle(palette.tertiaryText)
                                            .lineLimit(1)
                                            .truncationMode(.middle)
                                    }
                                    Spacer()
                                    Image(systemName: "chevron.right")
                                        .font(.caption2.weight(.semibold))
                                        .foregroundStyle(palette.tertiaryText)
                                }
                                .padding(.horizontal, 14)
                                .padding(.vertical, 11)
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)

                            if index < store.availableRoots.count - 1 {
                                Rectangle()
                                    .fill(palette.separator.opacity(0.6))
                                    .frame(height: 0.5)
                                    .padding(.leading, 50)
                            }
                        }
                    }
                    .background(palette.surface, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                    .overlay {
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .strokeBorder(palette.cardBorder, lineWidth: 0.8)
                    }

                    sectionTitle("Environment & App Info", subtitle: "TrollStore 2", palette: palette)

                    VStack(spacing: 0) {
                        infoRow("App Name", value: "SpaceF", palette: palette)
                        divider(palette)
                        infoRow("Bundle ID", value: "com.vntm.spaceF", palette: palette)
                        divider(palette)
                        infoRow(
                            "Access Mode",
                            value: store.isUnsandboxed ? "Unsandboxed (Full Disk)" : "Sandboxed (Simulator)",
                            valueColor: store.isUnsandboxed ? palette.storageAvailable : palette.storageTotal,
                            palette: palette
                        )
                        divider(palette)
                        infoRow("Minimum iOS", value: "iOS 17.0+ (ARM64)", palette: palette)
                    }
                    .background(palette.surface, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                    .overlay {
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .strokeBorder(palette.cardBorder, lineWidth: 0.8)
                    }
                }
                .padding(.horizontal, DesignTokens.spaceM)
                .padding(.top, DesignTokens.spaceS)
                .padding(.bottom, DesignTokens.spaceL)
            }
            .background(palette.background)
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
        }
    }

    private func sectionTitle(_ title: String, subtitle: String, palette: AppThemePalette) -> some View {
        HStack(alignment: .firstTextBaseline) {
            Text(title)
                .font(.headline.weight(.semibold))
                .foregroundStyle(palette.primaryText)
            Spacer()
            Text(subtitle)
                .font(.caption)
                .foregroundStyle(palette.secondaryText)
        }
        .padding(.top, 4)
    }

    private func infoRow(
        _ label: String,
        value: String,
        valueColor: Color? = nil,
        palette: AppThemePalette
    ) -> some View {
        HStack {
            Text(label)
                .font(.subheadline)
                .foregroundStyle(palette.secondaryText)
            Spacer()
            Text(value)
                .font(.footnote.weight(.medium).monospacedDigit())
                .foregroundStyle(valueColor ?? palette.primaryText)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
    }

    private func divider(_ palette: AppThemePalette) -> some View {
        Rectangle()
            .fill(palette.separator.opacity(0.6))
            .frame(height: 0.5)
            .padding(.leading, 14)
    }
}

private struct ThemePreviewCard: View {
    let theme: AppThemeID
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        let preview = theme.palette

        Button(action: action) {
            HStack(spacing: 12) {
                // Mini live UI swatch showing background, header, progress bar & pill hint.
                VStack(spacing: 3) {
                    RoundedRectangle(cornerRadius: 2)
                        .fill(preview.headerBackground)
                        .frame(height: 10)
                    HStack(spacing: 3) {
                        RoundedRectangle(cornerRadius: 2)
                            .fill(preview.rowAccentBar)
                            .frame(width: 3, height: 10)
                        RoundedRectangle(cornerRadius: 2)
                            .fill(preview.rowFill)
                            .frame(height: 10)
                    }
                    Capsule()
                        .fill(preview.pillActiveFill)
                        .overlay {
                            Capsule().strokeBorder(preview.pillBorder, lineWidth: 0.6)
                        }
                        .frame(width: 32, height: 6)
                }
                .padding(6)
                .frame(width: 58, height: 48)
                .background(preview.background, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                .overlay {
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .strokeBorder(preview.cardBorder, lineWidth: 1)
                }

                VStack(alignment: .leading, spacing: 2) {
                    Text(theme.displayName)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(preview.primaryText)
                    Text(theme.subtitle)
                        .font(.caption)
                        .foregroundStyle(preview.secondaryText)
                        .lineLimit(1)
                }

                Spacer()

                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                    .font(.title3)
                    .foregroundStyle(isSelected ? preview.accent : preview.tertiaryText)
            }
            .padding(12)
            .background(preview.surface, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .strokeBorder(isSelected ? preview.accent : preview.cardBorder, lineWidth: isSelected ? 1.8 : 0.8)
            }
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(theme.displayName) theme")
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}
