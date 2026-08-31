import SwiftUI
import PhotosUI

struct CookHubView: View {
    var body: some View {
        ZStack {
            MeshBackdrop(intensity: 0.65)
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    Text("Cook")
                        .font(DL.display)
                        .foregroundStyle(DL.ink)
                    Text("Same AI cook stack as Eat Sattvic — reimagined for iPhone, filtered by your diet loop.")
                        .font(DL.body)
                        .foregroundStyle(DL.muted)

                    NavigationLink { PhotoCookView() } label: {
                        HubRow(title: "From a photo", subtitle: "Extract ingredients → recipes + YouTube", symbol: "camera.macro")
                    }
                    NavigationLink { VoiceCookView() } label: {
                        HubRow(title: "By voice / text", subtitle: "Co-create a dish, then refine", symbol: "mic.fill")
                    }
                    NavigationLink { FridgeCookView() } label: {
                        HubRow(title: "From fridge list", subtitle: "Type what you have → cook", symbol: "refrigerator.fill")
                    }
                    NavigationLink { GrandmaCookView() } label: {
                        HubRow(title: "Grandma mode", subtitle: "Warm co-create + plated image", symbol: "heart.fill")
                    }
                    NavigationLink { FreshnessView() } label: {
                        HubRow(title: "Fridge health", subtitle: "Photo → freshness scores", symbol: "leaf.arrow.triangle.circlepath")
                    }
                }
                .padding(20)
            }
        }
    }
}

struct PhotoCookView: View {
    @EnvironmentObject private var prefs: PrefsStore
    @State private var item: PhotosPickerItem?
    @State private var preview: UIImage?
    @State private var phase = "Idle"
    @State private var loading = false
    @State private var error: String?
    @State private var ingredients: [String] = []
    @State private var recipes: [EdgeAPI.GeneratedRecipe] = []
    @State private var tips: [String: [String]] = [:]
    @State private var videos: [EdgeAPI.YoutubeVideo] = []
    @State private var showCamera = false

    var body: some View {
        cookScroll {
            if let preview {
                Image(uiImage: preview)
                    .resizable().scaledToFill()
                    .frame(height: 200).clipped()
                    .clipShape(RoundedRectangle(cornerRadius: 20))
            }

            HStack {
                PhotosPicker(selection: $item, matching: .images) {
                    Label("Library", systemImage: "photo")
                }.buttonStyle(SecondaryButtonStyle())
                Button { showCamera = true } label: {
                    Label("Camera", systemImage: "camera")
                }.buttonStyle(SecondaryButtonStyle())
            }

            if preview != nil {
                Button {
                    Task { await runPipeline() }
                } label: {
                    if loading {
                        HStack { ProgressView().tint(DL.bg); Text(phase) }
                    } else {
                        Text("Compose recipes")
                    }
                }
                .buttonStyle(PrimaryButtonStyle(enabled: !loading))
                .disabled(loading)
            }

            if !ingredients.isEmpty {
                GlassCard {
                    Text("Detected").font(.caption.weight(.semibold)).foregroundStyle(DL.muted)
                    Text(ingredients.joined(separator: " · ")).foregroundStyle(DL.ink).font(.subheadline)
                }
            }

            if let error { Text(error).foregroundStyle(DL.danger).font(.footnote) }

            ForEach(recipes) { recipe in
                RecipeDetailCard(
                    recipe: recipe,
                    tips: tips[recipe.title] ?? [],
                    videos: videos,
                    onSave: { Task { try? await EdgeAPI.saveRecipeToBank(recipe: recipe, pathway: "photo") } }
                )
            }
        }
        .navigationTitle("Photo cook")
        .onChange(of: item) { _, new in
            Task {
                if let new, let data = try? await new.loadTransferable(type: Data.self),
                   let img = UIImage(data: data) {
                    preview = img
                }
            }
        }
        .fullScreenCover(isPresented: $showCamera) {
            CameraPicker { preview = $0; showCamera = false } onCancel: { showCamera = false }
        }
    }

