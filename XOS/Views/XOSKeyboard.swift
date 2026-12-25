import SwiftUI

/// Styles de clavier propres à XOS (zéro clavier iOS)
enum XOSKeyboardStyle: String, CaseIterable, Identifiable {
    case smokedGlass = "smokedGlass" // A — Verre fumé asymétrique
    case neonMinimal = "neonMinimal" // B — Néon minimaliste avec soulignement

    var id: String { rawValue }
}

/// Gestionnaire global du clavier XOS
final class XOSKeyboardManager: ObservableObject {
    @Published var isVisible: Bool = false
    @Published var text: String = ""
    @Published var placeholder: String = ""
    @Published var isSecure: Bool = false
    @Published var fieldID: String? = nil

    private var onChangeHandler: ((String) -> Void)?
    private var onSubmitHandler: ((String) -> Void)?

    func present(
        id: String,
        text: String,
        placeholder: String,
        isSecure: Bool = false,
        onChange: @escaping (String) -> Void,
        onSubmit: ((String) -> Void)? = nil
    ) {
        self.fieldID = id
        self.text = text
        self.placeholder = placeholder
        self.isSecure = isSecure
        self.onChangeHandler = onChange
        self.onSubmitHandler = onSubmit
        withAnimation(.spring(response: 0.28, dampingFraction: 0.90)) {
            self.isVisible = true
        }
    }

    func insert(_ value: String) {
        text.append(value)
        onChangeHandler?(text)
    }

    func backspace() {
        guard !text.isEmpty else { return }
        text.removeLast()
        onChangeHandler?(text)
    }

    func clear() {
        text = ""
        onChangeHandler?("")
    }

    func submit() {
        let current = text
        onSubmitHandler?(current)
        dismiss()
    }

    func dismiss() {
        withAnimation(.spring(response: 0.24, dampingFraction: 0.92)) {
            self.isVisible = false
            self.fieldID = nil
        }
    }
}

/// Champ texte 100 % XOS qui ouvre le clavier XOS (sans jamais afficher le clavier iOS)
struct XOSTextField: View {
    @EnvironmentObject var s: XOSState
    let id: String
    let placeholder: String
    @Binding var text: String
    var isSecure: Bool = false
    var onSubmit: ((String) -> Void)? = nil

    @State private var blink = true

    private var isActive: Bool {
        s.keyboard.isVisible && s.keyboard.fieldID == id
    }

    var body: some View {
        HStack(spacing: 6) {
            if text.isEmpty {
                if isActive {
                    Rectangle()
                        .fill(s.accentColor)
                        .frame(width: 2, height: 18)
                        .opacity(blink ? 1 : 0.15)
                }
                Text(placeholder)
                    .font(.subheadline)
                    .foregroundStyle(s.isDark ? Color.white.opacity(0.45) : Color.black.opacity(0.40))
                    .lineLimit(1)
            } else {
                Text(isSecure ? String(repeating: "•", count: text.count) : text)
                    .font(.subheadline)
                    .foregroundStyle(s.isDark ? .white : .black)
                    .lineLimit(1)
                if isActive {
                    Rectangle()
                        .fill(s.accentColor)
                        .frame(width: 2, height: 18)
                        .opacity(blink ? 1 : 0.15)
                }
            }

            Spacer(minLength: 4)

            if !text.isEmpty && isActive {
                Button {
                    XOSHaptics.light()
                    text = ""
                    s.keyboard.clear()
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.caption)
                        .foregroundStyle(s.isDark ? .white.opacity(0.5) : .black.opacity(0.4))
                }
                .buttonStyle(.plain)
            }
        }
        .contentShape(Rectangle())
        .onTapGesture {
            XOSHaptics.light()
            s.keyboard.present(
                id: id,
                text: text,
                placeholder: placeholder,
                isSecure: isSecure,
                onChange: { updated in
                    text = updated
                },
                onSubmit: onSubmit
            )
        }
        .onReceive(Timer.publish(every: 0.55, on: .main, in: .common).autoconnect()) { _ in
            if isActive { blink.toggle() }
        }
    }
}

/// Touche individuelle animée (aperçu tactile du clic inclus)
private struct XOSKeyButton: View {
    let label: String
    var systemImage: String? = nil
    var style: XOSKeyboardStyle
    var accent: Color
    var isDark: Bool
    var isAccent: Bool = false
    var isActive: Bool = false
    var height: CGFloat = 42
    let action: () -> Void

    @State private var isPressed = false

