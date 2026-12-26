import SwiftUI
import UIKit

/// Styles de clavier propres à XOS (zéro clavier iOS)
enum XOSKeyboardStyle: String, CaseIterable, Identifiable {
    case smokedGlass = "smokedGlass" // A — Verre fumé asymétrique
    case neonMinimal = "neonMinimal" // B — Néon minimaliste avec soulignement

    var id: String { rawValue }
}

/// Disposition du clavier choisie dans Réglages → Clavier (pas de bouton de bascule sur le clavier)
enum XOSKeyboardLayout: String, CaseIterable, Identifiable {
    case azerty = "azerty"
    case qwerty = "qwerty"

    var id: String { rawValue }
}

/// Gestionnaire global du clavier XOS
final class XOSKeyboardManager: ObservableObject {
    @Published var isVisible: Bool = false
    @Published var activeFieldGlobalY: CGFloat = 0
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

    func replaceCurrentWord(with replacement: String) {
        if let idx = text.lastIndex(where: { $0 == " " || $0 == "\n" }) {
            let prefix = text[...idx]
            text = String(prefix) + replacement + " "
        } else {
            text = replacement + " "
        }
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

    func copyAll() {
        guard !isSecure, !text.isEmpty else { return }
        UIPasteboard.general.string = text
    }

    func paste() {
        guard let clip = UIPasteboard.general.string, !clip.isEmpty else { return }
        text.append(clip)
        onChangeHandler?(text)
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
        HStack(spacing: 1) {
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
                    .padding(.leading, 3)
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
        .background(
            GeometryReader { geo in
                Color.clear
                    .onChange(of: s.keyboard.isVisible) { visible in
                        if visible && s.keyboard.fieldID == id {
                            s.keyboard.activeFieldGlobalY = geo.frame(in: .global).maxY
                        }
                    }
                    .onAppear {
                        if s.keyboard.isVisible && s.keyboard.fieldID == id {
                            s.keyboard.activeFieldGlobalY = geo.frame(in: .global).maxY
                        }
                    }
            }
        )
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

/// Touche individuelle XOS (taille intermédiaire confortable 47 pt entre iOS et Android + vibration légère + appui long accents)
private struct XOSKeyButton: View {
    let label: String
    var systemImage: String? = nil
    var style: XOSKeyboardStyle
    var accent: Color
    var isDark: Bool
    var isAccent: Bool = false
    var isActive: Bool = false
    var height: CGFloat = 53
    var accents: [String] = []
    var onLongAccent: ((String) -> Void)? = nil
    let action: () -> Void

    @State private var isPressed = false
    @State private var showAccents = false

    var body: some View {
        ZStack(alignment: .top) {
            Button {
                if showAccents {
                    showAccents = false
                    return
                }
                XOSHaptics.light()
                isPressed = true
                action()
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.11) {
                    withAnimation(.easeOut(duration: 0.14)) {
                        isPressed = false
                    }
                }
            } label: {
                keyContent
                    .foregroundStyle(foregroundColor)
                    .frame(maxWidth: .infinity)
                    .frame(height: height)
                    .background(keyBackground)
                    .scaleEffect(isPressed ? 0.92 : 1.0)
                    .shadow(
                        color: (isPressed || isAccent || isActive) ? accent.opacity(isPressed ? 0.72 : 0.28) : .clear,
                        radius: isPressed ? 9 : 4
                    )
            }
            .buttonStyle(.plain)
            .simultaneousGesture(
                LongPressGesture(minimumDuration: 0.34)
                    .onEnded { _ in
                        guard !accents.isEmpty else { return }
                        XOSHaptics.light()
                        withAnimation(.spring(response: 0.22, dampingFraction: 0.82)) {
                            showAccents = true
                        }
                    }
            )

            if showAccents && !accents.isEmpty {
                accentPopup
                    .offset(y: -(height + 8))
                    .zIndex(50)
            }
        }
    }

    @ViewBuilder
    private var keyContent: some View {
        if let systemImage {
            Image(systemName: systemImage)
                .font(.system(size: 16, weight: .semibold))
        } else {
            Text(label)
                .font(.system(size: label.count > 1 ? 13 : 18, weight: isAccent ? .semibold : .medium, design: .rounded))
                .lineLimit(1)
                .minimumScaleFactor(0.75)
        }
    }

    private var accentPopup: some View {
        HStack(spacing: 4) {
            ForEach(accents, id: \.self) { ch in
                Button {
                    XOSHaptics.light()
                    showAccents = false
                    onLongAccent?(ch)
                } label: {
                    Text(ch)
                        .font(.system(size: 17, weight: .semibold, design: .rounded))
                        .foregroundStyle(isDark ? .white : .black)
                        .frame(width: 34, height: 38)
                        .background(
                            RoundedRectangle(cornerRadius: 8, style: .continuous)
                                .fill(accent.opacity(0.24))
                        )
                }
                .buttonStyle(.plain)
            }
        }
        .padding(5)
        .background(
            XOSAsymmetricShape(corner: 12, sharp: 3)
                .fill(isDark ? Color(hex: "141923").opacity(0.98) : Color.white.opacity(0.98))
                .overlay(
                    XOSAsymmetricShape(corner: 12, sharp: 3)
                        .stroke(accent.opacity(0.75), lineWidth: 1)
                )
        )
        .shadow(color: .black.opacity(0.32), radius: 10, y: 4)
        .transition(.scale(scale: 0.85).combined(with: .opacity))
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
            return accent.opacity(isDark ? 0.34 : 0.25)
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
            let shape = XOSAsymmetricShape(corner: 10, sharp: 3)
            let lineWidth: CGFloat = isPressed ? 1.5 : 0.9
            shape
                .fill(smokedFillColor)
                .overlay(shape.stroke(smokedStrokeColor, lineWidth: lineWidth))
        case .neonMinimal:
            let barHeight: CGFloat = isPressed ? 2.5 : 1.4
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

/// Clavier complet 100 % XOS (aucun clavier iOS, aucun bandeau de prévisualisation)
struct XOSKeyboardView: View {
    @EnvironmentObject var s: XOSState
    @ObservedObject var manager: XOSKeyboardManager

    @State private var isShift: Bool = false
    @State private var showNumbers: Bool = false
    @State private var showEmojis: Bool = false
    @State private var emojiCategory: Int = 0

    // Dispositions choisies dans Réglages → Clavier
    private let azertyRow1 = ["A", "Z", "E", "R", "T", "Y", "U", "I", "O", "P"]
    private let azertyRow2 = ["Q", "S", "D", "F", "G", "H", "J", "K", "L", "M"]
    private let azertyRow3 = ["W", "X", "C", "V", "B", "N"]

    private let qwertyRow1 = ["Q", "W", "E", "R", "T", "Y", "U", "I", "O", "P"]
    private let qwertyRow2 = ["A", "S", "D", "F", "G", "H", "J", "K", "L"]
    private let qwertyRow3 = ["Z", "X", "C", "V", "B", "N", "M"]

    private let rowNums = ["1", "2", "3", "4", "5", "6", "7", "8", "9", "0"]
    private let row2Nums = ["-", "/", ":", ";", "(", ")", "€", "&", "@", "\""]
    private let row3Nums = [".", ",", "?", "!", "'", "#"]

    private let frDictionary = [
        "bonjour", "merci", "salut", "comment", "super", "réglages", "clavier",
        "accueil", "écran", "système", "application", "message", "photo", "musique",
        "calendrier", "météo", "recherche", "fichier", "nouveau", "aujourd'hui",
        "demain", "maison", "rapide", "fluide", "batterie", "connexion", "wifi"
    ]
    private let enDictionary = [
        "hello", "thanks", "please", "settings", "keyboard", "screen", "system",
        "home", "search", "music", "files", "calendar", "weather", "message",
        "photo", "today", "tomorrow", "quick", "smooth", "battery", "network"
    ]

    private let emojiCategories: [(icon: String, items: [String])] = [
        ("face.smiling", ["😀", "😄", "😁", "😊", "😉", "😍", "😎", "🤩", "🥳", "😅", "😂", "🥲", "🤔", "😴", "😮", "😢"]),
        ("hand.thumbsup", ["👍", "👎", "👏", "🙌", "🙏", "🤝", "✌️", "🤞", "👌", "💪", "👋", "🫶", "☝️", "👀", "🔥", "✨"]),
        ("heart.fill", ["❤️", "🧡", "💛", "💚", "💙", "💜", "🤍", "🖤", "💯", "⭐", "🌟", "⚡️", "💫", "🎉", "🎊", "🚀"]),
        ("globe.europe.africa", ["🌍", "☀️", "🌙", "⛅️", "🌧️", "🌈", "🌊", "🏔️", "📱", "💻", "🎧", "📷", "☕️", "🍕", "🎵", "🎮"])
    ]

    private var row1Letters: [String] { s.keyboardLayout == .azerty ? azertyRow1 : qwertyRow1 }
    private var row2Letters: [String] { s.keyboardLayout == .azerty ? azertyRow2 : qwertyRow2 }
    private var row3Letters: [String] { s.keyboardLayout == .azerty ? azertyRow3 : qwertyRow3 }

    private func accents(for letter: String) -> [String] {
        switch letter.lowercased() {
        case "a": return isShift ? ["À", "Â", "Ä", "Æ"] : ["à", "â", "ä", "æ"]
        case "e": return isShift ? ["É", "È", "Ê", "Ë"] : ["é", "è", "ê", "ë"]
        case "i": return isShift ? ["Î", "Ï"] : ["î", "ï"]
        case "o": return isShift ? ["Ô", "Ö", "Œ"] : ["ô", "ö", "œ"]
        case "u": return isShift ? ["Ù", "Û", "Ü"] : ["ù", "û", "ü"]
        case "c": return isShift ? ["Ç"] : ["ç"]
        case "n": return isShift ? ["Ñ"] : ["ñ"]
        case "y": return isShift ? ["Ÿ"] : ["ÿ"]
        default: return []
        }
    }

    private var suggestions: [String] {
        guard !manager.isSecure else { return [] }
        let dict = s.keyboardLayout == .azerty ? frDictionary : enDictionary
        let currentWord: String = {
            if let idx = manager.text.lastIndex(where: { $0 == " " || $0 == "\n" }) {
                return String(manager.text[manager.text.index(after: idx)...]).lowercased()
            }
            return manager.text.lowercased()
        }()
        if currentWord.isEmpty {
            return Array(dict.prefix(3))
        }
        let matches = dict.filter { $0.hasPrefix(currentWord) && $0 != currentWord }
        return Array(matches.prefix(3))
    }

    var body: some View {
        VStack(spacing: 8) {
            if s.keyboardShowSuggestions || s.keyboardShowToolbar || s.keyboardShowCloseButton {
                topUtilityRow
            }

            if showEmojis {
                emojiPanel
            } else {
                if s.keyboardShowNumberRow && !showNumbers {
                    HStack(spacing: 5) {
                        ForEach(rowNums, id: \.self) { n in
                            XOSKeyButton(label: n, style: s.keyboardStyle, accent: s.accentColor, isDark: s.isDark, height: 45) {
                                manager.insert(n)
                            }
                        }
                    }
                }

                // Ligne 1
                HStack(spacing: 5.5) {
                    ForEach(showNumbers ? rowNums : row1Letters, id: \.self) { k in
                        let out = showNumbers ? k : (isShift ? k.uppercased() : k.lowercased())
                        XOSKeyButton(
                            label: out,
                            style: s.keyboardStyle,
                            accent: s.accentColor,
                            isDark: s.isDark,
                            accents: showNumbers ? [] : accents(for: k),
                            onLongAccent: { ch in
                                manager.insert(ch)
                                if isShift { isShift = false }
                            }
                        ) {
                            manager.insert(out)
                            if isShift && !showNumbers { isShift = false }
                        }
                    }
                }

                // Ligne 2
                HStack(spacing: 5.5) {
                    ForEach(showNumbers ? row2Nums : row2Letters, id: \.self) { k in
                        let out = showNumbers ? k : (isShift ? k.uppercased() : k.lowercased())
                        XOSKeyButton(
                            label: out,
                            style: s.keyboardStyle,
                            accent: s.accentColor,
                            isDark: s.isDark,
                            accents: showNumbers ? [] : accents(for: k),
                            onLongAccent: { ch in
                                manager.insert(ch)
                                if isShift { isShift = false }
                            }
                        ) {
                            manager.insert(out)
                            if isShift && !showNumbers { isShift = false }
                        }
                    }
                }
                .padding(.horizontal, (!showNumbers && s.keyboardLayout == .qwerty) ? 16 : 0)

                // Ligne 3
                HStack(spacing: 5.5) {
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
                    .frame(width: 46)

                    ForEach(showNumbers ? row3Nums : row3Letters, id: \.self) { k in
                        let out = showNumbers ? k : (isShift ? k.uppercased() : k.lowercased())
                        XOSKeyButton(
                            label: out,
                            style: s.keyboardStyle,
                            accent: s.accentColor,
                            isDark: s.isDark,
                            accents: showNumbers ? [] : accents(for: k),
                            onLongAccent: { ch in
                                manager.insert(ch)
                                if isShift { isShift = false }
                            }
                        ) {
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
                    .frame(width: 46)
                }
            }

            // Ligne 4 : ?123 | Emoji | Espace | . | Entrée
            HStack(spacing: 6) {
                XOSKeyButton(
                    label: (showNumbers || showEmojis) ? "ABC" : "?123",
                    style: s.keyboardStyle,
                    accent: s.accentColor,
                    isDark: s.isDark,
                    isActive: showNumbers || showEmojis
                ) {
                    if showEmojis {
                        showEmojis = false
                    } else {
                        showNumbers.toggle()
                    }
                }
                .frame(width: 54)

                XOSKeyButton(
                    label: "",
                    systemImage: showEmojis ? "keyboard" : "face.smiling",
                    style: s.keyboardStyle,
                    accent: s.accentColor,
                    isDark: s.isDark,
                    isActive: showEmojis
                ) {
                    showNumbers = false
                    showEmojis.toggle()
                }
                .frame(width: 42)

                XOSKeyButton(
                    label: s.keyboardLayout == .azerty ? "Espace" : "Space",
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
                .frame(width: 36)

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
                .frame(width: 56)
            }
        }
        .padding(.horizontal, 8)
        .padding(.top, 10)
        .padding(.bottom, s.adaptForIOS ? 26 : 16)
        .frame(maxWidth: .infinity)
        .background(
            Rectangle()
                .fill(s.isDark ? Color(hex: "0b0e14").opacity(0.97) : Color(hex: "eef1f6").opacity(0.98))
                .overlay(alignment: .top) {
                    Rectangle()
                        .fill(s.accentColor.opacity(s.isDark ? 0.45 : 0.30))
                        .frame(height: 1)
                }
                .ignoresSafeArea(edges: .bottom)
        )
        .shadow(color: .black.opacity(0.35), radius: 20, y: -6)
    }

    private var topUtilityRow: some View {
        HStack(spacing: 6) {
            if s.keyboardShowSuggestions && !suggestions.isEmpty {
                HStack(spacing: 6) {
                    ForEach(suggestions, id: \.self) { word in
                        Button {
                            XOSHaptics.light()
                            manager.replaceCurrentWord(with: word)
                        } label: {
                            Text(word)
                                .font(.caption.weight(.medium))
                                .foregroundStyle(s.isDark ? .white : .black)
                                .lineLimit(1)
                                .padding(.horizontal, 10)
                                .frame(height: 30)
                                .background(
                                    Capsule()
                                        .fill(s.isDark ? Color.white.opacity(0.09) : Color.black.opacity(0.06))
                                )
                        }
                        .buttonStyle(.plain)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            } else {
                Spacer(minLength: 0)
            }

            if s.keyboardShowToolbar {
                utilityIcon("doc.on.clipboard") { manager.paste() }
                if !manager.isSecure && !manager.text.isEmpty {
                    utilityIcon("doc.on.doc") { manager.copyAll() }
                }
                if !manager.text.isEmpty {
                    utilityIcon("trash") { manager.clear() }
                }
            }

            if s.keyboardShowCloseButton {
                Button {
                    XOSHaptics.light()
                    manager.dismiss()
                } label: {
                    Image(systemName: "keyboard.chevron.compact.down")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(s.accentColor)
                        .frame(width: 34, height: 30)
                        .background(
                            XOSAsymmetricShape(corner: 8, sharp: 2)
                                .fill(s.accentColor.opacity(0.16))
                        )
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 4)
        .padding(.bottom, 2)
    }

    private func utilityIcon(_ symbol: String, action: @escaping () -> Void) -> some View {
        Button {
            XOSHaptics.light()
            action()
        } label: {
            Image(systemName: symbol)
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(s.isDark ? .white.opacity(0.8) : .black.opacity(0.75))
                .frame(width: 30, height: 30)
                .background(
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .fill(s.isDark ? Color.white.opacity(0.08) : Color.black.opacity(0.06))
                )
        }
        .buttonStyle(.plain)
    }

    private var emojiPanel: some View {
        VStack(spacing: 8) {
            HStack(spacing: 8) {
                ForEach(Array(emojiCategories.enumerated()), id: \.offset) { idx, cat in
                    Button {
                        XOSHaptics.light()
                        emojiCategory = idx
                    } label: {
                        Image(systemName: cat.icon)
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(emojiCategory == idx ? s.accentColor : Color.secondary)
                            .frame(maxWidth: .infinity)
                            .frame(height: 30)
                            .background(
                                Capsule()
                                    .fill(emojiCategory == idx ? s.accentColor.opacity(0.18) : Color.clear)
                            )
                    }
                    .buttonStyle(.plain)
                }
            }

            let items = emojiCategories[emojiCategory].items
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 4), count: 8), spacing: 6) {
                ForEach(items, id: \.self) { emoji in
                    Button {
                        XOSHaptics.light()
                        manager.insert(emoji)
                    } label: {
                        Text(emoji)
                            .font(.system(size: 24))
                            .frame(maxWidth: .infinity)
                            .frame(height: 45)
                            .background(
                                RoundedRectangle(cornerRadius: 9, style: .continuous)
                                    .fill(s.isDark ? Color.white.opacity(0.06) : Color.black.opacity(0.04))
                            )
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .padding(.vertical, 4)
    }
}

/// Aperçu interactif du clavier (avec vrai aperçu du clic dans Réglages)
struct XOSKeyboardPreview: View {
    @EnvironmentObject var s: XOSState
    @State private var lastTyped: String = ""

    private var sampleRow: [String] {
        s.keyboardLayout == .azerty ? ["A", "Z", "E", "R", "T", "Y"] : ["Q", "W", "E", "R", "T", "Y"]
    }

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
                        height: 45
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
