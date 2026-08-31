import SwiftUI
import PhotosUI

// MARK: - Photo → Recipe (auto AI pipeline)

struct PhotoCookView: View {
    @EnvironmentObject private var prefs: PrefsStore
    @State private var item: PhotosPickerItem?
    @State private var preview: UIImage?
    @State private var phase = ""
    @State private var loading = false
    @State private var error: String?
    @State private var ingredients: [String] = []
    @State private var sessions: [CookedRecipeSession] = []
    @State private var videos: [EdgeAPI.YoutubeVideo] = []
    @State private var showCamera = false
    @State private var selectedRecipe: CookedRecipeSession?

    var body: some View {
        cookScroll {
            guideCard(
                "Snap your ingredients — I’ll extract them, compose diet-safe recipes, and plate a chef-grade photo."
            )

            if let preview {
                Image(uiImage: preview)
                    .resizable().scaledToFill()
                    .frame(height: 200).clipped()
                    .clipShape(RoundedRectangle(cornerRadius: 20))
                    .overlay(alignment: .topTrailing) {
                        if loading {
                            Text("AI working…")
                                .font(.caption2.weight(.bold))
                                .padding(8)
                                .background(.ultraThinMaterial, in: Capsule())
                                .padding(10)
                        }
                    }
            } else {
                RoundedRectangle(cornerRadius: 20)
                    .fill(DL.surface)
                    .frame(height: 160)
                    .overlay(
                        VStack(spacing: 8) {
                            Image(systemName: "camera.macro")
                                .font(.largeTitle)
                                .foregroundStyle(DL.accent)
                            Text("Add a kitchen photo to start")
                                .font(.caption)
                                .foregroundStyle(DL.muted)
                        }
                    )
            }

            HStack {
                PhotosPicker(selection: $item, matching: .images) {
                    Label("Library", systemImage: "photo")
                }.buttonStyle(SecondaryButtonStyle())
                Button { showCamera = true } label: {
                    Label("Camera", systemImage: "camera")
                }.buttonStyle(SecondaryButtonStyle())
            }

            if loading {
                AIPhaseBanner(phase: phase)
            }

            if !ingredients.isEmpty {
                GlassCard {
                    Text("Detected ingredients")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(DL.muted)
                    FlowIngredientChips(items: ingredients)
                    Text("Edit by removing text isn’t required — AI continues automatically.")
                        .font(.caption2)
                        .foregroundStyle(DL.muted.opacity(0.8))
                        .padding(.top, 4)
                }
            }

            if let error {
                Text(error).foregroundStyle(DL.danger).font(.footnote)
            }

            ForEach(sessions) { session in
                Button {
                    selectedRecipe = session
                } label: {
                    recipePreviewRow(session)
                }
                .buttonStyle(.plain)
            }

            if !videos.isEmpty && !sessions.isEmpty {
                GlassCard {
                    Text("From trusted channels")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(DL.muted)
                    ForEach(videos.prefix(3)) { video in
                        if let urlStr = video.url ?? video.videoId.map({ "https://www.youtube.com/watch?v=\($0)" }),
                           let url = URL(string: urlStr) {
                            Link(destination: url) {
                                Label(video.title ?? "Video", systemImage: "play.rectangle.fill")
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(DL.accent)
                            }
                        }
                    }
                }
            }
        }
        .navigationTitle("Photo → Recipe")
        .navigationDestination(item: $selectedRecipe) { session in
            ScrollView {
                RecipeExperienceView(
                    recipe: session.recipe,
                    platedImageURL: session.platedURL,
                    isImaging: session.isImaging,
                    tips: session.tips,
                    videos: videos,
                    onSave: {
                        Task {
                            try? await EdgeAPI.saveRecipeToBank(recipe: session.recipe, pathway: "photo")
                            CachedRecipeStore.append(
                                title: session.recipe.title,
                                ingredients: session.recipe.ingredients ?? [],
                                pathway: "photo"
                            )
                        }
                    }
                )
                .padding(16)
            }
            .background(MeshBackdrop(intensity: 0.4).ignoresSafeArea())
            .navigationTitle(session.recipe.title)
            .navigationBarTitleDisplayMode(.inline)
        }
        .onChange(of: item) { _, new in
            Task { await loadPicker(new) }
        }
        .fullScreenCover(isPresented: $showCamera) {
            CameraPicker { img in
                showCamera = false
                Task { await acceptPhoto(img) }
            } onCancel: { showCamera = false }
        }
    }

