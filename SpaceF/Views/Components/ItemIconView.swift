import SwiftUI
import UIKit

/// Dynamic smart icon view powered by `SmartIconProvider` with layered badges,
/// compact extension pills, and async cached thumbnail previews for media/PDF files.
struct ItemIconView: View {
    @Environment(ThemeManager.self) private var themeManager

    let item: StorageItem
    var showThumbnails: Bool = true
    var size: CGFloat = DesignTokens.rowIconSize

    @State private var thumbnail: UIImage?

    var body: some View {
        let spec = SmartIconProvider.spec(for: item, theme: themeManager.palette)

        ZStack(alignment: .bottomTrailing) {
            Group {
                if showThumbnails, let thumbnail {
                    Image(uiImage: thumbnail)
                        .resizable()
                        .scaledToFill()
                        .frame(width: size, height: size)
                        .clipShape(RoundedRectangle(cornerRadius: DesignTokens.radiusS, style: .continuous))
                        .overlay {
                            RoundedRectangle(cornerRadius: DesignTokens.radiusS, style: .continuous)
                                .strokeBorder(themeManager.palette.cardBorder, lineWidth: 0.6)
                        }
                } else {
                    RoundedRectangle(cornerRadius: DesignTokens.radiusS, style: .continuous)
                        .fill(spec.background)
                        .frame(width: size, height: size)
                        .overlay {
                            Image(systemName: spec.symbolName)
                                .font(.system(size: size * 0.46, weight: .medium))
                                .foregroundStyle(spec.foreground)
                                .symbolRenderingMode(.hierarchical)
                                .opacity(spec.isDimmed ? 0.72 : 1.0)
                        }
                }
            }

            if let badge = spec.badgeSymbol, let badgeColor = spec.badgeColor {
                Image(systemName: badge)
                    .font(.system(size: 8.5, weight: .bold))
                    .foregroundStyle(.white)
                    .padding(3)
                    .background(badgeColor, in: Circle())
                    .overlay { Circle().strokeBorder(themeManager.palette.surface, lineWidth: 1) }
                    .offset(x: 3, y: 3)
            } else if thumbnail == nil, let pill = spec.extensionPill {
                Text(pill)
                    .font(.system(size: 7.5, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 3.5)
                    .padding(.vertical, 1.5)
                    .background(spec.foreground, in: Capsule())
                    .offset(x: 3, y: 3)
            }
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
        .task(id: showThumbnails && spec.supportsThumbnail ? item.path : "") {
            guard showThumbnails && spec.supportsThumbnail else {
                thumbnail = nil
                return
            }
            let loaded = await ThumbnailCache.shared.thumbnail(for: item, maxPixelSize: Int(size * 2.5))
            guard !Task.isCancelled else { return }
            thumbnail = loaded
        }
    }
}
