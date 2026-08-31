import SwiftUI
import PhotosUI

struct FreshnessView: View {
    @State private var item: PhotosPickerItem?
    @State private var preview: UIImage?
    @State private var loading = false
    @State private var error: String?
    @State private var result: EdgeAPI.FreshnessResponse?

    var body: some View {
        ZStack {
            MeshBackdrop(intensity: 0.45)
            ScrollView {
                VStack(spacing: 16) {
                    Text("Snap the fridge. AI scores what’s still good — then jump to Fridge cook.")
                        .font(DL.body).foregroundStyle(DL.muted)

                    if let preview {
                        Image(uiImage: preview)
                            .resizable().scaledToFill()
                            .frame(height: 220).clipped()
                            .clipShape(RoundedRectangle(cornerRadius: 20))
                    }

                    PhotosPicker(selection: $item, matching: .images) {
                        Label("Choose fridge photo", systemImage: "refrigerator")
                    }
                    .buttonStyle(SecondaryButtonStyle())

                    if preview != nil {
                        Button {
                            Task { await run() }
                        } label: {
                            if loading { ProgressView().tint(DL.bg) } else { Text("Score freshness") }
                        }
                        .buttonStyle(PrimaryButtonStyle(enabled: !loading))
                    }

                    if let error { Text(error).foregroundStyle(DL.danger).font(.footnote) }

                    if let summary = result?.summary {
                        GlassCard { Text(summary).foregroundStyle(DL.muted) }
                    }

                    ForEach(result?.items ?? []) { item in
                        GlassCard(padding: 12) {
                            HStack {
                                VStack(alignment: .leading) {
                                    Text(item.name).foregroundStyle(DL.ink).font(.headline)
                                    Text(item.freshness ?? item.expiry ?? "—")
                                        .font(.caption).foregroundStyle(DL.muted)
                                }
                                Spacer()
                                if let score = item.score {
                                    Text("\(Int(score * 100))%")
                                        .font(.title3.weight(.bold))
                                        .foregroundStyle(score > 0.6 ? DL.pass : DL.warn)
                                }
                            }
                        }
                    }

                    NavigationLink { FridgeCookView() } label: {
                        Text("Cook from fridge list")
                    }
                    .buttonStyle(PrimaryButtonStyle())
                }
                .padding(20)
            }
        }
        .navigationTitle("Fridge health")
        .onChange(of: item) { _, new in
            Task {
                if let new, let data = try? await new.loadTransferable(type: Data.self),
                   let img = UIImage(data: data) { preview = img }
            }
        }
    }

    private func run() async {
        guard let preview, let jpeg = preview.jpegData(compressionQuality: 0.72) else { return }
        loading = true
        defer { loading = false }
        let dataURL = "data:image/jpeg;base64,\(jpeg.base64EncodedString())"
        do {
            result = try await EdgeAPI.freshnessTracker(imageDataURL: dataURL)
        } catch {
            self.error = error.localizedDescription
        }
    }
}

struct LearnDietsView: View {
    var body: some View {
        ZStack {
            MeshBackdrop(intensity: 0.35)
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    Text("Your loop")
                        .font(DL.title).foregroundStyle(DL.ink)
                    Text(AppConfig.hardFloorLine)
                        .font(.subheadline).foregroundStyle(DL.warn)

                    ForEach(DietPackID.allCases) { pack in
                        GlassCard {
                            Label(pack.title, systemImage: pack.symbol)
                                .font(.headline).foregroundStyle(DL.accent)
                            Text(pack.subtitle)
                                .font(.caption).foregroundStyle(DL.muted)
                                .padding(.top, 4)
                        }
                    }
                }
                .padding(20)
            }
        }
        .navigationTitle("Learn")
    }
}
