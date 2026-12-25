import SwiftUI

/// Theme-aware column header bar aligned with `Size | File/Storage % | File/Folder`.
struct ColumnHeaderBar: View {
    @Environment(ThemeManager.self) private var themeManager

    let sortOption: SortOption
    let sortAscending: Bool
    let onTapSize: () -> Void
    let onTapPercentage: () -> Void
    let onTapName: () -> Void

    var body: some View {
        let palette = themeManager.palette

        HStack(spacing: 0) {
            Color.clear
                .frame(width: DesignTokens.spaceS + DesignTokens.rowIconSize + DesignTokens.spaceS)

            HStack(spacing: DesignTokens.spaceXS) {
                Button(action: onTapSize) {
                    columnLabel("Size", isActive: sortOption == .size, ascending: sortAscending, alignment: .leading, palette: palette)
                }
                .buttonStyle(.plain)
                .frame(maxWidth: .infinity, alignment: .leading)
                .accessibilityLabel("Sort by Size")

                Button(action: onTapPercentage) {
                    columnLabel("File/Storage %", isActive: sortOption == .size, ascending: sortAscending, showArrow: false, alignment: .center, palette: palette)
                }
                .buttonStyle(.plain)
                .frame(maxWidth: .infinity, alignment: .center)
                .accessibilityLabel("File to device storage percentage")

                Button(action: onTapName) {
                    columnLabel("File/Folder", isActive: sortOption == .name, ascending: sortAscending, alignment: .trailing, palette: palette)
                }
                .buttonStyle(.plain)
                .frame(maxWidth: .infinity, alignment: .trailing)
                .accessibilityLabel("Files and folders count; tap to sort by Name")
            }

            Color.clear
                .frame(width: DesignTokens.minTouchTarget)
        }
        .padding(.vertical, 6)
        .background(palette.surface)
        .overlay(alignment: .bottom) {
            Rectangle()
                .fill(palette.separator)
                .frame(height: 0.5)
        }
    }

    private func columnLabel(
        _ title: String,
        isActive: Bool,
        ascending: Bool,
        showArrow: Bool = true,
        alignment: Alignment,
        palette: AppThemePalette
    ) -> some View {
        HStack(spacing: 2) {
            Text(title)
                .font(.caption.weight(isActive ? .semibold : .medium))
                .foregroundStyle(isActive ? palette.primaryText : palette.secondaryText)
                .lineLimit(1)
                .minimumScaleFactor(0.8)

            if isActive && showArrow {
                Image(systemName: ascending ? "chevron.up" : "chevron.down")
                    .font(.system(size: 8, weight: .bold))
                    .foregroundStyle(palette.accent)
                    .accessibilityHidden(true)
            }
        }
        .frame(minHeight: 28, alignment: alignment)
        .contentShape(Rectangle())
    }
}
