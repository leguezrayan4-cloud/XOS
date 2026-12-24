import SwiftUI

struct RootView: View {
    @EnvironmentObject var s: XOSState
    @State private var topDragKind: TopDragKind? = nil
    @State private var topDragProgress: CGFloat = 0

    private enum TopDragKind { case nc, cc }

    /// Liste des apps à garder vivantes en mémoire (conserve le scroll, les onglets et les saisies)
    private var aliveAppIDs: [String] {
        var ids = s.recentApps
        if let active = s.openAppID, !ids.contains(active) {
            ids.insert(active, at: 0)
        }
        return ids
    }

    var body: some View {
        ZStack {
            if !s.setupDone || !s.isUnlocked || s.openAppID == nil {
                XOSWallpaperBackground(isLockScreen: !s.isUnlocked)
            } else {
                bgColor.ignoresSafeArea()
            }

            if !s.setupDone {
                SetupView()
                    .transition(.opacity)
            } else if !s.isUnlocked {
                LockView()
                    .transition(.opacity)
            } else {
                ZStack {
                    // Écran d'accueil (toujours prêt derrière les apps ouvertes)
                    HomeView()
                        .opacity(s.openAppID == nil ? 1 : 0)
                        .scaleEffect(s.openAppID == nil ? 1 : 0.94)
                        .allowsHitTesting(s.openAppID == nil && !s.showPano && !s.showCC && !s.showNC)
                        .zIndex(0)

                    // Apps ouvertes conservées en mémoire tant que leur carte n'est pas fermée dans Panorama
                    ForEach(aliveAppIDs, id: \.self) { appID in
                        let isActive = s.openAppID == appID
                        appView(for: appID)
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                            .background(bgColor.ignoresSafeArea())
                            .opacity(isActive ? 1 : 0)
                            .scaleEffect(isActive ? (s.showPano ? 0.93 : 1.0) : 0.92)
                            .allowsHitTesting(isActive && !s.showPano && !s.showCC && !s.showNC)
                            .zIndex(isActive ? 5 : 1)
                    }

                    // Zone de capture haute dédiée (évite un simultaneousGesture plein écran qui ralentit les apps)
                    if !s.showCC && !s.showNC {
                        VStack {
                            HStack(spacing: 0) {
                                Color.clear
                                    .contentShape(Rectangle())
                                    .gesture(topOpenGesture(kind: .nc))
                                Color.clear
                                    .contentShape(Rectangle())
                                    .gesture(topOpenGesture(kind: .cc))
                            }
                            .frame(height: 44)
                            Spacer()
                        }
                        .zIndex(30)
                    }

                    // Overlay X-Panorama (Sélecteur de pages)
                    if s.showPano {
                        PanoramaView()
                            .transition(.opacity.combined(with: .scale(scale: 0.96)))
                            .zIndex(20)
                    }

                    // Centre de notifications
                    if s.showNC || (topDragKind == .nc && topDragProgress > 0.01) {
                        let p: CGFloat = topDragKind == .nc ? topDragProgress : (s.showNC ? 1.0 : 0.0)
                        NotificationCenterView()
                            .scaleEffect(0.94 + 0.06 * p, anchor: .top)
                            .offset(y: (1.0 - p) * -40)
                            .opacity(Double(p))
                            .allowsHitTesting(s.showNC || topDragKind == .nc)
                            .gesture(topCloseGesture(kind: .nc))
                            .transition(.opacity.combined(with: .scale(scale: 0.95, anchor: .top)))
                            .zIndex(38)
                    }

                    // Centre de contrôle
                    if s.showCC || (topDragKind == .cc && topDragProgress > 0.01) {
                        let p: CGFloat = topDragKind == .cc ? topDragProgress : (s.showCC ? 1.0 : 0.0)
                        ControlCenterView()
                            .scaleEffect(0.94 + 0.06 * p, anchor: .topTrailing)
                            .offset(y: (1.0 - p) * -40)
                            .opacity(Double(p))
                            .allowsHitTesting(s.showCC || topDragKind == .cc)
                            .gesture(topCloseGesture(kind: .cc))
                            .transition(.opacity.combined(with: .scale(scale: 0.95, anchor: .topTrailing)))
                            .zIndex(40)
                    }
                }
                .scaleEffect(1.0 - (s.showCC || s.showNC ? 0.03 : Double(topDragProgress) * 0.03))
            }

            // Coin X persistant
            if s.setupDone {
                VStack {
                    Spacer()
                    HStack {
                        Spacer()
                        XCornerTrigger(isInteractive: true)
                            .padding(.trailing, 10)
                            .padding(.bottom, 8)
                    }
                }
                .zIndex(55)
            }

            // Lampe torche simulée (bord lumineux)
            if s.torchOn {
                RoundedRectangle(cornerRadius: 42)
                    .stroke(Color.white.opacity(0.65), lineWidth: 16)
                    .blur(radius: 18)
                    .allowsHitTesting(false)
                    .ignoresSafeArea()
            }

            // Bannière dynamique XOS (animation conservée strictement intacte)
            if let banner = s.activeBanner {
                VStack {
                    XOSDynamicBannerView(
                        banner: banner,
                        onTap: {
                            if let nid = banner.notificationID {
                                s.removeNotification(nid)
                            }
                            s.dismissXOSNotification()
                            if s.isUnlocked {
                                s.openApp(banner.appID)
                            }
                        },
                        onDismiss: {
                            s.dismissXOSNotification()
                        }
                    )
                    Spacer()
                }
                .transition(.move(edge: .top).combined(with: .opacity))
                .zIndex(60)
            }
        }
        .animation(.spring(response: 0.42, dampingFraction: 0.86), value: s.setupDone)
        .animation(.spring(response: 0.42, dampingFraction: 0.86), value: s.isUnlocked)
        .animation(.spring(response: 0.34, dampingFraction: 0.88), value: s.openAppID)
        .animation(.spring(response: 0.3, dampingFraction: 0.88), value: s.showPano)
        .animation(.spring(response: 0.28, dampingFraction: 0.9), value: s.showCC)
        .animation(.spring(response: 0.28, dampingFraction: 0.9), value: s.showNC)
        .animation(.spring(response: 0.42, dampingFraction: 0.82), value: s.activeBanner?.id)
        .persistentSystemOverlays(.hidden)
        .preferredColorScheme(s.isDark ? .dark : .light)
        .environment(\.colorScheme, s.isDark ? .dark : .light)
    }

