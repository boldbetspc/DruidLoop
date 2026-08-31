import SwiftUI

struct BarcodeCheckView: View {
    @EnvironmentObject private var prefs: PrefsStore
    @State private var scanning = false
    @State private var loading = false
    @State private var error: String?
    @State private var product: OFFProduct?
    @State private var verdict: LocalDietEngine.Verdict?

    var body: some View {
        ZStack {
            MeshBackdrop(intensity: 0.55)
            ScrollView {
                VStack(spacing: 18) {
                    GlassCard {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Native barcode")
                                .font(.headline).foregroundStyle(DL.ink)
                            Text("Vision stops on first EAN/UPC/Code128 hit, then Open Food Facts + your diet packs.")
                                .font(.caption).foregroundStyle(DL.muted)
                        }
                    }

                    Button {
                        scanning = true
                        error = nil
                    } label: {
                        Label(product == nil ? "Open scanner" : "Scan another", systemImage: "barcode.viewfinder")
                    }
                    .buttonStyle(PrimaryButtonStyle())

                    if loading {
                        HStack(spacing: 12) {
                            NeuralOrb(size: 48)
                            Text("Fetching product & scoring diets…")
                                .foregroundStyle(DL.muted)
                                .font(.subheadline)
                        }
                    }

                    if let error {
                        Text(error).foregroundStyle(DL.danger).font(.footnote)
                    }

                    if let product, let verdict {
                        if let url = product.imageURL {
                            AsyncImage(url: url) { phase in
                                switch phase {
                                case .success(let img):
                                    img.resizable().scaledToFit()
                                        .frame(maxHeight: 160)
                                        .clipShape(RoundedRectangle(cornerRadius: 16))
                                default:
                                    EmptyView()
                                }
                            }
                        }
                        MultiDietResultCard(verdict: verdict, productName: product.name)
                    }
                }
                .padding(20)
            }
        }
        .navigationTitle("Barcode")
        .navigationBarTitleDisplayMode(.inline)
        .fullScreenCover(isPresented: $scanning) {
            BarcodeScannerView { code in
                scanning = false
                Task { await handle(code) }
            } onClose: {
                scanning = false
            }
            .ignoresSafeArea()
        }
    }

    private func handle(_ code: String) async {
        loading = true
        error = nil
        product = nil
        verdict = nil
        defer { loading = false }
        do {
            let p = try await OpenFoodFactsClient.fetch(barcode: code)
            product = p
            guard !p.ingredientsText.isEmpty else {
                error = "Product found, but no ingredients listed."
                return
            }
            verdict = try await EdgeAPI.checkIngredientsText(
                rawText: p.ingredientsText,
                productName: p.name,
                packs: prefs.selected
            )
        } catch {
            self.error = error.localizedDescription
        }
    }
}
