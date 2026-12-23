import SwiftUI

/// Démarrage minimaliste inspiré du "Hello" d'iOS + thème dynamique Material You (Android).
/// Aucun prénom demandé.
struct SetupView: View {
    @EnvironmentObject var s: XOSState
    @State private var step = 0
    @State private var helloIdx = 0
    @State private var firstPin: String? = nil
    @State private var padTitle = "Code à 4 chiffres"
    @State private var selectedAccent = 0

    private let greetings = ["bonjour", "hello", "hola", "salam", "ciao", "XOS"]

    var body: some View {
        VStack {
            switch step {
            case 0:
                helloStep
            case 1:
                themeStep
            default:
                pinStep
            }
        }
        .padding(.horizontal, 26)
        .padding(.top, 90)
        .padding(.bottom, 54)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .contentShape(Rectangle())
        .gesture(
            DragGesture(minimumDistance: 24)
                .onEnded { v in
                    if step == 0 && v.translation.height < -60 {
                        withAnimation(.spring(response: 0.48, dampingFraction: 0.85)) {
                            step = 1
                        }
                    }
                }
        )
    }

    private var helloStep: some View {
        VStack(spacing: 18) {
            Spacer()

            Text(greetings[helloIdx])
                .font(.system(size: 58, weight: .ultraLight, design: .rounded))
                .tracking(helloIdx == greetings.count - 1 ? 8 : -1)
                .foregroundStyle(
                    LinearGradient(
                        colors: [.white, s.accentColor],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .id(helloIdx)
                .transition(.opacity.combined(with: .scale(scale: 0.94)))
                .onAppear {
                    Timer.scheduledTimer(withTimeInterval: 1.5, repeats: true) { timer in
                        if step != 0 {
                            timer.invalidate()
                            return
                        }
                        withAnimation(.easeInOut(duration: 0.55)) {
                            helloIdx = (helloIdx + 1) % greetings.count
                        }
                    }
                }

            Spacer()

            Button {
                withAnimation(.spring(response: 0.48, dampingFraction: 0.85)) {
                    step = 1
                }
            } label: {
                VStack(spacing: 8) {
                    Image(systemName: "chevron.up")
                        .font(.system(size: 16, weight: .medium))
                        .opacity(0.65)
                    Text("Commencer")
                        .font(.system(size: 15, weight: .medium))
                        .padding(.horizontal, 28)
                        .padding(.vertical, 12)
                        .background(.ultraThinMaterial, in: Capsule())
                        .overlay(Capsule().stroke(Color.white.opacity(0.2), lineWidth: 1))
                }
            }
            .buttonStyle(.plain)
        }
    }

    private var themeStep: some View {
        VStack(spacing: 26) {
            Spacer()

            Text("Apparence")
                .font(.system(size: 30, weight: .light))

            // Aperçu dynamique (fusion iOS + Material You)
            RoundedRectangle(cornerRadius: 32, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [Color(hex: xThemes[selectedAccent].bgTop), Color(hex: xThemes[selectedAccent].bgBottom)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .overlay(
                    VStack(spacing: 14) {
                        HStack(spacing: 10) {
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .fill(Color(hex: xThemes[selectedAccent].accent1))
                                .frame(width: 72, height: 34)
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .fill(Color.white.opacity(0.14))
                                .frame(width: 72, height: 34)
                        }
                        HStack(spacing: 10) {
                            ForEach(0..<4, id: \.self) { _ in
                                RoundedRectangle(cornerRadius: 12, style: .continuous)
                                    .fill(Color(hex: xThemes[selectedAccent].accent1).opacity(0.24))
                                    .frame(width: 30, height: 30)
                            }
                        }
                    }
                )
                .overlay(RoundedRectangle(cornerRadius: 32, style: .continuous).stroke(Color.white.opacity(0.18)))
                .frame(height: 156)
                .animation(.easeInOut(duration: 0.3), value: selectedAccent)

            HStack(spacing: 16) {
                ForEach(xThemes) { t in
                    Button {
                        selectedAccent = t.id
                        s.setAccent(t.id)
                    } label: {
                        VStack(spacing: 6) {
                            Circle()
                                .fill(LinearGradient(colors: [Color(hex: t.accent1), Color(hex: t.accent2)], startPoint: .topLeading, endPoint: .bottomTrailing))
                                .frame(width: 44, height: 44)
                                .overlay(Circle().stroke(Color.white, lineWidth: selectedAccent == t.id ? 2.5 : 0))
                            Text(t.title)
                                .font(.caption2)
                                .opacity(selectedAccent == t.id ? 1 : 0.55)
                        }
                    }
                    .buttonStyle(.plain)
                }
            }

            Spacer()

            Button {
                withAnimation(.spring(response: 0.45, dampingFraction: 0.85)) {
                    step = 2
                }
            } label: {
                Text("Continuer")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(s.accentOnColor)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16)
                    .background(s.accentColor, in: Capsule())
            }
            .buttonStyle(.plain)
        }
    }

    private var pinStep: some View {
        VStack(spacing: 18) {
            Spacer()
            PinPad(title: padTitle) { pin in handlePin(pin) }
                .id(firstPin == nil ? "p1" : "p2")
            Spacer()
            Button("Passer") {
                s.finishSetup(pin: nil, accent: selectedAccent)
            }
            .font(.subheadline)
            .opacity(0.6)
        }
    }

    private func handlePin(_ pin: String) -> Bool {
        if let first = firstPin {
            if pin == first {
                s.finishSetup(pin: first, accent: selectedAccent)
                return true
            }
            firstPin = nil
            padTitle = "Recommence"
            return false
        }
        firstPin = pin
        padTitle = "Confirme"
        return true
    }
}

/// Clavier PIN partagé (style verre iOS)
struct PinPad: View {
    let title: String
    var onFull: (String) -> Bool

    @State private var buffer = ""
    @State private var shake: CGFloat = 0

    private let rows: [[String]] = [["1", "2", "3"], ["4", "5", "6"], ["7", "8", "9"], ["", "0", "del"]]
    private let letters: [String: String] = ["2": "ABC", "3": "DEF", "4": "GHI", "5": "JKL",
                                             "6": "MNO", "7": "PQRS", "8": "TUV", "9": "WXYZ"]

    var body: some View {
        VStack(spacing: 24) {
            Text(title).font(.system(size: 18, weight: .regular)).opacity(0.88)

            HStack(spacing: 16) {
                ForEach(0..<4, id: \.self) { i in
                    Circle()
                        .strokeBorder(Color.white.opacity(0.55), lineWidth: 1.5)
                        .background(Circle().fill(i < buffer.count ? Color.white : Color.clear))
                        .frame(width: 13, height: 13)
                }
            }
            .offset(x: shake)

            VStack(spacing: 14) {
                ForEach(rows, id: \.self) { row in
                    HStack(spacing: 18) {
                        ForEach(row, id: \.self) { key in
                            keyView(key)
                        }
                    }
                }
            }
        }
    }

    @ViewBuilder
    private func keyView(_ k: String) -> some View {
        if k.isEmpty {
            Color.clear.frame(width: 78, height: 78)
        } else if k == "del" {
            Button {
                if !buffer.isEmpty { buffer.removeLast() }
            } label: {
                Image(systemName: "delete.left")
                    .font(.system(size: 22))
                    .frame(width: 78, height: 78)
            }
            .buttonStyle(.plain)
        } else {
            Button { press(k) } label: {
                VStack(spacing: 0) {
                    Text(k).font(.system(size: 32, weight: .light))
                    Text(letters[k] ?? " ")
                        .font(.system(size: 9, weight: .semibold))
                        .tracking(2.5)
                        .opacity(0.75)
                }
                .frame(width: 78, height: 78)
                .background(.ultraThinMaterial, in: Circle())
                .overlay(Circle().stroke(Color.white.opacity(0.22)))
            }
            .buttonStyle(.plain)
        }
    }

    private func press(_ k: String) {
        guard buffer.count < 4 else { return }
        buffer += k
        guard buffer.count == 4 else { return }
        let full = buffer
        buffer = ""
        if !onFull(full) { wrong() }
    }

    private func wrong() {
        withAnimation(.interpolatingSpring(stiffness: 800, damping: 6)) { shake = 12 }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
            withAnimation { shake = 0 }
        }
    }
}
