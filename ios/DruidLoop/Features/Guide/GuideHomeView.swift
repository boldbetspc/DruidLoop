import SwiftUI

/// Reimagined AI home — orb + intent field + glance tiles (not a web chat clone).
struct GuideHomeView: View {
    @EnvironmentObject private var prefs: PrefsStore
    @EnvironmentObject private var router: AppRouter
    @State private var intent = ""
    @State private var agentLine = "What do you want to check or cook?"
    @FocusState private var focused: Bool

    var body: some View {
        ZStack {
            MeshBackdrop()
            ScrollView {
                VStack(alignment: .leading, spacing: 22) {
                    HStack {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("DruidLoop")
                                .font(.system(size: 28, weight: .bold, design: .rounded))
                                .foregroundStyle(DL.ink)
                            Text("Live diets")
                                .font(DL.caption)
                                .foregroundStyle(DL.muted)
                        }
                        Spacer()
                        NeuralOrb(size: 56)
                    }

                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(Array(prefs.selected).sorted(by: { $0.title < $1.title })) { pack in
                                PackChip(title: pack.title)
                            }
                        }
                    }

                    GlassCard {
                        Text(agentLine)
                            .font(.system(.body, design: .rounded).weight(.medium))
                            .foregroundStyle(DL.ink)
                            .animation(.easeOut(duration: 0.25), value: agentLine)
                    }

                    // Intent composer
                    HStack(spacing: 10) {
                        TextField("Check this… cook from photo…", text: $intent)
                            .focused($focused)
                            .textInputAutocapitalization(.sentences)
                            .padding(14)
                            .background(RoundedRectangle(cornerRadius: 14).fill(DL.surfaceElevated))
                            .foregroundStyle(DL.ink)
                        Button {
                            route(intent)
                        } label: {
                            Image(systemName: "arrow.up.circle.fill")
                                .font(.system(size: 34))
                                .foregroundStyle(DL.accent)
                        }
                        .disabled(intent.trimmingCharacters(in: .whitespaces).isEmpty)
                    }

                    Text("Quick loops")
                        .font(.system(.subheadline, design: .rounded).weight(.semibold))
                        .foregroundStyle(DL.muted)

                    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                        ActionTile(title: "Scan barcode", symbol: "barcode.viewfinder", tint: DL.accent) {
                            router.open(.checkBarcode)
                        }
                        ActionTile(title: "Photo check", symbol: "camera.viewfinder", tint: DL.pass) {
                            router.open(.checkPhoto)
                        }
                        ActionTile(title: "Cook from photo", symbol: "carrot.fill", tint: DL.warn) {
                            router.open(.cookPhoto)
                        }
                        ActionTile(title: "Voice cook", symbol: "waveform", tint: Color.cyan) {
                            router.open(.cookVoice)
                        }
                        ActionTile(title: "Menu URL", symbol: "link", tint: DL.accentDeep) {
                            router.open(.checkMenu)
                        }
                        ActionTile(title: "Fridge health", symbol: "refrigerator", tint: DL.warn) {
                            router.open(.freshness)
                        }
                        ActionTile(title: "Grandma mode", symbol: "heart.circle", tint: DL.danger.opacity(0.85)) {
                            router.open(.cookGrandma)
                        }
                        ActionTile(title: "Learn diets", symbol: "book", tint: DL.muted) {
                            router.open(.learn)
                        }
                    }
                }
                .padding(20)
                .padding(.bottom, 28)
            }
        }
        .navigationBarHidden(true)
    }

    private func route(_ raw: String) {
        let q = raw.lowercased()
        focused = false
        intent = ""
        if q.contains("barcode") || q.contains("upc") || q.range(of: #"^\d{8,14}$"#, options: .regularExpression) != nil {
            agentLine = "Opening scanner…"
            router.open(.checkBarcode)
        } else if q.contains("menu") || q.contains("restaurant") {
            agentLine = "Paste a menu link…"
            router.open(.checkMenu)
        } else if q.contains("fridge") || q.contains("fresh") {
            agentLine = "Let’s scan your fridge…"
            router.open(.freshness)
        } else if q.contains("voice") || q.contains("speak") {
            agentLine = "Describe the dish…"
            router.open(.cookVoice)
        } else if q.contains("grandma") {
            router.open(.cookGrandma)
        } else if q.contains("cook") || q.contains("recipe") || q.contains("photo") {
            agentLine = "Show me the kitchen…"
            router.open(.cookPhoto)
        } else if q.contains("learn") || q.contains("what is") {
            router.open(.learn)
        } else {
            agentLine = "Let’s check that food…"
            router.open(.checkPhoto)
        }
    }
}

struct ActionTile: View {
    let title: String
    let symbol: String
    var tint: Color = DL.accent
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 14) {
                Image(systemName: symbol)
                    .font(.system(size: 22, weight: .semibold))
                    .foregroundStyle(tint)
                Text(title)
                    .font(.system(.subheadline, design: .rounded).weight(.semibold))
                    .foregroundStyle(DL.ink)
                    .multilineTextAlignment(.leading)
            }
            .frame(maxWidth: .infinity, minHeight: 96, alignment: .topLeading)
            .padding(14)
            .background(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill(DL.surface.opacity(0.92))
                    .overlay(
                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                            .strokeBorder(DL.ink.opacity(0.06), lineWidth: 1)
                    )
            )
        }
        .buttonStyle(.plain)
    }
}
