import SwiftUI

struct MenuCheckView: View {
    @EnvironmentObject private var prefs: PrefsStore
    @State private var urlText = ""
    @State private var loading = false
    @State private var error: String?
    @State private var response: EdgeAPI.MenuProcessResponse?

    var body: some View {
        ZStack {
            MeshBackdrop(intensity: 0.45)
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    Text("Paste a restaurant menu link. We’ll extract dishes and flag anything that breaks your diets.")
                        .font(DL.body)
                        .foregroundStyle(DL.muted)

                    TextField("https://…", text: $urlText)
                        .textInputAutocapitalization(.never)
                        .keyboardType(.URL)
                        .autocorrectionDisabled()
                        .padding(14)
                        .background(RoundedRectangle(cornerRadius: 14).fill(DL.surfaceElevated))
                        .foregroundStyle(DL.ink)

                    Button {
                        Task { await run() }
                    } label: {
                        if loading { ProgressView().tint(DL.bg) } else { Text("Process menu") }
                    }
                    .buttonStyle(PrimaryButtonStyle(enabled: !loading && !urlText.isEmpty))
                    .disabled(loading || urlText.isEmpty)

                    if let error { Text(error).foregroundStyle(DL.danger).font(.footnote) }

                    if let summary = response?.summary, !summary.isEmpty {
                        GlassCard { Text(summary).foregroundStyle(DL.muted).font(.subheadline) }
                    }

                    ForEach(response?.dishes ?? response?.items ?? []) { dish in
                        GlassCard(padding: 12) {
                            HStack(alignment: .top) {
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(dish.name).font(.headline).foregroundStyle(DL.ink)
                                    if let explanation = dish.explanation {
                                        Text(explanation).font(.caption).foregroundStyle(DL.muted)
                                    }
                                    if let ask = dish.waiterAsk, !ask.isEmpty {
                                        Text("Ask waiter: \(ask)")
                                            .font(.caption2.weight(.semibold))
                                            .foregroundStyle(DL.warn)
                                    }
                                }
                                Spacer()
                                Image(systemName: (dish.isSattvic ?? true) ? "checkmark.circle.fill" : "xmark.circle.fill")
                                    .foregroundStyle((dish.isSattvic ?? true) ? DL.pass : DL.danger)
                            }
                        }
                    }
                }
                .padding(20)
            }
        }
        .navigationTitle("Menu")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func run() async {
        loading = true
        error = nil
        defer { loading = false }
        do {
            response = try await EdgeAPI.processMenu(url: urlText.trimmingCharacters(in: .whitespacesAndNewlines), packs: prefs.selected)
        } catch {
            self.error = error.localizedDescription
        }
    }
}
