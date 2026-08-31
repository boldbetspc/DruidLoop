import Foundation
import SwiftUI

enum AppRoute: Hashable {
    case checkPhoto
    case checkBarcode
    case checkMenu
    case cookPhoto
    case cookVoice
    case cookFridge
    case cookGrandma
    case recipeBank
    case freshness
    case learn
}

@MainActor
final class AppRouter: ObservableObject {
    @Published var path = NavigationPath()
    @Published var selectedTab: Tab = .guide
    @Published var pendingBarcodeOpen = false

    enum Tab: Hashable {
        case guide, check, cook, bank, profile
    }

    func open(_ route: AppRoute) {
        switch route {
        case .checkPhoto, .checkBarcode, .checkMenu:
            selectedTab = .check
        case .cookPhoto, .cookVoice, .cookFridge, .cookGrandma:
            selectedTab = .cook
        case .recipeBank:
            selectedTab = .bank
        case .freshness:
            selectedTab = .cook
        case .learn:
            selectedTab = .guide
        }
        path.append(route)
        if route == .checkBarcode {
            pendingBarcodeOpen = true
        }
    }

    func resetStack() {
        path = NavigationPath()
    }
}

@MainActor
final class AuthStore: ObservableObject {
    @Published var email: String = ""
    @Published var isSignedIn = false
    @Published var userId: String?
    @Published var statusMessage: String?

    private let emailKey = "druidloop.auth.email"
    private let tokenKey = "druidloop.auth.token"

    init() {
        if let token = UserDefaults.standard.string(forKey: tokenKey), !token.isEmpty {
            isSignedIn = true
            email = UserDefaults.standard.string(forKey: emailKey) ?? ""
            // Defer actor hop — never block App init
            let captured = token
            Task { @MainActor in
                await SupabaseClient.shared.setAccessToken(captured)
            }
        }
    }

    func signIn(email: String, password: String) async {
        do {
            let session = try await SupabaseClient.shared.signIn(email: email, password: password)
            apply(session: session, email: email)
            statusMessage = "Welcome back"
        } catch {
            statusMessage = error.localizedDescription
        }
    }

    func signUp(email: String, password: String) async {
        do {
            let session = try await SupabaseClient.shared.signUp(email: email, password: password)
            apply(session: session, email: email)
            statusMessage = "Account created"
        } catch {
            statusMessage = error.localizedDescription
        }
    }

    func signOut() {
        Task { await SupabaseClient.shared.signOut() }
        UserDefaults.standard.removeObject(forKey: tokenKey)
        UserDefaults.standard.removeObject(forKey: emailKey)
        isSignedIn = false
        userId = nil
        email = ""
    }

    private func apply(session: SupabaseClient.AuthSession, email: String) {
        guard !session.access_token.isEmpty else { return }
        UserDefaults.standard.set(session.access_token, forKey: tokenKey)
        UserDefaults.standard.set(email, forKey: emailKey)
        self.email = email
        self.userId = session.user?.id
        self.isSignedIn = true
    }
}
