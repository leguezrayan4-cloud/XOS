import SwiftUI
import UIKit

struct RootView: View {
    @EnvironmentObject var s: XOSState
    @ObservedObject private var motion = XOSMotion.shared
    @State private var topDragKind: TopDragKind? = nil
    @State private var topDragProgress: CGFloat = 0

    private enum TopDragKind { case nc, cc }

    /// Liste des apps vivantes gérées par XOSProcessManager (illimité tant que l'iPhone a assez de RAM)
    private var aliveAppIDs: [String] {
        var ids = s.processManager.aliveAppIDs
        if let active = s.openAppID, !ids.contains(active) {
            ids.insert(active, at: 0)
        }
        return ids
    }

    /// Léger recul de l'écran quand le centre de notifications ou de contrôle est ouvert
    private var rootRecedeScale: Double {
        1.0 - (s.showCC || s.showNC ? 0.03 : Double(topDragProgress) * 0.03)
    }

    var body: some View {
        GeometryReader { geo in
            ZStack {
                // Le fond d'écran recule avec le contenu : plus de bande visible sur les bords
                if !s.setupDone || !s.isUnlocked || s.openAppID == nil {
                    XOSWallpaperBackground(isLockScreen: !s.isUnlocked)
                        .scaleEffect(rootRecedeScale)
                } else {
                    XOSWallpaperBackground(isLockScreen: false)
                        .blur(radius: 14)
                        .drawingGroup()
                        .scaleEffect(rootRecedeScale)
                }

                if !s.setupDone {
                    SetupView()
                        .transition(.opacity)
                } else if !s.isUnlocked {
                    LockView()
                        .transition(
                            .asymmetric(
                                insertion: .opacity.combined(with: .scale(scale: 1.03)),
                                removal: .move(edge: .top).combined(with: .scale(scale: 1.06)).combined(with: .opacity)
                            )
                        )
                } else {
                    ZStack {
                        // Écran d'accueil (toujours prêt derrière les apps ouvertes)
                        HomeView()
                            .padding(.top, 46)
                            .opacity(s.openAppID == nil ? 1 : 0.0)
                            .scaleEffect(s.openAppID == nil ? 1.0 : 0.92)
                            .transition(.scale(scale: 0.88).combined(with: .opacity))
                            .allowsHitTesting(s.openAppID == nil && !s.showPano && !s.showCC && !s.showNC)
                            .zIndex(0)

                        // Assombrissement progressif de l'Accueil quand une app s'ouvre
                        Color.black
                            .opacity(s.openAppID == nil ? 0.0 : 0.35)
                            .ignoresSafeArea()
                            .allowsHitTesting(false)
                            .zIndex(0.5)

                        // Apps ouvertes avec animation de zoom depuis l'icône d'origine
                        ForEach(aliveAppIDs, id: \.self) { appID in
                            let isActive = s.openAppID == appID
                            let origin = s.lastTappedIconFrames[appID] ?? s.iconFrames[appID]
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

                            LiveAppTransformView(
                                tracker: s.gestureTracker,
                                isActive: isActive,
                                isPanoOpen: s.showPano,
                                closedScaleX: closedScaleX,
                                closedScaleY: closedScaleY,
                                closedOffset: targetOffset,
                                closedCorner: closedCorner,
                                activeCorner: activeCorner,
                                bgColor: bgColor,
                                accentColor: s.accentColor
                            ) {
                                XOSAppSnapshotHost(
                                    appID: appID,
                                    isDark: s.isDark,
                                    bgColor: bgColor,
                                    state: s
                                ) {
                                    appView(for: appID)
                                }
                                .ignoresSafeArea()
                            }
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

                        // Zone de dépôt prédéfinie X-Panorama (visible quand tu montes une page assez haut)
                        if s.openAppID != nil && !s.showPano && s.gestureTracker.cornerDrag.height < -80 {
                            let inZone = s.gestureTracker.cornerDrag.height < -115
                            VStack {
                                HStack(spacing: 8) {
                                    Image(systemName: inZone ? "square.stack.3d.up.fill" : "square.stack.3d.up")
                                        .font(.caption.weight(.bold))
                                    Text(s.t(inZone ? "Relâcher pour ouvrir Panorama" : "Glisse ici pour Panorama", inZone ? "Release for Panorama" : "Drag here for Panorama"))
                                        .font(.caption.weight(.semibold))
                                }
                                .foregroundStyle(inZone ? Color.black.opacity(0.9) : .white)
                                .padding(.horizontal, 16)
                                .padding(.vertical, 9)
                                .background(
                                    XOSAsymmetricShape(corner: 16, sharp: 4)
                                        .fill(inZone ? s.accentColor : Color.black.opacity(0.55))
                                        .overlay(
                                            XOSAsymmetricShape(corner: 16, sharp: 4)
                                                .stroke(s.accentColor.opacity(inZone ? 1.0 : 0.6), lineWidth: inZone ? 1.8 : 1.0)
                                        )
                                )
                                .shadow(color: s.accentColor.opacity(inZone ? 0.55 : 0.2), radius: inZone ? 14 : 6)
                                .scaleEffect(inZone ? 1.05 : 0.96)
                                .padding(.top, 54)
                                Spacer()
                            }
                            .allowsHitTesting(false)
                            .transition(.opacity.combined(with: .scale(scale: 0.94)))
                            .animation(.spring(response: 0.22, dampingFraction: 0.88), value: inZone)
                            .zIndex(18)
                        }

                        // Overlay X-Panorama (Sélecteur de pages sur fond d'écran flouté)
                        if s.showPano {
                            ZStack {
                                XOSWallpaperBackground(isLockScreen: false)
                                    .blur(radius: 26)
                                    .drawingGroup()
                                    .scaleEffect(1.08)
                                    .ignoresSafeArea()
                                PanoramaView()
                            }
                            .transition(.opacity.combined(with: .scale(scale: 0.96)))
                            .zIndex(20)
                        }

                    }
                    .scaleEffect(rootRecedeScale)
                    .modifier(XOSKeyboardLiftModifier(manager: s.keyboard, screenHeight: geo.size.height))

                    // Centre de notifications (hors scaleEffect : couvre 100 % des bords sans bande noire)
                    if s.showNC || (topDragKind == .nc && topDragProgress > 0.01) {
                        let p: CGFloat = topDragKind == .nc ? topDragProgress : (s.showNC ? 1.0 : 0.0)
                        NotificationCenterView()
                            .offset(y: (1.0 - p) * -32)
                            .opacity(Double(p))
                            .ignoresSafeArea()
                            .allowsHitTesting(s.showNC || topDragKind == .nc)
                            .gesture(topCloseGesture(kind: .nc))
                            .transition(.opacity)
                            .zIndex(38)
                    }

                    // Centre de contrôle (hors scaleEffect : couvre 100 % des bords sans bande noire)
                    if s.showCC || (topDragKind == .cc && topDragProgress > 0.01) {
                        let p: CGFloat = topDragKind == .cc ? topDragProgress : (s.showCC ? 1.0 : 0.0)
                        ControlCenterView()
                            .offset(y: -(1.0 - p) * UIScreen.main.bounds.height)
                            .opacity(Double(p))
                            .ignoresSafeArea()
                            .allowsHitTesting(s.showCC || topDragKind == .cc)
                            .gesture(topCloseGesture(kind: .cc))
                            .transition(.opacity)
                            .zIndex(40)
                    }

                    // Barre de statut XOS personnalisée (remplace la barre iOS cachée)
                    VStack(spacing: 6) {
                        XOSStatusBar()
                        if s.activeBanner == nil && s.openAppID != "clock" && !s.showCC && !s.showNC {
                            XOSLiveTimerPill(ticker: s.clockTicker) {
                                XOSHaptics.light()
                                withAnimation(.spring(response: 0.36, dampingFraction: 0.88)) {
                                    s.openApp("clock")
                                }
                            }
                        }
                        Spacer()
                    }
                    .zIndex(45)
                }

                // Coin X persistant
                if s.setupDone {
                    VStack {
                        Spacer()
                        XCornerTrigger(isInteractive: true)
                            .padding(.bottom, s.adaptForIOS ? 12 : 0)
                    }
                    .frame(maxWidth: .infinity)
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

                // Clavier global 100 % XOS (Style A Verre fumé / Style B Néon minimaliste)
                XOSKeyboardOverlayHost(manager: s.keyboard)
                    .zIndex(70)
            }
            .coordinateSpace(name: "XOSRootSpace")
        }
        .ignoresSafeArea()
        .animation(motion.unlock, value: s.setupDone)
        .animation(motion.unlock, value: s.isUnlocked)
        .animation(motion.appTransition, value: s.openAppID)
        .animation(motion.appTransition, value: s.showPano)
        .animation(motion.panel, value: s.showCC)
        .animation(motion.panel, value: s.showNC)
        .animation(motion.panel, value: s.activeBanner?.id)
        .onChange(of: s.showCC) { shown in
            if shown {
                s.processManager.setInactive(s.openAppID)
            } else if s.isUnlocked && !s.showNC && !s.showPano {
                s.processManager.resumeActive(s.openAppID)
            }
        }
        .onChange(of: s.showNC) { shown in
            if shown {
                s.processManager.setInactive(s.openAppID)
            } else if s.isUnlocked && !s.showCC && !s.showPano {
                s.processManager.resumeActive(s.openAppID)
            }
        }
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
                // Centre de notifications : il s'ouvre, puis le même geste continue vers le verrouillage
                if kind == .nc && (s.showNC || dy > 64) {
                    if !s.showNC {
                        withAnimation(motion.panel) { s.showNC = true }
                    }
                    s.ncPullDY = max(0, dy - 64)
                    topDragProgress = 0
                    return
                }
                topDragProgress = min(1.0, max(0.0, dy / (kind == .cc ? 320.0 : 200.0)))
            }
            .onEnded { v in
                guard let k = topDragKind else { return }
                let dy = v.translation.height
                let predicted = v.predictedEndTranslation.height
                // Vitesse normalisée (progression 0→1 par seconde) déduite de predictedEndTranslation,
                // pour que le ressort de relâché prolonge le mouvement du doigt au lieu de repartir à zéro.
                let range: CGFloat = kind == .cc ? 320.0 : 200.0
                let velocity = max(-6, min(6, (predicted - dy) / range / 0.3))
                if k == .nc && s.showNC && dy > 64 {
                    let screenH = max(1, UIScreen.main.bounds.height)
                    let projected = s.ncPullDY + max(0, predicted - dy)
                    topDragKind = nil
                    topDragProgress = 0
                    if projected >= screenH * 0.78 {
                        // Le geste a continué jusqu'en bas : verrouillage, sans relâcher
                        s.ncPullDY = 0
                        s.softLock()
                    } else {
                        // Relâché en route : le centre revient avec le même rebond que les panneaux
                        withAnimation(motion.interactiveSnap(velocity: velocity)) { s.ncPullDY = 0 }
                    }
                    return
                }
                withAnimation(motion.interactiveSnap(velocity: velocity)) {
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
                topDragProgress = min(1.0, max(0.0, 1.0 + dy / (kind == .cc ? 320.0 : 200.0)))
            }
            .onEnded { v in
                guard let k = topDragKind else { return }
                let dy = v.translation.height
                let predicted = v.predictedEndTranslation.height
                let range: CGFloat = kind == .cc ? 320.0 : 200.0
                let velocity = max(-6, min(6, (predicted - dy) / range / 0.3))
                withAnimation(motion.interactiveSnap(velocity: velocity)) {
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
        case "store_music", "store_files", "store_calendar", "store_translate", "store_maps", "store_mail":
            XStoreMiniAppView(appID: id)
        default:
            if let app = s.allAvailableApps.first(where: { $0.id == id }) {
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
            let onDark = s.isDark || s.showPano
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
            .padding(.horizontal, 26)
            .padding(.top, 14)
            .frame(height: 30)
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


/// Animation signature XOS ("carte de verre flottante") pilotée en direct en 2D par le Coin X :
/// - Suivi libre simultané X et Y
/// - Inclinaison 3D douce selon la direction du doigt
/// - Dégradé de coins asymétriques XOS + halo de couleur d'accent
private struct LiveAppTransformView<Content: View>: View {
    @ObservedObject var tracker: XOSGestureTracker
    let isActive: Bool
    let isPanoOpen: Bool
    let closedScaleX: CGFloat
    let closedScaleY: CGFloat
    let closedOffset: CGSize
    let closedCorner: CGFloat
    let activeCorner: CGFloat
    let bgColor: Color
    let accentColor: Color
    @ViewBuilder let content: () -> Content

    @State private var isExpanded: Bool = false

    var body: some View {
        let shown = isActive && isExpanded
        let drag = (shown && !isPanoOpen) ? tracker.cornerDrag : .zero
        let clampedY: CGFloat = drag.height < 0 ? drag.height : drag.height * 0.25
        let dist = hypot(drag.width, clampedY)
        let liftProgress = min(1.0, max(0.0, dist / 240.0))

        let dynamicScale = max(0.50, 1.0 - liftProgress * 0.50)
        let scaleX = shown ? (isPanoOpen ? 0.88 : dynamicScale) : closedScaleX
        let scaleY = shown ? (isPanoOpen ? 0.88 : dynamicScale) : closedScaleY

        let offX = shown ? drag.width * 0.68 : closedOffset.width
        let offY = shown ? clampedY * 0.58 : closedOffset.height

        let corner = shown ? max(activeCorner, liftProgress * 36.0) : closedCorner
        let clipRect = RoundedRectangle(cornerRadius: corner, style: .continuous)

        content()
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(bgColor.ignoresSafeArea())
            .ignoresSafeArea()
            .clipShape(clipRect)
            .overlay(
                clipRect
                    .stroke(accentColor.opacity(Double(liftProgress) * 0.65), lineWidth: 1.5)
                    .opacity(liftProgress > 0.02 ? 1.0 : 0.0)
            )
            .shadow(
                color: accentColor.opacity(Double(liftProgress) * 0.22),
                radius: 12,
                x: 0,
                y: 4
            )
            .scaleEffect(x: scaleX, y: scaleY)
            .offset(x: offX, y: offY)
            .opacity(shown ? (isPanoOpen ? 0 : 1) : 0)
            .onAppear {
                if isActive && !isExpanded {
                    DispatchQueue.main.async {
                        withAnimation(.spring(response: 0.30, dampingFraction: 0.98)) {
                            isExpanded = true
                        }
                    }
                }
            }
            .onChange(of: isActive) { active in
                withAnimation(.spring(response: 0.30, dampingFraction: 0.98)) {
                    isExpanded = active
                }
            }
    }
}

/// Pilule dynamique du minuteur visible en haut tant qu'un décompte est actif (hors app Horloge)
private struct XOSLiveTimerPill: View {
    @EnvironmentObject var s: XOSState
    @ObservedObject var ticker: XOSClockTicker
    let onTap: () -> Void

    var body: some View {
        if ticker.timerRunning && ticker.timerRemainingSeconds > 0 {
            let m = ticker.timerRemainingSeconds / 60
            let sec = ticker.timerRemainingSeconds % 60
            Button(action: onTap) {
                HStack(spacing: 6) {
                    Image(systemName: "timer")
                        .font(.caption2.weight(.bold))
                        .foregroundStyle(s.accentColor)
                    Text(String(format: "%02d:%02d", m, sec))
                        .font(.caption.weight(.bold))
                        .monospacedDigit()
                        .foregroundStyle(s.isDark ? .white : .black)
                }
                .padding(.horizontal, 12)
                .frame(height: 28)
                .xosCard(isDark: s.isDark, accent: s.accentColor, corner: 14, sharp: 4, glowIntensity: 0.9)
            }
            .buttonStyle(.plain)
            .transition(.scale(scale: 0.7).combined(with: .opacity))
        }
    }
}

/// Héberge chaque app dans son propre UIHostingController isolé et vivant en mémoire.
/// La capture s'effectue uniquement sur sa vue locale (jamais sur UIWindow) :
/// - Zéro bordure noire lors du dézoom Coin X
/// - Zéro Coin X ni barre de statut dans l'aperçu
/// - État complet conservé (scroll, onglets, saisies, page ouverte) à la réouverture
private struct XOSAppSnapshotHost<Content: View>: UIViewControllerRepresentable {
    let appID: String
    let isDark: Bool
    let bgColor: Color
    let state: XOSState
    @ViewBuilder let content: () -> Content

    typealias HostedRoot = AnyView

    private func makeHostedRoot() -> HostedRoot {
        AnyView(
            content()
                .padding(.top, 42)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(bgColor.ignoresSafeArea())
                .environmentObject(state)
                .preferredColorScheme(isDark ? .dark : .light)
                .environment(\.colorScheme, isDark ? .dark : .light)
        )
    }

    private var uiBackgroundColor: UIColor {
        isDark
            ? UIColor(red: 7.0 / 255.0, green: 8.0 / 255.0, blue: 12.0 / 255.0, alpha: 1.0)
            : UIColor(red: 244.0 / 255.0, green: 245.0 / 255.0, blue: 248.0 / 255.0, alpha: 1.0)
    }

    func makeUIViewController(context: Context) -> UIHostingController<HostedRoot> {
        let vc = UIHostingController(rootView: makeHostedRoot())
        vc.view.backgroundColor = uiBackgroundColor
        vc.view.clipsToBounds = true
        vc.view.insetsLayoutMarginsFromSafeArea = false
        if #available(iOS 16.4, *) {
            vc.safeAreaRegions = []
        }
        state.registerAppHostView(vc.view, for: appID)
        return vc
    }

    func updateUIViewController(_ uiViewController: UIHostingController<HostedRoot>, context: Context) {
        uiViewController.view.backgroundColor = uiBackgroundColor
        uiViewController.overrideUserInterfaceStyle = isDark ? .dark : .light
        state.registerAppHostView(uiViewController.view, for: appID)
    }

    static func dismantleUIViewController(_ uiViewController: UIHostingController<HostedRoot>, coordinator: ()) {
        // Nettoyage automatique géré via WeakViewBox + closeAppCard/closeAllApps
    }
}


/// Observe directement `XOSKeyboardManager` pour afficher le clavier instantanément au premier tap.
/// Remonte automatiquement l'écran courant uniquement si le champ actif risque d'être masqué par le clavier.
private struct XOSKeyboardLiftModifier: ViewModifier {
    @ObservedObject var manager: XOSKeyboardManager
    @ObservedObject private var motion = XOSMotion.shared
    let screenHeight: CGFloat

    private var liftOffset: CGFloat {
        guard manager.isVisible else { return 0 }
        let keyboardEstimatedHeight: CGFloat = 335
        let keyboardTopY = screenHeight - keyboardEstimatedHeight
        let clearance: CGFloat = 18
        if manager.activeFieldGlobalY > 0 && manager.activeFieldGlobalY + clearance > keyboardTopY {
            return -min(keyboardEstimatedHeight * 0.85, (manager.activeFieldGlobalY + clearance) - keyboardTopY)
        }
        return 0
    }

    func body(content: Content) -> some View {
        content
            .offset(y: liftOffset)
            .animation(motion.micro, value: liftOffset)
    }
}

private struct XOSKeyboardOverlayHost: View {
    @ObservedObject var manager: XOSKeyboardManager
    @ObservedObject private var motion = XOSMotion.shared

    var body: some View {
        ZStack {
            if manager.isVisible {
                Color.black.opacity(0.001)
                    .ignoresSafeArea()
                    .contentShape(Rectangle())
                    .onTapGesture {
                        XOSHaptics.light()
                        manager.dismiss()
                    }

                VStack(spacing: 0) {
                    Spacer(minLength: 0)
                    XOSKeyboardView(manager: manager)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .ignoresSafeArea(edges: .bottom)
                .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .animation(motion.micro, value: manager.isVisible)
    }
}
