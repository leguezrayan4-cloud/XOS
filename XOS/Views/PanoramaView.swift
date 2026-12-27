import SwiftUI

/// Panorama XOS — roue verticale (refonte)
/// - Les cartes tournent comme une roulette, de haut en bas (3 visibles : centre + une de chaque côté)
/// - Le doigt pilote la roue en direct ; au relâchement, elle se cale avec un ressort
/// - Glisser une carte vers le haut (geste rapide) : ferme l'app
/// - Appui sur la carte centrale : ouvre l'app
struct PanoramaView: View {
    @EnvironmentObject var s: XOSState

    /// Position continue de la roue, en nombre de cartes (0 = première carte)
    @State private var wheel: CGFloat = 0
    /// Déplacement horizontal du doigt en cours (fait tourner la roue)
    @State private var dragX: CGFloat = 0
    /// Carte en cours de fermeture (glisse vers le haut)
    @State private var closingID: String? = nil
    @State private var closingOffset: CGFloat = 0
    @State private var emptyWork: DispatchWorkItem? = nil

    private var switcherApps: [XOSAppItem] {
        let lookup = Dictionary(uniqueKeysWithValues: s.allAvailableApps.map { ($0.id, $0) })
        return s.recentApps.compactMap { lookup[$0] }
    }

    var body: some View {
        let apps = switcherApps
        GeometryReader { geo in
            let W = max(1, geo.size.width)
            let H = max(1, geo.size.height)
            let cardW = W * 0.76
            let cardH = min(H * 0.62, cardW * 1.45)
            let step = cardW * 0.62
            let current = wheel - dragX / step          // position effective pendant le geste

            ZStack {
                Color.black.opacity(s.isDark ? 0.18 : 0.06)
                    .ignoresSafeArea()

                if apps.isEmpty {
                    VStack(spacing: 10) {
                        Image(systemName: "square.stack.3d.up.slash")
                            .font(.system(size: 40, weight: .light))
                            .foregroundStyle(s.accentColor)
                        Text(s.t("Aucune app récente", "No recent apps"))
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.secondary)
                    }
                } else {
                    ForEach(Array(apps.enumerated()), id: \.element.id) { i, app in
                        let d = CGFloat(i) - current
                        let dist = abs(d)
                        let isClosing = closingID == app.id
                        if dist < 1.6 || isClosing {
                            SwitcherSnapshotCard(
                                app: app,
                                label: s.appName(app),
                                snapshot: s.appSnapshots[app.id],
                                width: cardW,
                                height: cardH,
                                isDark: s.isDark,
                                accent: s.accentColor
                            )
                            .scaleEffect(1 - 0.14 * min(dist, 1.2))
                            .opacity(isClosing ? 0 : 1 - 0.5 * min(dist, 1.4))
                            .rotation3DEffect(.degrees(Double(d) * -18), axis: (x: 0, y: 1, z: 0), perspective: 0.45)
                            .offset(x: d * step, y: isClosing ? closingOffset : 0)
                            .zIndex(1 - Double(min(dist, 1)))
                            .onTapGesture {
                                if Int(round(current)) == i { s.openApp(app.id) }
                            }
                        }
                    }
                }
            }
            .frame(width: W, height: H)
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 6)
                    .onChanged { v in
                        dragX = v.translation.width
                    }
                    .onEnded { v in
                        let dy = v.translation.height
                        let predY = v.predictedEndTranslation.height
                        let predX = v.predictedEndTranslation.width
                        let centreIdx = Int(round(current))
                        let count = apps.count
                        guard count > 0 else { dragX = 0; return }

                        // Glisser rapide vers le haut sur la carte centrale : fermer l'app
                        if centreIdx >= 0 && centreIdx < count && abs(dy) > abs(v.translation.width) && (dy < -90 || predY < -200) {
                            let id = apps[centreIdx].id
                            closingID = id
                            dragX = 0
                            withAnimation(XOSMotion.shared.panelDismiss) {
                                closingOffset = -H
                            }
                            DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
                                s.closeAppCard(id)
                                closingID = nil
                                closingOffset = 0
                                let newMax = max(0, s.recentApps.count - 1)
                                wheel = min(CGFloat(newMax), max(0, wheel))
                            }
                            return
                        }

