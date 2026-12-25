import SwiftUI

/// Bento-style Storage Dashboard featuring animated Hero Storage Ring,
/// One-Tap "Analyze Now" CTA, interactive Category Breakdown Grid,
/// and Unsandboxed Quick Access Shortcuts (with real App Name Resolution).
struct DashboardScreen: View {
    @Environment(ThemeManager.self) private var themeManager
    @Environment(AppRouter.self) private var router

    @Bindable var store: StorageAnalyzerStore

    private let gridColumns = [
        GridItem(.flexible(), spacing: 12),
        GridItem(.flexible(), spacing: 12)
    ]

    var body: some View {
        let palette = themeManager.palette

        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: DesignTokens.spaceM) {
                    DashboardHeroCard(
                        stats: store.deviceStats,
                        isIndexing: store.isIndexing,
                        scannedFiles: store.indexScannedFiles,
                        scannedBytes: store.indexScannedBytes,
                        currentFolder: store.indexCurrentFolder,
                        onAnalyzeNow: {
                            router.openInAnalyzer(
                                path: PathSafety.defaultStartPath(unsandboxed: store.isUnsandboxed),
                                store: store
                            )
                        },
                        onRescanIndex: store.rebuildIndex,
                        onCancelIndex: store.cancelIndex
                    )

                    if let error = store.indexErrorMessage {
                        Text(error)
                            .font(.footnote)
                            .foregroundStyle(palette.storageUsed)
                            .padding(.horizontal, DesignTokens.spaceXS)
                    }

                    // Bento Category Breakdown Grid
                    sectionHeader("Storage Categories", subtitle: "Tap to filter & delete", palette: palette)

                    LazyVGrid(columns: gridColumns, spacing: 12) {
                        ForEach(DashboardCategory.allCases) { category in
                            let summary = store.indexSnapshot.categories[category]
                            CategoryBentoCard(
                                category: category,
                                summary: summary,
                                totalReferenceBytes: max(store.indexSnapshot.totalIndexedBytes, store.deviceStats.usedBytes)
                            ) {
                                router.selectedCategory = category
                            }
                        }
                    }

                    // Unsandboxed Quick Access Shortcuts
                    sectionHeader(
                        store.isUnsandboxed ? "Quick Access" : "Sandbox Locations",
                        subtitle: store.isUnsandboxed ? "TrollStore unsandboxed roots" : "Simulator fallback",
                        palette: palette
                    )

                    VStack(spacing: 8) {
                        ForEach(store.availableRoots) { root in
                            QuickShortcutRow(root: root) {
                                router.openInBrowse(path: root.path, store: store)
                            }
                        }
                    }
                }
                .padding(.horizontal, DesignTokens.spaceM)
                .padding(.top, DesignTokens.spaceS)
                .padding(.bottom, DesignTokens.spaceL)
            }
            .scrollIndicators(.hidden)
            .background(Color.clear)
            .navigationTitle("SpaceF")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        store.rebuildIndex()
                    } label: {
                        Image(systemName: "arrow.clockwise")
                            .font(.body.weight(.semibold))
                            .foregroundStyle(palette.accent)
                    }
                    .disabled(store.isIndexing)
                    .accessibilityLabel("Rescan storage breakdown")
                }
            }
            .navigationDestination(item: Binding(
                get: { router.selectedCategory },
                set: { router.selectedCategory = $0 }
            )) { category in
                CategoryFilesScreen(category: category, store: store)
            }
            .refreshable {
                store.rebuildIndex()
            }
            .task {
                store.startIndexIfNeeded()
            }
        }
    }

    private func sectionHeader(_ title: String, subtitle: String, palette: AppThemePalette) -> some View {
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
}

private struct DashboardHeroCard: View {
    @Environment(ThemeManager.self) private var themeManager

    let stats: DeviceStorageStats
    let isIndexing: Bool
    let scannedFiles: Int
    let scannedBytes: Int64
    let currentFolder: String
    let onAnalyzeNow: () -> Void
    let onRescanIndex: () -> Void
    let onCancelIndex: () -> Void