    private func runPipeline() async {
        guard let preview, let jpeg = preview.jpegData(compressionQuality: 0.72) else { return }
        loading = true
        error = nil
        recipes = []
        defer { loading = false }
        let dataURL = "data:image/jpeg;base64,\(jpeg.base64EncodedString())"
        do {
            phase = "Reading ingredients…"
            ingredients = try await EdgeAPI.extractFoodItems(imageDataURL: dataURL)
            guard !ingredients.isEmpty else {
                error = "No ingredients detected — try a clearer photo."
                return
            }
            phase = "Composing recipes…"
            recipes = try await EdgeAPI.generateRecipes(ingredients: ingredients, packs: prefs.selected)
            phase = "Finding videos…"
            videos = (try? await EdgeAPI.youtubeRecipes(query: ingredients.prefix(3).joined(separator: " "))) ?? []
            phase = "Zero-waste tips…"
            for recipe in recipes.prefix(3) {
                let t = (try? await EdgeAPI.zeroWaste(
                    recipeTitle: recipe.title,
                    ingredients: recipe.ingredients ?? ingredients
                )) ?? []
                tips[recipe.title] = t
            }
            phase = "Done"
        } catch {
            self.error = error.localizedDescription
        }
    }
}

struct VoiceCookView: View {
    @EnvironmentObject private var prefs: PrefsStore
    @State private var prompt = ""
    @State private var loading = false
    @State private var error: String?
    @State private var recipe: EdgeAPI.GeneratedRecipe?
    @State private var tips: [String] = []
    @State private var videos: [EdgeAPI.YoutubeVideo] = []

    var body: some View {
        cookScroll {
            Text("Describe a dish. We’ll co-create it inside your diet loop (no meat, fish, or eggs).")
                .font(DL.body).foregroundStyle(DL.muted)

            TextField("e.g. creamy tomato khichdi with ginger…", text: $prompt, axis: .vertical)
                .lineLimit(3...6)
                .padding(14)
                .background(RoundedRectangle(cornerRadius: 14).fill(DL.surfaceElevated))
                .foregroundStyle(DL.ink)

            Button {
                Task { await create() }
            } label: {
                if loading { ProgressView().tint(DL.bg) } else { Text("Co-create recipe") }
            }
            .buttonStyle(PrimaryButtonStyle(enabled: !loading && !prompt.isEmpty))

            if let error { Text(error).foregroundStyle(DL.danger).font(.footnote) }

            if let recipe {
                RecipeDetailCard(
                    recipe: recipe,
                    tips: tips,
                    videos: videos,
                    onSave: { Task { try? await EdgeAPI.saveRecipeToBank(recipe: recipe, pathway: "voice") } },
                    onModify: { instruction in
                        Task { await modify(instruction) }
                    }
                )
            }
        }
        .navigationTitle("Voice / text")
    }

    private func create() async {
        loading = true
        error = nil
        defer { loading = false }
        do {
            let brief = RestrictionsFromPrefs.dietBrief(for: prefs.selected)
            recipe = try await EdgeAPI.coCreateRecipe(prompt: "\(prompt)\n\n\(brief)", packs: prefs.selected)
            if let recipe {
                tips = (try? await EdgeAPI.zeroWaste(recipeTitle: recipe.title, ingredients: recipe.ingredients ?? [])) ?? []
                videos = (try? await EdgeAPI.youtubeRecipes(query: recipe.title)) ?? []
            }
        } catch {
            self.error = error.localizedDescription
        }
    }

    private func modify(_ instruction: String) async {
        guard let recipe else { return }
        loading = true
        defer { loading = false }
        do {
            self.recipe = try await EdgeAPI.modifyRecipe(recipe: recipe, instruction: instruction, packs: prefs.selected)
        } catch {
            self.error = error.localizedDescription
        }
    }
}

struct FridgeCookView: View {
    @EnvironmentObject private var prefs: PrefsStore
    @State private var listText = ""
    @State private var loading = false
    @State private var error: String?
    @State private var recipes: [EdgeAPI.GeneratedRecipe] = []

