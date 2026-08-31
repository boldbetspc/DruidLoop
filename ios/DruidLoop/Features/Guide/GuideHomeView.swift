import SwiftUI

/// One composition: brand + one line + two journeys. Paths appear after you choose.
struct GuideHomeView: View {
    @EnvironmentObject private var prefs: PrefsStore
    @EnvironmentObject private var router: AppRouter
    @State private var appear = false

    private var dietLine: String {
        prefs.selected.map(\.title).sorted().joined(separator: " · ")
    }

    var body: some View {
        ZStack {
            MeshBackdrop()

            VStack(spacing: 0) {
                Spacer(minLength: 12)

                VStack(spacing: 20) {
                    NeuralOrb(size: 96)
                        .scaleEffect(appear ? 1 : 0.86)
                        .opacity(appear ? 1 : 0)

                    Text("DruidLoop")
                        .font(.system(size: 40, weight: .bold, design: .rounded))
                        .foregroundStyle(DL.ink)
                        .opacity(appear ? 1 : 0)
                        .offset(y: appear ? 0 : 8)

                    Text("Eat within your loop.")
                        .font(.system(.title3, design: .rounded).weight(.medium))
                        .foregroundStyle(DL.muted)
                        .opacity(appear ? 1 : 0)

                    if !dietLine.isEmpty {
                        Text(dietLine)
                            .font(.system(.caption, design: .rounded).weight(.semibold))
                            .foregroundStyle(DL.accent.opacity(0.9))
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 28)
                            .opacity(appear ? 1 : 0)
                    }
                }
                .frame(maxWidth: .infinity)

                Spacer()

                VStack(spacing: 14) {
                    Text(AppConfig.hardFloorLine)
                        .font(.system(.caption2, design: .rounded))
                        .foregroundStyle(DL.muted.opacity(0.85))
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 24)

                    HeroPathButton(
                        title: "Check my food",
                        subtitle: "Photo, barcode, or menu",
                        symbol: "viewfinder",
                        emphasized: true
                    ) {
                        router.open(.checkPaths)
                    }

                    HeroPathButton(
                        title: "Cook with me",
                        subtitle: "Photo, voice, fridge, grandma",
                        symbol: "fork.knife",
                        emphasized: false
                    ) {
                        router.open(.cookPaths)
                    }

                    Button {
                        router.open(.learn)
                    } label: {
                        Text("How diets work")
                            .font(.system(.footnote, design: .rounded).weight(.medium))
                            .foregroundStyle(DL.muted)
                    }
                    .padding(.top, 4)
                }
                .padding(.horizontal, 22)
                .padding(.bottom, 20)
                .opacity(appear ? 1 : 0)
                .offset(y: appear ? 0 : 16)
            }
        }
        .navigationBarHidden(true)
        .onAppear {
            withAnimation(.spring(response: 0.55, dampingFraction: 0.86)) {
                appear = true
            }
        }
    }
}

struct HeroPathButton: View {
    let title: String
    let subtitle: String
    let symbol: String
    var emphasized: Bool = true
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 16) {
                ZStack {
                    Circle()
                        .fill(emphasized ? DL.bg.opacity(0.2) : DL.accent.opacity(0.14))
                        .frame(width: 48, height: 48)
                    Image(systemName: symbol)
                        .font(.system(size: 20, weight: .semibold))
                        .foregroundStyle(emphasized ? DL.bg : DL.accent)
                }

                VStack(alignment: .leading, spacing: 3) {
                    Text(title)
                        .font(.system(.headline, design: .rounded).weight(.semibold))
                        .foregroundStyle(emphasized ? DL.bg : DL.ink)
                    Text(subtitle)
                        .font(.system(.caption, design: .rounded))
                        .foregroundStyle(emphasized ? DL.bg.opacity(0.7) : DL.muted)
                }

                Spacer()

                Image(systemName: "arrow.right")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(emphasized ? DL.bg.opacity(0.7) : DL.muted)
            }
            .padding(.horizontal, 18)
            .padding(.vertical, 18)
            .background(
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .fill(emphasized ? DL.accent : DL.surface)
                    .overlay(
                        RoundedRectangle(cornerRadius: 20, style: .continuous)
                            .strokeBorder(emphasized ? Color.clear : DL.ink.opacity(0.08), lineWidth: 1)
                    )
            )
        }
        .buttonStyle(PressScaleStyle())
    }
}

