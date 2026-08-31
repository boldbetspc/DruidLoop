import SwiftUI

@main
struct DruidLoopApp: App {
    @StateObject private var prefs = PrefsStore()
    @StateObject private var router = AppRouter()
    @StateObject private var auth = AuthStore()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(prefs)
                .environmentObject(router)
                .environmentObject(auth)
                .preferredColorScheme(.dark)
        }
    }
}

struct RootView: View {
    @EnvironmentObject private var prefs: PrefsStore

    var body: some View {
        Group {
            if prefs.hasCompletedOnboarding {
                AppShellView()
            } else {
                OnboardingView()
            }
        }
        .animation(.easeInOut(duration: 0.35), value: prefs.hasCompletedOnboarding)
    }
}
