import SwiftUI

/// Multitâche : anneau 3D des apps ouvertes.
/// Glisser à gauche/droite fait tourner l'anneau, toucher la carte du centre l'ouvre,
/// balayer une carte vers le haut la ferme.
struct CarouselView: View {
    @EnvironmentObject var s: XOSState
    @State private var rotation: Double = 0
    @State private var dragBase: Double? = nil

    var body: some View {
        GeometryReader { geo in
            let n = max(s.recent.count, 1)
            let step = 360.0 / Double(n)

            ZStack {
                ForEach(s.recent.indices, id: \.self) { i in
                    let id = s.recent[i]
                    if let app = xApps.first(where: { $0.id == id }) {
                        let a = Double(i) * step + rotation
                        let rad = a * .pi / 180
                        let k = (cos(rad) + 1) / 2

                        CarouselCard(
                            app: app,
                            onTap: { tapCard(index: i, id: id, step: step, n: n) },
                            onClose: { s.closeCard(id) }
                        )
                        .offset(x: sin(rad) * 230)
                        .scaleEffect(0.7 + 0.3 * k)
                        .rotation3DEffect(.degrees(-sin(rad) * 35), axis: (x: 0, y: 1, z: 0))
                        .opacity(0.35 + 0.65 * k)
                        .zIndex(k * 100)
                    }
                }
            }
            .frame(width: geo.size.width, height: geo.size.height)
            .contentShape(Rectangle())
            .simultaneousGesture(ringDrag(step: step))
        }
        .overlay(alignment: .bottom) {
            Text("Touche la carte du centre · glisse vers le bas pour revenir")
                .font(.caption2)
                .opacity(0.5)
                .padding(.bottom, 60)
                .allowsHitTesting(false)
        }
    }

    private func ringDrag(step: Double) -> some Gesture {
        DragGesture(minimumDistance: 8)
            .onChanged { v in
                if dragBase == nil { dragBase = rotation }
                rotation = (dragBase ?? 0) + Double(v.translation.width) * 0.4
            }
            .onEnded { v in
                dragBase = nil
                let flick = Double(v.predictedEndTranslation.width - v.translation.width) * 0.4
                let idx = ((-(rotation + flick)) / step).rounded()
                snap(to: -idx * step)
            }
    }

    private func tapCard(index i: Int, id: String, step: Double, n: Int) {
        let front = ((Int((-rotation / step).rounded()) % n) + n) % n
        if front == i {
            s.openApp(id)
        } else {
            snap(to: -Double(i) * step)
        }
    }

    private func snap(to target: Double) {
        var t = target
        while t - rotation > 180 { t -= 360 }
        while t - rotation < -180 { t += 360 }
        withAnimation(.spring(response: 0.5, dampingFraction: 0.8)) { rotation = t }
    }
}

struct CarouselCard: View {
    let app: XApp
    let onTap: () -> Void
    let onClose: () -> Void

    @State private var dy: CGFloat = 0

    var body: some View {
        VStack(alignment: .leading) {
            Text(app.name).font(.system(size: 18, weight: .semibold))
            Spacer()
            Text(app.glyph)
                .font(.system(size: 72))
                .frame(maxWidth: .infinity)
        }
        .padding(22)
        .frame(width: 190, height: 300)
        .background(
            LinearGradient(colors: app.colors, startPoint: .topLeading, endPoint: .bottomTrailing),
            in: RoundedRectangle(cornerRadius: 30, style: .continuous)
        )
        .overlay(RoundedRectangle(cornerRadius: 30, style: .continuous).stroke(Color.white.opacity(0.22)))
        .shadow(color: .black.opacity(0.5), radius: 24, y: 14)
        .offset(y: dy)
        .opacity(dy < 0 ? max(0, 1 + Double(dy) / 320) : 1)
        .contentShape(Rectangle())
        .onTapGesture(perform: onTap)
        .gesture(
            DragGesture(minimumDistance: 10)
                .onChanged { v in
                    let vert = abs(v.translation.height) > abs(v.translation.width)
                    dy = (vert && v.translation.height < 0) ? v.translation.height : (vert ? v.translation.height * 0.2 : 0)
                }
                .onEnded { v in
                    if v.translation.height < -120 {
                        withAnimation(.easeIn(duration: 0.25)) { dy = -500 }
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.22) { onClose() }
                    } else {
                        withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) { dy = 0 }
                    }
                }
        )
    }
}
