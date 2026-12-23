import SwiftUI

@main
struct XOSApp: App {
    @StateObject private var state = XOSState()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(state)
                .preferredColorScheme(state.isDark ? .dark : .light)
                .environment(\.colorScheme, state.isDark ? .dark : .light)
        }
    }
}