                        // Sinon : la roue se cale sur la carte la plus proche, avec un ressort
                        let predicted = wheel - predX / step
                        let target = CGFloat(min(max(0, Int(round(predicted))), max(0, count - 1)))
                        withAnimation(XOSMotion.shared.panelSnap) {
                            wheel = target
                            dragX = 0
                        }
                    }
            )
        }
        .ignoresSafeArea()
        .onAppear {
            // La roue s'ouvre sur l'app en cours
            if let id = s.openAppID, let i = switcherApps.firstIndex(where: { $0.id == id }) {
                wheel = CGFloat(i)
            } else {
                wheel = 0
            }
            scheduleEmptyAutoCloseIfNeeded()
        }
        .onDisappear {
            emptyWork?.cancel()
            emptyWork = nil
        }
    }

    private func scheduleEmptyAutoCloseIfNeeded() {
        emptyWork?.cancel()
        emptyWork = nil
        guard switcherApps.isEmpty else { return }
        let work = DispatchWorkItem {
            if s.showPano && switcherApps.isEmpty {
                s.goHome()
            }
        }
        emptyWork = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.8, execute: work)
    }
}

private struct SwitcherSnapshotCard: View {
    let app: XOSAppItem
    let label: String
    let snapshot: UIImage?
    let width: CGFloat
    let height: CGFloat
    let isDark: Bool
    let accent: Color

    var body: some View {
        let shape = XOSAsymmetricShape(corner: 30, sharp: 6)

        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                ZStack {
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .fill(LinearGradient(colors: [Color(hex: app.c1), Color(hex: app.c2)], startPoint: .topLeading, endPoint: .bottomTrailing))
                        .frame(width: 24, height: 24)
                    Image(systemName: app.symbol)
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(.white)
                }
                Text(label)
                    .font(.system(size: 14, weight: .semibold, design: .rounded))
                    .foregroundStyle(.white)
                    .lineLimit(1)
            }
            .padding(.leading, 4)

            ZStack {
                shape.fill(isDark ? Color(hex: "0b0d12") : Color(hex: "f4f5f8"))

                if let snapshot {
                    Image(uiImage: snapshot)
                        .resizable()
                        .scaledToFill()
                        .frame(width: width, height: height)
                        .clipped()
                        .clipShape(shape)
                } else {
                    ZStack {
                        LinearGradient(
                            colors: isDark
                                ? [Color(hex: "1b1e26"), Color(hex: "0d0f14")]
                                : [Color.white, Color(hex: "edf1f6")],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                        VStack(spacing: 12) {
                            ZStack {
                                RoundedRectangle(cornerRadius: 18, style: .continuous)
                                    .fill(LinearGradient(colors: [Color(hex: app.c1), Color(hex: app.c2)], startPoint: .topLeading, endPoint: .bottomTrailing))
                                    .frame(width: 64, height: 64)
                                Image(systemName: app.symbol)
                                    .font(.system(size: 28, weight: .semibold))
                                    .foregroundStyle(.white)
                            }
                            Text(label)
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(isDark ? .white : .black)
                        }
                    }
                    .frame(width: width, height: height)
                    .clipShape(shape)
                }
            }
            .frame(width: width, height: height)
            .overlay(
                shape.stroke(
                    LinearGradient(
                        colors: [
                            isDark ? Color.white.opacity(0.32) : Color.black.opacity(0.18),
                            Color.white.opacity(0.08),
                            accent.opacity(0.85)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 1.4
                )
            )
            .shadow(color: Color.black.opacity(0.14), radius: 8, y: 2)
        }
    }
}

/// Coin X (_|) en traits purs tout en bas à droite — Gestes façon iOS :
/// - Sur l'écran verrouillé : glisser vers le haut déverrouille
/// - Glisser vers le haut rapidement : Accueil
/// - Glisser vers le haut + petite pause (~0.28 s) : ouvre le sélecteur de pages (conserve le mode édition)
/// - Glisser gauche / droite : bascule entre les apps récentes
/// - Appui long (2,0 s sans bouger) : verrouille AUTOMATIQUEMENT pendant que le doigt est encore appuyé
struct XCornerTrigger: View {
    @EnvironmentObject var s: XOSState
    var isInteractive: Bool = true