    var body: some View {
        let palette = themeManager.palette

        VStack(spacing: DesignTokens.spaceM) {
            HStack(spacing: DesignTokens.spaceM) {
                StorageRingChart(stats: stats, indexedBytes: scannedBytes)

                VStack(alignment: .leading, spacing: 10) {
                    statRow(title: "Used", value: stats.formattedUsed, color: palette.storageUsed, palette: palette)
                    statRow(title: "Available", value: stats.formattedAvailable, color: palette.storageAvailable, palette: palette)
                    statRow(title: "Total", value: stats.formattedTotal, color: palette.storageTotal, palette: palette)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }

            if isIndexing {
                HStack(spacing: 10) {
                    ProgressView()
                        .tint(palette.accent)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Indexing \(scannedFiles) files • \(SpaceFormatting.byteCount(scannedBytes))")
                            .font(.caption.weight(.medium).monospacedDigit())
                            .foregroundStyle(palette.primaryText)
                            .lineLimit(1)
                        Text(currentFolder)
                            .font(.caption2)
                            .foregroundStyle(palette.secondaryText)
                            .lineLimit(1)
                    }
                    Spacer()
                    Button("Stop", action: onCancelIndex)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(palette.storageUsed)
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(palette.elevatedSurface, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
            }

            Button(action: onAnalyzeNow) {
                HStack(spacing: 8) {
                    Image(systemName: "chart.bar.doc.horizontal.fill")
                        .font(.subheadline.weight(.semibold))
                    Text("Analyze Now")
                        .font(.subheadline.weight(.semibold))
                    Spacer()
                    Image(systemName: "arrow.right")
                        .font(.subheadline.weight(.bold))
                }
                .foregroundStyle(palette.id == .minimalistPaper ? .white : (palette.id == .classicESBlue ? .white : .black))
                .padding(.horizontal, DesignTokens.spaceM)
                .frame(height: 46)
                .background(palette.accent, in: RoundedRectangle(cornerRadius: 13, style: .continuous))
                .shadow(
                    color: palette.usesNeonGlow ? palette.accent.opacity(0.45) : .clear,
                    radius: palette.usesNeonGlow ? 12 : 0,
                    y: 3
                )
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Analyze Now")
        }
        .padding(DesignTokens.spaceM)
        .background {
            bentoCardBackground(palette: palette)
        }
        .overlay {
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .strokeBorder(palette.cardBorder, lineWidth: 0.9)
        }
    }

    private func statRow(title: String, value: String, color: Color, palette: AppThemePalette) -> some View {
        HStack(spacing: 8) {
            Circle()
                .fill(color)
                .frame(width: 8, height: 8)
            VStack(alignment: .leading, spacing: 1) {
                Text(title)
                    .font(.caption2)
                    .foregroundStyle(palette.secondaryText)
                Text(value)
                    .font(.subheadline.weight(.semibold).monospacedDigit())
                    .foregroundStyle(palette.primaryText)
                    .lineLimit(1)
            }
        }
    }
}

private struct CategoryBentoCard: View {
    @Environment(ThemeManager.self) private var themeManager

    let category: DashboardCategory
    let summary: CategorySummary?
    let totalReferenceBytes: Int64
    let action: () -> Void

    var body: some View {
        let palette = themeManager.palette
        let bytes = summary?.totalBytes ?? 0
        let count = summary?.fileCount ?? 0
        let ratio = totalReferenceBytes > 0 ? min(1.0, max(0.0, Double(bytes) / Double(totalReferenceBytes))) : 0

        Button(action: action) {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Image(systemName: category.systemImage)
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(category.tintColor)
                        .frame(width: 34, height: 34)
                        .background(category.tintColor.opacity(0.16), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                    Spacer()
                    Image(systemName: "chevron.right")
                        .font(.caption2.weight(.bold))
                        .foregroundStyle(palette.tertiaryText)
                }

                VStack(alignment: .leading, spacing: 2) {
                    Text(category.rawValue)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(palette.primaryText)
                        .lineLimit(1)

                    Text(summary == nil ? "—" : SpaceFormatting.byteCount(bytes))
                        .font(.caption.weight(.medium).monospacedDigit())
                        .foregroundStyle(palette.secondaryText)

                    Text("\(count) file\(count == 1 ? "" : "s")")
                        .font(.caption2.monospacedDigit())
                        .foregroundStyle(palette.tertiaryText)
                }

                ZStack(alignment: .leading) {
                    Capsule().fill(category.tintColor.opacity(0.18))
                    CategoryMiniBar(fraction: ratio)
                        .fill(category.tintColor)
                }
                .frame(height: 4)
            }
            .padding(12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background {
                if palette.usesGlassMaterial {
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .fill(.ultraThinMaterial)
                        .overlay {
                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                .fill(palette.surface)
                        }
                } else {
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .fill(palette.surface)
                }
            }
            .overlay {
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .strokeBorder(palette.cardBorder, lineWidth: 0.8)
            }
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(category.rawValue), \(SpaceFormatting.byteCount(bytes)), \(count) files")
    }
}

private struct CategoryMiniBar: Shape {
    let fraction: Double

    func path(in rect: CGRect) -> Path {
        let clamped = min(1.0, max(0.0, fraction))
        guard clamped > 0 else { return Path() }
        return Path(roundedRect: CGRect(x: 0, y: 0, width: max(rect.height, rect.width * clamped), height: rect.height), cornerRadius: rect.height / 2)
    }
}

private struct QuickShortcutRow: View {
    @Environment(ThemeManager.self) private var themeManager

    let root: RootLocation
    let action: () -> Void

    var body: some View {
        let palette = themeManager.palette

        Button(action: action) {
            HStack(spacing: 12) {
                Image(systemName: root.systemImage)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(palette.accent)
                    .frame(width: 36, height: 36)
                    .background(palette.accent.opacity(0.14), in: RoundedRectangle(cornerRadius: 10, style: .continuous))

                VStack(alignment: .leading, spacing: 2) {
                    Text(root.title)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(palette.primaryText)
                        .lineLimit(1)
                    Text(root.subtitle)
                        .font(.caption2.monospaced())
                        .foregroundStyle(palette.secondaryText)
                        .lineLimit(1)
                        .truncationMode(.middle)
                }

                Spacer()

                Image(systemName: "chevron.right")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(palette.tertiaryText)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
            .background(palette.surface, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .strokeBorder(palette.cardBorder, lineWidth: 0.7)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

@ViewBuilder
private func bentoCardBackground(palette: AppThemePalette) -> some View {
    if palette.usesGlassMaterial {
        RoundedRectangle(cornerRadius: 20, style: .continuous)
            .fill(.ultraThinMaterial)
            .overlay {
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .fill(palette.surface)
            }
    } else {
        RoundedRectangle(cornerRadius: 20, style: .continuous)
            .fill(palette.surface)
    }
}