    private func topOpenGesture(kind: TopDragKind) -> some Gesture {
        DragGesture(minimumDistance: 8)
            .onChanged { v in
                let dy = v.translation.height
                let dx = v.translation.width
                guard dy > 0, abs(dy) > abs(dx) * 0.7 else { return }
                topDragKind = kind
                topDragProgress = min(1.0, max(0.0, dy / 200.0))
            }
            .onEnded { v in
                guard let k = topDragKind else { return }
                let dy = v.translation.height
                let predicted = v.predictedEndTranslation.height
                withAnimation(.spring(response: 0.32, dampingFraction: 0.88)) {
                    if topDragProgress > 0.32 || (dy > 30 && predicted > 190) {
                        if k == .cc { s.showCC = true } else { s.showNC = true }
                    }
                    topDragKind = nil
                    topDragProgress = 0
                }
            }
    }

    private func topCloseGesture(kind: TopDragKind) -> some Gesture {
        DragGesture(minimumDistance: 12)
            .onChanged { v in
                let dy = v.translation.height
                let dx = v.translation.width
                guard dy < 0, abs(dy) > abs(dx) * 0.8 else { return }
                topDragKind = kind
                topDragProgress = min(1.0, max(0.0, 1.0 + dy / 200.0))
            }
            .onEnded { v in
                guard let k = topDragKind else { return }
                let predicted = v.predictedEndTranslation.height
                withAnimation(.spring(response: 0.32, dampingFraction: 0.88)) {
                    if topDragProgress < 0.68 || predicted < -150 {
                        if k == .cc { s.showCC = false } else { s.showNC = false }
                    }
                    topDragKind = nil
                    topDragProgress = 0
                }
            }
    }

    @ViewBuilder
    private func appView(for id: String) -> some View {
        switch id {
        case "settings":
            SettingsView()
        case "camera":
            CameraView(onClose: { s.goHome() }, onOpenPhotos: { s.openApp("photos") })
        case "photos":
            PhotosView()
        case "notes":
            NotesView()
        case "system":
            SystemView()
        case "clock":
            ClockView()
        case "calculator":
            CalculatorView()
        case "xai":
            XAIView()
        case "weather":
            WeatherView()
        case "browser":
            BrowserView()
        case "xstore":
            XStoreView()
        default:
            if let app = xBaseApps.first(where: { $0.id == id }) {
                VStack(spacing: 18) {
                    HStack {
                        Button {
                            withAnimation(.spring(response: 0.34, dampingFraction: 0.88)) {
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
                    Spacer()
                }
            }
        }
    }

    private var bgColor: Color {
        s.isDark ? Color(hex: "07080c") : Color(hex: "f4f5f8")
    }
}