    private func recipePreviewRow(_ session: CookedRecipeSession) -> some View {
        HStack(spacing: 12) {
            ZStack {
                RoundedRectangle(cornerRadius: 12).fill(DL.surfaceElevated)
                    .frame(width: 64, height: 64)
                if let url = session.platedURL {
                    AsyncImage(url: url) { phase in
                        if case .success(let img) = phase {
                            img.resizable().scaledToFill()
                        }
                    }
                    .frame(width: 64, height: 64)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                } else if session.isImaging {
                    ProgressView().tint(DL.accent)
                } else {
                    Image(systemName: "fork.knife").foregroundStyle(DL.accent)
                }
            }
            VStack(alignment: .leading, spacing: 4) {
                Text(session.recipe.title)
                    .font(.headline)
                    .foregroundStyle(DL.ink)
                    .multilineTextAlignment(.leading)
                Text("Tap for steps & plated photo")
                    .font(.caption)
                    .foregroundStyle(DL.muted)
            }
            Spacer()
            Image(systemName: "chevron.right").foregroundStyle(DL.muted)
        }
        .padding(12)
        .background(RoundedRectangle(cornerRadius: 16).fill(DL.surface))
    }

    private func loadPicker(_ item: PhotosPickerItem?) async {
        guard let item,
              let data = try? await item.loadTransferable(type: Data.self),
              let img = UIImage(data: data) else { return }
        await acceptPhoto(img)
    }

    private func acceptPhoto(_ img: UIImage) async {
        preview = img
        ingredients = []
        sessions = []
        videos = []
        error = nil
        await runAutoPipeline()
    }

    private func runAutoPipeline() async {
        guard let preview, let jpeg = preview.jpegData(compressionQuality: 0.72) else { return }
        loading = true
        defer { loading = false }
        let dataURL = "data:image/jpeg;base64,\(jpeg.base64EncodedString())"
        do {
            phase = "Reading ingredients from your photo…"
            ingredients = try await EdgeAPI.extractFoodItems(imageDataURL: dataURL)
            guard !ingredients.isEmpty else {
                error = "No ingredients detected — try a clearer photo."
                return
            }
            phase = "Composing recipes for your diet loop…"
            let recipes = try await EdgeAPI.generateRecipes(ingredients: ingredients, packs: prefs.selected)
            sessions = recipes.map { CookedRecipeSession(recipe: $0, isImaging: true) }

            phase = "Finding matching videos…"
            videos = (try? await EdgeAPI.youtubeRecipes(query: ingredients.prefix(3).joined(separator: " "))) ?? []

            phase = "Chef-plating finished dishes…"
            await withTaskGroup(of: (String, URL?, [String]).self) { group in
                for session in sessions {
                    group.addTask {
                        let url = await EdgeAPI.platedImage(for: session.recipe, pathway: "photo-to-recipe")
                        let tips = (try? await EdgeAPI.zeroWaste(
                            recipeTitle: session.recipe.title,
                            ingredients: session.recipe.ingredients ?? ingredients
                        )) ?? []
                        return (session.recipe.title, url, tips)
                    }
                }
                for await (title, url, tips) in group {
                    if let idx = sessions.firstIndex(where: { $0.recipe.title == title }) {
                        sessions[idx].platedURL = url
                        sessions[idx].tips = tips
                        sessions[idx].isImaging = false
                    }
                }
            }
            phase = "Ready"
        } catch {
            self.error = error.localizedDescription
        }
    }
}

struct CookedRecipeSession: Identifiable, Hashable {
    var id: String { recipe.title }
    var recipe: EdgeAPI.GeneratedRecipe
    var platedURL: URL?
    var tips: [String] = []
    var isImaging: Bool = false
}

// MARK: - Voice-led Recipe (includes warm “Grandma” co-create)

struct VoiceCookView: View {
    @EnvironmentObject private var prefs: PrefsStore
    @State private var prompt = ""
    @State private var hints = ""
    @State private var loading = false
    @State private var phase = ""
    @State private var error: String?
    @State private var session: CookedRecipeSession?
    @State private var videos: [EdgeAPI.YoutubeVideo] = []

