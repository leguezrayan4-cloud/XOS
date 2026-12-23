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
                    case .app: AppContainerView()
                    }
                }
                .transition(.opacity.combined(with: .scale(scale: 0.96)))

                if s.showCC && s.screen != .setup {
                    ControlCenterView()
                        .transition(.move(edge: .top).combined(with: .opacity))
                }

                if s.screen == .home || s.screen == .app || s.screen == .pano {
                    XPill()
                }

                Color.black
                    .opacity((1 - s.brightness) * 0.9)
                    .allowsHitTesting(false)
                    .ignoresSafeArea()
            }
            .contentShape(Rectangle())
            .gesture(navGesture(height: geo.size.height))
            .overlay(alignment: .bottom) { doubleTapZone }
        }
        .ignoresSafeArea()
        .animation(.spring(response: 0.45, dampingFraction: 0.85), value: s.screen)
        .animation(.spring(response: 0.4, dampingFraction: 0.9), value: s.showCC)
    }

    // Un seul geste de navigation, selon la direction et le point de départ
    private func navGesture(height: CGFloat) -> some Gesture {
        DragGesture(minimumDistance: 24)
            .onEnded { v in
                let dx = v.translation.width
                let dy = v.translation.height
                guard abs(dy) > abs(dx) else { return }
                let startY = v.startLocation.y

                // Haut de l'écran vers le bas : verrouillage
                if s.isSetup && s.screen != .setup && s.screen != .lock && startY < 80 && dy > 80 {
                    s.lock()
                    return
                }

                if s.showCC {
                    if dy < -60 { withAnimation { s.showCC = false } }
                    return
                }

                switch s.screen {
                case .home:
                    if startY > height * 0.6 && dy < -80 { s.openPano() }
                case .app:
                    if startY > height - 60 && dy < -80 { s.openPano() }
                    else if startY < height * 0.35 && dy > 80 { s.goHome() }
                case .pano:
                    if dy > 100 { s.goHome() }
                default:
                    break
                }
            }
    }

    // Double tap sur le bas de l'écran : centre de contrôle (accueil uniquement)
    @ViewBuilder
    private var doubleTapZone: some View {
        if s.screen == .home {
            Color.clear
                .frame(height: 140)
                .contentShape(Rectangle())
                .onTapGesture(count: 2) {
                    withAnimation { s.showCC.toggle() }
                }
        }
    }
}

struct Wallpaper: View {
    @EnvironmentObject var s: XOSState

    var body: some View {
        ZStack {
            LinearGradient(colors: [Color(hex: "07080f"), Color(hex: "0b0a1c"), Color(hex: "04060c")],
                           startPoint: .top, endPoint: .bottom)
            RadialGradient(colors: [Color(hex: "1d1654").opacity(0.9), .clear],
                           center: .top, startRadius: 0, endRadius: 500)
            RadialGradient(colors: [Color(hex: "0a3550").opacity(0.8), .clear],
                           center: .bottomTrailing, startRadius: 0, endRadius: 420)
        }
        .scaleEffect(s.screen == .app ? 1.07 : 1)
        .blur(radius: s.screen == .app ? 14 : 0)
        .opacity(s.screen == .app ? 0.55 : 1)
        .animation(.easeInOut(duration: 0.5), value: s.screen)
        .ignoresSafeArea()
    }
}

struct XPill: View {
    var body: some View {
        VStack {
            Spacer()
            Capsule()
                .fill(Color.black)
                .overlay(Capsule().stroke(Color.white.opacity(0.12)))
                .frame(width: 112, height: 30)
                .padding(.bottom, 22)
        }
        .allowsHitTesting(false)
        .ignoresSafeArea()
    }
}
