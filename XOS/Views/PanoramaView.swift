import SwiftUI

/// Nouveau sélecteur de pages XOS — Concept B (Style 1 : verre fumé asymétrique)
/// - Pile de cartes plate horizontale (sans anneau 3D)
/// - Taille moyenne : ~60% de la largeur × ~55% de la hauteur (voisines bien visibles)
/// - Vrai aperçu visuel de la page ouverte à l'intérieur de chaque carte
/// - Rien au-dessus de la carte : petit badge discret en haut à gauche À L'INTÉRIEUR
/// - Glisser une carte vers le haut pour fermer l'app, toucher pour l'ouvrir
struct PanoramaView: View {
    @EnvironmentObject var s: XOSState

    @State private var closingID: String? = nil
    @State private var dragOffsets: [String: CGFloat] = [:]

    private var switcherApps: [XOSAppItem] {
        let lookup = Dictionary(uniqueKeysWithValues: xBaseApps.map { ($0.id, $0) })
        let recents = s.recentApps.compactMap { lookup[$0] }
        return recents
    }

    var body: some View {
        GeometryReader { geo in
            let cardW = geo.size.width * 0.60
            let cardH = geo.size.height * 0.55
            let apps = switcherApps

            ZStack {
                // Fond verre fumé discret (toucher le vide ferme le sélecteur)
                Color.black.opacity(s.isDark ? 0.62 : 0.32)
                    .ignoresSafeArea()
                    .contentShape(Rectangle())
                    .onTapGesture {
                        withAnimation(.spring(response: 0.34, dampingFraction: 0.86)) {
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
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 18) {
                            ForEach(apps) { app in
                                let dy = dragOffsets[app.id] ?? 0
                                let isClosing = closingID == app.id
                                SwitcherPreviewCard(
                                    app: app,
                                    label: s.appName(app),
                                    width: cardW,
                                    height: cardH,
                                    fullSize: geo.size,
                                    isDark: s.isDark,
                                    accent: s.accentColor
                                )
                                .offset(y: isClosing ? -geo.size.height : min(0, dy))
                                .opacity(isClosing ? 0 : max(0.35, 1.0 - Double(max(0, -dy) / 280.0)))
                                .scaleEffect(isClosing ? 0.86 : 1.0)
                                .onTapGesture {
                                    UIImpactFeedbackGenerator(style: .light).impactOccurred()
                                    withAnimation(.spring(response: 0.36, dampingFraction: 0.86)) {
                                        s.openApp(app.id)
                                    }
                                }
                                .gesture(
                                    DragGesture(minimumDistance: 12)
                                        .onChanged { v in
                                            guard abs(v.translation.height) > abs(v.translation.width) else { return }
                                            if v.translation.height < 0 {
                                                dragOffsets[app.id] = v.translation.height
                                            }
                                        }
                                        .onEnded { v in
                                            let up = v.translation.height
                                            let pred = v.predictedEndTranslation.height
                                            if up < -105 || pred < -240 {
                                                UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                                                withAnimation(.spring(response: 0.3, dampingFraction: 0.82)) {
                                                    closingID = app.id
                                                }
                                                DispatchQueue.main.asyncAfter(deadline: .now() + 0.22) {
                                                    dragOffsets.removeValue(forKey: app.id)
                                                    closingID = nil
                                                    s.closeAppCard(app.id)
                                                }
                                            } else {
                                                withAnimation(.spring(response: 0.34, dampingFraction: 0.82)) {
                                                    dragOffsets[app.id] = 0
                                                }
                                            }
                                        }
                                )
                            }
                        }
                        .padding(.horizontal, max(24, (geo.size.width - cardW) / 2))
                        .padding(.vertical, 32)
                    }
                }
            }
        }
    }
}

private struct SwitcherPreviewCard: View {
    @EnvironmentObject var s: XOSState
    let app: XOSAppItem
    let label: String
    let width: CGFloat
    let height: CGFloat
    let fullSize: CGSize
    let isDark: Bool
    let accent: Color

    var body: some View {
        let shape = XOSAsymmetricShape(corner: 30, sharp: 6)
        let scale = width / max(1, fullSize.width)

        ZStack(alignment: .topLeading) {
            // 1. Fond opaque assorti au thème
            shape.fill(isDark ? Color(hex: "0b0d12") : Color(hex: "f4f5f8"))

            // 2. Vrai aperçu de la page de l'app (réduit, non interactif)
            liveAppSnapshot
                .frame(width: fullSize.width, height: fullSize.height)
                .scaleEffect(scale, anchor: .top)
                .frame(width: width, height: height, alignment: .top)
                .clipped()
                .allowsHitTesting(false)
                .clipShape(shape)

            // 3. Petit badge discret À L'INTÉRIEUR en haut à gauche (Concept B)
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
        .shadow(color: accent.opacity(0.22), radius: 18, x: 2, y: 10)
        .shadow(color: Color.black.opacity(0.5), radius: 16, y: 8)
    }

    @ViewBuilder
    private var liveAppSnapshot: some View {
        switch app.id {
        case "settings":
            SettingsView()
        case "notes":
            NotesView()
        case "photos":
            PhotosView()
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
        case "xstore":
            XStoreView()
        case "camera":
            // Aperçu propre sans ouvrir de deuxième session AVCaptureSession
            ZStack {
                Color.black
                VStack(spacing: 16) {
                    Image(systemName: "camera.fill")
                        .font(.system(size: 56, weight: .light))
                        .foregroundStyle(accent)
                    Text(label)
                        .font(.title2.weight(.medium))
                        .foregroundStyle(.white)
                }
            }
        case "browser":
            ZStack {
                (isDark ? Color(hex: "0b0d12") : Color(hex: "f4f5f8"))
                VStack(spacing: 16) {
                    Image(systemName: "safari.fill")
                        .font(.system(size: 56, weight: .light))
                        .foregroundStyle(accent)
                    Text(label)
                        .font(.title2.weight(.medium))
                        .foregroundStyle(isDark ? .white : .black)
                }
            }
        default:
            ZStack {
                (isDark ? Color(hex: "0b0d12") : Color(hex: "f4f5f8"))
                Image(systemName: app.symbol)
                    .font(.system(size: 56))
                    .foregroundStyle(accent)
            }
        }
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
                withAnimation(.spring(response: 0.36, dampingFraction: 0.86)) {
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
                                    withAnimation(.spring(response: 0.38, dampingFraction: 0.84)) {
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
            .animation(.spring(response: 0.24, dampingFraction: 0.74), value: pressed)
            .animation(.spring(response: 0.24, dampingFraction: 0.8), value: dragOffset)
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
            // Glissement rapide vers le haut -> Accueil
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
            withAnimation(.spring(response: 0.34, dampingFraction: 0.85)) {
                s.goHome()
            }
        } else if abs(dx) > 40 && abs(dx) >= abs(dy) * 1.2 {
            // Glissement latéral -> bascule entre les apps récentes (façon iOS)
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
            withAnimation(.spring(response: 0.34, dampingFraction: 0.85)) {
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
