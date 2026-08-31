import SwiftUI

struct OnboardingView: View {
    @EnvironmentObject private var prefs: PrefsStore
    @State private var step = 0

    var body: some View {
        ZStack {
            MeshBackdrop()
            VStack(spacing: 0) {
                TabView(selection: $step) {
                    welcome.tag(0)
                    hardFloor.tag(1)
                    packs.tag(2)
                }
                .tabViewStyle(.page(indexDisplayMode: .always))
                .animation(.spring(), value: step)

                Button(step < 2 ? "Continue" : "Enter DruidLoop") {
                    if step < 2 {
                        withAnimation { step += 1 }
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
        VStack(spacing: 28) {
            Spacer()
            NeuralOrb(size: 120)
            Text("DruidLoop")
                .font(DL.display)
                .foregroundStyle(DL.ink)
            Text("Your diets. One loop.\nAI that checks food and cooks with you — natively on iPhone.")
                .font(DL.body)
                .foregroundStyle(DL.muted)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 32)
            Spacer()
        }
    }

    private var hardFloor: some View {
        VStack(spacing: 24) {
            Spacer()
            Image(systemName: "shield.checkered")
                .font(.system(size: 56))
                .foregroundStyle(DL.accent)
            Text("Always vegetarian")
                .font(DL.title)
                .foregroundStyle(DL.ink)
            Text(AppConfig.hardFloorLine)
                .font(DL.body)
                .foregroundStyle(DL.muted)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 28)
            Spacer()
        }
    }

    private var packs: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text("Choose your diets")
                    .font(DL.title)
                    .foregroundStyle(DL.ink)
                    .padding(.top, 48)
                Text("Pick one or many. You can change these anytime.")
                    .font(DL.caption)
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
                                Text(pack.title).foregroundStyle(DL.ink).font(.headline)
                                Text(pack.subtitle).font(.caption).foregroundStyle(DL.muted)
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
