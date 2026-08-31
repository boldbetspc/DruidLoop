import SwiftUI

struct AppShellView: View {
    @EnvironmentObject private var router: AppRouter

    var body: some View {
        TabView(selection: $router.selectedTab) {
            NavigationStack(path: $router.path) {
                GuideHomeView()
                    .navigationDestination(for: AppRoute.self) { route in
                        RouteDestination(route: route)
                    }
            }
            .tabItem { Label("Guide", systemImage: "sparkles") }
            .tag(AppRouter.Tab.guide)

            NavigationStack {
                CheckHubView()
            }
            .tabItem { Label("Check", systemImage: "viewfinder") }
            .tag(AppRouter.Tab.check)

            NavigationStack {
                CookHubView()
            }
            .tabItem { Label("Cook", systemImage: "fork.knife") }
            .tag(AppRouter.Tab.cook)

            NavigationStack {
                RecipeBankView()
            }
            .tabItem { Label("Bank", systemImage: "books.vertical") }
            .tag(AppRouter.Tab.bank)

            NavigationStack {
                ProfileView()
            }
            .tabItem { Label("You", systemImage: "person.crop.circle") }
            .tag(AppRouter.Tab.profile)
        }
        .tint(DL.accent)
        .toolbarBackground(DL.surface.opacity(0.95), for: .tabBar)
        .toolbarBackground(.visible, for: .tabBar)
    }
}

struct RouteDestination: View {
    let route: AppRoute

    var body: some View {
        switch route {
        case .checkPhoto: PhotoCheckView()
        case .checkBarcode: BarcodeCheckView()
        case .checkMenu: MenuCheckView()
        case .cookPhoto: PhotoCookView()
        case .cookVoice: VoiceCookView()
        case .cookFridge: FridgeCookView()
        case .cookGrandma: GrandmaCookView()
        case .recipeBank: RecipeBankView()
        case .freshness: FreshnessView()
        case .learn: LearnDietsView()
        }
    }
}
