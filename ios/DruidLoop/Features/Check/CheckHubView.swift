import SwiftUI
import PhotosUI

struct CheckHubView: View {
    var body: some View {
        ZStack {
            MeshBackdrop(intensity: 0.7)
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    Text("Check")
                        .font(DL.display)
                        .foregroundStyle(DL.ink)
                    Text("Photo, barcode, or restaurant menu — scored against every diet you selected.")
                        .font(DL.body)
                        .foregroundStyle(DL.muted)

                    NavigationLink { PhotoCheckView() } label: {
                        HubRow(title: "Photo / label", subtitle: "AI vision → multi-diet verdict", symbol: "camera.fill")
                    }
                    NavigationLink { BarcodeCheckView() } label: {
                        HubRow(title: "Barcode", subtitle: "Native Vision scan → Open Food Facts", symbol: "barcode")
                    }
                    NavigationLink { MenuCheckView() } label: {
                        HubRow(title: "Menu URL", subtitle: "Restaurant dishes + waiter asks", symbol: "menucard")
                    }
                }
                .padding(20)
            }
        }
        .navigationBarTitleDisplayMode(.inline)
    }
}

struct HubRow: View {
    let title: String
    let subtitle: String
    let symbol: String

    var body: some View {
        HStack(spacing: 14) {
            ZStack {
                RoundedRectangle(cornerRadius: 14).fill(DL.accent.opacity(0.15))
                Image(systemName: symbol).foregroundStyle(DL.accent)
            }
            .frame(width: 48, height: 48)
            VStack(alignment: .leading, spacing: 3) {
                Text(title).font(.headline).foregroundStyle(DL.ink)
                Text(subtitle).font(.caption).foregroundStyle(DL.muted)
            }
            Spacer()
            Image(systemName: "chevron.right").foregroundStyle(DL.muted)
        }
        .padding(14)
        .background(RoundedRectangle(cornerRadius: 18).fill(DL.surface))
    }
}

// MARK: - Photo check

struct PhotoCheckView: View {
    @EnvironmentObject private var prefs: PrefsStore
    @State private var item: PhotosPickerItem?
    @State private var preview: UIImage?
    @State private var loading = false
    @State private var error: String?
    @State private var analyze: EdgeAPI.AnalyzeFoodResult?
    @State private var multi: LocalDietEngine.Verdict?
    @State private var showCamera = false

    var body: some View {
        ZStack {
            MeshBackdrop(intensity: 0.5)
            ScrollView {
                VStack(spacing: 18) {
                    if let preview {
                        Image(uiImage: preview)
                            .resizable()
                            .scaledToFill()
                            .frame(maxWidth: .infinity)
                            .frame(height: 260)
                            .clipped()
                            .clipShape(RoundedRectangle(cornerRadius: 22))
                    } else {
                        placeholder
                    }

                    HStack(spacing: 12) {
                        PhotosPicker(selection: $item, matching: .images) {
                            Label("Library", systemImage: "photo.on.rectangle")
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(SecondaryButtonStyle())

                        Button {
                            showCamera = true
                        } label: {
                            Label("Camera", systemImage: "camera")
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(SecondaryButtonStyle())
                    }

                    if preview != nil {
                        Button {
                            Task { await run() }
                        } label: {
                            if loading {
                                ProgressView().tint(DL.bg)
                            } else {
                                Text("Analyze for my diets")
                            }
                        }
                        .buttonStyle(PrimaryButtonStyle(enabled: !loading))
                        .disabled(loading)
                    }

                    if let error {
                        Text(error).foregroundStyle(DL.danger).font(.footnote)
                    }

                    if let multi {
                        MultiDietResultCard(verdict: multi, legacyExplanation: analyze?.explanation)
                    } else if let analyze {
                        LegacyAnalyzeCard(result: analyze)
                    }
                }
                .padding(20)
            }
        }
        .navigationTitle("Photo check")
        .navigationBarTitleDisplayMode(.inline)
        .onChange(of: item) { _, new in
            Task { await load(new) }
        }
        .fullScreenCover(isPresented: $showCamera) {
            CameraPicker { img in
                preview = img
                showCamera = false
            } onCancel: {
                showCamera = false
            }
        }
    }

    private var placeholder: some View {
        RoundedRectangle(cornerRadius: 22)
            .fill(DL.surface)
            .frame(height: 220)
            .overlay(
                VStack(spacing: 10) {
                    Image(systemName: "viewfinder").font(.largeTitle).foregroundStyle(DL.accent)
                    Text("Snap a plate or ingredients label").foregroundStyle(DL.muted).font(.caption)
                }
            )
    }

    private func load(_ item: PhotosPickerItem?) async {
        guard let item,
              let data = try? await item.loadTransferable(type: Data.self),
              let img = UIImage(data: data) else { return }
        preview = img
        analyze = nil
        multi = nil
    }

    private func run() async {
        guard let preview, let data = preview.jpegData(compressionQuality: 0.72) else { return }
        loading = true
        error = nil
        defer { loading = false }
        let dataURL = "data:image/jpeg;base64,\(data.base64EncodedString())"
        do {
            let result = try await EdgeAPI.analyzeFood(imageDataURL: dataURL, packs: prefs.selected)
            analyze = result
            // Build multi-diet from identified ingredients when present
            let names = (result.ingredientsList ?? []).map(\.name)
            if !names.isEmpty {
                multi = LocalDietEngine.evaluate(
                    rawText: names.joined(separator: ", "),
                    productName: "Photo meal",
                    packIds: prefs.packIdsForAPI
                )
            }
        } catch {
            self.error = error.localizedDescription
        }
    }
}

struct LegacyAnalyzeCard: View {
    let result: EdgeAPI.AnalyzeFoodResult

    var body: some View {
        let pass = result.isSattvic ?? (result.result?.lowercased().contains("not") == false)
        GlassCard {
            VStack(alignment: .leading, spacing: 10) {
                Label(pass ? "Looks aligned" : "Issues found", systemImage: pass ? "checkmark.seal.fill" : "exclamationmark.triangle.fill")
                    .foregroundStyle(pass ? DL.pass : DL.warn)
                    .font(.headline)
                if let explanation = result.explanation, !explanation.isEmpty {
                    Text(explanation).foregroundStyle(DL.muted).font(.subheadline)
                }
                if let list = result.ingredientsList {
                    ForEach(list) { ing in
                        HStack {
                            Text(ing.name).foregroundStyle(DL.ink)
                            Spacer()
                            Image(systemName: (ing.isSattvic ?? true) ? "checkmark" : "xmark")
                                .foregroundStyle((ing.isSattvic ?? true) ? DL.pass : DL.danger)
                        }
                        .font(.caption)
                    }
                }
            }
        }
    }
}
