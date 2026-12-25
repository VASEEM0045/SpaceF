import SwiftUI
import UIKit

/// Real-time search bar with horizontal extension/size filter chips.
struct SearchFilterBar: View {
    @Environment(ThemeManager.self) private var themeManager

    @Binding var query: String
    @Binding var selectedFilter: FileFilterChip

    var body: some View {
        let palette = themeManager.palette

        VStack(spacing: 8) {
            HStack(spacing: 8) {
                Image(systemName: "magnifyingglass")
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(palette.secondaryText)

                TextField("Search files, folders, apps…", text: $query)
                    .font(.subheadline)
                    .foregroundStyle(palette.primaryText)
                    .autocorrectionDisabled()
                    .textInputAutocapitalization(.never)

                if !query.isEmpty {
                    Button {
                        query = ""
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .font(.subheadline)
                            .foregroundStyle(palette.tertiaryText)
                            .frame(width: 28, height: 28)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Clear search")
                }
            }
            .padding(.horizontal, 12)
            .frame(height: 38)
            .background(palette.elevatedSurface, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .strokeBorder(palette.cardBorder, lineWidth: 0.7)
            }
            .padding(.horizontal, DesignTokens.spaceSM)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 6) {
                    ForEach(FileFilterChip.allCases) { chip in
                        let isActive = chip == selectedFilter
                        Button {
                            selectedFilter = chip
                            UISelectionFeedbackGenerator().selectionChanged()
                        } label: {
                            Text(chip.rawValue)
                                .font(.caption.weight(isActive ? .semibold : .medium))
                                .foregroundStyle(isActive ? palette.headerForeground : palette.secondaryText)
                                .padding(.horizontal, 11)
                                .frame(height: 28)
                                .background(
                                    isActive ? palette.accent : palette.elevatedSurface,
                                    in: Capsule()
                                )
                                .overlay {
                                    if !isActive {
                                        Capsule().strokeBorder(palette.cardBorder, lineWidth: 0.7)
                                    }
                                }
                        }
                        .buttonStyle(.plain)
                        .accessibilityAddTraits(isActive ? .isSelected : [])
                    }
                }
                .padding(.horizontal, DesignTokens.spaceSM)
            }
        }
        .padding(.vertical, 8)
        .background(palette.surface)
        .overlay(alignment: .bottom) {
            Rectangle().fill(palette.separator).frame(height: 0.5)
        }
    }
}
