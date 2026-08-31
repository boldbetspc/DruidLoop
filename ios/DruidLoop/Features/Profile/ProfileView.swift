import SwiftUI

struct ProfileView: View {
    @EnvironmentObject private var prefs: PrefsStore
    @EnvironmentObject private var auth: AuthStore
    @State private var email = ""
    @State private var password = ""
    @State private var busy = false

    var body: some View {
        ZStack {
            MeshBackdrop(intensity: 0.35)
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    Text("You")
                        .font(DL.display)
                        .foregroundStyle(DL.ink)

                    GlassCard {
                        Text("Diet loop").font(.headline).foregroundStyle(DL.ink)
                        Text("Hard floor always on.").font(.caption).foregroundStyle(DL.muted)
                            .padding(.bottom, 8)
                        ForEach(DietPackID.allCases) { pack in
                            Button { prefs.toggle(pack) } label: {
                                HStack {
                                    Image(systemName: pack.symbol)
                                    Text(pack.title)
                                    Spacer()
                                    Image(systemName: prefs.selected.contains(pack) ? "checkmark.circle.fill" : "circle")
                                        .foregroundStyle(prefs.selected.contains(pack) ? DL.accent : DL.muted)
                                }
                                .foregroundStyle(DL.ink)
                                .padding(.vertical, 6)
                            }
                            .buttonStyle(.plain)
                        }
                    }

                    GlassCard {
                        Text("Account").font(.headline).foregroundStyle(DL.ink)
                        if auth.isSignedIn {
                            Text(auth.email.isEmpty ? "Signed in" : auth.email)
                                .foregroundStyle(DL.muted).font(.subheadline)
                            Button("Sign out") { auth.signOut() }
                                .buttonStyle(SecondaryButtonStyle())
                        } else {
                            TextField("Email", text: $email)
                                .textInputAutocapitalization(.never)
                                .keyboardType(.emailAddress)
                                .padding(12)
                                .background(RoundedRectangle(cornerRadius: 10).fill(DL.surfaceElevated))
                            SecureField("Password", text: $password)
                                .padding(12)
                                .background(RoundedRectangle(cornerRadius: 10).fill(DL.surfaceElevated))
                            HStack {
                                Button("Sign in") {
                                    Task {
                                        busy = true
                                        await auth.signIn(email: email, password: password)
                                        busy = false
                                    }
                                }
                                .buttonStyle(PrimaryButtonStyle(enabled: !busy))
                                Button("Sign up") {
                                    Task {
                                        busy = true
                                        await auth.signUp(email: email, password: password)
                                        busy = false
                                    }
                                }
                                .buttonStyle(SecondaryButtonStyle())
                            }
                        }
                        if let status = auth.statusMessage {
                            Text(status).font(.caption).foregroundStyle(DL.muted)
                        }
                    }

                    GlassCard {
                        Text("Backend")
                            .font(.headline).foregroundStyle(DL.ink)
                        Text("Same Supabase as Eat Sattvic. New DruidLoop tables/functions are additive only.")
                            .font(.caption).foregroundStyle(DL.muted)
                        Text(AppConfig.supabaseURL.host ?? "")
                            .font(.caption2.monospaced())
                            .foregroundStyle(DL.accent)
                    }
                }
                .padding(20)
            }
        }
        .navigationBarTitleDisplayMode(.inline)
    }
}
