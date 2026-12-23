import SwiftUI
import UIKit

/// Étape 5 de XOS (refonte visuelle et gestuelle) : Multitâche X-Panorama 3D
/// - Aucun bouton parasite (ni Accueil, ni Corbeille, ni croix sur les cartes)
/// - Tout se pilote avec le seul bouton signature "Coin X" en bas à droite
/// - Cartes en verre dépoli opaque avec halo de couleur et profondeur 3D
/// - Glisser une carte vers le haut pour la fermer avec animation
/// - Tap carte latérale = amener devant · Tap carte centrale = ouvrir en grand
struct PanoramaView: View {
    @EnvironmentObject var s: XOSState
    @State private var angle: Double = 0
    @State private var prevX: CGFloat? = nil
    @State private var accumDelta: Double = 0
    @State private var speedBoost: Double = 1.0
    @State private var appeared = false

    var body: some View {
        ZStack {
            // Fond cinématique profond
            ZStack {
                (s.isDark ? Color(hex: "05070d") : Color(hex: "eef2f8"))
                    .ignoresSafeArea()
                RadialGradient(
                    colors: [
                        s.accentColor.opacity(s.isDark ? 0.22 : 0.14),
                        Color.clear
                    ],
                    center: .center,
                    startRadius: 20,
                    endRadius: 360
                )
                .ignoresSafeArea()
            }

            // Indicateur de vitesse discret uniquement lors d'un défilement rapide
            if speedBoost > 1.25 {
                VStack {
                    Text(String(format: "×%.1f", speedBoost))
                        .font(.caption.weight(.bold))
                        .monospacedDigit()
                        .foregroundStyle(.white)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 5)
                        .background(s.accentColor.opacity(0.9), in: Capsule())
                        .padding(.top, 24)
                    Spacer()
                }
                .transition(.scale(scale: 0.8).combined(with: .opacity))
                .zIndex(200)
            }

            // Scène 3D épurée (zéro bouton autour)
            if s.recentApps.isEmpty {
                VStack(spacing: 14) {
                    Image(systemName: "square.stack.3d.up")
                        .font(.system(size: 46, weight: .ultraLight))
                        .foregroundStyle(s.accentColor.opacity(0.85))
                    Text(s.t("Aucune app ouverte", "No open apps"))
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(.secondary)
                }
            } else {
                GeometryReader { geo in
                    let n = max(s.recentApps.count, 1)
                    let step = 360.0 / Double(max(n, 4))

                    ZStack {
                        ForEach(Array(s.recentApps.enumerated()), id: \.element) { i, id in
                            if let app = xBaseApps.first(where: { $0.id == id }) {
                                let rel = shortestWrappedDelta(index: Double(i), center: angle, total: Double(n))
                                let absRel = abs(rel)
                                let deg = rel * min(32.0, step * 0.56)
                                let rad = deg * .pi / 180.0
                                let x = sin(rad) * 290.0
                                let scale = (appeared ? 1.0 : 0.78) * max(0.7, 1.0 - absRel * 0.11)
                                let opacity = (appeared ? 1.0 : 0.0) * (absRel > 2.4 ? 0.0 : max(0.28, 1.0 - absRel * 0.28))
                                let depthBlur = absRel > 0.55 ? min(2.2, absRel * 0.85) : 0

                                PanoramaCard(
                                    app: app,
                                    label: s.appName(app),
                                    isCenter: absRel < 0.45,
                                    shape: s.iconShape,
                                    style: s.iconStyle,
                                    accent: s.accentColor,
                                    isDark: s.isDark,
                                    onTap: { tapCard(index: i, id: id, total: n) },
                                    onClose: {
                                        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                                        withAnimation(.spring(response: 0.4, dampingFraction: 0.84)) {
                                            s.closeAppCard(id)
                                        }
                                    }
                                )
                                .offset(x: x)
                                .scaleEffect(scale)
                                .blur(radius: depthBlur)
                                .rotation3DEffect(.degrees(-deg), axis: (x: 0, y: 1, z: 0), perspective: 0.42)
                                .opacity(opacity)
                                .zIndex(100 - absRel * 12)
                            }
                        }
                    }
                    .frame(width: geo.size.width, height: geo.size.height)
                    .contentShape(Rectangle())
                    .simultaneousGesture(adaptiveRingDrag(width: geo.size.width, total: n))
                }
            }
        }
        .onAppear {
            if let openID = s.openAppID, let idx = s.recentApps.firstIndex(of: openID) {
                angle = Double(idx)
            } else {
                angle = 0
            }
            withAnimation(.spring(response: 0.46, dampingFraction: 0.82)) {
                appeared = true
            }
        }
        .animation(.easeInOut(duration: 0.16), value: speedBoost > 1.25)
    }

    private func shortestWrappedDelta(index: Double, center: Double, total: Double) -> Double {
        var d = (index - center).truncatingRemainder(dividingBy: total)
        if d < 0 { d += total }
        if d > total / 2 { d -= total }
        return d
    }

    private func adaptiveRingDrag(width: CGFloat, total: Int) -> some Gesture {
        DragGesture(minimumDistance: 8)
            .onChanged { v in
                guard total > 1 else { return }
                let currX = v.location.x
                guard let last = prevX else {
                    prevX = currX
                    accumDelta = 0
                    return
                }
                let stepDx = currX - last
                prevX = currX
                guard stepDx != 0 else { return }

                let basePxPerCard = max(64.0, Double(width) * 0.28)
                let movingLeft = stepDx < 0
                let distToEdge = max(12.0, Double(movingLeft ? currX : (width - currX)))
                let remaining = max(0.25, Double(total) - abs(accumDelta))

                let requiredPerPx = remaining / max(distToEdge * 0.88, 18.0)
                let basePerPx = 1.0 / basePxPerCard
                let proximity = 1.0 - min(1.0, distToEdge / (Double(width) * 0.48))
                let adaptive = max(basePerPx, requiredPerPx * (0.35 + proximity * 0.95))
                let finalRate = min(adaptive, basePerPx * 4.8)

                speedBoost = finalRate / basePerPx
                let delta = Double(-stepDx) * finalRate
                angle += delta
                accumDelta += delta
            }
            .onEnded { _ in
                prevX = nil
                speedBoost = 1.0
                withAnimation(.spring(response: 0.42, dampingFraction: 0.8)) {
                    angle = angle.rounded()
                }
            }
    }

    private func tapCard(index i: Int, id: String, total: Int) {
        let rel = shortestWrappedDelta(index: Double(i), center: angle, total: Double(total))
        if abs(rel) < 0.45 {
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
            withAnimation(.spring(response: 0.36, dampingFraction: 0.86)) {
                s.openApp(id)
            }
        } else {
            withAnimation(.spring(response: 0.44, dampingFraction: 0.8)) {
                angle += rel
            }
        }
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
    let onClose: () -> Void

    @State private var dy: CGFloat = 0

    var body: some View {
        let cardCorner: CGFloat = shape == .square ? 18 : 32
        let appC1 = Color(hex: app.c1)
        let appC2 = Color(hex: app.c2)

        ZStack {
            // 1. Fond opaque dégradé (empêche tout texte derrière de traverser)
            RoundedRectangle(cornerRadius: cardCorner, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: isDark
                            ? [Color(hex: "141a2a"), Color(hex: "0b0f18")]
                            : [Color.white, Color(hex: "edf2f9")],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )

            // 2. Halo lumineux aux couleurs de l'app
            RoundedRectangle(cornerRadius: cardCorner, style: .continuous)
                .fill(
                    RadialGradient(
                        colors: [
                            appC1.opacity(isCenter ? (isDark ? 0.34 : 0.22) : (isDark ? 0.18 : 0.1)),
                            Color.clear
                        ],
                        center: .center,
                        startRadius: 10,
                        endRadius: 155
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
            RoundedRectangle(cornerRadius: cardCorner, style: .continuous)
                .stroke(
                    LinearGradient(
                        colors: isCenter
                            ? [Color.white.opacity(isDark ? 0.45 : 0.9), appC1.opacity(0.65), Color.white.opacity(isDark ? 0.12 : 0.35)]
                            : [Color.white.opacity(isDark ? 0.18 : 0.6), Color.clear],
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
        .offset(y: dy)
        .opacity(dy < 0 ? max(0, 1 + Double(dy) / 280) : 1)
        .contentShape(RoundedRectangle(cornerRadius: cardCorner, style: .continuous))
        .onTapGesture(perform: onTap)
        .gesture(
            DragGesture(minimumDistance: 12)
                .onChanged { v in
                    let vert = abs(v.translation.height) > abs(v.translation.width)
                    if vert && v.translation.height < 0 {
                        dy = v.translation.height
                    }
                }
                .onEnded { v in
                    if v.translation.height < -95 {
                        withAnimation(.easeIn(duration: 0.18)) { dy = -520 }
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.17) {
                            onClose()
                        }
                    } else {
                        withAnimation(.spring(response: 0.36, dampingFraction: 0.78)) { dy = 0 }
                    }
                }
        )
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
    @State private var pressed = false
    @State private var dragOffset: CGSize = .zero

    var body: some View {
        ZStack {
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
        .onTapGesture(count: 2) {
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
            withAnimation(.spring(response: 0.36, dampingFraction: 0.84)) {
                s.goHome()
            }
        }
        .onTapGesture(count: 1) {
            UIImpactFeedbackGenerator(style: .soft).impactOccurred()
            withAnimation(.spring(response: 0.4, dampingFraction: 0.82)) {
                if s.showPano {
                    s.closePano()
                } else {
                    s.openPano()
                }
            }
        }
        .onLongPressGesture(minimumDuration: 0.48) {
            UIImpactFeedbackGenerator(style: .medium).impactOccurred()
            withAnimation(.spring(response: 0.38, dampingFraction: 0.86)) {
                s.lock()
            }
        }
        .gesture(
            DragGesture(minimumDistance: 16)
                .onChanged { v in
                    pressed = true
                    dragOffset = v.translation
                }
                .onEnded { v in
                    let dx = v.translation.width
                    let dy = v.translation.height
                    pressed = false
                    dragOffset = .zero

                    if dy < -42 && abs(dy) >= abs(dx) {
                        // Glisser vers le haut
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
                    } else if dx < -38 && abs(dx) > abs(dy) {
                        // Glisser vers la gauche -> Accueil
                        UIImpactFeedbackGenerator(style: .light).impactOccurred()
                        withAnimation(.spring(response: 0.36, dampingFraction: 0.84)) {
                            s.goHome()
                        }
                    } else if dx > 38 && abs(dx) > abs(dy) {
                        // Glisser vers la droite -> app précédente
                        if s.recentApps.count >= 2 {
                            UIImpactFeedbackGenerator(style: .light).impactOccurred()
                            let nextID = s.openAppID == s.recentApps[0] ? s.recentApps[1] : s.recentApps[0]
                            withAnimation(.spring(response: 0.36, dampingFraction: 0.86)) {
                                s.openApp(nextID)
                            }
                        }
                    }
                }
        )
        .animation(.spring(response: 0.25, dampingFraction: 0.72), value: pressed)
        .animation(.spring(response: 0.25, dampingFraction: 0.78), value: dragOffset)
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
