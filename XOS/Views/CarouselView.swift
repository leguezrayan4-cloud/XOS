import SwiftUI

/// Multitâche X-Panorama 3D : anneau concave infini vu de loin.
/// Vitesse de rotation adaptative près du bord de l'écran pour garantir
/// au moins 1 tour complet sans avoir à lever le doigt.
struct CarouselView: View {
    @EnvironmentObject var s: XOSState
    @State private var angle: Double = 0
    @State private var prevX: CGFloat? = nil
    @State private var accumDelta: Double = 0

    var body: some View {
        GeometryReader { geo in
            let n = max(s.recent.count, 1)
            let step = 360.0 / Double(max(n, 4))

            ZStack {
                ForEach(s.recent.indices, id: \.self) { i in
                    let id = s.recent[i]
                    if let app = xApps.first(where: { $0.id == id }) {
                        let rel = shortestWrappedDelta(index: Double(i), center: angle, total: Double(n))
                        let absRel = abs(rel)
                        let deg = rel * min(34.0, step * 0.58)
                        let rad = deg * .pi / 180.0
                        let x = sin(rad) * 280.0
                        let scale = max(0.72, 1.0 - absRel * 0.08)
                        let opacity = absRel > 2.5 ? 0.0 : max(0.28, 1.0 - absRel * 0.24)

                        CarouselCard(
                            app: app,
                            isCenter: absRel < 0.45,
                            dynamic: s.dynamicIcons,
                            accent: s.accentColor,
                            onTap: { tapCard(index: i, id: id, total: n) },
                            onClose: { s.closeCard(id) }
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
        .overlay(alignment: .bottom) {
            HStack(spacing: 12) {
                Button {
                    s.openBrowser()
                } label: {
                    Image(systemName: "square.grid.2x2")
                        .font(.system(size: 15, weight: .semibold))
                        .frame(width: 46, height: 38)
                        .background(.ultraThinMaterial, in: Capsule())
                        .overlay(Capsule().stroke(Color.white.opacity(0.2)))
                }
                .buttonStyle(.plain)

                Button {
                    s.goHome()
                } label: {
                    Image(systemName: "house.fill")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(s.accentOnColor)
                        .frame(width: 52, height: 38)
                        .background(s.accentColor, in: Capsule())
                }
                .buttonStyle(.plain)
            }
            .padding(.bottom, 56)
        }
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

                let basePxPerCard = max(65.0, Double(width) * 0.28)
                let movingLeft = stepDx < 0
                let distToEdge = max(12.0, Double(movingLeft ? currX : (width - currX)))
                let remaining = max(0.25, Double(total) - abs(accumDelta))

                let requiredPerPx = remaining / max(distToEdge * 0.88, 18.0)
                let basePerPx = 1.0 / basePxPerCard
                let proximity = 1.0 - min(1.0, distToEdge / (Double(width) * 0.48))
                let adaptive = max(basePerPx, requiredPerPx * (0.35 + proximity * 0.95))
                let finalRate = min(adaptive, basePerPx * 4.8)

                let delta = Double(-stepDx) * finalRate
                angle += delta
                accumDelta += delta
            }
            .onEnded { _ in
                prevX = nil
                withAnimation(.spring(response: 0.4, dampingFraction: 0.82)) {
                    angle = angle.rounded()
                }
            }
    }

    private func tapCard(index i: Int, id: String, total: Int) {
        let rel = shortestWrappedDelta(index: Double(i), center: angle, total: Double(total))
        if abs(rel) < 0.45 {
            s.openApp(id)
        } else {
            withAnimation(.spring(response: 0.45, dampingFraction: 0.82)) {
                angle += rel
            }
        }
    }
}

struct CarouselCard: View {
    let app: XApp
    let isCenter: Bool
    let dynamic: Bool
    let accent: Color
    let onTap: () -> Void
    let onClose: () -> Void

    @State private var dy: CGFloat = 0

    var body: some View {
        VStack(alignment: .leading) {
            HStack {
                Text(app.name)
                    .font(.system(size: 16, weight: .semibold))
                Spacer()
                Button(action: onClose) {
                    Image(systemName: "xmark")
                        .font(.system(size: 11, weight: .bold))
                        .frame(width: 24, height: 24)
                        .background(Color.white.opacity(0.16), in: Circle())
                }
                .buttonStyle(.plain)
            }

            Spacer()

            Image(systemName: app.symbol)
                .font(.system(size: 56, weight: .light))
                .foregroundStyle(dynamic ? accent : .white)
                .frame(maxWidth: .infinity)

            Spacer()
        }
        .padding(18)
        .frame(width: 176, height: 294)
        .background(
            dynamic
                ? AnyShapeStyle(.ultraThinMaterial)
                : AnyShapeStyle(LinearGradient(colors: app.colors, startPoint: .topLeading, endPoint: .bottomTrailing)),
            in: RoundedRectangle(cornerRadius: 28, style: .continuous)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 28, style: .continuous)
                .stroke(isCenter ? accent : Color.white.opacity(0.22), lineWidth: isCenter ? 2 : 1)
        )
        .shadow(color: isCenter ? accent.opacity(0.32) : .black.opacity(0.55), radius: 22, y: 12)
        .offset(y: dy)
        .opacity(dy < 0 ? max(0, 1 + Double(dy) / 300) : 1)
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
                    if v.translation.height < -110 {
                        withAnimation(.easeIn(duration: 0.2)) { dy = -480 }
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.18) { onClose() }
                    } else {
                        withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) { dy = 0 }
                    }
                }
        )
    }
}
