import SwiftUI

/// Fusion iOS (grande horloge fine + raccourcis bas gauche/droite)
/// + Android Pixel (icône empreinte centrale épurée, zéro notification parasite).
struct LockView: View {
    @EnvironmentObject var s: XOSState
    @State private var padVisible = false

    var body: some View {
        VStack {
            if !padVisible {
                TimelineView(.everyMinute) { ctx in
                    VStack(spacing: 6) {
                        Text(xDate(ctx.date))
                            .font(.system(size: 15, weight: .medium))
                            .opacity(0.72)

                        Text(xTime(ctx.date))
                            .font(.system(size: 102, weight: .thin, design: .rounded))
                            .tracking(-4)
                    }
                }
                .padding(.top, 118)

                Spacer()

                // Icône biométrique centrale style Pixel + raccourcis bas style iOS
                HStack(alignment: .center) {
                    Button {
                        s.torchOn.toggle()
                    } label: {
                        Image(systemName: s.torchOn ? "flashlight.on.fill" : "flashlight.off.fill")
                            .font(.system(size: 20))
                            .foregroundStyle(s.torchOn ? s.accentOnColor : .white)
                            .frame(width: 52, height: 52)
                            .background(s.torchOn ? AnyShapeStyle(s.accentColor) : AnyShapeStyle(.ultraThinMaterial), in: Circle())
                            .overlay(Circle().stroke(Color.white.opacity(0.22)))
                    }
                    .buttonStyle(.plain)

                    Spacer()

                    Button {
                        triggerUnlock()
                    } label: {
                        Image(systemName: s.hasPin ? "lock.open.fill" : "touchid")
                            .font(.system(size: 26, weight: .light))
                            .foregroundStyle(.white.opacity(0.92))
                            .frame(width: 68, height: 68)
                            .background(.ultraThinMaterial, in: Circle())
                            .overlay(Circle().stroke(s.accentColor.opacity(0.55), lineWidth: 1.5))
                            .shadow(color: s.accentColor.opacity(0.35), radius: 18)
                    }
                    .buttonStyle(.plain)

                    Spacer()

                    Button {
                        if s.hasPin {
                            withAnimation(.spring(response: 0.45, dampingFraction: 0.85)) { padVisible = true }
                        } else {
                            s.openApp("ai")
                        }
                    } label: {
                        Image(systemName: "sparkles")
                            .font(.system(size: 20))
                            .foregroundStyle(s.accentColor)
                            .frame(width: 52, height: 52)
                            .background(.ultraThinMaterial, in: Circle())
                            .overlay(Circle().stroke(Color.white.opacity(0.22)))
                    }
                    .buttonStyle(.plain)
                }
                .padding(.horizontal, 34)
                .padding(.bottom, 54)
            } else {
                Spacer()
                PinPad(title: "Code") { pin in
                    if s.checkPin(pin) {
                        padVisible = false
                        s.unlock()
                        return true
                    }
                    return false
                }
                Button("Annuler") { withAnimation { padVisible = false } }
                    .foregroundStyle(s.accentColor)
                    .padding(.top, 18)
                Spacer()
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .contentShape(Rectangle())
        .gesture(
            DragGesture(minimumDistance: 20)
                .onEnded { v in
                    if !padVisible && v.translation.height < -60 && abs(v.translation.height) > abs(v.translation.width) {
                        triggerUnlock()
                    }
                }
        )
        .transition(.opacity)
    }

    private func triggerUnlock() {
        if s.hasPin {
            withAnimation(.spring(response: 0.45, dampingFraction: 0.85)) { padVisible = true }
        } else {
            s.unlock()
        }
    }
}
