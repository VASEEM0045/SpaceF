import SwiftUI

/// Theme-aware sticky bottom storage summary bar sitting cleanly above the floating pill taskbar.
struct BottomStorageBar: View {
    @Environment(ThemeManager.self) private var themeManager

    let stats: DeviceStorageStats
    let selectedCount: Int
    let selectedTotalSize: String
    let onDelete: () -> Void
    let onMove: () -> Void
    let onCopy: () -> Void
    let onInfo: () -> Void
    let onShare: () -> Void

    var body: some View {
        let palette = themeManager.palette

        VStack(spacing: 0) {
            Rectangle()
                .fill(palette.separator)
                .frame(height: 0.5)

            if selectedCount > 0 {
                BatchActionContent(
                    selectedCount: selectedCount,
                    selectedTotalSize: selectedTotalSize,
                    palette: palette,
                    onDelete: onDelete,
                    onMove: onMove,
                    onCopy: onCopy,
                    onInfo: onInfo,
                    onShare: onShare
                )
            } else {
                StorageSummaryContent(stats: stats, palette: palette)
            }
        }
        .background(palette.elevatedSurface)
        .overlay(alignment: .bottom) {
            Rectangle()
                .fill(palette.separator.opacity(0.6))
                .frame(height: 0.5)
        }
        .animation(.easeOut(duration: 0.18), value: selectedCount > 0)
    }
}

private struct UsageCapsuleBar: Shape {
    let fraction: Double

    func path(in rect: CGRect) -> Path {
        let clamped = min(1.0, max(0.0, fraction))
        guard clamped > 0 else { return Path() }
        let width = max(rect.height, rect.width * clamped)
        return Path(roundedRect: CGRect(x: 0, y: 0, width: min(rect.width, width), height: rect.height), cornerRadius: rect.height / 2)
    }
}

private struct StorageSummaryContent: View {
    let stats: DeviceStorageStats
    let palette: AppThemePalette

    var body: some View {
        VStack(spacing: 5) {
            ZStack(alignment: .leading) {
                Capsule()
                    .fill(palette.storageAvailable.opacity(0.28))
                UsageCapsuleBar(fraction: stats.usedFraction)
                    .fill(palette.storageUsed)
            }
            .frame(height: 3)
            .padding(.horizontal, DesignTokens.spaceM)
            .accessibilityHidden(true)

            HStack(spacing: DesignTokens.spaceS) {
                storageMetric(label: "Total", value: stats.formattedTotal, color: palette.storageTotal, alignment: .leading)
                storageMetric(label: "Used", value: stats.formattedUsed, color: palette.storageUsed, alignment: .center)
                storageMetric(label: "Avail", value: stats.formattedAvailable, color: palette.storageAvailable, alignment: .trailing)
            }
            .padding(.horizontal, DesignTokens.spaceSM)
        }
        .padding(.vertical, 8)
    }

    private func storageMetric(
        label: String,
        value: String,
        color: Color,
        alignment: Alignment
    ) -> some View {
        Text("\(label): \(value)")
            .font(.footnote.weight(.semibold).monospacedDigit())
            .foregroundStyle(color)
            .lineLimit(1)
            .minimumScaleFactor(0.75)
            .frame(maxWidth: .infinity, alignment: alignment)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("\(label) storage \(value)")
    }
}

private struct BatchActionContent: View {
    let selectedCount: Int
    let selectedTotalSize: String
    let palette: AppThemePalette
    let onDelete: () -> Void
    let onMove: () -> Void
    let onCopy: () -> Void
    let onInfo: () -> Void
    let onShare: () -> Void

    var body: some View {
        VStack(spacing: 4) {
            Text("\(selectedCount) selected • \(selectedTotalSize)")
                .font(.caption.weight(.medium).monospacedDigit())
                .foregroundStyle(palette.secondaryText)
                .padding(.top, 6)

            HStack(spacing: 0) {
                actionButton(title: "Delete", systemImage: "trash", tint: palette.storageUsed, action: onDelete)
                actionButton(title: "Move", systemImage: "folder", tint: palette.primaryText, action: onMove)
                actionButton(title: "Copy", systemImage: "doc.on.doc", tint: palette.primaryText, action: onCopy)
                actionButton(title: "Info", systemImage: "info.circle", tint: palette.primaryText, isDisabled: selectedCount != 1, action: onInfo)
                actionButton(title: "Share", systemImage: "square.and.arrow.up", tint: palette.primaryText, action: onShare)
            }
            .padding(.bottom, 4)
        }
    }

    private func actionButton(
        title: String,
        systemImage: String,
        tint: Color,
        isDisabled: Bool = false,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            VStack(spacing: 3) {
                Image(systemName: systemImage)
                    .font(.system(size: 17, weight: .medium))
                Text(title)
                    .font(.caption2.weight(.medium))
            }
            .foregroundStyle(isDisabled ? palette.tertiaryText : tint)
            .frame(maxWidth: .infinity, minHeight: DesignTokens.minTouchTarget)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(isDisabled)
        .accessibilityLabel(title)
    }
}