    @State private var pressed = false
    @State private var dragOffset: CGSize = .zero
    @State private var lastDragPos: CGSize = .zero
    @State private var enteredDropZone = false
    @State private var barIsActive = true
    @State private var barIdleWork: DispatchWorkItem? = nil

    private func wakeBar() {
        barIsActive = true
        barIdleWork?.cancel()
        let work = DispatchWorkItem {
            barIsActive = false
        }
        barIdleWork = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.8, execute: work)
    }
    @State private var pauseTriggered = false
    @State private var lockTriggered = false
    @State private var pauseWork: DispatchWorkItem?
    @State private var lockWork: DispatchWorkItem?

    /// Déplacement visuel volontairement court et bloqué (max 9 pt) pour ne jamais quitter sa zone
    private var clampedCornerOffset: CGSize {
        let maxDist: CGFloat = 9
        let rawX = dragOffset.width * 0.14
        let rawY = dragOffset.height * 0.14
        let dist = hypot(rawX, rawY)
        guard dist > maxDist, dist > 0 else {
            return CGSize(width: rawX, height: rawY)
        }
        let ratio = maxDist / dist
        return CGSize(width: rawX * ratio, height: rawY * ratio)
    }

    var body: some View {
        let offset = clampedCornerOffset
        let color = s.navBarColor
        XOSNavBarGraphic(
            style: s.navBarStyle,
            notchShape: s.navNotchShape,
            color: color,
            pressed: pressed
        )
        .opacity(pressed ? 0.96 : (barIsActive ? 0.90 : 0.42))
        .shadow(color: color.opacity(pressed ? 0.58 : (barIsActive ? 0.42 : 0.0)), radius: pressed ? 9 : 7, y: 0)
        .scaleEffect(x: pressed ? 1.07 : (barIsActive ? 1.0 : 0.84), y: pressed ? 1.06 : 1.0)
        .offset(
            x: max(-22, min(22, offset.width * 0.42)),
            y: !s.isUnlocked ? max(-22, min(0, dragOffset.height * 0.28)) : max(-26, min(4, offset.height * 0.42))
        )
        .animation(.spring(response: 0.28, dampingFraction: 0.84), value: barIsActive)
        .animation(.interactiveSpring(response: 0.18, dampingFraction: 0.86), value: dragOffset)
        .onAppear { wakeBar() }
        .padding(.bottom, 8)
        .frame(width: 196, height: 42, alignment: .bottom)
        .contentShape(Rectangle())
        .gesture(
            DragGesture(minimumDistance: 0)
                .onChanged { value in
                    guard isInteractive else { return }
                    wakeBar()
                    if !pressed {
                        pressed = true
                        lockTriggered = false
                        scheduleAutoLock()
                    }
                    dragOffset = value.translation
                    if s.isUnlocked && s.openAppID != nil && !s.showPano {
                        s.gestureTracker.cornerDrag = value.translation
                    }

                    let dx = value.translation.width
                    let dy = value.translation.height
                    if hypot(dx, dy) > 10 {
                        cancelLock()
                    }

                    // Retour haptique léger à l'entrée de la zone de dépôt Panorama
                    if s.isUnlocked && s.openAppID != nil && !s.showPano {
                        let nowInZone = dy < -115
                        if nowInZone && !enteredDropZone {
                            enteredDropZone = true
                            XOSHaptics.select()
                        } else if !nowInZone && enteredDropZone {
                            enteredDropZone = false
                        }
                    }

                    // Tolérance confortable aux micro-tremblements du pouce pour ouvrir facilement le gestionnaire de pages
                    let moveStep = hypot(dx - lastDragPos.width, dy - lastDragPos.height)
                    if moveStep > 16 {
                        cancelPause()
                        lastDragPos = value.translation
                    }

                    // Geste iOS : monter un peu et maintenir (~0,18 s) ouvre le menu des pages
                    if s.isUnlocked && dy < -24 && abs(dy) >= abs(dx) * 0.9 && !pauseTriggered && !lockTriggered {
                        if pauseWork == nil {
                            let work = DispatchWorkItem {
                                guard pressed, !lockTriggered else { return }
                                pauseTriggered = true
                                XOSHaptics.medium()
                                withAnimation(.spring(response: 0.28, dampingFraction: 0.95)) {
                                    s.gestureTracker.cornerDrag = .zero
                                    s.openPano()
                                }
                            }
                            pauseWork = work
                            DispatchQueue.main.asyncAfter(deadline: .now() + 0.18, execute: work)
                        }
                    } else {
                        cancelPause()
                    }
                }
                .onEnded { value in
                    guard isInteractive else { return }
                    let dx = value.translation.width
                    let dy = value.translation.height
                    let predX = value.predictedEndTranslation.width
                    let predY = value.predictedEndTranslation.height
                    let alreadyOpenedSwitcher = pauseTriggered
                    let alreadyLocked = lockTriggered
                    cancelPause()
                    cancelLock()
                    let wasInDropZone = enteredDropZone
                    enteredDropZone = false
                    pauseTriggered = false
                    lockTriggered = false
                    pressed = false
                    dragOffset = .zero
                    lastDragPos = .zero
                    withAnimation(.interactiveSpring(response: 0.28, dampingFraction: 0.86)) {
                        s.gestureTracker.cornerDrag = .zero
                    }

                    if alreadyOpenedSwitcher || alreadyLocked { return }
                    // Façon iOS : monter et relâcher (sans maintenir) ferme directement l'app vers l'Accueil
                    _ = wasInDropZone
                    handleRelease(dx: dx, dy: dy, predX: predX, predY: predY)
                }
        )
        .onDisappear {
            cancelPause()
            cancelLock()
            s.gestureTracker.cornerDrag = .zero
        }
        .animation(.interactiveSpring(response: 0.22, dampingFraction: 0.78), value: pressed)
        .animation(.interactiveSpring(response: 0.20, dampingFraction: 0.84), value: dragOffset)
    }