    var body: some View {
        cookScroll {
            Text("List what’s in the fridge (comma-separated). We’ll generate diet-safe recipes.")
                .font(DL.body).foregroundStyle(DL.muted)
            TextField("spinach, paneer, tomatoes, rice…", text: $listText, axis: .vertical)
                .lineLimit(3...5)
                .padding(14)
                .background(RoundedRectangle(cornerRadius: 14).fill(DL.surfaceElevated))
                .foregroundStyle(DL.ink)
            Button {
                Task { await run() }
            } label: {
                if loading { ProgressView().tint(DL.bg) } else { Text("Cook from list") }
            }
            .buttonStyle(PrimaryButtonStyle(enabled: !loading))
            if let error { Text(error).foregroundStyle(DL.danger).font(.footnote) }
            ForEach(recipes) { recipe in
                RecipeDetailCard(
                    recipe: recipe,
                    onSave: { Task { try? await EdgeAPI.saveRecipeToBank(recipe: recipe, pathway: "fridge") } }
                )
            }
        }
        .navigationTitle("Fridge cook")
    }

    private func run() async {
        let ingredients = listText.split(separator: ",").map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }
        guard !ingredients.isEmpty else { return }
        loading = true
        defer { loading = false }
        do {
            recipes = try await EdgeAPI.generateRecipes(ingredients: ingredients, packs: prefs.selected)
        } catch {
            self.error = error.localizedDescription
        }
    }
}

struct GrandmaCookView: View {
    @EnvironmentObject private var prefs: PrefsStore
    @State private var prompt = ""
    @State private var loading = false
    @State private var error: String?
    @State private var recipe: EdgeAPI.GeneratedRecipe?
    @State private var imageURL: URL?

    var body: some View {
        cookScroll {
            NeuralOrb(size: 72)
            Text("Tell Grandma what you’re craving. Warm tone, diet-safe, plated image when available.")
                .font(DL.body).foregroundStyle(DL.muted)
                .multilineTextAlignment(.center)
            TextField("Sunday dal with soft roti…", text: $prompt, axis: .vertical)
                .lineLimit(2...4)
                .padding(14)
                .background(RoundedRectangle(cornerRadius: 14).fill(DL.surfaceElevated))
                .foregroundStyle(DL.ink)
            Button {
                Task { await run() }
            } label: {
                if loading { ProgressView().tint(DL.bg) } else { Text("Ask Grandma") }
            }
            .buttonStyle(PrimaryButtonStyle(enabled: !loading))
            if let error { Text(error).foregroundStyle(DL.danger).font(.footnote) }
            if let imageURL {
                AsyncImage(url: imageURL) { phase in
                    if case .success(let img) = phase {
                        img.resizable().scaledToFit().clipShape(RoundedRectangle(cornerRadius: 18))
                    }
                }
            }
            if let recipe {
                RecipeDetailCard(
                    recipe: recipe,
                    onSave: { Task { try? await EdgeAPI.saveRecipeToBank(recipe: recipe, pathway: "grandma") } }
                )
            }
        }
        .navigationTitle("Grandma")
    }

    private func run() async {
        loading = true
        defer { loading = false }
        do {
            let warm = "Write in a warm grandmother voice. \(prompt)\n\(RestrictionsFromPrefs.dietBrief(for: prefs.selected))"
            recipe = try await EdgeAPI.coCreateRecipe(prompt: warm, packs: prefs.selected)
            if let recipe {
                imageURL = try? await EdgeAPI.recipeImagery(title: recipe.title, description: recipe.description)
            }
        } catch {
            self.error = error.localizedDescription
        }
    }
}

@ViewBuilder
func cookScroll<Content: View>(@ViewBuilder _ content: () -> Content) -> some View {
    ZStack {
        MeshBackdrop(intensity: 0.5)
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                content()
            }
            .padding(20)
        }
    }
}
