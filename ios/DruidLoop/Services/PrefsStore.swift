import Foundation
import SwiftUI

@MainActor
final class PrefsStore: ObservableObject {
    @Published var selected: Set<DietPackID> {
        didSet { persist() }
    }
    @Published var hasCompletedOnboarding: Bool {
        didSet { UserDefaults.standard.set(hasCompletedOnboarding, forKey: onboardingKey) }
    }

    private let packsKey = "druidloop.selectedPacks"
    private let onboardingKey = "druidloop.onboarding.done"

    init() {
        hasCompletedOnboarding = UserDefaults.standard.bool(forKey: onboardingKey)
        if let data = UserDefaults.standard.data(forKey: packsKey),
           let decoded = try? JSONDecoder().decode([DietPackID].self, from: data),
           !decoded.isEmpty {
            selected = Set(decoded)
        } else {
            selected = [.vegetarian, .sattvic]
        }
    }

    var packIdsForAPI: [String] {
        selected.map(\.rawValue).sorted()
    }

    func toggle(_ pack: DietPackID) {
        if selected.contains(pack) {
            if selected.count > 1 { selected.remove(pack) }
        } else {
            selected.insert(pack)
        }
    }

    func completeOnboarding() {
        hasCompletedOnboarding = true
    }

    private func persist() {
        let arr = Array(selected)
        if let data = try? JSONEncoder().encode(arr) {
            UserDefaults.standard.set(data, forKey: packsKey)
        }
    }
}
