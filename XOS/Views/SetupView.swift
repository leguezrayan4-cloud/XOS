import SwiftUI

struct SetupView: View {
    @EnvironmentObject var s: XOSState
    @State private var step = 0
    @State private var name = ""
    @State private var firstPin: String? = nil
    @State private var padTitle = "Choisis ton code à 4 chiffres"
    @State private var accent = 0

    var body: some View {
        VStack(spacing: 28) {
            Spacer()
            switch step {
            case 0: welcome
            case 1: nameStep
            case 2:
                PinPad(title: padTitle) { pin in handlePin(pin) }
                    .id(firstPin == nil ? "p1" : "p2")
            default: accentStep
            }
            Spacer()
        }
        .padding(.top, 110)
        .padding(.bottom, 60)
        .padding(.horizontal, 28)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.black.opacity(0.001))
    }

    private var welcome: some View {
        VStack(spacing: 14) {
            Text("XOS")
                .font(.system(size: 64, weight: .ultraLight))
                .tracking(8)
                .foregroundStyle(LinearGradient(colors: [s.accentColor, s.accentColor2],
                                                startPoint: .leading, endPoint: .trailing))
            Text("Ton téléphone, à ta façon.").opacity(0.6)
            Button("Commencer") { withAnimation { step = 1 } }
                .buttonStyle(.borderedProminent)
                .tint(s.accentColor)
                .controlSize(.large)
        }
    }

    private var nameStep: some View {
        VStack(spacing: 18) {
            Text("Comment tu t’appelles ?").font(.title3.weight(.semibold))
            TextField("Ton prénom", text: $name)
                .multilineTextAlignment(.center)
                .font(.title2)
                .padding()
            Button("Continuer") { withAnimation { step = 2 } }
                .buttonStyle(.borderedProminent)
                .tint(s.accentColor)
                .controlSize(.large)
        }
    }

    private var accentStep: some View {
        VStack(spacing: 22) {
            Text("Choisis ta couleur").font(.title3.weight(.semibold))
            HStack(spacing: 18) {
                ForEach(xAccents.indices, id: \.self) { i in
                    Circle()
                        .fill(Color(hex: xAccents[i].0))
                        .frame(width: 46, height: 46)
                        .overlay(Circle().stroke(Color.white, lineWidth: accent == i ? 3 : 0))
                        .onTapGesture { accent = i }
                }
            }
            Button("Terminer") {
                s.finishSetup(name: name.trimmingCharacters(in: .whitespaces).isEmpty ? "toi" : name,
                              pin: firstPin ?? "",
                              accent: accent)
            }
            .buttonStyle(.borderedProminent)
            .tint(s.accentColor)
            .controlSize(.large)
        }
    }

    private func handlePin(_ pin: String) -> Bool {
        if let first = firstPin {
            if pin == first {
                withAnimation { step = 3 }
                return true
            }
            firstPin = nil
            padTitle = "Pas pareil, recommence"
            return false
        }
        firstPin = pin
        padTitle = "Confirme ton code"
        return true
    }
}

/// Clavier à 4 chiffres partagé entre l'initialisation et le verrouillage.
/// `onFull` renvoie true si le code est accepté, false sinon.
struct PinPad: View {
    let title: String
    var onFull: (String) -> Bool

    @State private var buffer = ""
    @State private var shake: CGFloat = 0

    private let rows: [[String]] = [["1", "2", "3"], ["4", "5", "6"], ["7", "8", "9"], ["", "0", "del"]]
    private let letters: [String: String] = ["2": "ABC", "3": "DEF", "4": "GHI", "5": "JKL",
                                             "6": "MNO", "7": "PQRS", "8": "TUV", "9": "WXYZ"]

    var body: some View {
        VStack(spacing: 22) {
            Text(title).font(.system(size: 17)).opacity(0.85)

            HStack(spacing: 16) {
                ForEach(0..<4, id: \.self) { i in
                    Circle()
                        .strokeBorder(Color.white.opacity(0.6), lineWidth: 1.5)
                        .background(Circle().fill(i < buffer.count ? Color.white : Color.clear))
                        .frame(width: 14, height: 14)
                }
            }
            .offset(x: shake)

            VStack(spacing: 14) {
                ForEach(rows, id: \.self) { row in
                    HStack(spacing: 14) {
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
            Color.clear.frame(width: 80, height: 80)
        } else if k == "del" {
            Button {
                if !buffer.isEmpty { buffer.removeLast() }
            } label: {
                Image(systemName: "delete.left")
                    .font(.system(size: 22))
                    .frame(width: 80, height: 80)
            }
            .buttonStyle(.plain)
        } else {
            Button { press(k) } label: {
                VStack(spacing: 0) {
                    Text(k).font(.system(size: 32, weight: .light))
                    Text(letters[k] ?? " ")
                        .font(.system(size: 10, weight: .semibold))
                        .tracking(3)
                        .opacity(0.85)
                }
                .frame(width: 80, height: 80)
                .background(.ultraThinMaterial, in: Circle())
                .overlay(Circle().stroke(Color.white.opacity(0.28)))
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
