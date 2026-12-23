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
            } else {
                // Placeholder épuré en attendant l'étape 3 (Écran d'accueil)
                VStack(spacing: 18) {
                    Spacer()
                    Image(systemName: "lock.open.fill")
                        .font(.system(size: 46, weight: .light))
                        .foregroundStyle(s.accentColor)
                    Text(s.t("Déverrouillé", "Unlocked"))
                        .font(.system(size: 26, weight: .light))

                    HStack(spacing: 12) {
                        Button {
                            withAnimation(.spring(response: 0.4, dampingFraction: 0.86)) {
                                s.lock()
                            }
                        } label: {
                            Text(s.t("Verrouiller", "Lock"))
                                .font(.subheadline.weight(.medium))
                                .padding(.horizontal, 22)
                                .padding(.vertical, 12)
                                .background(s.accentColor, in: Capsule())
                                .foregroundStyle(.white)
                        }
                        .buttonStyle(.plain)

                        Button {
                            withAnimation(.easeInOut(duration: 0.35)) {
                                s.resetSetup()
                            }
                        } label: {
                            Text(s.t("Démarrage", "Setup"))
                                .font(.subheadline.weight(.medium))
                                .padding(.horizontal, 22)
                                .padding(.vertical, 12)
                                .background(s.accentColor.opacity(0.16), in: Capsule())
                                .foregroundStyle(s.accentColor)
                        }
                        .buttonStyle(.plain)
                    }
                    Spacer()
                }
                .padding()
                .transition(.opacity)
            }
        }
        .animation(.spring(response: 0.42, dampingFraction: 0.86), value: s.setupDone)
        .animation(.spring(response: 0.42, dampingFraction: 0.86), value: s.isUnlocked)
        .animation(.easeInOut(duration: 0.28), value: s.isDark)
    }

    private var bgColor: Color {
        s.isDark ? Color(hex: "07080c") : Color(hex: "f4f5f8")
    }
}
