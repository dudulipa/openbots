import SwiftUI

@main
struct OpenBotsApp: App {
    @StateObject private var store = AppStore()

    var body: some Scene {
        WindowGroup {
            RootContainerView()
                .environmentObject(store)
                .preferredColorScheme(.dark)
        }
    }
}