    var body: some View {
        Button {
            XOSHaptics.light()
            isPressed = true
            action()
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.11) {
                withAnimation(.easeOut(duration: 0.14)) {
                    isPressed = false
                }
            }
        } label: {
            Group {
                if let systemImage {
                    Image(systemName: systemImage)
                        .font(.system(size: 15, weight: .semibold))
                } else {
                    Text(label)
                        .font(.system(size: label.count > 1 ? 13 : 17, weight: isAccent ? .semibold : .medium, design: .rounded))
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)
                }
            }
            .foregroundStyle(foregroundColor)
            .frame(maxWidth: .infinity)
            .frame(height: height)
            .background(keyBackground)
            .scaleEffect(isPressed ? 0.91 : 1.0)
            .shadow(color: (isPressed || isAccent || isActive) ? accent.opacity(isPressed ? 0.72 : 0.30) : .clear, radius: isPressed ? 10 : 4)
        }
        .buttonStyle(.plain)
    }

    private var foregroundColor: Color {
        if isAccent && style == .smokedGlass {
            return .white
        }
        if isActive {
            return accent
        }
        return isDark ? .white : .black
    }

    private var smokedFillColor: Color {
        if isPressed {
            return accent.opacity(0.45)
        }
        if isAccent {
            return accent.opacity(isDark ? 0.32 : 0.25)
        }
        if isActive {
            return accent.opacity(0.22)
        }
        return isDark ? Color.white.opacity(0.10) : Color.black.opacity(0.08)
    }

    private var smokedStrokeColor: Color {
        if isPressed || isAccent || isActive {
            return accent.opacity(0.90)
        }
        return isDark ? Color.white.opacity(0.16) : Color.black.opacity(0.12)
    }

    private var neonBarColor: Color {
        if isPressed || isAccent || isActive {
            return accent
        }
        return accent.opacity(isDark ? 0.45 : 0.55)
    }

    @ViewBuilder
    private var keyBackground: some View {
        switch style {
        case .smokedGlass:
            let shape = XOSAsymmetricShape(corner: 9, sharp: 3)
            let lineWidth: CGFloat = isPressed ? 1.5 : 0.9
            shape
                .fill(smokedFillColor)
                .overlay(shape.stroke(smokedStrokeColor, lineWidth: lineWidth))
        case .neonMinimal:
            let barHeight: CGFloat = isPressed ? 2.5 : 1.3
            let glowOpacity: Double = isPressed ? 0.9 : 0.35
            let glowRadius: CGFloat = isPressed ? 6 : 2
            let bgColor: Color = isPressed ? accent.opacity(0.16) : .clear
            VStack(spacing: 0) {
                Spacer()
                Rectangle()
                    .fill(neonBarColor)
                    .frame(height: barHeight)
                    .shadow(color: accent.opacity(glowOpacity), radius: glowRadius)
            }
            .background(bgColor)
        }
    }
}

/// Clavier complet AZERTY 100 % XOS
struct XOSKeyboardView: View {
    @EnvironmentObject var s: XOSState
    @ObservedObject var manager: XOSKeyboardManager

    @State private var isShift: Bool = false
    @State private var showNumbers: Bool = false

    private let row1Letters = ["A", "Z", "E", "R", "T", "Y", "U", "I", "O", "P"]
    private let row2Letters = ["Q", "S", "D", "F", "G", "H", "J", "K", "L", "M"]
    private let row3Letters = ["W", "X", "C", "V", "B", "N"]

    private let row1Nums = ["1", "2", "3", "4", "5", "6", "7", "8", "9", "0"]
    private let row2Nums = ["-", "/", ":", ";", "(", ")", "€", "&", "@", "\""]
    private let row3Nums = [".", ",", "?", "!", "'", "#"]

