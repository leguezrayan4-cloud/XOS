import SwiftUI

struct RootView: View {
    @EnvironmentObject var s: XOSState

    var body: some View {
        GeometryReader { geo in
            ZStack {
                Wallpaper()

                Group {
                    switch s.screen {
                    case .setup: SetupView()
                    case .lock: LockView()
                    case .home: HomeView()
                    case .pano: CarouselView()
                    case .browser: AppBrowserView()
                    case .app: AppContainerView()
                    }
                }
                .transition(.opacity.combined(with: .scale(scale: 0.96)))

                if s.showCC && s.screen != .setup {
                    ControlCenterView()
                        .transition(.move(edge: .top).combined(with: .opacity))
                }

                // Lampe torche simulée (bord lumineux)
                if s.torchOn {
                    RoundedRectangle(cornerRadius: 40)
                        .stroke(Color.white.opacity(0.55), lineWidth: 16)
                        .blur(radius: 18)
                        .allowsHitTesting(false)
                        .ignoresSafeArea()
                }

                Color.black
                    .opacity((1 - s.brightness) * 0.85)
                    .allowsHitTesting(false)
                    .ignoresSafeArea()
            }
            .contentShape(Rectangle())
            .gesture(navGesture(height: geo.size.height))
        }
        .ignoresSafeArea()
        .animation(.spring(response: 0.44, dampingFraction: 0.86), value: s.screen)
        .animation(.spring(response: 0.38, dampingFraction: 0.9), value: s.showCC)
    }

    private func navGesture(height: CGFloat) -> some Gesture {
        DragGesture(minimumDistance: 24)
            .onEnded { v in
                let dx = v.translation.width
                let dy = v.translation.height
                guard abs(dy) > abs(dx) else { return }
                let startY = v.startLocation.y

                if s.showCC {
                    if dy < -50 { withAnimation { s.showCC = false } }
                    return
                }

                // Glisser depuis le haut droit/centre -> Réglages rapides (style iOS/Android)
                if s.isSetup && s.screen != .setup && s.screen != .lock && startY < 75 && dy > 70 {
                    withAnimation { s.showCC = true }
                    return
                }

                switch s.screen {
                case .home:
                    if startY > height * 0.65 && dy < -75 { s.openPano() }
                case .app:
                    if startY > height - 90 && dy < -70 { s.openPano() }
                case .pano:
                    if dy > 100 { s.goHome() }
                case .browser:
                    if dy > 100 { s.closeBrowser() }
                default:
                    break
                }
            }
    }
}

struct Wallpaper: View {
    @EnvironmentObject var s: XOSState

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [Color(hex: s.theme.bgTop), Color(hex: s.theme.bgBottom)],
                startPoint: .top,
                endPoint: .bottom
            )
            RadialGradient(
                colors: [s.accentColor.opacity(0.26), .clear],
                center: .topLeading,
                startRadius: 0,
                endRadius: 480
            )
            RadialGradient(
                colors: [s.accentColor2.opacity(0.22), .clear],
                center: .bottomTrailing,
                startRadius: 0,
                endRadius: 420
            )
        }
        .scaleEffect(s.screen == .app ? 1.07 : 1)
        .blur(radius: s.screen == .app ? 14 : 0)
        .opacity(s.screen == .app ? 0.55 : 1)
        .animation(.easeInOut(duration: 0.45), value: s.screen)
        .animation(.easeInOut(duration: 0.35), value: s.accent)
        .ignoresSafeArea()
    }
}
