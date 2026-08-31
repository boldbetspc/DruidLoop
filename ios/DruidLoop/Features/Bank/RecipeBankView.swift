import SwiftUI

struct RecipeBankView: View {
    @State private var saved: [CachedRecipe] = CachedRecipeStore.load()
    @State private var message = "Recipes you save from Cook land here on-device. Cloud bank sync uses the same save-recipe-to-bank edge function when signed in."

    var body: some View {
        ZStack {
            MeshBackdrop(intensity: 0.4)
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    Text("Bank")
                        .font(DL.display)
                        .foregroundStyle(DL.ink)
                    Text(message)
                        .font(DL.caption)
                        .foregroundStyle(DL.muted)

                    if saved.isEmpty {
                        GlassCard {
                            VStack(spacing: 10) {
                                Image(systemName: "books.vertical")
                                    .font(.largeTitle)
                                    .foregroundStyle(DL.accent)
                                Text("No saved recipes yet")
                                    .foregroundStyle(DL.ink)
                                Text("Generate from Cook, then tap Save.")
                                    .font(.caption)
                                    .foregroundStyle(DL.muted)
                            }
                            .frame(maxWidth: .infinity)
                        }
                    } else {
                        ForEach(saved) { item in
                            GlassCard {
                                Text(item.title).font(.headline).foregroundStyle(DL.ink)
                                Text(item.pathway.capitalized)
                                    .font(.caption2.weight(.bold))
                                    .foregroundStyle(DL.accent)
                                if !item.ingredients.isEmpty {
                                    Text(item.ingredients.joined(separator: ", "))
                                        .font(.caption)
                                        .foregroundStyle(DL.muted)
                                        .lineLimit(3)
                                }
                            }
                        }
                    }
                }
                .padding(20)
            }
        }
        .onAppear { saved = CachedRecipeStore.load() }
        .navigationBarTitleDisplayMode(.inline)
    }
}

struct CachedRecipe: Identifiable, Codable {
    let id: UUID
    let title: String
    let ingredients: [String]
    let pathway: String
    let savedAt: Date
}

enum CachedRecipeStore {
    private static let key = "druidloop.localRecipeBank"

    static func load() -> [CachedRecipe] {
        guard let data = UserDefaults.standard.data(forKey: key),
              let decoded = try? JSONDecoder().decode([CachedRecipe].self, from: data) else { return [] }
        return decoded
    }

    static func append(title: String, ingredients: [String], pathway: String) {
        var all = load()
        all.insert(
            CachedRecipe(id: UUID(), title: title, ingredients: ingredients, pathway: pathway, savedAt: Date()),
            at: 0
        )
        if let data = try? JSONEncoder().encode(all) {
            UserDefaults.standard.set(data, forKey: key)
        }
    }
}
