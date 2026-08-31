import SwiftUI

@main
struct DruidLoopApp: App {
    @StateObject private var prefs = PrefsStore()
    @StateObject private var router = AppRouter()
    @StateObject private var auth = AuthStore()

    var body: some Scene {
        WindowGroup {
            ZStack {
                // Guaranteed visible base (avoids white flash / empty root)
                Color(red: 0.05, green: 0.07, blue: 0.06)
                    .ignoresSafeArea()

                RootView()
                    .environmentObject(prefs)
                    .environmentObject(router)
                    .environmentObject(auth)
            }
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
    }
}
