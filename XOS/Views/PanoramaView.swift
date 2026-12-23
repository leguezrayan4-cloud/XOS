import SwiftUI

/// Étape 5 de XOS : Multitâche X-Panorama 3D
/// - Anneau 3D concave infini (boucle 360°) vu de loin
/// - Vitesse adaptative près du bord de l'écran (>= 1 tour complet sans lever le doigt)
/// - Glisser une carte vers le haut pour fermer l'appli avec animation
/// - Tap carte latérale = amener devant (sans agrandir) · Tap carte centrale = ouvrir en grand
struct PanoramaView: View {
    @EnvironmentObject var s: XOSState
    @State private var angle: Double = 0
    @State private var prevX: CGFloat? = nil
    @State private var accumDelta: Double = 0
    @State private var speedBoost: Double = 1.0
    @State private var appeared = false

    var body: some View {
        ZStack {
            // Fond sombre / clair flouté
            (s.isDark ? Color.black.opacity(0.72) : Color.white.opacity(0.78))
                .background(.ultraThinMaterial)
                .ignoresSafeArea()

            VStack(spacing: 0) {
                // En-tête minimaliste
                HStack {
                    Text(s.t("X-Panorama", "X-Panorama"))
                        .font(.system(size: 18, weight: .semibold, design: .rounded))
                    Spacer()
                    if speedBoost > 1.15 {
                        Text(String(format: "×%.1f", speedBoost))
                            .font(.caption.weight(.bold))
                            .monospacedDigit()
                            .foregroundStyle(.white)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 4)
                            .background(s.accentColor, in: Capsule())
                            .transition(.scale.combined(with: .opacity))
                    }
                    Button {
                        withAnimation(.spring(response: 0.36, dampingFraction: 0.86)) {
                            s.closePano()
                        }
                    } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 13, weight: .bold))
                            .frame(width: 34, height: 34)
                            .background(Color.primary.opacity(0.1), in: Circle())
                    }
                    .buttonStyle(.plain)
                }
                .padding(.horizontal, 22)
                .padding(.top, 18)

                // Scène 3D
                if s.recentApps.isEmpty {
                    Spacer()
                    VStack(spacing: 12) {
                        Image(systemName: "cube.transparent")
                            .font(.system(size: 44, weight: .ultraLight))
                            .foregroundStyle(s.accentColor.opacity(0.8))
                        Text(s.t("Aucune appli ouverte", "No open apps"))
                            .font(.subheadline)
                            .opacity(0.6)
                    }
                    Spacer()
                } else {
                    GeometryReader { geo in
                        let n = max(s.recentApps.count, 1)
                        let step = 360.0 / Double(max(n, 4))

                        ZStack {
                            ForEach(Array(s.recentApps.enumerated()), id: \.element) { i, id in
                                if let app = xBaseApps.first(where: { $0.id == id }) {
                                    let rel = shortestWrappedDelta(index: Double(i), center: angle, total: Double(n))
                                    let absRel = abs(rel)
                                    let deg = rel * min(34.0, step * 0.58)
                                    let rad = deg * .pi / 180.0
                                    let x = sin(rad) * 285.0
                                    let scale = (appeared ? 1.0 : 0.72) * max(0.72, 1.0 - absRel * 0.08)
                                    let opacity = (appeared ? 1.0 : 0.0) * (absRel > 2.5 ? 0.0 : max(0.3, 1.0 - absRel * 0.24))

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
                                            withAnimation(.spring(response: 0.4, dampingFraction: 0.84)) {
                                                s.closeAppCard(id)
                                            }
                                        }
                                    )
                                    .offset(x: x)
                                    .scaleEffect(scale)
                                    .rotation3DEffect(.degrees(-deg), axis: (x: 0, y: 1, z: 0), perspective: 0.45)
                                    .opacity(opacity)
                                    .zIndex(100 - absRel * 10)
                                }
                            }
                        }
                        .frame(width: geo.size.width, height: geo.size.height)
                        .contentShape(Rectangle())
                        .simultaneousGesture(adaptiveRingDrag(width: geo.size.width, total: n))
                    }
                }

                // Barre inférieure compacte
                HStack(spacing: 12) {
                    Button {
                        withAnimation(.spring(response: 0.36, dampingFraction: 0.86)) {
                            s.goHome()
                        }
                    } label: {
                        Label(s.t("Accueil", "Home"), systemImage: "house.fill")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 22)
                            .frame(height: 44)
                            .background(s.accentColor, in: Capsule())
                    }
                    .buttonStyle(.plain)

                    if !s.recentApps.isEmpty {
                        Button {
                            withAnimation(.spring(response: 0.38, dampingFraction: 0.84)) {
                                s.closeAllApps()
                            }
                        } label: {
                            Image(systemName: "trash")
                                .font(.system(size: 16, weight: .semibold))
                                .frame(width: 44, height: 44)
                                .background(Color.primary.opacity(0.12), in: Circle())
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.bottom, 34)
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
        .animation(.easeInOut(duration: 0.16), value: speedBoost > 1.15)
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
        let cardCorner = shape == .square ? 12.0 : 28.0
        VStack(alignment: .leading) {
            HStack {
                Text(label)
                    .font(.system(size: 15, weight: .semibold))
                    .lineLimit(1)
                Spacer()
                Button(action: onClose) {
                    Image(systemName: "xmark")
                        .font(.system(size: 10, weight: .bold))
                        .frame(width: 24, height: 24)
                        .background(Color.primary.opacity(0.12), in: Circle())
                }
                .buttonStyle(.plain)
            }

            Spacer()

            ZStack {
                let r = shape.radius(for: 68)
                RoundedRectangle(cornerRadius: r, style: .continuous)
                    .fill(
                        style == .color
                            ? AnyShapeStyle(LinearGradient(colors: [Color(hex: app.c1), Color(hex: app.c2)], startPoint: .topLeading, endPoint: .bottomTrailing))
                            : AnyShapeStyle(accent.opacity(0.22))
                    )
                    .frame(width: 68, height: 68)
                Image(systemName: app.symbol)
                    .font(.system(size: 30, weight: .medium))
                    .foregroundStyle(style == .color ? .white : accent)
            }
            .frame(maxWidth: .infinity)

            Spacer()
        }
        .padding(16)
        .frame(width: 174, height: 288)
        .background(
            (isDark ? Color(hex: "101420") : Color.white).opacity(0.92),
            in: RoundedRectangle(cornerRadius: cardCorner, style: .continuous)
        )
        .overlay(
            RoundedRectangle(cornerRadius: cardCorner, style: .continuous)
                .stroke(isCenter ? accent : Color.primary.opacity(0.18), lineWidth: isCenter ? 2.2 : 1)
        )
        .shadow(color: isCenter ? accent.opacity(0.32) : .black.opacity(0.42), radius: 22, y: 12)
        .offset(y: dy)
        .opacity(dy < 0 ? max(0, 1 + Double(dy) / 280) : 1)
        .contentShape(Rectangle())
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
                    if v.translation.height < -100 {
                        withAnimation(.easeIn(duration: 0.18)) { dy = -480 }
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

/// Déclencheur signature XOS : le "Coin X"
/// Un petit angle lumineux discret dans le coin inférieur droit (aucune barre iOS, aucun trio de boutons Android).
/// - Tap simple : ouvre / ferme le X-Panorama 3D
/// - Glisser vers le haut / gauche (ou double-tap) : retour direct à l'accueil
struct XCornerTrigger: View {
    @EnvironmentObject var s: XOSState
    @State private var pressed = false

    var body: some View {
        ZStack {
            // Petit angle L arrondi lumineux aux couleurs du thème
            XCornerShape()
                .stroke(s.accentColor, style: StrokeStyle(lineWidth: 4, lineCap: .round, lineJoin: .round))
                .frame(width: 28, height: 28)
                .shadow(color: s.accentColor.opacity(0.55), radius: pressed ? 12 : 6)
        }
        .frame(width: 56, height: 56)
        .contentShape(Rectangle())
        .scaleEffect(pressed ? 0.86 : 1.0)
        .onTapGesture(count: 2) {
            withAnimation(.spring(response: 0.36, dampingFraction: 0.84)) {
                s.goHome()
            }
        }
        .onTapGesture(count: 1) {
            withAnimation(.spring(response: 0.4, dampingFraction: 0.82)) {
                if s.showPano {
                    s.closePano()
                } else {
                    s.openPano()
                }
            }
        }
        .gesture(
            DragGesture(minimumDistance: 16)
                .onChanged { _ in pressed = true }
                .onEnded { v in
                    pressed = false
                    if v.translation.height < -35 || v.translation.width < -35 {
                        withAnimation(.spring(response: 0.38, dampingFraction: 0.84)) {
                            s.goHome()
                        }
                    }
                }
        )
        .animation(.spring(response: 0.25, dampingFraction: 0.7), value: pressed)
    }
}

private struct XCornerShape: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        let w = rect.width
        let h = rect.height
        let r: CGFloat = 10
        p.move(to: CGPoint(x: 0, y: h))
        p.addLine(to: CGPoint(x: w - r, y: h))
        p.addQuadCurve(to: CGPoint(x: w, y: h - r), control: CGPoint(x: w, y: h))
        p.addLine(to: CGPoint(x: w, y: 0))
        return p
    }
}