    var body: some View {
        VStack(spacing: 8) {
            // Petite barre de saisie + bouton masquer le clavier
            HStack(spacing: 10) {
                Text(manager.text.isEmpty ? manager.placeholder : (manager.isSecure ? String(repeating: "•", count: manager.text.count) : manager.text))
                    .font(.caption.weight(.medium))
                    .foregroundStyle(manager.text.isEmpty ? Color.secondary : (s.isDark ? Color.white : Color.black))
                    .lineLimit(1)
                    .frame(maxWidth: .infinity, alignment: .leading)

                Button {
                    XOSHaptics.light()
                    manager.dismiss()
                } label: {
                    Image(systemName: "keyboard.chevron.compact.down")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(s.accentColor)
                        .frame(width: 34, height: 28)
                        .background(
                            XOSAsymmetricShape(corner: 8, sharp: 2)
                                .fill(s.accentColor.opacity(0.16))
                        )
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 10)
            .padding(.top, 2)

            // Ligne 1
            HStack(spacing: 5) {
                ForEach(showNumbers ? row1Nums : row1Letters, id: \.self) { k in
                    let out = showNumbers ? k : (isShift ? k.uppercased() : k.lowercased())
                    XOSKeyButton(label: out, style: s.keyboardStyle, accent: s.accentColor, isDark: s.isDark) {
                        manager.insert(out)
                        if isShift && !showNumbers { isShift = false }
                    }
                }
            }

            // Ligne 2
            HStack(spacing: 5) {
                ForEach(showNumbers ? row2Nums : row2Letters, id: \.self) { k in
                    let out = showNumbers ? k : (isShift ? k.uppercased() : k.lowercased())
                    XOSKeyButton(label: out, style: s.keyboardStyle, accent: s.accentColor, isDark: s.isDark) {
                        manager.insert(out)
                        if isShift && !showNumbers { isShift = false }
                    }
                }
            }

            // Ligne 3
            HStack(spacing: 5) {
                XOSKeyButton(
                    label: "",
                    systemImage: showNumbers ? "abc" : (isShift ? "shift.fill" : "shift"),
                    style: s.keyboardStyle,
                    accent: s.accentColor,
                    isDark: s.isDark,
                    isActive: !showNumbers && isShift
                ) {
                    if showNumbers {
                        showNumbers = false
                    } else {
                        isShift.toggle()
                    }
                }
                .frame(width: 44)

                ForEach(showNumbers ? row3Nums : row3Letters, id: \.self) { k in
                    let out = showNumbers ? k : (isShift ? k.uppercased() : k.lowercased())
                    XOSKeyButton(label: out, style: s.keyboardStyle, accent: s.accentColor, isDark: s.isDark) {
                        manager.insert(out)
                        if isShift && !showNumbers { isShift = false }
                    }
                }

                XOSKeyButton(
                    label: "",
                    systemImage: "delete.left",
                    style: s.keyboardStyle,
                    accent: s.accentColor,
                    isDark: s.isDark
                ) {
                    manager.backspace()
                }
                .frame(width: 44)
            }

            // Ligne 4 : ?123 | Espace | . | Entrée
            HStack(spacing: 6) {
                XOSKeyButton(
                    label: showNumbers ? "ABC" : "?123",
                    style: s.keyboardStyle,
                    accent: s.accentColor,
                    isDark: s.isDark,
                    isActive: showNumbers
                ) {
                    showNumbers.toggle()
                }
                .frame(width: 56)

                XOSKeyButton(
                    label: s.t("Espace", "Space"),
                    style: s.keyboardStyle,
                    accent: s.accentColor,
                    isDark: s.isDark
                ) {
                    manager.insert(" ")
                }

                XOSKeyButton(
                    label: ".",
                    style: s.keyboardStyle,
                    accent: s.accentColor,
                    isDark: s.isDark
                ) {
                    manager.insert(".")
                }
                .frame(width: 38)

                XOSKeyButton(
                    label: "",
                    systemImage: "return",
                    style: s.keyboardStyle,
                    accent: s.accentColor,
                    isDark: s.isDark,
                    isAccent: true
                ) {
                    manager.submit()
                }
                .frame(width: 58)
            }
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 10)
        .padding(.bottom, s.adaptForIOS ? 24 : 8)
        .background(
            XOSAsymmetricShape(corner: 24, sharp: 6)
                .fill(s.isDark ? Color(hex: "0b0e14").opacity(0.95) : Color(hex: "eef1f6").opacity(0.96))
                .overlay(
                    XOSAsymmetricShape(corner: 24, sharp: 6)
                        .stroke(s.accentColor.opacity(s.isDark ? 0.35 : 0.25), lineWidth: 1)
                )
        )
        .shadow(color: .black.opacity(0.35), radius: 20, y: -6)
        .padding(.horizontal, 6)
    }
}

/// Aperçu interactif du clavier (avec vrai aperçu du clic dans Réglages)
struct XOSKeyboardPreview: View {
    @EnvironmentObject var s: XOSState
    @State private var lastTyped: String = ""

    private let sampleRow = ["A", "Z", "E", "R", "T", "Y"]

    var body: some View {
        VStack(spacing: 8) {
            HStack {
                Text(lastTyped.isEmpty ? s.t("Touche une clé pour tester le clic", "Tap a key to preview click") : lastTyped)
                    .font(.caption2.weight(.medium))
                    .foregroundStyle(lastTyped.isEmpty ? Color.secondary : s.accentColor)
                    .lineLimit(1)
                Spacer()
                if !lastTyped.isEmpty {
                    Button {
                        lastTyped = ""
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                    .buttonStyle(.plain)
                }
            }

            HStack(spacing: 5) {
                ForEach(sampleRow, id: \.self) { k in
                    XOSKeyButton(
                        label: k,
                        style: s.keyboardStyle,
                        accent: s.accentColor,
                        isDark: s.isDark,
                        height: 36
                    ) {
                        lastTyped.append(k)
                        if lastTyped.count > 18 {
                            lastTyped.removeFirst()
                        }
                    }
                }
            }
        }
        .padding(10)
        .background(
            XOSAsymmetricShape(corner: 16, sharp: 4)
                .fill(s.isDark ? Color.black.opacity(0.35) : Color.black.opacity(0.05))
        )
    }
}
