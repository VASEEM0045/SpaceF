import SwiftUI

/// Theme-aware compact live scanning progress strip with Cancel button.
struct ScanProgressBanner: View {
    @Environment(ThemeManager.self) private var themeManager

    let progress: ScanProgress
    let onCancel: () -> Void

    var body: some View {
        let palette = themeManager.palette

        HStack(spacing: DesignTokens.spaceSM) {
            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: DesignTokens.spaceS) {
                    Text(statusText)
                        .font(.caption.weight(.medium))
                        .foregroundStyle(palette.primaryText)
                        .lineLimit(1)
                        .truncationMode(.middle)

                    Spacer(minLength: 4)

                    Text(progress.formattedScannedBytes)
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(palette.secondaryText)
                }

                if let fraction = progress.fraction {
                    ProgressView(value: fraction)
                        .tint(palette.accent)
                } else {
                    ProgressView()
                        .progressViewStyle(.linear)
                        .tint(palette.accent)
                }
            }

            Button("Cancel", action: onCancel)
                .font(.caption.weight(.semibold))
                .foregroundStyle(palette.storageUsed)
                .frame(minWidth: 48, minHeight: DesignTokens.minTouchTarget)
                .contentShape(Rectangle())
                .accessibilityLabel("Cancel directory scan")
        }
        .padding(.horizontal, DesignTokens.spaceM)
        .padding(.vertical, 6)
        .background(palette.elevatedSurface)
        .overlay(alignment: .bottom) {
            Rectangle()
                .fill(palette.separator)
                .frame(height: 0.5)
        }
    }

    private var statusText: String {
        if progress.totalTopLevel > 0 {
            return "Scanning \(progress.completedTopLevel)/\(progress.totalTopLevel) • \(progress.currentEntry)"
        }
        return "Scanning directory…"
    }
}