    var body: some View {
        cookScroll {
            guideCard(
                "Speak or type the dish you want — warm co-create, diet-safe, with a plated chef photo and step-by-step cook carousel."
            )

            TextField("e.g. creamy tomato khichdi with ginger…", text: $prompt, axis: .vertical)
                .lineLimit(3...5)
                .padding(14)
                .background(RoundedRectangle(cornerRadius: 14).fill(DL.surfaceElevated))
                .foregroundStyle(DL.ink)

            TextField("Optional hints (spice level, time, leftovers…)", text: $hints, axis: .vertical)
                .lineLimit(2...3)
                .padding(14)
                .background(RoundedRectangle(cornerRadius: 14).fill(DL.surfaceElevated))
                .foregroundStyle(DL.ink)

            Button {
                Task { await create() }
            } label: {
                if loading {
                    HStack { ProgressView().tint(DL.bg); Text(phase.isEmpty ? "Creating…" : phase) }
                } else {
                    Text("Create my recipe")
                }
            }
            .buttonStyle(PrimaryButtonStyle(enabled: !loading && !prompt.trimmingCharacters(in: .whitespaces).isEmpty))
            .disabled(loading || prompt.trimmingCharacters(in: .whitespaces).isEmpty)

            if loading {
                AIPhaseBanner(phase: phase)
            }

            if let error {
                Text(error).foregroundStyle(DL.danger).font(.footnote)
            }

            if let session {
                RecipeExperienceView(
                    recipe: session.recipe,
                    platedImageURL: session.platedURL,
                    isImaging: session.isImaging,
                    tips: session.tips,
                    videos: videos,
                    onSave: {
                        Task {
                            try? await EdgeAPI.saveRecipeToBank(recipe: session.recipe, pathway: "voice")
                            CachedRecipeStore.append(
                                title: session.recipe.title,
                                ingredients: session.recipe.ingredients ?? [],
                                pathway: "voice"
                            )
                        }
                    },
                    onModify: { instruction in
                        Task { await modify(instruction) }
                    }
                )
            }
        }
        .navigationTitle("Voice-led Recipe")
    }

    private func create() async {
        loading = true
        error = nil
        session = nil
        defer { loading = false }
        do {
            phase = "Co-creating your dish…"
            let brief = RestrictionsFromPrefs.dietBrief(for: prefs.selected)
            let warm = """
            Write in a warm, encouraging kitchen guide voice (like a caring grandma).
            Dish: \(prompt)
            Hints: \(hints.isEmpty ? "none" : hints)
            \(brief)
            """
            let recipe = try await EdgeAPI.coCreateRecipe(prompt: warm, packs: prefs.selected)
            session = CookedRecipeSession(recipe: recipe, isImaging: true)

            phase = "Finding videos…"
            videos = (try? await EdgeAPI.youtubeRecipes(query: recipe.title)) ?? []

            phase = "Chef-plating…"
            async let tipsTask = EdgeAPI.zeroWaste(
                recipeTitle: recipe.title,
                ingredients: recipe.ingredients ?? []
            )
            let url = await EdgeAPI.platedImage(for: recipe, pathway: "voice-to-recipe")
            let tips = (try? await tipsTask) ?? []
            session = CookedRecipeSession(recipe: recipe, platedURL: url, tips: tips, isImaging: false)
            phase = "Ready"
        } catch {
            self.error = error.localizedDescription
        }
    }

    private func modify(_ instruction: String) async {
        guard let current = session else { return }
        loading = true
        phase = "Tweaking the recipe…"
        defer { loading = false }
        do {
            let updated = try await EdgeAPI.modifyRecipe(
                recipe: current.recipe,
                instruction: instruction,
                packs: prefs.selected
            )
            session = CookedRecipeSession(recipe: updated, isImaging: true)
            let url = await EdgeAPI.platedImage(for: updated, pathway: "voice-to-recipe")
            session = CookedRecipeSession(
                recipe: updated,
                platedURL: url,
                tips: current.tips,
                isImaging: false
            )
        } catch {
            self.error = error.localizedDescription
        }
    }
}

// MARK: - FridgeBank

