import SwiftUI

/// Nouveau sélecteur de pages XOS — Concept B ultra-fluide (Style 1 : verre fumé asymétrique)
/// - Carrousel horizontal snapé façon iOS (60/120 fps, DragGesture + inertie)
/// - Cartes agrandies (~72% de largeur × ~62% de hauteur)
/// - Nom et icône affichés au-dessus de chaque carte
/// - Glisser vers le haut sur n'importe quelle carte pour la fermer
/// - Conserve l'état du mode édition de l'Accueil
struct PanoramaView: View {
    @EnvironmentObject var s: XOSState

    @State private var activeIndex: Int = 0
    @State private var horizontalDrag: CGFloat = 0
    @State private var verticalDrag: CGFloat = 0
    @State private var verticalDragIndex: Int? = nil
    @State private var closingID: String? = nil

    private var switcherApps: [XOSAppItem] {
        let lookup = Dictionary(uniqueKeysWithValues: xBaseApps.map { ($0.id, $0) })
        return s.recentApps.compactMap { lookup[$0] }
    }

    var body: some View {
        GeometryReader { geo in
            let cardW = geo.size.width * 0.72
            let cardH = geo.size.height * 0.62
            let spacing: CGFloat = 20
            let step = cardW + spacing
            let apps = switcherApps

            ZStack {
                Color.black.opacity(s.isDark ? 0.66 : 0.36)
                    .ignoresSafeArea()
                    .contentShape(Rectangle())
                    .onTapGesture {
                        withAnimation(.interactiveSpring(response: 0.32, dampingFraction: 0.86)) {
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
                            let isClosing = closingID == app.id
                            let scale = max(0.84, 1.0 - absRel * 0.09)
                            let alpha = max(0.45, 1.0 - Double(absRel) * 0.25)
                            let isCentered = idx == activeIndex
                            let dy = verticalDragIndex == idx ? min(0, verticalDrag) : 0

                            SwitcherSnapshotCard(
                                app: app,
                                label: s.appName(app),
                                snapshot: s.appSnapshots[app.id],
                                width: cardW,
                                height: cardH,
                                isDark: s.isDark,
                                accent: s.accentColor
                            )
                            .scaleEffect(isClosing ? 0.84 : scale)
                            .opacity(isClosing ? 0 : alpha)
                            .offset(x: rel * step, y: isClosing ? -geo.size.height : dy)
                            .zIndex(isCentered ? 10 : Double(5 - min(4, Int(absRel))))
                            .onTapGesture {
                                if isCentered {
                                    UIImpactFeedbackGenerator(style: .light).impactOccurred()
                                    withAnimation(.interactiveSpring(response: 0.34, dampingFraction: 0.88)) {
                                        s.openApp(app.id)
                                    }
                                } else {
                                    withAnimation(.interactiveSpring(response: 0.34, dampingFraction: 0.86)) {
                                        activeIndex = idx
                                    }
                                }
                            }
                            .simultaneousGesture(
                                DragGesture(minimumDistance: 8)
                                    .onChanged { v in
                                        if abs(v.translation.height) > abs(v.translation.width) * 1.15 && v.translation.height < 0 {
                                            verticalDragIndex = idx
                                            verticalDrag = v.translation.height
                                            horizontalDrag = 0
                                        }
                                    }
                                    .onEnded { v in
                                        guard verticalDragIndex == idx else { return }
                                        if verticalDrag < -95 || (verticalDrag < -40 && v.predictedEndTranslation.height < -220) {
                                            UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                                            withAnimation(.interactiveSpring(response: 0.28, dampingFraction: 0.85)) {
                                                closingID = app.id
                                            }
                                            DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
                                                closingID = nil
                                                verticalDrag = 0
                                                verticalDragIndex = nil
                                                s.closeAppCard(app.id)
                                                if activeIndex >= max(0, s.recentApps.count) {
                                                    activeIndex = max(0, s.recentApps.count - 1)
                                                }
                                            }
                                        } else {
                                            withAnimation(.interactiveSpring(response: 0.3, dampingFraction: 0.86)) {
                                                verticalDrag = 0
                                                verticalDragIndex = nil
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
                                guard verticalDragIndex == nil else { return }
                                if abs(v.translation.width) >= abs(v.translation.height) {
                                    horizontalDrag = v.translation.width
                                }
                            }
                            .onEnded { v in
                                guard verticalDragIndex == nil else { return }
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
            verticalDrag = 0
            verticalDragIndex = nil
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
            // Icône + nom AU-DESSUS de la carte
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
                                    .frame(width: 62, height: 62)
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
            .shadow(color: accent.opacity(0.22), radius: 16, x: 2, y: 8)
            .shadow(color: Color.black.opacity(0.45), radius: 14, y: 6)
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

    var body: some View {
        XCornerShape()
            .stroke(
                s.accentColor.opacity(pressed ? 1.0 : (s.showPano ? 0.95 : 0.85)),
                style: StrokeStyle(lineWidth: pressed ? 4.2 : 3.4, lineCap: .round, lineJoin: .round)
            )
            .frame(width: 26, height: 26)
            .shadow(color: s.accentColor.opacity(pressed ? 0.65 : 0.25), radius: pressed ? 8 : 3)
            .offset(x: dragOffset.width * 0.2, y: dragOffset.height * 0.2)
            .scaleEffect(pressed ? 0.92 : 1.0)
            .frame(width: 48, height: 48, alignment: .bottomTrailing)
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

                        let dx = value.translation.width
                        let dy = value.translation.height
                        let dist = hypot(dx, dy)

                        // Si le doigt glisse, annuler le verrouillage automatique
                        if dist > 10 {
                            cancelLock()
                        }

                        if s.isUnlocked && dy < -38 && abs(dy) > abs(dx) * 1.1 {
                            if pauseWork == nil && !pauseTriggered && !lockTriggered {
                                let work = DispatchWorkItem {
                                    pauseTriggered = true
                                    UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                                    withAnimation(.interactiveSpring(response: 0.34, dampingFraction: 0.86)) {
                                        s.openPano()
                                    }
                                }
                                pauseWork = work
                                DispatchQueue.main.asyncAfter(deadline: .now() + 0.28, execute: work)
                            }
                        } else {
                            cancelPause()
                        }
                    }
                    .onEnded { value in
                        guard isInteractive else { return }
                        let dx = value.translation.width
                        let dy = value.translation.height
                        let alreadyOpenedSwitcher = pauseTriggered
                        let alreadyLocked = lockTriggered
                        cancelPause()
                        cancelLock()
                        pauseTriggered = false
                        lockTriggered = false
                        pressed = false
                        dragOffset = .zero

                        if alreadyOpenedSwitcher || alreadyLocked { return }
                        handleRelease(dx: dx, dy: dy)
                    }
            )
            .onDisappear {
                cancelPause()
                cancelLock()
            }
            .animation(.interactiveSpring(response: 0.24, dampingFraction: 0.78), value: pressed)
            .animation(.interactiveSpring(response: 0.24, dampingFraction: 0.82), value: dragOffset)
    }

    private func scheduleAutoLock() {
        cancelLock()
        guard s.isUnlocked else { return }
        let work = DispatchWorkItem {
            guard pressed, s.isUnlocked, !pauseTriggered else { return }
            lockTriggered = true
            UIImpactFeedbackGenerator(style: .medium).impactOccurred()
            withAnimation(.interactiveSpring(response: 0.34, dampingFraction: 0.86)) {
                s.lock()
            }
        }
        lockWork = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.0, execute: work)
    }

    private func handleRelease(dx: CGFloat, dy: CGFloat) {
        if !s.isUnlocked {
            if dy < -30 && abs(dy) >= abs(dx) * 0.9 {
                UIImpactFeedbackGenerator(style: .light).impactOccurred()
                s.requestUnlock()
            }
            return
        }

        if dy < -40 && abs(dy) >= abs(dx) * 1.1 {
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
            withAnimation(.interactiveSpring(response: 0.32, dampingFraction: 0.86)) {
                s.goHome()
            }
        } else if abs(dx) > 40 && abs(dx) >= abs(dy) * 1.2 {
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
