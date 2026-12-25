import SwiftUI

/// Zero-layout-thrash horizontal proportional fill bar rendered directly via `Shape`.
private struct ProportionalFillShape: Shape {
    let fraction: Double

    func path(in rect: CGRect) -> Path {
        let clamped = min(1.0, max(0.0, fraction))
        guard clamped > 0 else { return Path() }
        return Path(CGRect(x: 0, y: 0, width: rect.width * clamped, height: rect.height))
    }
}

/// Theme-aware ES File Explorer Analyzer row with smart dynamic icons, live media thumbnails,
/// resolved app container names, proportional fill bar, accent strip, and 44×44pt radio selector.
struct StorageItemRow: View {
    @Environment(ThemeManager.self) private var themeManager

    let item: StorageItem
    let maxSiblingSize: Int64
    let isSelected: Bool
    let onTapRow: () -> Void
    let onToggleSelect: () -> Void
    let onPreview: () -> Void
    let onInfo: () -> Void
    let onCopy: () -> Void
    let onMove: () -> Void
    let onShare: () -> Void
    let onDelete: () -> Void

    private var relativeFraction: Double {
        guard maxSiblingSize > 0, item.sizeBytes > 0 else { return 0 }
        return min(1.0, max(0.015, Double(item.sizeBytes) / Double(maxSiblingSize)))
    }

    var body: some View {
        let palette = themeManager.palette

        HStack(spacing: 0) {
            Button(action: onTapRow) {
                HStack(spacing: DesignTokens.spaceS) {
                    ItemIconView(item: item)
                        .padding(.leading, DesignTokens.spaceS)

                    ZStack(alignment: .leading) {
                        ProportionalFillShape(fraction: relativeFraction)
                            .fill(isSelected ? palette.rowSelectedFill : palette.rowFill)

                        HStack(spacing: 0) {
                            Rectangle()
                                .fill(item.sizeBytes > 0 ? palette.rowAccentBar : palette.separator)
                                .frame(width: DesignTokens.accentBarWidth)
                                .shadow(
                                    color: palette.usesNeonGlow && item.sizeBytes > 0
                                        ? palette.rowAccentBar.opacity(0.6) : .clear,
                                    radius: palette.usesNeonGlow ? 5 : 0
                                )

                            VStack(alignment: .leading, spacing: 4) {
                                HStack(spacing: 4) {
                                    Text(item.displayName)
                                        .font(.body.weight(.regular))
                                        .foregroundStyle(palette.primaryText)
                                        .lineLimit(1)
                                        .truncationMode(.tail)

                                    if item.hasAccessError {
                                        Image(systemName: "exclamationmark.triangle.fill")
                                            .font(.caption2)
                                            .foregroundStyle(Color(.systemOrange))
                                            .accessibilityLabel("Some items unreadable")
                                    }
                                }

                                if let subtitle = item.subtitle {
                                    Text(subtitle)
                                        .font(.caption2)
                                        .foregroundStyle(palette.tertiaryText)
                                        .lineLimit(1)
                                        .truncationMode(.middle)
                                }

                                HStack(spacing: DesignTokens.spaceXS) {
                                    Text(item.formattedSize)
                                        .font(.footnote.monospacedDigit())
                                        .foregroundStyle(palette.secondaryText)
                                        .lineLimit(1)
                                        .frame(maxWidth: .infinity, alignment: .leading)

                                    Text(item.formattedPercentage)
                                        .font(.footnote.monospacedDigit())
                                        .foregroundStyle(palette.secondaryText)
                                        .lineLimit(1)
                                        .frame(maxWidth: .infinity, alignment: .center)

                                    Text(item.formattedCounts)
                                        .font(.footnote.monospacedDigit())
                                        .foregroundStyle(palette.secondaryText)
                                        .lineLimit(1)
                                        .frame(maxWidth: .infinity, alignment: .trailing)
                                }
                            }
                            .padding(.horizontal, DesignTokens.spaceS)
                            .padding(.vertical, 9)
                        }
                    }
                    .frame(maxWidth: .infinity, minHeight: 58, alignment: .leading)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityElement(children: .combine)
            .accessibilityLabel("\(item.isDirectory ? "Folder" : "File") \(item.displayName)")
            .accessibilityValue("\(item.formattedSize), \(item.formattedPercentage) of device storage, \(item.fileCount) files, \(item.folderCount) folders\(item.isProtected ? ", protected" : "")")
            .accessibilityHint(item.isDirectory ? "Opens folder" : "Shows file preview or details")

            Button(action: onToggleSelect) {
                ZStack {
                    if isSelected {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.system(size: 22, weight: .semibold))
                            .foregroundStyle(palette.accent)
                    } else {
                        Circle()
                            .fill(palette.tertiaryText.opacity(0.65))
                            .frame(width: 9, height: 9)
                            .overlay {
                                Circle()
                                    .strokeBorder(palette.separator, lineWidth: 1)
                                    .frame(width: 22, height: 22)
                            }
                    }
                }
                .frame(width: DesignTokens.minTouchTarget, height: 58)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(isSelected ? "Deselect \(item.displayName)" : "Select \(item.displayName)")
            .accessibilityAddTraits(isSelected ? .isSelected : [])
        }
        .background(isSelected ? palette.rowSelectedFill.opacity(0.5) : palette.surface)
        .overlay(alignment: .bottom) {
            Rectangle()
                .fill(palette.separator.opacity(0.65))
                .frame(height: 0.5)
        }
        .contextMenu {
            if !item.isDirectory {
                Button(action: onPreview) {
                    Label("Quick Preview", systemImage: "eye")
                }
            }
            Button(action: onInfo) {
                Label("Info & Path", systemImage: "info.circle")
            }
            Button(action: onCopy) {
                Label("Copy", systemImage: "doc.on.doc")
            }
            Button(action: onMove) {
                Label("Move", systemImage: "folder")
            }
            Button(action: onShare) {
                Label("Share", systemImage: "square.and.arrow.up")
            }
            Divider()
            Button(role: .destructive, action: onDelete) {
                Label(
                    item.isProtected ? "Delete (Protected)" : "Delete Permanently",
                    systemImage: item.isProtected ? "lock.shield" : "trash"
                )
            }
        }
    }
}