struct FridgeCookView: View {
    @EnvironmentObject private var prefs: PrefsStore
    @State private var listText = ""
    @State private var loading = false
    @State private var phase = ""
    @State private var error: String?
    @State private var sessions: [CookedRecipeSession] = []
    @State private var selected: CookedRecipeSession?

    var body: some View {
        cookScroll {
            guideCard(
                "FridgeBank — list what’s in the fridge. I’ll cook diet-safe recipes and plate them."
            )
            TextField("spinach, paneer, tomatoes, rice…", text: $listText, axis: .vertical)
                .lineLimit(3...5)
                .padding(14)
                .background(RoundedRectangle(cornerRadius: 14).fill(DL.surfaceElevated))
                .foregroundStyle(DL.ink)

            Button {
                Task { await run() }
            } label: {
                if loading {
                    HStack { ProgressView().tint(DL.bg); Text(phase) }
                } else {
                    Text("Cook from FridgeBank")
                }
            }
            .buttonStyle(PrimaryButtonStyle(enabled: !loading))

            if loading { AIPhaseBanner(phase: phase) }
            if let error { Text(error).foregroundStyle(DL.danger).font(.footnote) }

            ForEach(sessions) { session in
                Button { selected = session } label: {
                    HStack {
                        VStack(alignment: .leading) {
                            Text(session.recipe.title).font(.headline).foregroundStyle(DL.ink)
                            Text("Open steps & plate").font(.caption).foregroundStyle(DL.muted)
                        }
                        Spacer()
                        Image(systemName: "chevron.right").foregroundStyle(DL.muted)
                    }
                    .padding(12)
                    .background(RoundedRectangle(cornerRadius: 14).fill(DL.surface))
                }
                .buttonStyle(.plain)
            }
        }
        .navigationTitle("FridgeBank")
        .navigationDestination(item: $selected) { session in
            ScrollView {
                RecipeExperienceView(
                    recipe: session.recipe,
                    platedImageURL: session.platedURL,
                    isImaging: session.isImaging,
                    tips: session.tips,
                    onSave: {
                        Task {
                            try? await EdgeAPI.saveRecipeToBank(recipe: session.recipe, pathway: "fridge")
                            CachedRecipeStore.append(
                                title: session.recipe.title,
                                ingredients: session.recipe.ingredients ?? [],
                                pathway: "fridge"
                            )
                        }
                    }
                )
                .padding(16)
            }
            .background(MeshBackdrop(intensity: 0.4).ignoresSafeArea())
        }
    }

    private func run() async {
        let ingredients = listText.split(separator: ",").map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }
        guard !ingredients.isEmpty else { return }
        loading = true
        defer { loading = false }
        do {
            phase = "Composing from FridgeBank…"
            let recipes = try await EdgeAPI.generateRecipes(ingredients: ingredients, packs: prefs.selected)
            sessions = recipes.map { CookedRecipeSession(recipe: $0, isImaging: true) }
            phase = "Chef-plating…"
            await withTaskGroup(of: (String, URL?, [String]).self) { group in
                for s in sessions {
                    group.addTask {
                        let url = await EdgeAPI.platedImage(for: s.recipe, pathway: "photo-to-recipe")
                        let tips = (try? await EdgeAPI.zeroWaste(
                            recipeTitle: s.recipe.title,
                            ingredients: s.recipe.ingredients ?? ingredients
                        )) ?? []
                        return (s.recipe.title, url, tips)
                    }
                }
                for await (title, url, tips) in group {
                    if let idx = sessions.firstIndex(where: { $0.recipe.title == title }) {
                        sessions[idx].platedURL = url
                        sessions[idx].tips = tips
                        sessions[idx].isImaging = false
                    }
                }
            }
        } catch {
            self.error = error.localizedDescription
        }
    }
}

/// Kept as alias — routes to VoiceCookView experience.
struct GrandmaCookView: View {
    var body: some View {
        VoiceCookView()
    }
}

// MARK: - Shared helpers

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

private func guideCard(_ text: String) -> some View {
    HStack(alignment: .top, spacing: 12) {
        NeuralOrb(size: 40)
        Text(text)
            .font(.system(.subheadline, design: .rounded))
            .foregroundStyle(DL.ink)
    }
    .padding(14)
    .background(
        RoundedRectangle(cornerRadius: 16, style: .continuous)
            .fill(DL.surface)
    )
}
