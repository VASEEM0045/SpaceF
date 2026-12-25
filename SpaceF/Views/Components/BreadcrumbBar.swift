import SwiftUI

/// Theme-aware interactive horizontal breadcrumb bar (`var > mobile > Media > DCIM`).
struct BreadcrumbBar: View {
    @Environment(ThemeManager.self) private var themeManager

    let segments: [BreadcrumbSegment]
    let onSelectSegment: (String) -> Void

    var body: some View {
        let palette = themeManager.palette

        ScrollViewReader { proxy in
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 2) {
                    ForEach(Array(segments.enumerated()), id: \.element.id) { index, segment in
                        let isLast = index == segments.count - 1

                        if index > 0 {
                            Image(systemName: "chevron.right")
                                .font(.caption2.weight(.semibold))
                                .foregroundStyle(palette.tertiaryText)
                                .accessibilityHidden(true)
                        }

                        Button {
                            onSelectSegment(segment.path)
                        } label: {
                            Text(segment.isRoot ? "/" : segment.title)
                                .font(.subheadline.weight(isLast ? .semibold : .regular))
                                .foregroundStyle(isLast ? palette.primaryText : palette.secondaryText)
                                .padding(.horizontal, DesignTokens.spaceS)
                                .frame(minHeight: 36)
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .id(segment.id)
                        .accessibilityLabel(segment.isRoot ? "Root directory" : segment.title)
                        .accessibilityHint(isLast ? "Current directory" : "Jump to this folder")
                        .accessibilityAddTraits(isLast ? .isSelected : [])
                    }
                }
                .padding(.horizontal, DesignTokens.spaceS)
            }
            .onChange(of: segments.last?.id) { _, lastID in
                guard let lastID else { return }
                withAnimation(.easeOut(duration: 0.2)) {
                    proxy.scrollTo(lastID, anchor: .trailing)
                }
            }
            .onAppear {
                if let lastID = segments.last?.id {
                    proxy.scrollTo(lastID, anchor: .trailing)
                }
            }
        }
        .background(palette.surface)
        .overlay(alignment: .bottom) {
            Rectangle()
                .fill(palette.separator)
                .frame(height: 0.5)
        }
    }
}
