import SwiftUI

/// Nouveau sélecteur de pages XOS — Concept B ultra-fluide (Style 1 : verre fumé asymétrique)
/// - Carrousel horizontal snapé façon iOS (60/120 fps, DragGesture + inertie)
/// - Vrai aperçu pixel par pixel (capture exacte de l'endroit où tu étais dans l'app)
/// - Taille moyenne : ~60% de la largeur × ~55% de la hauteur (cartes voisines visibles)
/// - Rien au-dessus de la carte : petit badge discret en haut à gauche À L'INTÉRIEUR
struct PanoramaView: View {
    @EnvironmentObject var s: XOSState

    @State private var activeIndex: Int = 0
    @State private var horizontalDrag: CGFloat = 0
    @State private var verticalDrag: CGFloat = 0
    @State private var closingID: String? = nil

    private var switcherApps: [XOSAppItem] {
        let lookup = Dictionary(uniqueKeysWithValues: xBaseApps.map { ($0.id, $0) })
        return s.recentApps.compactMap { lookup[$0] }
    }

    var body: some View {
        GeometryReader { geo in
            let cardW = geo.size.width * 0.60
            let cardH = geo.size.height * 0.55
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
                            let scale = max(0.86, 1.0 - absRel * 0.08)
                            let alpha = max(0.45, 1.0 - Double(absRel) * 0.25)
                            let isCentered = idx == activeIndex
                            let dy = isCentered ? min(0, verticalDrag) : 0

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
                        }
                    }
                    .frame(width: geo.size.width, height: geo.size.height)
                    .contentShape(Rectangle())
                    .gesture(
                        DragGesture(minimumDistance: 6)
                            .onChanged { v in
                                if abs(v.translation.height) > abs(v.translation.width) * 1.15 && v.translation.height < 0 {
                                    verticalDrag = v.translation.height
                                    horizontalDrag = 0
                                } else {
                                    horizontalDrag = v.translation.width
                                    verticalDrag = 0
                                }
                            }
                            .onEnded { v in
                                let maxIdx = max(0, apps.count - 1)
                                if verticalDrag < -105 || (verticalDrag < -40 && v.predictedEndTranslation.height < -240) {
                                    let targetApp = apps[min(activeIndex, maxIdx)]
                                    UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                                    withAnimation(.interactiveSpring(response: 0.28, dampingFraction: 0.85)) {
                                        closingID = targetApp.id
                                    }
                                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
                                        closingID = nil
                                        verticalDrag = 0
                                        s.closeAppCard(targetApp.id)
                                        if activeIndex >= max(0, s.recentApps.count) {
                                            activeIndex = max(0, s.recentApps.count - 1)
                                        }
                                    }
                                } else {
                                    let projected = CGFloat(activeIndex) - (v.predictedEndTranslation.width / max(1, step))
                                    let target = max(0, min(maxIdx, Int(projected.rounded())))
                                    withAnimation(.interactiveSpring(response: 0.32, dampingFraction: 0.86)) {
                                        activeIndex = target
                                        horizontalDrag = 0
                                        verticalDrag = 0
                                    }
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

        ZStack(alignment: .topLeading) {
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
                                .frame(width: 58, height: 58)
                            Image(systemName: app.symbol)
                                .font(.system(size: 26, weight: .semibold))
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

            // Petit badge discret À L'INTÉRIEUR en haut à gauche (Concept B)
            HStack(spacing: 6) {
                Image(systemName: app.symbol)
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(accent)
                Text(label)
                    .font(.system(size: 11, weight: .semibold, design: .rounded))
                    .foregroundStyle(.white)
                    .lineLimit(1)
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .background(Color.black.opacity(0.62), in: Capsule())
            .overlay(Capsule().stroke(Color.white.opacity(0.22), lineWidth: 0.8))
            .padding(.leading, 12)
            .padding(.top, 12)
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

/// Coin X (_|) en traits purs tout en bas à droite — Gestes façon iOS :
/// - Sur l'écran verrouillé : glisser vers le haut déverrouille
/// - Glisser vers le haut rapidement : Accueil
/// - Glisser vers le haut + petite pause (~0.28 s) : ouvre le sélecteur de pages
/// - Glisser gauche / droite : bascule entre les apps récentes
/// - Appui long (sans glisser) : verrouille l'écran
struct XCornerTrigger: View {
    @EnvironmentObject var s: XOSState
    var isInteractive: Bool = true

    @State private var pressed = false
    @State private var dragOffset: CGSize = .zero
    @State private var pauseTriggered = false
    @State private var pauseWork: DispatchWorkItem?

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
            .onLongPressGesture(minimumDuration: 0.55, maximumDistance: 10, pressing: { isPressing in
                guard isInteractive, s.isUnlocked else { return }
                pressed = isPressing
            }, perform: {
                guard isInteractive, s.isUnlocked, !pauseTriggered else { return }
                UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                withAnimation(.interactiveSpring(response: 0.34, dampingFraction: 0.86)) {
                    s.lock()
                }
            })
            .gesture(
                DragGesture(minimumDistance: 10)
                    .onChanged { value in
                        guard isInteractive else { return }
                        pressed = true
                        dragOffset = value.translation

                        let dy = value.translation.height
                        let dx = value.translation.width
                        if s.isUnlocked && dy < -38 && abs(dy) > abs(dx) * 1.1 {
                            if pauseWork == nil && !pauseTriggered {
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
                        cancelPause()
                        pauseTriggered = false
                        pressed = false
                        dragOffset = .zero

                        if alreadyOpenedSwitcher { return }
                        handleRelease(dx: dx, dy: dy)
                    }
            )
            .onDisappear(perform: cancelPause)
            .animation(.interactiveSpring(response: 0.24, dampingFraction: 0.78), value: pressed)
            .animation(.interactiveSpring(response: 0.24, dampingFraction: 0.82), value: dragOffset)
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
