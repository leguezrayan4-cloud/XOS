import SwiftUI

struct LockView: View {
    @EnvironmentObject var s: XOSState
    @State private var padVisible = false

    var body: some View {
        VStack {
            if !padVisible {
                TimelineView(.everyMinute) { ctx in
                    VStack(spacing: 6) {
                        Text(xDate(ctx.date)).font(.system(size: 17)).opacity(0.7)
                        Text(xTime(ctx.date))
                            .font(.system(size: 104, weight: .ultraLight))
                            .tracking(-3)
                    }
                }
                .padding(.top, 120)

                Text("Bonjour \(s.name)")
                    .opacity(0.8)
                    .padding(.top, 14)

                Spacer()

                Text("Glisse vers le haut pour déverrouiller")
                    .font(.footnote)
                    .opacity(0.5)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 8)
                    .overlay(Capsule().stroke(Color.white.opacity(0.12)))
                    .padding(.bottom, 70)
            } else {
                Spacer()
                PinPad(title: "Entre ton code") { pin in
                    if s.checkPin(pin) {
                        padVisible = false
                        s.unlock()
                        return true
                    }
                    return false
                }
                Button("Annuler") { withAnimation { padVisible = false } }
                    .foregroundStyle(s.accentColor)
                    .padding(.top, 12)
                    .padding(.bottom, 60)
                Spacer()
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .contentShape(Rectangle())
        .gesture(
            DragGesture(minimumDistance: 20)
                .onEnded { v in
                    if !padVisible && v.translation.height < -60 && abs(v.translation.height) > abs(v.translation.width) {
                        withAnimation(.spring(response: 0.45, dampingFraction: 0.85)) { padVisible = true }
                    }
                }
        )
        .transition(.opacity)
    }
}
