import SwiftUI

/// Root app shell combining the 5-tab workspace, themed ambient backdrop,
/// custom floating pill taskbar (with zero-overlap `.safeAreaInset`), and centralized sheets/alerts.
struct AppShellView: View {
    @Environment(ThemeManager.self) private var themeManager
    @Environment(AppRouter.self) private var router

    @Bindable var store: StorageAnalyzerStore

    var body: some View {
        let palette = themeManager.palette

        ZStack {
            // Theme backdrop + optional subtle ambient glow for Frosted Glass / Cyber Neon.
            palette.background
                .ignoresSafeArea()

            if palette.ambientGlowPrimary != .clear {
                AmbientBackdropView(palette: palette)
                    .ignoresSafeArea()
                    .allowsHitTesting(false)
            }

            // Stable view tree preserving state across tab switches.
            Group {
                switch router.selectedTab {
                case .dashboard:
                    DashboardScreen(store: store)
                case .analyzer:
                    AnalyzerScreen(store: store)
                case .browse:
                    BrowseScreen(store: store)
                case .cleaner:
                    CleanerScreen(store: store)
                case .settings:
                    SettingsScreen(store: store)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            FloatingPillTaskbar(selectedTab: router.selectedTab) { tab in
                router.switchTab(tab)
            }
        }
        .sheet(item: $store.presentedSheet) { sheet in
            switch sheet {
            case .itemInfo(let item):
                ItemInfoSheet(item: item)
            case .transferDestination(let operation, let targets):
                DestinationPickerSheet(
                    operation: operation,
                    items: targets,
                    startPath: store.currentPath,
                    listSubdirectories: { path in
                        try await store.listSubdirectories(at: path)
                    },
                    onConfirm: { destination in
                        store.executeTransfer(targets, to: destination, operation: operation)
                    }
                )
            case .share(let urls):
                ShareSheet(items: urls)
            }
        }
        .sheet(item: Binding(
            get: { router.previewTarget },
            set: { router.previewTarget = $0 }
        )) { target in
            FilePreviewSheet(target: target)
        }
        .alert(
            alertTitle,
            isPresented: alertIsPresentedBinding,
            presenting: store.presentedAlert
        ) { alert in
            alertButtons(for: alert)
        } message: { alert in
            Text(alertMessage(for: alert))
        }
        .preferredColorScheme(palette.colorScheme)
    }

    // MARK: - Alert Helpers

    private var alertIsPresentedBinding: Binding<Bool> {
        Binding(
            get: { store.presentedAlert != nil },
            set: { isPresented in
                if !isPresented {
                    store.presentedAlert = nil
                }
            }
        )
    }

    private var alertTitle: String {
        switch store.presentedAlert {
        case .protectedPath(let title, _):
            return title
        case .confirmPermanentDelete(let items, _):
            return items.count == 1
                ? "Delete \"\(items[0].displayName)\"?"
                : "Delete \(items.count) Items Permanently?"
        case .operationResult(let title, _):
            return title
        case .none:
            return ""
        }
    }

    private func alertMessage(for alert: AnalyzerAlert) -> String {
        switch alert {
        case .protectedPath(_, let message):
            return message
        case .confirmPermanentDelete(let items, let totalSize):
            return items.count == 1
                ? "This will permanently erase \"\(items[0].displayName)\" (\(totalSize)). This action cannot be undone."
                : "This will permanently erase \(items.count) selected items (\(totalSize)). This action cannot be undone."
        case .operationResult(_, let message):
            return message
        }
    }

    @ViewBuilder
    private func alertButtons(for alert: AnalyzerAlert) -> some View {
        switch alert {
        case .protectedPath, .operationResult:
            Button("OK", role: .cancel) {}
        case .confirmPermanentDelete(let items, _):
            Button("Cancel", role: .cancel) {}
            Button("Delete Permanently", role: .destructive) {
                store.executePermanentDelete(items)
            }
        }
    }
}

private struct AmbientBackdropView: View {
    let palette: AppThemePalette

    var body: some View {
        ZStack {
            RadialGradient(
                colors: [palette.ambientGlowPrimary, .clear],
                center: .topLeading,
                startRadius: 20,
                endRadius: 360
            )
            RadialGradient(
                colors: [palette.ambientGlowSecondary, .clear],
                center: .bottomTrailing,
                startRadius: 20,
                endRadius: 380
            )
        }
    }
}
