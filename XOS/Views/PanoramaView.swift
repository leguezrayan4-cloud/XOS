import SwiftUI
import UIKit

/// Sélecteur spatial X-Panorama. Les cartes restent des aperçus statiques :
/// une seule application est affichée par RootView à la fois.
struct PanoramaView: View {
    @EnvironmentObject var s: XOSState
    @State private var angle: Double = 0
    @State private var previousX: CGFloat?
    @State private var previousY: CGFloat?
    @State private var accumulatedDelta: Double = 0
    @State private var speedBoost: Double = 1
    @State private var revealedIDs: Set<String> = []
    @State private var revealWork: [DispatchWorkItem] = []
    @State private var lastDragRate: Double = 0
    @State private var settleWork: DispatchWorkItem?
    @State private var selectedID: String?
    @State private var selectionWork: DispatchWorkItem?

    var body: some View {
        ZStack {
            (s.isDark ? Color(hex: "05070d") : Color(hex: "eef2f8"))
                .ignoresSafeArea()
            RadialGradient(colors: [s.accentColor.opacity(s.isDark ? 0.22 : 0.14), .clear], center: .center, startRadius: 20, endRadius: 360)
                .ignoresSafeArea()

            if s.recentApps.isEmpty {
                VStack(spacing: 14) {
                    Image(systemName: "square.stack.3d.up").font(.system(size: 46, weight: .ultraLight)).foregroundStyle(s.accentColor.opacity(0.85))
                    Text(s.t("Aucune app ouverte", "No open apps")).font(.subheadline.weight(.medium)).foregroundStyle(.secondary)
                }
            } else {
                GeometryReader { geo in
                    let total = s.recentApps.count
                    let vertical = s.panoramaOrientation == .vertical
                    let radius = min(vertical ? geo.size.width * 0.78 : geo.size.height * 0.78, vertical ? 310 : 270)
                    let cardWidth: CGFloat = vertical ? 188 : 164
                    let cardHeight: CGFloat = vertical ? 314 : 276

                    ZStack {
                        ForEach(Array(s.recentApps.enumerated()), id: \.element) { index, id in
                            if let app = xBaseApps.first(where: { $0.id == id }) {
                                let relative = wrappedDelta(index: Double(index), center: angle, total: Double(total))
                                let theta = relative * 2 * Double.pi / Double(max(total, 1))
                                let horizontalPosition = CGFloat(sin(theta)) * radius
                                let verticalPosition = -CGFloat(cos(theta)) * radius * 0.72
                                let depth = (cos(theta) + 1) / 2
                                let scale = 0.72 + depth * 0.28
                                let visible = revealedIDs.contains(id) || !s.panoramaRevealEnabled
                                let depthOpacity = max(0.12, min(1, 0.22 + depth * 0.78))
                                let isSelected = selectedID == id
                                let x = vertical ? horizontalPosition : CGFloat(cos(theta)) * radius * 0.72
                                let y = vertical ? verticalPosition : CGFloat(sin(theta)) * radius * 0.62
                                let yaw = vertical ? -relative * (360.0 / Double(total)) : 0
                                let pitch = vertical ? 0 : relative * (360.0 / Double(total))

                                PanoramaCard(
                                    app: app,
                                    label: s.appName(app),
                                    isCenter: abs(relative) < 0.45,
                                    shape: s.iconShape,
                                    style: s.iconStyle,
                                    accent: s.accentColor,
                                    isDark: s.isDark,
                                    onTap: { openCard(id) }
                                )
                                .frame(width: cardWidth, height: cardHeight)
                                .scaleEffect(scale * (isSelected ? 3.05 : 1))
                                .rotation3DEffect(.degrees(isSelected ? 0 : yaw), axis: (x: 0, y: 1, z: 0), perspective: 0.32)
                                .rotation3DEffect(.degrees(isSelected ? 0 : pitch), axis: (x: 1, y: 0, z: 0), perspective: 0.32)
                                .offset(x: isSelected ? 0 : x, y: isSelected ? 0 : y)
                                .blur(radius: selectedID == nil ? (visible ? max(0, (1 - depth) * 2.8) : 1) : (isSelected ? 0 : 14))
                                .opacity(selectedID == nil ? (visible ? depthOpacity : 0) : (isSelected ? 1 : 0))
                                .allowsHitTesting(visible && selectedID == nil)
                                .zIndex(isSelected ? 1000 : depth * 100 + (visible ? 1 : 0))
                            }
                        }
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .contentShape(Rectangle())
                    .simultaneousGesture(adaptiveRingDrag(width: geo.size.width, height: geo.size.height, total: total))
                }
            }

            if speedBoost > 1.25 {
                VStack {
                    Text(String(format: "×%.1f", speedBoost)).font(.caption.weight(.bold)).monospacedDigit()
                        .foregroundStyle(.white).padding(.horizontal, 12).padding(.vertical, 5)
                        .background(s.accentColor.opacity(0.9), in: Capsule()).padding(.top, 24)
                    Spacer()
                }
                .transition(.scale(scale: 0.8).combined(with: .opacity))
                .zIndex(200)
            }
        }
        .onAppear(perform: preparePanorama)
        .onDisappear(perform: cancelReveal)
        .animation(.easeInOut(duration: 0.16), value: speedBoost > 1.25)
    }

    private func wrappedDelta(index: Double, center: Double, total: Double) -> Double {
        guard total > 0 else { return 0 }
        var delta = (index - center).truncatingRemainder(dividingBy: total)
        if delta < 0 { delta += total }
        if delta > total / 2 { delta -= total }
        return delta
    }

    private func preparePanorama() {
        cancelReveal()
        if let active = s.openAppID, let index = s.recentApps.firstIndex(of: active) { angle = Double(index) }
        else { angle = 0 }
        revealedIDs = s.panoramaRevealEnabled ? [] : Set(s.recentApps)
        guard s.panoramaRevealEnabled else { return }
        let order = revealOrder(for: s.recentApps)
        for (position, id) in order.enumerated() {
            let work = DispatchWorkItem {
                withAnimation(.easeInOut(duration: s.panoramaFadeDuration)) { _ = revealedIDs.insert(id) }
            }
            revealWork.append(work)
            DispatchQueue.main.asyncAfter(deadline: .now() + Double(position) * s.panoramaRevealInterval, execute: work)
        }
    }

    /// L'ordre est construit depuis la position angulaire réelle des cartes.
    private func revealOrder(for ids: [String]) -> [String] {
        let count = ids.count
        guard count > 1 else { return ids }
        if s.panoramaRevealOrder == .random { return ids.shuffled() }
        let topFirst = s.panoramaRevealOrder == .top
        let vertical = s.panoramaOrientation == .vertical
        let positions = ids.enumerated().map { item -> (String, Double, Double) in
            let relative = wrappedDelta(index: Double(item.offset), center: angle, total: Double(count))
            let theta = relative * 2 * Double.pi / Double(count)
            let x = vertical ? sin(theta) : cos(theta)
            let y = vertical ? -cos(theta) : sin(theta)
            return (item.element, x, y)
        }
        // Classement basé sur les coordonnées réelles de l'anneau :
        // haut/bas en mode vertical comme horizontal, et d'abord les cartes
        // les plus proches de l'axe central de chaque demi-anneau.
        let upper = positions.filter { $0.2 < 0 }.sorted { abs($0.1) < abs($1.1) }
        let lower = positions.filter { $0.2 >= 0 }.sorted { abs($0.1) < abs($1.1) }
        var result: [String] = []
        var upperIndex = 0
        var lowerIndex = 0
        var takeUpper = topFirst
        while upperIndex < upper.count || lowerIndex < lower.count {
            if takeUpper, upperIndex < upper.count {
                result.append(upper[upperIndex].0)
                upperIndex += 1
            } else if !takeUpper, lowerIndex < lower.count {
                result.append(lower[lowerIndex].0)
                lowerIndex += 1
            } else if upperIndex < upper.count {
                result.append(upper[upperIndex].0)
                upperIndex += 1
            } else if lowerIndex < lower.count {
                result.append(lower[lowerIndex].0)
                lowerIndex += 1
            }
            takeUpper.toggle()
        }
        return result
    }

    private func cancelReveal() {
        revealWork.forEach { $0.cancel() }
        revealWork.removeAll()
        selectionWork?.cancel()
        selectionWork = nil
        settleWork?.cancel()
        settleWork = nil
        previousX = nil
        previousY = nil
        speedBoost = 1
    }

    /// Conserve le modèle adaptatif historique : distance au bord, déplacement restant,
    /// quantité de cartes, vitesse de base et plafond de 4,8×.
    private func adaptiveRingDrag(width: CGFloat, height: CGFloat, total: Int) -> some Gesture {
        DragGesture(minimumDistance: 8)
            .onChanged { value in
                guard total > 1 else { return }
                let vertical = s.panoramaOrientation == .vertical
                let coordinate = vertical ? value.location.x : value.location.y
                let last = vertical ? previousX : previousY
                if last == nil {
                    settleWork?.cancel()
                    settleWork = nil
                    previousX = vertical ? coordinate : nil
                    previousY = vertical ? nil : coordinate
                    accumulatedDelta = 0
                    lastDragRate = 0
                    return
                }
                let deltaFinger = coordinate - (last ?? coordinate)
                previousX = vertical ? coordinate : nil
                previousY = vertical ? nil : coordinate
                guard deltaFinger != 0 else { return }
                let dimension = Double(vertical ? width : height)
                guard dimension.isFinite, dimension > 1 else { return }
                let basePixelsPerCard = max(64.0, dimension * 0.28)
                let movingTowardStart = deltaFinger < 0
                let distanceToEdge = max(12.0, Double(movingTowardStart ? coordinate : (CGFloat(dimension) - coordinate)))
                let remaining = max(0.25, Double(total) - abs(accumulatedDelta))
                let requiredPerPixel = remaining / max(distanceToEdge * 0.88, 18.0)
                let basePerPixel = 1.0 / basePixelsPerCard
                let proximity = 1.0 - min(1.0, distanceToEdge / (dimension * 0.48))
                let adaptive = max(basePerPixel, requiredPerPixel * (0.35 + proximity * 0.95))
                let finalRate = min(adaptive, basePerPixel * 4.8)
                speedBoost = finalRate / basePerPixel
                lastDragRate = finalRate
                let delta = Double(-deltaFinger) * finalRate
                angle += delta
                accumulatedDelta += delta
            }
            .onEnded { value in
                previousX = nil
                previousY = nil
                speedBoost = 1

                if s.panoramaReleaseMode == .inertia {
                    // Estimation de l'élan à partir de la distance prédite par SwiftUI,
                    // convertie avec le même taux adaptatif que celui du glissement.
                    let isVertical = s.panoramaOrientation == .vertical
                    let extra = isVertical
                        ? value.predictedEndTranslation.width - value.translation.width
                        : value.predictedEndTranslation.height - value.translation.height
                    let momentum = max(-1.8, min(1.8, Double(-extra) * lastDragRate))
                    withAnimation(.easeOut(duration: 0.55)) {
                        angle += momentum
                    }

                    let settle = DispatchWorkItem {
                        guard previousX == nil && previousY == nil else { return }
                        withAnimation(.spring(response: 0.42, dampingFraction: 0.82)) {
                            angle = angle.rounded()
                        }
                        accumulatedDelta = 0
                    }
                    settleWork?.cancel()
                    settleWork = settle
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.56, execute: settle)
                } else {
                    withAnimation(.spring(response: 0.42, dampingFraction: 0.82)) {
                        angle = angle.rounded()
                    }
                    accumulatedDelta = 0
                }
                lastDragRate = 0
            }
    }

