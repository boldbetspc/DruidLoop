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

/// Larger emblem: mistletoe leaf cluster + golden Getafix-style sickle.
struct DruidEmblem: View {
    var size: CGFloat = 140
    var active: Bool = true
    @State private var pulse = false
    @State private var shimmer = false

    private var gold: Color { Color(red: 0.92, green: 0.74, blue: 0.28) }
    private var goldDeep: Color { Color(red: 0.72, green: 0.52, blue: 0.12) }

    var body: some View {
        ZStack {
            Circle()
                .fill(DL.accent.opacity(0.12))
                .frame(width: size * 1.55, height: size * 1.55)
                .scaleEffect(pulse && active ? 1.06 : 0.94)

            Circle()
                .fill(
                    RadialGradient(
                        colors: [DL.accentDeep.opacity(0.55), DL.accent.opacity(0.25), .clear],
                        center: .center,
                        startRadius: 8,
                        endRadius: size * 0.72
                    )
                )
                .frame(width: size, height: size)

            Circle()
                .strokeBorder(
                    LinearGradient(colors: [gold.opacity(0.55), DL.accent.opacity(0.35)], startPoint: .topLeading, endPoint: .bottomTrailing),
                    lineWidth: 2
                )
                .frame(width: size * 0.92, height: size * 0.92)

            // Leaf bouquet (mistletoe / oak feel)
            ZStack {
                leaf(angle: -48, scale: 0.92, opacity: 0.75)
                leaf(angle: -22, scale: 1.05, opacity: 0.95)
                leaf(angle: 8, scale: 1.12, opacity: 1)
                leaf(angle: 36, scale: 0.98, opacity: 0.88)
                leaf(angle: 58, scale: 0.82, opacity: 0.7)
                // Smaller filler leaves
                Image(systemName: "leaf.fill")
                    .font(.system(size: size * 0.14, weight: .bold))
                    .foregroundStyle(DL.accent.opacity(0.85))
                    .rotationEffect(.degrees(-70))
                    .offset(x: -size * 0.18, y: size * 0.06)
                Image(systemName: "leaf.fill")
                    .font(.system(size: size * 0.12, weight: .bold))
                    .foregroundStyle(DL.accentDeep.opacity(0.9))
                    .rotationEffect(.degrees(78))
                    .offset(x: size * 0.2, y: size * 0.08)
            }
            .offset(y: -size * 0.04)

            // Golden sickle (Getafix-inspired curve)
            GoldenSickle()
                .stroke(
                    LinearGradient(colors: [gold, goldDeep, gold.opacity(0.85)], startPoint: .top, endPoint: .bottom),
                    style: StrokeStyle(lineWidth: max(3, size * 0.045), lineCap: .round, lineJoin: .round)
                )
                .frame(width: size * 0.55, height: size * 0.55)
                .rotationEffect(.degrees(shimmer ? -8 : 6))
                .offset(x: size * 0.22, y: size * 0.18)
                .shadow(color: gold.opacity(0.45), radius: 6, y: 2)
        }
        .frame(width: size * 1.55, height: size * 1.55)
        .onAppear {
            withAnimation(.easeInOut(duration: 2.2).repeatForever(autoreverses: true)) {
                pulse = true
            }
            withAnimation(.easeInOut(duration: 3.4).repeatForever(autoreverses: true)) {
                shimmer = true
            }
        }
    }

    private func leaf(angle: Double, scale: CGFloat, opacity: Double) -> some View {
        Image(systemName: "leaf.fill")
            .font(.system(size: size * 0.28 * scale, weight: .semibold))
            .foregroundStyle(
                LinearGradient(
                    colors: [DL.accent.opacity(opacity), DL.accentDeep.opacity(opacity)],
                    startPoint: .top,
                    endPoint: .bottom
                )
            )
            .rotationEffect(.degrees(angle))
            .offset(y: -size * 0.02)
    }
}

/// Crescent sickle path — handle + curved blade.
struct GoldenSickle: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        let w = rect.width
        let h = rect.height
        // Handle
        p.move(to: CGPoint(x: w * 0.18, y: h * 0.88))
        p.addLine(to: CGPoint(x: w * 0.42, y: h * 0.55))
        // Blade crescent
        p.addCurve(
            to: CGPoint(x: w * 0.88, y: h * 0.22),
            control1: CGPoint(x: w * 0.55, y: h * 0.28),
            control2: CGPoint(x: w * 0.78, y: h * 0.12)
        )
        p.addCurve(
            to: CGPoint(x: w * 0.48, y: h * 0.48),
            control1: CGPoint(x: w * 0.72, y: h * 0.38),
            control2: CGPoint(x: w * 0.58, y: h * 0.42)
        )
        return p
    }
}

/// Compact orb still used in loading states.
struct NeuralOrb: View {
    var size: CGFloat = 88
    var active: Bool = true

    var body: some View {
        DruidEmblem(size: size, active: active)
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