    private func scheduleAutoLock() {
        cancelLock()
        guard s.isUnlocked else { return }
        let work = DispatchWorkItem {
            guard pressed, s.isUnlocked, !pauseTriggered else { return }
            lockTriggered = true
            XOSHaptics.medium()
            XOSHaptics.lockSound()
            withAnimation(.interactiveSpring(response: 0.34, dampingFraction: 0.86)) {
                s.lock()
            }
        }
        lockWork = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.0, execute: work)
    }

    private func handleRelease(dx: CGFloat, dy: CGFloat, predX: CGFloat, predY: CGFloat) {
        if !s.isUnlocked {
            if (dy < -28 || predY < -120) && abs(dy) >= abs(dx) * 0.9 {
                XOSHaptics.light()
                s.requestUnlock()
            }
            return
        }

        if (dy < -36 || (dy < -16 && predY < -140)) && abs(dy) >= abs(dx) * 1.1 {
            if s.openAppID == nil && !s.showPano {
                // Depuis l'écran d'accueil : un simple glissement vers le haut ouvre Panorama
                XOSHaptics.medium()
                withAnimation(.spring(response: 0.28, dampingFraction: 0.94)) {
                    s.openPano()
                }
            } else {
                XOSHaptics.light()
                withAnimation(.spring(response: 0.30, dampingFraction: 0.98)) {
                    s.goHome()
                }
            }
        } else if (abs(dx) > 36 || (abs(dx) > 16 && abs(predX) > 140)) && abs(dx) >= abs(dy) * 1.15 {
            guard !s.recentApps.isEmpty else { return }
            let currentIdx = s.openAppID.flatMap { s.recentApps.firstIndex(of: $0) }
            let nextIdx: Int
            if let idx = currentIdx {
                if dx > 0 {
                    nextIdx = (idx + 1) % s.recentApps.count
                } else {
                    nextIdx = (idx - 1 + s.recentApps.count) % s.recentApps.count
                }
            } else {
                nextIdx = 0
            }
            XOSHaptics.light()
            withAnimation(.interactiveSpring(response: 0.26, dampingFraction: 0.90)) {
                s.openApp(s.recentApps[nextIdx])
            }
        }
    }

    private func cancelPause() {
        pauseWork?.cancel()
        pauseWork = nil
    }

    private func cancelLock() {
        lockWork?.cancel()
        lockWork = nil
    }
}

