import SwiftUI

struct OnboardingView: View {
    @EnvironmentObject private var prefs: PrefsStore
    @State private var step = 0

    var body: some View {
        ZStack {
            MeshBackdrop(intensity: 0.85)

            VStack(spacing: 0) {
                Group {
                    switch step {
                    case 0: welcome
                    case 1: hardFloor
                    default: packs
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)

                Button(step < 2 ? "Continue" : "Enter DruidLoop") {
                    if step < 2 {
                        withAnimation(.easeInOut(duration: 0.25)) { step += 1 }
                    } else {
                        prefs.completeOnboarding()
                    }
                }
                .buttonStyle(PrimaryButtonStyle())
                .padding(.horizontal, 24)
                .padding(.bottom, 28)
            }
        }
    }

    private var welcome: some View {
        VStack(spacing: 24) {
            Spacer()
            DruidEmblem(size: 128)
            Text("DruidLoop")
                .font(.system(size: 36, weight: .bold, design: .rounded))
                .foregroundStyle(DL.ink)
            Text("Your diets. One loop.\nAI that checks food and cooks with you — natively on iPhone.")
                .font(.system(.body, design: .rounded))
                .foregroundStyle(DL.muted)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 32)
            Spacer()
        }
    }

    private var hardFloor: some View {
        VStack(spacing: 20) {
            Spacer()
            Image(systemName: "shield.checkered")
                .font(.system(size: 54))
                .foregroundStyle(DL.accent)
            Text("Always vegetarian")
                .font(.system(.title2, design: .rounded).weight(.semibold))
                .foregroundStyle(DL.ink)
            Text(AppConfig.hardFloorLine)
                .font(.system(.body, design: .rounded))
                .foregroundStyle(DL.muted)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 28)
            Spacer()
        }
    }

    private var packs: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                Text("Choose your diets")
                    .font(.system(.title2, design: .rounded).weight(.semibold))
                    .foregroundStyle(DL.ink)
                    .padding(.top, 24)
                Text("Pick one or many. Change anytime in You.")
                    .font(.caption)
                    .foregroundStyle(DL.muted)
                ForEach(DietPackID.allCases) { pack in
                    Button {
                        prefs.toggle(pack)
                    } label: {
                        HStack(spacing: 14) {
                            Image(systemName: pack.symbol)
                                .foregroundStyle(prefs.selected.contains(pack) ? DL.accent : DL.muted)
                                .frame(width: 28)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(pack.title)
                                    .foregroundStyle(DL.ink)
                                    .font(.headline)
                                Text(pack.subtitle)
                                    .font(.caption)
                                    .foregroundStyle(DL.muted)
                            }
                            Spacer()
                            Image(systemName: prefs.selected.contains(pack) ? "checkmark.circle.fill" : "circle")
                                .foregroundStyle(prefs.selected.contains(pack) ? DL.accent : DL.muted)
                        }
                        .padding(14)
                        .background(RoundedRectangle(cornerRadius: 16).fill(DL.surface))
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(24)
        }
    }
}
