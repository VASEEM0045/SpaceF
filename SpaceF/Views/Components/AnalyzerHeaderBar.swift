import SwiftUI

/// Theme-aware top navigation bar with back action, title, sandbox indicator,
/// quick-root switcher, sort menu, rescan, and selection mode toggle.
struct AnalyzerHeaderBar: View {
    @Environment(ThemeManager.self) private var themeManager

    let title: String
    let canGoBack: Bool
    let isUnsandboxed: Bool
    let isScanning: Bool
    let isSelectionMode: Bool
    let selectedCount: Int
    let allSelected: Bool
    let sortOption: SortOption
    let sortAscending: Bool
    let availableRoots: [RootLocation]
    let onBack: () -> Void
    let onSelectRoot: (String) -> Void
    let onSelectSort: (SortOption) -> Void
    let onRefresh: () -> Void
    let onToggleSelectAll: () -> Void
    let onClearSelection: () -> Void

    var body: some View {
        let palette = themeManager.palette

        HStack(spacing: DesignTokens.spaceXS) {
            leadingButton(palette: palette)

            VStack(alignment: .leading, spacing: 0) {
                Text(isSelectionMode ? "\(selectedCount) Selected" : title)
                    .font(.headline.weight(.semibold))
                    .foregroundStyle(palette.headerForeground)
                    .lineLimit(1)
                    .truncationMode(.middle)

                if !isUnsandboxed && !isSelectionMode {
                    Text("Sandboxed (Simulator)")
                        .font(.caption2.weight(.medium))
                        .foregroundStyle(palette.headerForeground.opacity(0.75))
                        .lineLimit(1)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityElement(children: .combine)

            trailingActions(palette: palette)
        }
        .padding(.horizontal, DesignTokens.spaceS)
        .padding(.vertical, DesignTokens.spaceXS)
        .frame(minHeight: 52)
        .background(
            palette.headerBackground
                .ignoresSafeArea(edges: .top)
        )
        .overlay(alignment: .bottom) {
            Rectangle()
                .fill(palette.separator.opacity(0.5))
                .frame(height: 0.5)
        }
    }

    private func leadingButton(palette: AppThemePalette) -> some View {
        Group {
            if isSelectionMode {
                Button(action: onClearSelection) {
                    Image(systemName: "xmark")
                        .font(.body.weight(.semibold))
                        .foregroundStyle(palette.headerForeground)
                        .frame(width: DesignTokens.minTouchTarget, height: DesignTokens.minTouchTarget)
                        .contentShape(Rectangle())
                }
                .accessibilityLabel("Clear Selection")
            } else {
                Button(action: onBack) {
                    Image(systemName: "arrow.left")
                        .font(.body.weight(.semibold))
                        .foregroundStyle(canGoBack ? palette.headerForeground : palette.headerForeground.opacity(0.38))
                        .frame(width: DesignTokens.minTouchTarget, height: DesignTokens.minTouchTarget)
                        .contentShape(Rectangle())
                }
                .disabled(!canGoBack)
                .accessibilityLabel("Go Up One Folder")
            }
        }
    }

    private func trailingActions(palette: AppThemePalette) -> some View {
        HStack(spacing: 0) {
            if isSelectionMode {
                Button(action: onToggleSelectAll) {
                    Image(systemName: allSelected ? "checkmark.circle.fill" : "circle.dashed")
                        .font(.body.weight(.semibold))
                        .foregroundStyle(palette.headerForeground)
                        .frame(width: DesignTokens.minTouchTarget, height: DesignTokens.minTouchTarget)
                        .contentShape(Rectangle())
                }
                .accessibilityLabel(allSelected ? "Deselect All" : "Select All")
            } else {
                Menu {
                    Section("Quick Locations") {
                        ForEach(availableRoots) { root in
                            Button {
                                onSelectRoot(root.path)
                            } label: {
                                Label(root.title, systemImage: root.systemImage)
                            }
                        }
                    }

                    Section("Sort By") {
                        ForEach(SortOption.allCases) { option in
                            Button {
                                onSelectSort(option)
                            } label: {
                                if option == sortOption {
                                    Label(
                                        "\(option.rawValue) (\(sortAscending ? "Asc" : "Desc"))",
                                        systemImage: sortAscending ? "arrow.up" : "arrow.down"
                                    )
                                } else {
                                    Label(option.rawValue, systemImage: option.systemImage)
                                }
                            }
                        }
                    }
                } label: {
                    Image(systemName: "arrow.up.arrow.down.circle")
                        .font(.body.weight(.medium))
                        .foregroundStyle(palette.headerForeground)
                        .frame(width: DesignTokens.minTouchTarget, height: DesignTokens.minTouchTarget)
                        .contentShape(Rectangle())
                }
                .accessibilityLabel("Sort and Jump to Location")

                Button(action: onRefresh) {
                    Image(systemName: "arrow.clockwise")
                        .font(.body.weight(.medium))
                        .foregroundStyle(palette.headerForeground)
                        .frame(width: DesignTokens.minTouchTarget, height: DesignTokens.minTouchTarget)
                        .contentShape(Rectangle())
                        .opacity(isScanning ? 0.5 : 1.0)
                }
                .accessibilityLabel("Rescan Directory")
            }
        }
    }
}