struct PressScaleStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.98 : 1)
            .animation(.spring(response: 0.28, dampingFraction: 0.7), value: configuration.isPressed)
    }
}

// MARK: - Journey choosers (only after Check / Cook)

struct CheckJourneyView: View {
    @EnvironmentObject private var router: AppRouter

    var body: some View {
        JourneyScaffold(
            title: "Check my food",
            line: "How do you want to check it?"
        ) {
            JourneyOption(
                title: "Take or pick a photo",
                subtitle: "Plate, label, or packaging",
                symbol: "camera.fill"
            ) { router.open(.checkPhoto) }

            JourneyOption(
                title: "Scan a barcode",
                subtitle: "Instant product ingredients",
                symbol: "barcode.viewfinder"
            ) { router.open(.checkBarcode) }

            JourneyOption(
                title: "Restaurant menu link",
                subtitle: "Dishes + what to ask the waiter",
                symbol: "link"
            ) { router.open(.checkMenu) }
        }
    }
}

struct CookJourneyView: View {
    @EnvironmentObject private var router: AppRouter

    var body: some View {
        JourneyScaffold(
            title: "Cook with me",
            line: "Pick a way to start cooking."
        ) {
            JourneyOption(
                title: "From a photo",
                subtitle: "Ingredients → recipes + videos",
                symbol: "camera.macro"
            ) { router.open(.cookPhoto) }

            JourneyOption(
                title: "By voice or text",
                subtitle: "Describe a dish — we co-create",
                symbol: "waveform"
            ) { router.open(.cookVoice) }

            JourneyOption(
                title: "From the fridge",
                subtitle: "List what you have",
                symbol: "refrigerator.fill"
            ) { router.open(.cookFridge) }

            JourneyOption(
                title: "Grandma mode",
                subtitle: "Warm co-create + plated image",
                symbol: "heart.fill"
            ) { router.open(.cookGrandma) }

            Button {
                router.open(.freshness)
            } label: {
                Text("Or score fridge freshness first")
                    .font(.system(.footnote, design: .rounded).weight(.medium))
                    .foregroundStyle(DL.muted)
                    .frame(maxWidth: .infinity)
                    .padding(.top, 8)
            }
        }
    }
}

struct JourneyScaffold<Content: View>: View {
    let title: String
    let line: String
    @ViewBuilder var content: Content
    @State private var show = false

    var body: some View {
        ZStack {
            MeshBackdrop(intensity: 0.7)
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    Text(title)
                        .font(.system(size: 32, weight: .bold, design: .rounded))
                        .foregroundStyle(DL.ink)
                    Text(line)
                        .font(.system(.body, design: .rounded))
                        .foregroundStyle(DL.muted)
                        .padding(.bottom, 6)

                    content
                        .opacity(show ? 1 : 0)
                        .offset(y: show ? 0 : 12)
                }
                .padding(22)
                .padding(.top, 8)
            }
        }
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            withAnimation(.spring(response: 0.45, dampingFraction: 0.88).delay(0.05)) {
                show = true
            }
        }
    }
}

struct JourneyOption: View {
    let title: String
    let subtitle: String
    let symbol: String
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 14) {
                ZStack {
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(DL.accent.opacity(0.14))
                        .frame(width: 48, height: 48)
                    Image(systemName: symbol)
                        .foregroundStyle(DL.accent)
                        .font(.system(size: 18, weight: .semibold))
                }
                VStack(alignment: .leading, spacing: 3) {
                    Text(title)
                        .font(.system(.headline, design: .rounded))
                        .foregroundStyle(DL.ink)
                    Text(subtitle)
                        .font(.caption)
                        .foregroundStyle(DL.muted)
                }
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(DL.muted)
            }
            .padding(16)
            .background(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill(DL.surface)
            )
        }
        .buttonStyle(PressScaleStyle())
    }
}
