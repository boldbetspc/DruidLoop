import SwiftUI

enum DL {
    // Forest-AI: deep moss, soft lime, ink — not purple/cream AI defaults
    static let bg = Color(red: 0.05, green: 0.07, blue: 0.06)
    static let surface = Color(red: 0.09, green: 0.12, blue: 0.11)
    static let surfaceElevated = Color(red: 0.12, green: 0.16, blue: 0.14)
    static let ink = Color(red: 0.93, green: 0.96, blue: 0.94)
    static let muted = Color(red: 0.55, green: 0.62, blue: 0.58)
    static let accent = Color(red: 0.42, green: 0.86, blue: 0.62)
    static let accentDeep = Color(red: 0.18, green: 0.52, blue: 0.38)
    static let warn = Color(red: 0.98, green: 0.72, blue: 0.32)
    static let danger = Color(red: 0.95, green: 0.38, blue: 0.36)
    static let pass = Color(red: 0.35, green: 0.88, blue: 0.58)

    static let display = Font.system(.largeTitle, design: .rounded).weight(.bold)
    static let title = Font.system(.title2, design: .rounded).weight(.semibold)
    static let body = Font.system(.body, design: .rounded)
    static let caption = Font.system(.caption, design: .rounded)
}

struct MeshBackdrop: View {
    var intensity: Double = 1

    var body: some View {
        ZStack {
            DL.bg
            // Soft blobs without huge blur radii (more reliable on Simulator)
            Circle()
                .fill(DL.accentDeep.opacity(0.35 * intensity))
                .frame(width: 280, height: 280)
                .blur(radius: 40)
                .offset(x: -80, y: -180)
            Circle()
                .fill(DL.accent.opacity(0.14 * intensity))
                .frame(width: 240, height: 240)
                .blur(radius: 36)
                .offset(x: 100, y: -20)
        }
        .ignoresSafeArea()
    }
}

struct GlassCard<Content: View>: View {
    var padding: CGFloat = 16
    @ViewBuilder var content: Content

    var body: some View {
        content
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .fill(DL.surface.opacity(0.88))
                    .overlay(
                        RoundedRectangle(cornerRadius: 22, style: .continuous)
                            .strokeBorder(DL.ink.opacity(0.08), lineWidth: 1)
                    )
            )
    }
}

struct PrimaryButtonStyle: ButtonStyle {
    var enabled: Bool = true

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(.headline, design: .rounded).weight(.semibold))
            .foregroundStyle(DL.bg)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 16)
            .background(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(enabled ? DL.accent : DL.muted.opacity(0.4))
            )
            .scaleEffect(configuration.isPressed ? 0.98 : 1)
            .animation(.spring(response: 0.28, dampingFraction: 0.7), value: configuration.isPressed)
    }
}

struct SecondaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(.headline, design: .rounded).weight(.medium))
            .foregroundStyle(DL.ink)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 16)
            .background(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(DL.surfaceElevated)
                    .overlay(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .strokeBorder(DL.ink.opacity(0.1), lineWidth: 1)
                    )
            )
            .opacity(configuration.isPressed ? 0.85 : 1)
    }
}

/// Classic green glowing orb with a cluster of leaves (no sickle).
struct NeuralOrb: View {
    var size: CGFloat = 88
    var active: Bool = true
    @State private var pulse = false

    var body: some View {
        ZStack {
            Circle()
                .fill(DL.accent.opacity(0.15))
                .frame(width: size * 1.45, height: size * 1.45)
                .scaleEffect(pulse && active ? 1.08 : 0.92)

            Circle()
                .fill(
                    RadialGradient(
                        colors: [DL.accent.opacity(0.9), DL.accentDeep.opacity(0.4), .clear],
                        center: .center,
                        startRadius: 4,
                        endRadius: size * 0.7
                    )
                )
                .frame(width: size, height: size)
                .overlay(
                    Circle()
                        .strokeBorder(DL.ink.opacity(0.12), lineWidth: 1)
                )

            // At least 4 leaves in a small bouquet
            ZStack {
                leaf(angle: -38, scale: 0.78, x: -0.12, y: 0.02, opacity: 0.9)
                leaf(angle: -8, scale: 0.95, x: -0.02, y: -0.04, opacity: 1)
                leaf(angle: 22, scale: 0.88, x: 0.1, y: 0.0, opacity: 0.95)
                leaf(angle: 48, scale: 0.72, x: 0.16, y: 0.06, opacity: 0.85)
            }
        }
        .onAppear {
            withAnimation(.easeInOut(duration: 1.8).repeatForever(autoreverses: true)) {
                pulse = true
            }
        }
    }

    private func leaf(angle: Double, scale: CGFloat, x: CGFloat, y: CGFloat, opacity: Double) -> some View {
        Image(systemName: "leaf.fill")
            .font(.system(size: size * 0.28 * scale, weight: .semibold))
            .foregroundStyle(DL.bg.opacity(0.75 * opacity + 0.15))
            .rotationEffect(.degrees(angle))
            .offset(x: size * x, y: size * y)
    }
}

/// Home / onboarding uses the same orb (larger).
struct DruidEmblem: View {
    var size: CGFloat = 140
    var active: Bool = true

    var body: some View {
        NeuralOrb(size: size, active: active)
    }
}

struct PackChip: View {
    let title: String
    var selected: Bool = true
    var compact: Bool = false

    var body: some View {
        Text(title)
            .font(.system(compact ? .caption2 : .caption, design: .rounded).weight(.semibold))
            .padding(.horizontal, compact ? 8 : 10)
            .padding(.vertical, compact ? 4 : 6)
            .foregroundStyle(selected ? DL.accent : DL.muted)
            .background(
                Capsule()
                    .fill(selected ? DL.accent.opacity(0.14) : DL.surfaceElevated)
            )
            .overlay(
                Capsule()
                    .strokeBorder(selected ? DL.accent.opacity(0.35) : .clear, lineWidth: 1)
            )
    }
}
