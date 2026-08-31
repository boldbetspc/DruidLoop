import SwiftUI

struct RecipeDetailCard: View {
    let recipe: EdgeAPI.GeneratedRecipe
    var tips: [String] = []
    var videos: [EdgeAPI.YoutubeVideo] = []
    var onSave: (() -> Void)?
    var onModify: ((String) -> Void)?

    @State private var modifyText = ""

    var body: some View {
        GlassCard {
            VStack(alignment: .leading, spacing: 12) {
                Text(recipe.title)
                    .font(.system(.title3, design: .rounded).weight(.bold))
                    .foregroundStyle(DL.ink)
                if let description = recipe.description {
                    Text(description).font(.subheadline).foregroundStyle(DL.muted)
                }
                HStack(spacing: 10) {
                    if let cookTime = recipe.cookTime {
                        Label(cookTime, systemImage: "clock").font(.caption).foregroundStyle(DL.accent)
                    }
                    if let difficulty = recipe.difficulty {
                        Label(difficulty, systemImage: "chart.bar").font(.caption).foregroundStyle(DL.muted)
                    }
                }

                if let ingredients = recipe.ingredients, !ingredients.isEmpty {
                    Text("Ingredients").font(.subheadline.weight(.semibold)).foregroundStyle(DL.ink)
                    ForEach(ingredients, id: \.self) { ing in
                        Text("· \(ing)").font(.caption).foregroundStyle(DL.muted)
                    }
                }

                if let steps = recipe.instructions, !steps.isEmpty {
                    Text("Steps").font(.subheadline.weight(.semibold)).foregroundStyle(DL.ink)
                    ForEach(Array(steps.enumerated()), id: \.offset) { idx, step in
                        Text("\(idx + 1). \(step)").font(.caption).foregroundStyle(DL.muted)
                    }
                }

                if !tips.isEmpty {
                    Text("Zero-waste").font(.subheadline.weight(.semibold)).foregroundStyle(DL.warn)
                    ForEach(tips, id: \.self) { tip in
                        Text("· \(tip)").font(.caption).foregroundStyle(DL.muted)
                    }
                }

                if !videos.isEmpty {
                    Text("Watch").font(.subheadline.weight(.semibold)).foregroundStyle(DL.ink)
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
                        TextField("Tweak this recipe…", text: $modifyText)
                            .padding(10)
                            .background(RoundedRectangle(cornerRadius: 10).fill(DL.surfaceElevated))
                        Button("Apply") {
                            onModify?(modifyText)
                            modifyText = ""
                        }
                        .disabled(modifyText.isEmpty)
                        .foregroundStyle(DL.accent)
                    }
                }

                if let onSave {
                    Button("Save to bank", action: onSave)
                        .buttonStyle(SecondaryButtonStyle())
                }
            }
        }
    }
}
