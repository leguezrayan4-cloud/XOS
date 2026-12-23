import SwiftUI

struct RootView: View {
    @EnvironmentObject var s: XOSState

    var body: some View {
        ZStack {
            bgColor.ignoresSafeArea()

            if !s.setupDone {
                SetupView()
                    .transition(.opacity)
            } else {
                // Placeholder épuré en attendant l'étape 2 (Écran de verrouillage)
                VStack(spacing: 24) {
                    Spacer()
                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: 52, weight: .light))
                        .foregroundStyle(s.accentColor)
                    Text(s.t("XOS est prêt", "XOS is ready"))
                        .font(.system(size: 26, weight: .light))
                    Button {
                        withAnimation(.easeInOut(duration: 0.35)) {
                            s.resetSetup()
                        }
                    } label: {
                        Text(s.t("Rejouer le démarrage", "Replay setup"))
                            .font(.subheadline.weight(.medium))
                            .padding(.horizontal, 22)
                            .padding(.vertical, 12)
                            .background(s.accentColor.opacity(0.16), in: Capsule())
                            .foregroundStyle(s.accentColor)
                    }
                    .buttonStyle(.plain)
                    Spacer()
                }
                .padding()
                .transition(.opacity)
            }
        }
        .animation(.spring(response: 0.42, dampingFraction: 0.86), value: s.setupDone)
        .animation(.easeInOut(duration: 0.28), value: s.isDark)
    }

    private var bgColor: Color {
        s.isDark ? Color(hex: "07080c") : Color(hex: "f4f5f8")
    }
}