    private func openCard(_ id: String) {
        guard selectedID == nil else { return }
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
        withAnimation(.spring(response: 0.58, dampingFraction: 0.88)) { selectedID = id }
        let work = DispatchWorkItem { s.openApp(id) }
        selectionWork = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.58, execute: work)
    }
}

private struct PanoramaCard: View {
    let app: XOSAppItem
    let label: String
    let isCenter: Bool
    let shape: XOSIconShape
    let style: XOSIconStyle
    let accent: Color
    let isDark: Bool
    let onTap: () -> Void

    var body: some View {
        let cardShape = XOSAsymmetricShape(corner: 44, sharp: 8)
        let appC1 = Color(hex: app.c1)
        let appC2 = Color(hex: app.c2)

        ZStack {
            // 1. Verre fumé opaque Style 1 (aucun texte ne traverse)
            cardShape
                .fill(
                    LinearGradient(
                        colors: isDark
                            ? [Color(hex: "1b1e26"), Color(hex: "0b0d12")]
                            : [Color.white, Color(hex: "ebf0f6")],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )

            // 2. Reflet électrique concentré sur le coin bas-droit arrondi
            cardShape
                .fill(
                    RadialGradient(
                        colors: [
                            appC1.opacity(isCenter ? (isDark ? 0.38 : 0.22) : (isDark ? 0.18 : 0.1)),
                            Color.clear
                        ],
                        center: .bottomTrailing,
                        startRadius: 4,
                        endRadius: 165
                    )
                )

            // 3. Contenu épuré de la carte (aucune croix parasite)
            VStack(spacing: 0) {
                HStack(spacing: 8) {
                    RoundedRectangle(cornerRadius: shape == .square ? 4 : 7, style: .continuous)
                        .fill(LinearGradient(colors: [appC1, appC2], startPoint: .topLeading, endPoint: .bottomTrailing))
                        .frame(width: 22, height: 22)
                        .overlay(
                            Image(systemName: app.symbol)
                                .font(.system(size: 11, weight: .semibold))
                                .foregroundStyle(.white)
                        )

                    Text(label)
                        .font(.system(size: 15, weight: .semibold, design: .rounded))
                        .foregroundStyle(isDark ? .white : .black)
                        .lineLimit(1)

                    Spacer()
                }
                .padding(.horizontal, 18)
                .padding(.top, 18)

                Spacer()

                // Icône centrale élevée
                ZStack {
                    let r = shape.radius(for: 76)
                    RoundedRectangle(cornerRadius: r, style: .continuous)
                        .fill(
                            style == .color
                                ? AnyShapeStyle(LinearGradient(colors: [appC1, appC2], startPoint: .topLeading, endPoint: .bottomTrailing))
                                : AnyShapeStyle(accent.opacity(0.24))
                        )
                        .frame(width: 76, height: 76)
                        .shadow(color: appC1.opacity(isCenter ? 0.45 : 0.18), radius: isCenter ? 18 : 8, y: 8)

                    Image(systemName: app.symbol)
                        .font(.system(size: 34, weight: .medium))
                        .foregroundStyle(style == .color ? .white : accent)
                }

                Spacer()

                // Barre d'aperçu minimaliste en bas de carte
                VStack(spacing: 7) {
                    Capsule()
                        .fill((isDark ? Color.white : Color.black).opacity(0.12))
                        .frame(width: 96, height: 6)
                    Capsule()
                        .fill((isDark ? Color.white : Color.black).opacity(0.07))
                        .frame(width: 62, height: 5)
                }
                .padding(.bottom, 22)
            }
        }
        .frame(width: 204, height: 342)
        .overlay(
            cardShape
                .stroke(
                    LinearGradient(
                        colors: isCenter
                            ? [isDark ? Color.white.opacity(0.45) : Color.black.opacity(0.18), isDark ? Color.white.opacity(0.1) : Color.black.opacity(0.06), appC1.opacity(0.9)]
                            : [isDark ? Color.white.opacity(0.18) : Color.black.opacity(0.1), appC1.opacity(0.35)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: isCenter ? 1.6 : 1
                )
        )
        .shadow(
            color: isCenter ? appC1.opacity(isDark ? 0.28 : 0.22) : .black.opacity(isDark ? 0.55 : 0.18),
            radius: isCenter ? 28 : 16,
            y: isCenter ? 16 : 10
        )
        .contentShape(cardShape)
        .onTapGesture(perform: onTap)

    }
}

/// Déclencheur signature XOS : le SEUL bouton qui pilote toutes les pages
/// - Toucher (1 tap) : ouvre / ferme X-Panorama 3D
/// - Double toucher : retour direct à l'Accueil
/// - Glisser vers le haut : ferme l'app active (ou TOUT fermer si X-Panorama est ouvert)
/// - Glisser vers la gauche (ou diagonale) : retour à l'Accueil
/// - Glisser vers la droite : bascule vers l'app précédente
/// - Appui long : verrouille l'écran
struct XCornerTrigger: View {
    @EnvironmentObject var s: XOSState
    var isInteractive: Bool = true
    @State private var pressed = false
    @State private var dragOffset: CGSize = .zero
    @State private var pendingSingleTap: DispatchWorkItem?

    private let doubleTapWindow: TimeInterval = 0.28

    var body: some View {
        ZStack {
            // Identité visuelle originale du Coin X conservée.
            Circle()
                .fill(.ultraThinMaterial)
                .frame(width: 50, height: 50)
                .overlay(
                    Circle()
                        .stroke(
                            s.showPano ? s.accentColor.opacity(0.65) : Color.white.opacity(s.isDark ? 0.18 : 0.4),
                            lineWidth: 1
                        )
                )
                .shadow(color: s.accentColor.opacity(pressed ? 0.5 : 0.25), radius: pressed ? 16 : 8)

            XCornerShape()
                .stroke(
                    s.accentColor,
                    style: StrokeStyle(lineWidth: 3.5, lineCap: .round, lineJoin: .round)
                )
                .frame(width: 22, height: 22)
        }
        .offset(x: dragOffset.width * 0.22, y: dragOffset.height * 0.22)
        .scaleEffect(pressed ? 0.88 : 1.0)
        .frame(width: 58, height: 58)
        .contentShape(Rectangle())
        .onTapGesture(count: 2, perform: handleDoubleTap)
        .onTapGesture(count: 1, perform: scheduleSingleTap)
        .onLongPressGesture(minimumDuration: 0.48, maximumDistance: 12, pressing: { isPressing in
            guard isInteractive else { return }
            pressed = isPressing
            if isPressing {
                cancelPendingTap()
            }
        }, perform: handleLongPress)
        .gesture(
            DragGesture(minimumDistance: 16)
                .onChanged { value in
                    guard isInteractive else { return }
                    cancelPendingTap()
                    pressed = true
                    dragOffset = value.translation
                }
                .onEnded { value in
                    guard isInteractive else { return }
                    let dx = value.translation.width
                    let dy = value.translation.height
                    pressed = false
                    dragOffset = .zero
                    handleSwipe(dx: dx, dy: dy)
                }
        )
        .onDisappear(perform: cancelPendingTap)
        .animation(.spring(response: 0.25, dampingFraction: 0.72), value: pressed)
        .animation(.spring(response: 0.25, dampingFraction: 0.78), value: dragOffset)
    }

    private func scheduleSingleTap() {
        guard isInteractive else { return }
        cancelPendingTap()
        let work = DispatchWorkItem {
            guard isInteractive else { return }
            UIImpactFeedbackGenerator(style: .soft).impactOccurred()
            withAnimation(.spring(response: 0.4, dampingFraction: 0.82)) {
                if s.showPano { s.closePano() } else { s.openPano() }
            }
            pendingSingleTap = nil
        }
        pendingSingleTap = work
        DispatchQueue.main.asyncAfter(deadline: .now() + doubleTapWindow, execute: work)
    }

    private func handleDoubleTap() {
        guard isInteractive else { return }
        cancelPendingTap()
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
        withAnimation(.spring(response: 0.36, dampingFraction: 0.84)) {
            s.goHome()
        }
    }

    private func handleLongPress() {
        guard isInteractive else { return }
        cancelPendingTap()
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        withAnimation(.spring(response: 0.38, dampingFraction: 0.86)) {
            s.lock()
        }
    }

    private func handleSwipe(dx: CGFloat, dy: CGFloat) {
        // Une direction n'est reconnue que si elle dépasse un seuil net et
        // domine l'autre axe : les diagonales ambiguës ne déclenchent rien.
        if dy < -42 && abs(dy) >= abs(dx) * 1.2 {
            UIImpactFeedbackGenerator(style: .medium).impactOccurred()
            withAnimation(.spring(response: 0.38, dampingFraction: 0.84)) {
                if s.showPano {
                    s.closeAllApps()
                } else if let active = s.openAppID {
                    s.closeAppCard(active)
                } else {
                    s.goHome()
                }
            }
        } else if dx < -42 && abs(dx) >= abs(dy) * 1.2 {
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
            withAnimation(.spring(response: 0.36, dampingFraction: 0.84)) {
                s.goHome()
            }
        } else if dx > 42 && abs(dx) >= abs(dy) * 1.2 {
            guard s.recentApps.count >= 2 else { return }
            let currentIndex = s.openAppID.flatMap { s.recentApps.firstIndex(of: $0) }
            let previousIndex = currentIndex.map { ($0 + 1) % s.recentApps.count } ?? 1
            let previousID = s.recentApps[previousIndex]
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
            withAnimation(.spring(response: 0.36, dampingFraction: 0.86)) {
                s.openApp(previousID)
            }
        }
    }

    private func cancelPendingTap() {
        pendingSingleTap?.cancel()
        pendingSingleTap = nil
    }
}

private struct XCornerShape: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        let w = rect.width
        let h = rect.height
        let r: CGFloat = 8
        p.move(to: CGPoint(x: 0, y: h))
        p.addLine(to: CGPoint(x: w - r, y: h))
        p.addQuadCurve(to: CGPoint(x: w, y: h - r), control: CGPoint(x: w, y: h))
        p.addLine(to: CGPoint(x: w, y: 0))
        return p
    }
}
