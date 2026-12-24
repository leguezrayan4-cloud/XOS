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

    private var switcherApps: [XOSAppItem] {
        let lookup = Dictionary(uniqueKeysWithValues: xBaseApps.map { ($0.id, $0) })
        return s.recentApps.compactMap { lookup[$0] }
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
                        withAnimation(.interactiveSpring(response: 0.3, dampingFraction: 0.88)) {
                            s.closePano()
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
                                            if abs(v.translation.height) > abs(v.translation.width) * 1.05 {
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
                                            if dy < -110 || (dy < -40 && predY < -280) {
                                                // Fermeture fluide pilotée par la vélocité (aucun délai figé)
                                                UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                                                withAnimation(.interactiveSpring(response: 0.24, dampingFraction: 0.9)) {
                                                    verticalOffsets[app.id] = -geo.size.height
                                                }
                                                DispatchQueue.main.asyncAfter(deadline: .now() + 0.16) {
                                                    verticalOffsets.removeValue(forKey: app.id)
                                                    s.closeAppCard(app.id)
                                                    if activeIndex >= max(0, s.recentApps.count) {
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
                                            withAnimation(.interactiveSpring(response: 0.32, dampingFraction: 0.86)) {
                                                activeIndex = target
                                                horizontalDrag = 0
                                            }
                                        }
                                    }
                            )
                        }
                    }
                    .frame(width: geo.size.width, height: geo.size.height)
                    .contentShape(Rectangle())
                    .gesture(
                        DragGesture(minimumDistance: 8)
                            .onChanged { v in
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
                                withAnimation(.interactiveSpring(response: 0.32, dampingFraction: 0.86)) {
                                    activeIndex = target
                                    horizontalDrag = 0
                                }
                            }
                    )
                }
            }
        }
        .onAppear {
            activeIndex = 0
            horizontalDrag = 0
            verticalOffsets.removeAll()
            dragAxis = 0
            draggedID = nil
            isOpeningApp = false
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
    @State private var pauseTriggered = false
    @State private var lockTriggered = false
    @State private var pauseWork: DispatchWorkItem?
    @State private var lockWork: DispatchWorkItem?

    /// Déplacement visuel volontairement court et bloqué (max 9 pt) pour ne jamais quitter le coin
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
        XCornerShape()
            .stroke(
                s.accentColor.opacity(pressed ? 1.0 : (s.showPano ? 0.95 : 0.85)),
                style: StrokeStyle(lineWidth: pressed ? 4.4 : 3.6, lineCap: .round, lineJoin: .round)
            )
            .frame(width: 30, height: 30)
            .shadow(color: s.accentColor.opacity(pressed ? 0.65 : 0.25), radius: pressed ? 8 : 3)
            .offset(x: offset.width, y: offset.height)
            .scaleEffect(pressed ? 0.93 : 1.0)
            .frame(width: 56, height: 56, alignment: .bottomTrailing)
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { value in
                        guard isInteractive else { return }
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

                        // Geste iOS : glisser vers le haut et faire une courte pause -> Panorama
                        if s.isUnlocked && dy < -36 && abs(dy) > abs(dx) * 1.1 {
                            if pauseWork == nil && !pauseTriggered && !lockTriggered {
                                let work = DispatchWorkItem {
                                    pauseTriggered = true
                                    UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                                    withAnimation(.interactiveSpring(response: 0.34, dampingFraction: 0.86)) {
                                        s.openPano()
                                    }
                                }
                                pauseWork = work
                                DispatchQueue.main.asyncAfter(deadline: .now() + 0.26, execute: work)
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
                        pauseTriggered = false
                        lockTriggered = false
                        pressed = false
                        dragOffset = .zero
                        withAnimation(.interactiveSpring(response: 0.28, dampingFraction: 0.86)) {
                            s.gestureTracker.cornerDrag = .zero
                        }

                        if alreadyOpenedSwitcher || alreadyLocked { return }
                        handleRelease(dx: dx, dy: dy, predX: predX, predY: predY)
                    }
            )
            .onDisappear {
                cancelPause()
                cancelLock()
                s.gestureTracker.cornerDrag = .zero
            }
            .animation(.interactiveSpring(response: 0.24, dampingFraction: 0.78), value: pressed)
            .animation(.interactiveSpring(response: 0.22, dampingFraction: 0.84), value: dragOffset)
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
        // Écran verrouillé : glisser vers le haut pour déverrouiller
        if !s.isUnlocked {
            if (dy < -28 || predY < -120) && abs(dy) >= abs(dx) * 0.9 {
                UIImpactFeedbackGenerator(style: .light).impactOccurred()
                s.requestUnlock()
            }
            return
        }

        // Glisser rapide vers le haut : retour à l'Accueil (façon iOS)
        // Ignoré juste après l'ouverture d'une app : le geste qui l'a ouverte ne doit pas la fermer
        let justOpened = Date().timeIntervalSince(s.lastAppOpenedAt) < 0.5
        if !justOpened && (dy < -36 || (dy < -16 && predY < -140)) && abs(dy) >= abs(dx) * 1.1 {
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
            withAnimation(.interactiveSpring(response: 0.32, dampingFraction: 0.86)) {
                s.goHome()
            }
        // Glisser gauche/droite : basculer entre les apps récentes (façon iOS)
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
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
            withAnimation(.interactiveSpring(response: 0.32, dampingFraction: 0.86)) {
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

private struct XCornerShape: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        let w = rect.width
        let h = rect.height
        let r: CGFloat = 6
        p.move(to: CGPoint(x: 0, y: h))
        p.addLine(to: CGPoint(x: w - r, y: h))
        p.addQuadCurve(to: CGPoint(x: w, y: h - r), control: CGPoint(x: w, y: h))
        p.addLine(to: CGPoint(x: w, y: 0))
        return p
    }
}