/// Rendu visuel réutilisable (barre réelle + aperçu dans Réglages)
struct XOSNavBarGraphic: View {
    let style: XOSNavBarStyle
    let notchShape: XOSNavNotchShape
    let color: Color
    var pressed: Bool = false

    var body: some View {
        let h: CGFloat = pressed ? 6.0 : 4.8
        let alpha = pressed ? 1.0 : 0.88

        switch style {
        case .notched:
            HStack(spacing: 8) {
                Capsule()
                    .fill(color.opacity(alpha))
                    .frame(width: 54, height: h)
                notchCenterView(color: color.opacity(pressed ? 1.0 : 0.95), h: h)
                Capsule()
                    .fill(color.opacity(alpha))
                    .frame(width: 54, height: h)
            }
        case .segmented:
            HStack(spacing: 9) {
                Capsule()
                    .fill(color.opacity(alpha * 0.92))
                    .frame(width: 30, height: h)
                Capsule()
                    .fill(color.opacity(alpha))
                    .frame(width: 56, height: h)
                Capsule()
                    .fill(color.opacity(alpha * 0.92))
                    .frame(width: 30, height: h)
            }
        case .arc:
            XOSNavArcShape()
                .stroke(
                    color.opacity(alpha),
                    style: StrokeStyle(lineWidth: h, lineCap: .round, lineJoin: .round)
                )
                .frame(width: 112, height: 14)
        case .ios:
            Capsule()
                .fill(color.opacity(alpha))
                .frame(width: pressed ? 144 : 134, height: pressed ? 5.5 : 5.0)
        }
    }

    @ViewBuilder
    private func notchCenterView(color: Color, h: CGFloat) -> some View {
        switch notchShape {
        case .dot:
            Circle()
                .fill(color)
                .frame(width: h + 2.4, height: h + 2.4)
        case .square:
            RoundedRectangle(cornerRadius: 1.8, style: .continuous)
                .fill(color)
                .frame(width: h + 2.2, height: h + 2.2)
        case .diamond:
            RoundedRectangle(cornerRadius: 1.4, style: .continuous)
                .fill(color)
                .frame(width: h + 2.0, height: h + 2.0)
                .rotationEffect(.degrees(45))
        case .pill:
            Capsule()
                .fill(color)
                .frame(width: 18, height: h)
        case .star:
            Image(systemName: "sparkle")
                .font(.system(size: h + 5.5, weight: .bold))
                .foregroundStyle(color)
        }
    }
}

private struct XOSNavArcShape: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        let w = rect.width
        let h = rect.height
        p.move(to: CGPoint(x: 4, y: 3))
        p.addQuadCurve(
            to: CGPoint(x: w - 4, y: 3),
            control: CGPoint(x: w / 2, y: h + 4)
        )
        return p
    }
}
