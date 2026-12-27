import SwiftUI

/// Sélecteur de pages XOS — Concept B refondu façon iOS
/// - Cartes agrandies (~76 % de large × ~68 % de haut)
/// - Gestes 100 % interruptibles pilotés en direct par le doigt (ressort natif + vélocité)
/// - Tu peux monter une carte pour la fermer et la redescendre à mi-course pour annuler
/// - Nom et icône affichés au-dessus de chaque carte
/// - Conserve le mode édition de l'Accueil
struct PanoramaView: View {
    @EnvironmentObject var s: XOSState

    @State private var activeIndex: Int = 0
    @State private var horizontalDrag: CGFloat = 0
    @State private var verticalOffsets: [String: CGFloat] = [:]
    @State private var dragAxis: Int = 0 // 0=libre, 1=horizontal, 2=vertical
    @State private var draggedID: String? = nil
    @State private var isOpeningApp: Bool = false
    @State private var emptyAutoCloseWork: DispatchWorkItem? = nil

    private var switcherApps: [XOSAppItem] {
        let lookup = Dictionary(uniqueKeysWithValues: s.allAvailableApps.map { ($0.id, $0) })
        return s.recentApps.compactMap { lookup[$0] }
    }

    private func scheduleEmptyAutoCloseIfNeeded() {
        emptyAutoCloseWork?.cancel()
        emptyAutoCloseWork = nil
        guard switcherApps.isEmpty else { return }
        let work = DispatchWorkItem {
            if s.showPano && switcherApps.isEmpty {
                withAnimation(.spring(response: 0.30, dampingFraction: 0.98)) {
                    s.goHome()
                }
            }
        }
        emptyAutoCloseWork = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5, execute: work)
    }

    private func cancelEmptyAutoClose() {
        emptyAutoCloseWork?.cancel()
        emptyAutoCloseWork = nil
    }

    var body: some View {
        GeometryReader { geo in
            let cardW = geo.size.width * 0.76
            let cardH = geo.size.height * 0.68
            let spacing: CGFloat = 18
            let step = cardW + spacing
            let apps = switcherApps

            ZStack {
                Color.black.opacity(s.isDark ? 0.08 : 0.03)
                    .ignoresSafeArea()
                    .contentShape(Rectangle())
                    .onTapGesture {
                        XOSHaptics.light()
                        withAnimation(.spring(response: 0.30, dampingFraction: 0.98)) {
                            s.goHome()
                        }
                    }

                if apps.isEmpty {
                    VStack(spacing: 12) {
                        Image(systemName: "square.stack.3d.up")
                            .font(.system(size: 38, weight: .ultraLight))
                            .foregroundStyle(s.accentColor)
                        Text(s.t("Aucune app ouverte", "No open apps"))
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(.white)
                        Text(s.t("Ouvre une app depuis l’Accueil pour la voir ici.", "Open an app from Home to see it here."))
                            .font(.caption)
                            .foregroundStyle(.white.opacity(0.65))
                            .multilineTextAlignment(.center)
                    }
                    .padding(28)
                    .xosCard(isDark: true, accent: s.accentColor, corner: 28, sharp: 6, glowIntensity: 0.8)
                    .padding(.horizontal, 36)
                } else {
                    ZStack {
                        ForEach(Array(apps.enumerated()), id: \.element.id) { idx, app in
                            let rel = CGFloat(idx - activeIndex) + (horizontalDrag / max(1, step))
                            let absRel = abs(rel)
                            let vy = verticalOffsets[app.id] ?? 0
                            let dismissProgress = min(1.0, max(0.0, -vy / (geo.size.height * 0.45)))
                            let scale = max(0.84, 1.0 - absRel * 0.08 - dismissProgress * 0.08)
                            let alpha = max(0.0, (1.0 - Double(absRel) * 0.25) * (1.0 - Double(dismissProgress) * 0.65))
                            let isCentered = idx == activeIndex

                            SwitcherSnapshotCard(
                                app: app,
                                label: s.appName(app),
                                snapshot: s.appSnapshots[app.id],
                                width: cardW,
                                height: cardH,
                                isDark: s.isDark,
                                accent: s.accentColor
                            )
                            .scaleEffect(scale)
                            .opacity(alpha)
                            .offset(x: rel * step, y: vy)
                            .zIndex(draggedID == app.id ? 20 : (isCentered ? 10 : Double(5 - min(4, Int(absRel)))))
                            .onTapGesture {
                                guard !isOpeningApp else { return }
                                if isCentered {
                                    isOpeningApp = true
                                    dragAxis = 0
                                    draggedID = nil
                                    verticalOffsets.removeAll()
                                    UIImpactFeedbackGenerator(style: .light).impactOccurred()
                                    withAnimation(.interactiveSpring(response: 0.32, dampingFraction: 0.88)) {
                                        s.openApp(app.id)
                                    }
                                } else {
                                    withAnimation(.interactiveSpring(response: 0.32, dampingFraction: 0.88)) {
                                        activeIndex = idx
                                    }
                                }
                            }
                            .gesture(
                                DragGesture(minimumDistance: 6, coordinateSpace: .global)
                                    .onChanged { v in
                                        guard !isOpeningApp else { return }
                                        if dragAxis == 0 {
                                            draggedID = app.id
                                            if abs(v.translation.height) >= abs(v.translation.width) * 0.78 {
                                                dragAxis = 2
                                            } else {
                                                dragAxis = 1
                                            }
                                        }
                                        if dragAxis == 2 {
                                            // Déplacement vertical libre vers le haut, résistance élastique vers le bas
                                            let dy = v.translation.height
                                            let mapped = dy < 0 ? dy : dy * 0.22
                                            verticalOffsets[app.id] = mapped
                                        } else if dragAxis == 1 {
                                            horizontalDrag = v.translation.width
                                        }
                                    }
                                    .onEnded { v in
                                        guard !isOpeningApp else { return }
                                        let axis = dragAxis
                                        dragAxis = 0
                                        draggedID = nil

                                        if axis == 2 {
                                            let dy = v.translation.height
                                            let predY = v.predictedEndTranslation.height
                                            if dy < -95 || (dy < -32 && predY < -200) {
                                                // Fermeture immédiate fluide pilotée par la vélocité (sans délai figé)
                                                XOSHaptics.medium()
                                                withAnimation(.interactiveSpring(response: 0.26, dampingFraction: 0.94)) {
                                                    verticalOffsets.removeValue(forKey: app.id)
                                                    s.closeAppCard(app.id)
                                                    if s.recentApps.isEmpty {
                                                        cancelEmptyAutoClose()
                                                        s.goHome()
                                                    } else if activeIndex >= max(0, s.recentApps.count) {
                                                        activeIndex = max(0, s.recentApps.count - 1)
                                                    }
                                                }
                                            } else {
                                                // Annulation interruptible : revient en douceur à sa place
                                                withAnimation(.interactiveSpring(response: 0.34, dampingFraction: 0.82)) {
                                                    verticalOffsets[app.id] = 0
                                                }
                                            }
                                        } else {
                                            let maxIdx = max(0, apps.count - 1)
                                            let projected = CGFloat(activeIndex) - (v.predictedEndTranslation.width / max(1, step))
                                            let target = max(0, min(maxIdx, Int(projected.rounded())))
                                            withAnimation(.interactiveSpring(response: 0.26, dampingFraction: 0.90)) {
                                                activeIndex = target
                                                horizontalDrag = 0
                                            }
                                        }
                                    }
                            )
                        }
                    }
                    .frame(width: geo.size.width, height: geo.size.height)
                    .gesture(
                        DragGesture(minimumDistance: 12)
                            .onChanged { v in
                                guard abs(v.translation.width) > abs(v.translation.height) * 1.1 else { return }
                                guard dragAxis == 0 || dragAxis == 1 else { return }
                                dragAxis = 1
                                horizontalDrag = v.translation.width
                            }
                            .onEnded { v in
                                guard dragAxis == 1 else { return }
                                dragAxis = 0
                                let maxIdx = max(0, apps.count - 1)
                                let projected = CGFloat(activeIndex) - (v.predictedEndTranslation.width / max(1, step))
                                let target = max(0, min(maxIdx, Int(projected.rounded())))
                                withAnimation(.interactiveSpring(response: 0.26, dampingFraction: 0.90)) {
                                    activeIndex = target
                                    horizontalDrag = 0
                                }
                            }
                    )
                }
            }
        }
        .onAppear {
            if let activeID = s.openAppID, let idx = switcherApps.firstIndex(where: { $0.id == activeID }) {
                activeIndex = idx
            } else {
                activeIndex = 0
            }
            horizontalDrag = 0
            verticalOffsets.removeAll()
            dragAxis = 0
            draggedID = nil
            isOpeningApp = false
            scheduleEmptyAutoCloseIfNeeded()
        }
        .onDisappear {
            cancelEmptyAutoClose()
        }
        .onChange(of: s.recentApps.count) { count in
            if count > 0 {
                cancelEmptyAutoClose()
            }
        }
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
