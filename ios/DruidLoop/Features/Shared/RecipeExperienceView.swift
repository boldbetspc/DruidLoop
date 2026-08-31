import SwiftUI

/// Step-wise recipe carousel (parity with Eat Sattvic RecipeStepCarousel), plus chef-plated hero.
struct RecipeExperienceView: View {
    let recipe: EdgeAPI.GeneratedRecipe
    var platedImageURL: URL?
    var isImaging: Bool = false
    var tips: [String] = []
    var videos: [EdgeAPI.YoutubeVideo] = []
    var onSave: (() -> Void)?
    var onModify: ((String) -> Void)?

    @State private var stepIndex = 0
    @State private var modifyText = ""

    private var steps: [String] {
        recipe.instructions ?? []
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            // Chef-plated hero
            ZStack {
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .fill(DL.surfaceElevated)
                    .frame(height: 220)
                if let platedImageURL {
                    AsyncImage(url: platedImageURL) { phase in
                        switch phase {
                        case .success(let img):
                            img.resizable().scaledToFill()
                                .frame(maxWidth: .infinity).frame(height: 220).clipped()
                        case .failure:
                            placeholderPlate
                        default:
                            ProgressView().tint(DL.accent)
                        }
                    }
                    .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
                } else if isImaging {
                    VStack(spacing: 10) {
                        NeuralOrb(size: 64)
                        Text("Plating chef-grade photo…")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(DL.muted)
                    }
                } else {
                    placeholderPlate
                }
            }

            VStack(alignment: .leading, spacing: 6) {
                Text(recipe.title)
                    .font(.system(.title2, design: .rounded).weight(.bold))
                    .foregroundStyle(DL.ink)
                if let description = recipe.description, !description.isEmpty {
                    Text(description).font(.subheadline).foregroundStyle(DL.muted)
                }
                HStack(spacing: 12) {
                    if let cookTime = recipe.cookTime {
                        Label(cookTime, systemImage: "clock").font(.caption).foregroundStyle(DL.accent)
                    }
                    if let difficulty = recipe.difficulty {
                        Label(difficulty, systemImage: "chart.bar").font(.caption).foregroundStyle(DL.muted)
                    }
                }
            }

            if let ingredients = recipe.ingredients, !ingredients.isEmpty {
                Text("Ingredients")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(DL.ink)
                FlowIngredientChips(items: ingredients)
            }

            if !steps.isEmpty {
                stepCarousel
            }

            if !tips.isEmpty {
                Text("Zero-waste")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(DL.warn)
                ForEach(tips, id: \.self) { tip in
                    Text("· \(tip)").font(.caption).foregroundStyle(DL.muted)
                }
            }

            if !videos.isEmpty {
                Text("Watch")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(DL.ink)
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

            if onModify != nil {
                HStack {
                    TextField("Tweak like Grandma’s kitchen…", text: $modifyText)
                        .padding(10)
                        .background(RoundedRectangle(cornerRadius: 10).fill(DL.surfaceElevated))
                        .foregroundStyle(DL.ink)
                    Button("Apply") {
                        onModify?(modifyText)
                        modifyText = ""
                    }
                    .disabled(modifyText.trimmingCharacters(in: .whitespaces).isEmpty)
                    .foregroundStyle(DL.accent)
                }
            }

            if let onSave {
                Button("Save to bank", action: onSave)
                    .buttonStyle(SecondaryButtonStyle())
            }
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .fill(DL.surface.opacity(0.95))
        )
    }

    private var placeholderPlate: some View {
        VStack(spacing: 8) {
            Image(systemName: "fork.knife.circle.fill")
                .font(.system(size: 40))
                .foregroundStyle(DL.accent.opacity(0.5))
            Text("Chef plate coming soon")
                .font(.caption)
                .foregroundStyle(DL.muted)
        }
    }

    private var stepCarousel: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Cook steps")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(DL.ink)
                Spacer()
                Text("\(stepIndex + 1) / \(steps.count)")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(DL.accent)
            }

            TabView(selection: $stepIndex) {
                ForEach(Array(steps.enumerated()), id: \.offset) { idx, step in
                    VStack(alignment: .leading, spacing: 10) {
                        Text("Step \(idx + 1)")
                            .font(.caption.weight(.bold))
                            .foregroundStyle(DL.accent)
                        Text(step)
                            .font(.system(.body, design: .rounded))
                            .foregroundStyle(DL.ink)
                            .frame(maxWidth: .infinity, alignment: .leading)
                        Spacer(minLength: 0)
                    }
                    .padding(16)
                    .frame(maxWidth: .infinity, minHeight: 140, alignment: .topLeading)
                    .background(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .fill(DL.surfaceElevated)
                    )
                    .tag(idx)
                }
            }
            .tabViewStyle(.page(indexDisplayMode: .automatic))
            .frame(height: 180)

            HStack {
                Button {
                    withAnimation { stepIndex = max(0, stepIndex - 1) }
                } label: {
                    Label("Back", systemImage: "chevron.left")
                }
                .disabled(stepIndex == 0)
                Spacer()
                Button {
                    withAnimation { stepIndex = min(steps.count - 1, stepIndex + 1) }
                } label: {
                    Label("Next", systemImage: "chevron.right")
                }
                .disabled(stepIndex >= steps.count - 1)
            }
            .font(.caption.weight(.semibold))
            .foregroundStyle(DL.accent)
        }
    }
}

struct FlowIngredientChips: View {
    let items: [String]

    var body: some View {
        FlexibleChipWrap(items: items)
    }
}

/// Simple wrapping chips without LazyVGrid complexity.
struct FlexibleChipWrap: View {
    let items: [String]

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            ForEach(rows, id: \.self) { row in
                HStack(spacing: 8) {
                    ForEach(row, id: \.self) { item in
                        Text(item)
                            .font(.caption.weight(.medium))
                            .padding(.horizontal, 10)
                            .padding(.vertical, 6)
                            .foregroundStyle(DL.ink)
                            .background(Capsule().fill(DL.accent.opacity(0.14)))
                    }
                }
            }
        }
    }

    private var rows: [[String]] {
        // Rough wrap: ~3 chips per row for phone
        stride(from: 0, to: items.count, by: 3).map { i in
            Array(items[i..<min(i + 3, items.count)])
        }
    }
}

struct AIPhaseBanner: View {
    let phase: String

    var body: some View {
        HStack(spacing: 12) {
            NeuralOrb(size: 44)
            VStack(alignment: .leading, spacing: 2) {
                Text("DruidLoop AI")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(DL.accent)
                Text(phase)
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(DL.ink)
            }
            Spacer()
            ProgressView().tint(DL.accent)
        }
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(DL.surface)
                .overlay(
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .strokeBorder(DL.accent.opacity(0.25), lineWidth: 1)
                )
        )
    }
}
