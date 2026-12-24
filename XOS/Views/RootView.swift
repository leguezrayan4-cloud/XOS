import SwiftUI
import UIKit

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
        GeometryReader { geo in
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
                            .padding(.top, 26)
                            .opacity(s.openAppID == nil ? 1 : 0.0)
                            .scaleEffect(s.openAppID == nil ? 1.0 : 0.90)
                            .allowsHitTesting(s.openAppID == nil && !s.showPano && !s.showCC && !s.showNC)
                            .zIndex(0)

                        // Apps ouvertes avec animation de zoom depuis l'icône d'origine
                        ForEach(aliveAppIDs, id: \.self) { appID in
                            let isActive = s.openAppID == appID
                            let origin = s.iconFrames[appID]
                            let hasOrigin = origin != nil && (origin?.width ?? 0) > 10
                            let closedScaleX: CGFloat = {
                                guard hasOrigin, let r = origin else { return 0.86 }
                                return max(0.05, r.width / max(1, geo.size.width))
                            }()
                            let closedScaleY: CGFloat = {
                                guard hasOrigin, let r = origin else { return 0.86 }
                                return max(0.05, r.height / max(1, geo.size.height))
                            }()
                            let targetOffset: CGSize = {
                                guard hasOrigin, let r = origin else { return .zero }
                                return CGSize(
                                    width: r.midX - geo.size.width / 2,
                                    height: r.midY - geo.size.height / 2
                                )
                            }()
                            let closedCorner: CGFloat = {
                                guard hasOrigin, let r = origin else { return 36 }
                                let iconR = s.iconShape.radius(for: r.width)
                                return min(180, iconR / max(0.08, min(closedScaleX, closedScaleY)))
                            }()
                            let activeCorner: CGFloat = s.showPano ? 34 : 0

                            appView(for: appID)
                                .padding(.top, 26)
                                .frame(maxWidth: .infinity, maxHeight: .infinity)
                                .background(bgColor.ignoresSafeArea())
                                .clipShape(RoundedRectangle(cornerRadius: isActive ? activeCorner : closedCorner, style: .continuous))
                                .scaleEffect(
                                    x: isActive ? (s.showPano ? 0.93 : 1.0) : closedScaleX,
                                    y: isActive ? (s.showPano ? 0.93 : 1.0) : closedScaleY
                                )
                                .offset(x: isActive ? 0 : targetOffset.width, y: isActive ? 0 : targetOffset.height)
                                .opacity(isActive ? (s.showPano ? 0 : 1) : 0)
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

                        // Overlay X-Panorama (Sélecteur de pages sur fond d'écran flouté)
                        if s.showPano {
                            ZStack {
                                XOSWallpaperBackground(isLockScreen: false)
                                    .blur(radius: 16)
                                    .scaleEffect(1.06)
                                    .ignoresSafeArea()
                                PanoramaView()
                            }
                            .transition(.opacity.combined(with: .scale(scale: 0.97)))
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

                    // Barre de statut XOS personnalisée (remplace la barre iOS cachée)
                    VStack {
                        XOSStatusBar()
                        Spacer()
                    }
                    .allowsHitTesting(false)
                    .zIndex(45)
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
            .coordinateSpace(name: "XOSRootSpace")
        }
        .animation(.spring(response: 0.42, dampingFraction: 0.86), value: s.setupDone)
        .animation(.spring(response: 0.42, dampingFraction: 0.86), value: s.isUnlocked)
        .animation(.spring(response: 0.36, dampingFraction: 0.88), value: s.openAppID)
        .animation(.spring(response: 0.3, dampingFraction: 0.88), value: s.showPano)
        .animation(.spring(response: 0.28, dampingFraction: 0.9), value: s.showCC)
        .animation(.spring(response: 0.28, dampingFraction: 0.9), value: s.showNC)
        .animation(.spring(response: 0.42, dampingFraction: 0.82), value: s.activeBanner?.id)
        .statusBarHidden(true)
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
            CameraView(onClose: { s.goHome() }, showCloseButton: false, onOpenPhotos: { s.openApp("photos") })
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

/// Barre de statut XOS personnalisée (heure à gauche, réseau & batterie à droite)
private struct XOSStatusBar: View {
    @EnvironmentObject var s: XOSState

    var body: some View {
        TimelineView(.everyMinute) { ctx in
            let level = batteryPercent()
            let onDark = s.isDark || s.showPano || s.openAppID == nil
            let fg: Color = onDark ? .white : .black

            HStack(spacing: 8) {
                Text(XOSFormatters.string(ctx.date, format: "HH:mm", localeID: s.language == .fr ? "fr_FR" : "en_US"))
                    .font(.system(size: 13, weight: .semibold, design: .rounded))
                    .monospacedDigit()

                Spacer()

                if s.airplaneOn {
                    Image(systemName: "airplane")
                        .font(.system(size: 11, weight: .semibold))
                } else {
                    if s.fiveGOn {
                        Text("5G")
                            .font(.system(size: 11, weight: .bold, design: .rounded))
                    }
                    if s.wifiOn {
                        Image(systemName: "wifi")
                            .font(.system(size: 11, weight: .semibold))
                    }
                }

                HStack(spacing: 3) {
                    Text("\(level)%")
                        .font(.system(size: 11, weight: .semibold, design: .rounded))
                        .monospacedDigit()
                    Image(systemName: batterySymbol(level))
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(level <= 20 ? Color.red : fg)
                }
            }
            .foregroundStyle(fg.opacity(0.92))
            .padding(.horizontal, 22)
            .padding(.top, 8)
            .frame(height: 28)
        }
    }

    private func batteryPercent() -> Int {
        UIDevice.current.isBatteryMonitoringEnabled = true
        let raw = UIDevice.current.batteryLevel
        if raw < 0 { return 100 }
        return max(0, min(100, Int((raw * 100).rounded())))
    }

    private func batterySymbol(_ level: Int) -> String {
        if UIDevice.current.batteryState == .charging { return "battery.100.bolt" }
        if level >= 80 { return "battery.100" }
        if level >= 55 { return "battery.75" }
        if level >= 30 { return "battery.50" }
        return "battery.25"
    }
}
