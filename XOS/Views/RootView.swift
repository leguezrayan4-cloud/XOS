import SwiftUI

struct RootView: View {
    @EnvironmentObject var s: XOSState

    var body: some View {
        ZStack {
            bgColor.ignoresSafeArea()

            if !s.setupDone {
                SetupView()
                    .transition(.opacity)
            } else if !s.isUnlocked {
                LockView()
                    .transition(.opacity)
            } else if let appID = s.openAppID, let app = xBaseApps.first(where: { $0.id == appID }) {
                // Vue temporaire d'application en attendant l'étape suivante (application par application)
                VStack(spacing: 18) {
                    HStack {
                        Button {
                            withAnimation(.spring(response: 0.36, dampingFraction: 0.86)) {
                                s.goHome()
                            }
                        } label: {
                            Label(s.t("Accueil", "Home"), systemImage: "chevron.left")
                                .font(.subheadline.weight(.medium))
                                .foregroundStyle(s.accentColor)
                        }
                        .buttonStyle(.plain)
                        Spacer()
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 16)

                    Spacer()

                    Image(systemName: app.symbol)
                        .font(.system(size: 52, weight: .light))
                        .foregroundStyle(s.accentColor)
                    Text(s.appName(app))
                        .font(.system(size: 28, weight: .light))

                    if app.id == "system" {
                        HStack(spacing: 12) {
                            Button(s.t("Verrouiller", "Lock")) { s.lock() }
                                .buttonStyle(.borderedProminent)
                                .tint(s.accentColor)
                            Button(s.t("Démarrage", "Setup")) { s.resetSetup() }
                                .buttonStyle(.bordered)
                        }
                        .padding(.top, 8)
                    }

                    Spacer()
                }
                .transition(.scale(scale: 0.96).combined(with: .opacity))
            } else {
                HomeView()
                    .transition(.opacity)
            }
        }
        .animation(.spring(response: 0.42, dampingFraction: 0.86), value: s.setupDone)
        .animation(.spring(response: 0.42, dampingFraction: 0.86), value: s.isUnlocked)
        .animation(.spring(response: 0.38, dampingFraction: 0.88), value: s.openAppID)
        .animation(.easeInOut(duration: 0.28), value: s.isDark)
    }

    private var bgColor: Color {
        s.isDark ? Color(hex: "07080c") : Color(hex: "f4f5f8")
    }
}
