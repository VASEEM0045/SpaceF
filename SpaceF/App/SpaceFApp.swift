import SwiftUI

@main
struct SpaceFApp: App {
    @State private var store = StorageAnalyzerStore()
    @State private var themeManager = ThemeManager()
    @State private var router = AppRouter()

    var body: some Scene {
        WindowGroup {
            AppShellView(store: store)
                .environment(themeManager)
                .environment(router)
        }
    }
}
