import SwiftUI

/// Animated hero ring chart for the Bento Storage Dashboard showing Used vs Available space.
struct StorageRingChart: View {
    @Environment(ThemeManager.self) private var themeManager

    let stats: DeviceStorageStats
    let indexedBytes: Int64

    @State private var animatedFraction: Double = 0

    var body: some View {
        let palette = themeManager.palette
        let percent = stats.totalBytes > 0 ? Int((stats.usedFraction * 100).rounded()) : 0

        ZStack {
            Circle()
                .stroke(palette.storageAvailable.opacity(0.24), style: StrokeStyle(lineWidth: 14, lineCap: .round))

            Circle()
                .trim(from: 0, to: animatedFraction)
                .stroke(
                    AngularGradient(
                        gradient: Gradient(colors: [palette.secondaryAccent, palette.accent, palette.storageUsed]),
                        center: .center,
                        startAngle: .degrees(0),
                        endAngle: .degrees(360)
                    ),
                    style: StrokeStyle(lineWidth: 14, lineCap: .round)
                )
                .rotationEffect(.degrees(-90))
                .shadow(
                    color: palette.usesNeonGlow ? palette.accent.opacity(0.55) : .clear,
                    radius: palette.usesNeonGlow ? 10 : 0
                )

            VStack(spacing: 2) {
                Text("\(percent)%")
                    .font(.system(size: 28, weight: .bold, design: .rounded).monospacedDigit())
                    .foregroundStyle(palette.primaryText)

                Text("USED")
                    .font(.caption2.weight(.semibold))
                    .tracking(1.0)
                    .foregroundStyle(palette.secondaryText)

                Text(stats.formattedTotal)
                    .font(.caption2.monospacedDigit())
                    .foregroundStyle(palette.tertiaryText)
            }
        }
        .frame(width: 132, height: 132)
        .onAppear {
            withAnimation(.spring(response: 0.75, dampingFraction: 0.82)) {
                animatedFraction = stats.usedFraction
            }
        }
        .onChange(of: stats.usedFraction) { _, newValue in
            withAnimation(.spring(response: 0.65, dampingFraction: 0.82)) {
                animatedFraction = newValue
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Storage used \(percent) percent, \(stats.formattedUsed) of \(stats.formattedTotal)")
    }
}
