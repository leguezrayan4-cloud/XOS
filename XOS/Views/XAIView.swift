import SwiftUI
import UIKit

struct XAIChatMessage: Identifiable, Equatable {
    let id = UUID()
    let isUser: Bool
    let text: String
    let actionLabel: String?
    let actionAppID: String?
    let time: Date = Date()
}

/// X-AI : Assistant local intelligent de XOS
/// - 100 % hors ligne, aucune clé API requise
/// - Aucune fausse conversation pré-remplie
/// - Calculs instantanés, état réel du téléphone et actions système XOS
struct XAIView: View {
    @EnvironmentObject var s: XOSState
    @State private var messages: [XAIChatMessage] = []
    @State private var prompt: String = ""
    @FocusState private var inputFocused: Bool

    private var suggestions: [(String, String)] {
        [
            (s.t("Batterie", "Battery"), s.t("Quelle est ma batterie ?", "What is my battery?")),
            (s.t("Heure", "Time"), s.t("Quelle heure est-il ?", "What time is it?")),
            (s.t("Minuteur 5 min", "5 min timer"), s.t("minuteur 5 min", "timer 5 min")),
            (s.t("Mode sombre", "Dark mode"), s.t("mode sombre", "dark mode")),
            (s.t("Calcul 24×17", "Calc 24×17"), "24 * 17")
        ]
    }

    var body: some View {
        ZStack {
            LinearGradient(
                colors: s.isDark
                    ? [Color(hex: "07080c"), Color(hex: "0b1424"), Color(hex: "110f24")]
                    : [Color(hex: "f4f6fb"), Color(hex: "e6eefc"), Color(hex: "f4f6fb")],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()

            VStack(spacing: 0) {
                topBar

                if messages.isEmpty {
                    emptyState
                } else {
                    ScrollViewReader { proxy in
                        ScrollView(showsIndicators: false) {
                            LazyVStack(spacing: 12) {
                                ForEach(messages) { msg in
                                    messageBubble(msg)
                                        .id(msg.id)
                                }
                            }
                            .padding(.horizontal, 18)
                            .padding(.top, 10)
                            .padding(.bottom, 16)
                        }
                        .onChange(of: messages.count) { _ in
                            if let last = messages.last {
                                withAnimation(.spring(response: 0.35, dampingFraction: 0.85)) {
                                    proxy.scrollTo(last.id, anchor: .bottom)
                                }
                            }
                        }
                    }
                }

                // Puces d'actions rapides
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(suggestions, id: \.0) { label, cmd in
                            Button {
                                send(cmd)
                            } label: {
                                Text(label)
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(.primary)
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 8)
                                    .background(.ultraThinMaterial, in: Capsule())
                                    .overlay(Capsule().stroke(glassStroke, lineWidth: 1))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.horizontal, 18)
                    .padding(.vertical, 8)
                }

                // Barre de saisie glassmorphism
                HStack(spacing: 10) {
                    TextField(s.t("Demande à X-AI...", "Ask X-AI..."), text: $prompt)
                        .focused($inputFocused)
                        .submitLabel(.send)
                        .onSubmit { submit() }
                        .padding(.horizontal, 14)
                        .padding(.vertical, 12)

                    Button {
                        submit()
                    } label: {
                        Image(systemName: "arrow.up")
                            .font(.system(size: 15, weight: .bold))
                            .foregroundStyle(.white)
                            .frame(width: 38, height: 38)
                            .background(
                                prompt.trimmingCharacters(in: .whitespaces).isEmpty
                                    ? Color.secondary.opacity(0.35)
                                    : s.accentColor,
                                in: Circle()
                            )
                    }
                    .buttonStyle(.plain)
                    .disabled(prompt.trimmingCharacters(in: .whitespaces).isEmpty)
                    .padding(.trailing, 6)
                }
                .xosCard(isDark: s.isDark, accent: s.accentColor, corner: 24, sharp: 6, glowIntensity: 0.9)
                .padding(.horizontal, 18)
                .padding(.bottom, 18)
            }
        }
    }

    private var topBar: some View {
        HStack {
            Button {
                withAnimation(.spring(response: 0.36, dampingFraction: 0.86)) {
                    s.goHome()
                }
            } label: {
                Label(s.t("Accueil", "Home"), systemImage: "chevron.left")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(s.accentColor)
            }
            .buttonStyle(.plain)

            Spacer()

            HStack(spacing: 6) {
                Image(systemName: "sparkles")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(s.accentColor)
                Text("X-AI")
                    .font(.headline.weight(.semibold))
            }

            Spacer()

            if !messages.isEmpty {
                Button {
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.86)) {
                        messages.removeAll()
                    }
                } label: {
                    Image(systemName: "trash")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(.secondary)
                        .frame(width: 34, height: 34)
                        .background(.ultraThinMaterial, in: Circle())
                        .overlay(Circle().stroke(glassStroke, lineWidth: 1))
                }
                .buttonStyle(.plain)
            } else {
                Color.clear.frame(width: 34, height: 34)
            }
        }
        .padding(.horizontal, 20)
        .padding(.top, 14)
        .padding(.bottom, 8)
    }

    private var emptyState: some View {
        VStack(spacing: 14) {
            Spacer()
            ZStack {
                Circle()
                    .fill(s.accentColor.opacity(0.18))
                    .frame(width: 78, height: 78)
                Image(systemName: "sparkles")
                    .font(.system(size: 32, weight: .light))
                    .foregroundStyle(s.accentColor)
            }
            Text(s.t("Assistant local X-AI", "Local X-AI assistant"))
                .font(.title3.weight(.semibold))
            Text(s.t(
                "Calculs, minuteurs, notes rapides et contrôle de XOS hors ligne.",
                "Instant math, timers, quick notes and offline XOS controls."
            ))
            .font(.subheadline)
            .foregroundStyle(.secondary)
            .multilineTextAlignment(.center)
            .padding(.horizontal, 36)
            Spacer()
        }
    }

    private func messageBubble(_ msg: XAIChatMessage) -> some View {
        HStack {
            if msg.isUser { Spacer(minLength: 44) }

            VStack(alignment: msg.isUser ? .trailing : .leading, spacing: 8) {
                Text(msg.text)
                    .font(.subheadline)
                    .foregroundStyle(msg.isUser ? Color.white : .primary)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 11)
                    .background(
                        Group {
                            if msg.isUser {
                                XOSAsymmetricShape(corner: 20, sharp: 5).fill(s.accentColor)
                            } else {
                                XOSAsymmetricShape(corner: 20, sharp: 5).fill(
                                    LinearGradient(
                                        colors: s.isDark
                                            ? [Color(hex: "1b1e26"), Color(hex: "0d0f14")]
                                            : [Color.white, Color(hex: "edf1f6")],
                                        startPoint: .topLeading,
                                        endPoint: .bottomTrailing
                                    )
                                )
                            }
                        }
                    )
                    .overlay(
                        XOSAsymmetricShape(corner: 20, sharp: 5)
                            .stroke(
                                msg.isUser ? Color.white.opacity(0.32) : s.accentColor.opacity(0.55),
                                lineWidth: 1
                            )
                    )

                if let actionLabel = msg.actionLabel, let appID = msg.actionAppID {
                    Button {
                        s.openApp(appID)
                    } label: {
                        Label(actionLabel, systemImage: "arrow.up.right")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(s.accentColor)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 7)
                            .background(.ultraThinMaterial, in: Capsule())
                            .overlay(Capsule().stroke(s.accentColor.opacity(0.45), lineWidth: 1))
                    }
                    .buttonStyle(.plain)
                }
            }

            if !msg.isUser { Spacer(minLength: 44) }
        }
    }

    private var glassStroke: Color {
        s.isDark ? Color.white.opacity(0.12) : Color.black.opacity(0.08)
    }

    private func submit() {
        let trimmed = prompt.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        prompt = ""
        send(trimmed)
    }

    private func send(_ text: String) {
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
        messages.append(XAIChatMessage(isUser: true, text: text, actionLabel: nil, actionAppID: nil))
        let reply = process(text)
        messages.append(reply)
    }

    // MARK: - Moteur local X-AI
    private func process(_ input: String) -> XAIChatMessage {
        let low = input.lowercased()

        // 1. Créer une note rapide ("note : ...")
        if low.hasPrefix("note:") || low.hasPrefix("note :") {
            let content = input.split(separator: ":", maxSplits: 1).dropFirst().joined().trimmingCharacters(in: .whitespacesAndNewlines)
            if !content.isEmpty {
                let note = XOSNoteItem(title: String(content.prefix(32)), body: content, folder: s.noteFolders.first ?? "Général")
                s.notes.insert(note, at: 0)
                s.persistNotes()
                return XAIChatMessage(
                    isUser: false,
                    text: s.t("Note enregistrée : « \(content) »", "Note saved: \"\(content)\""),
                    actionLabel: s.t("Ouvrir Notes", "Open Notes"),
                    actionAppID: "notes"
                )
            }
        }

        // 2. Minuteur ("minuteur 5 min" / "timer 30 s")
        if low.contains("minuteur") || low.contains("timer") {
            let digits = low.components(separatedBy: CharacterSet.decimalDigits.inverted).joined()
            if let num = Int(digits), num > 0 {
                let secs = (low.contains(" s") || low.contains("sec")) ? num : (low.contains(" h") || low.contains("heure") || low.contains("hour") ? num * 3600 : num * 60)
                s.setTimerDuration(seconds: secs)
                s.startPauseTimer()
                return XAIChatMessage(
                    isUser: false,
                    text: s.t("Minuteur lancé pour \(secs >= 60 ? "\(secs / 60) min" : "\(secs) s").", "Timer started for \(secs >= 60 ? "\(secs / 60) min" : "\(secs) s")."),
                    actionLabel: s.t("Voir l'Horloge", "Open Clock"),
                    actionAppID: "clock"
                )
            }
        }

        // 3. Contrôles système
        if low.contains("mode sombre") || low.contains("dark mode") {
            s.setDarkMode(true)
            return XAIChatMessage(isUser: false, text: s.t("Mode sombre activé.", "Dark mode enabled."), actionLabel: nil, actionAppID: nil)
        }
        if low.contains("mode clair") || low.contains("light mode") {
            s.setDarkMode(false)
            return XAIChatMessage(isUser: false, text: s.t("Mode clair activé.", "Light mode enabled."), actionLabel: nil, actionAppID: nil)
        }
        if low.contains("lampe") || low.contains("torch") || low.contains("flashlight") {
            let turnOff = low.contains("étein") || low.contains("off") || low.contains("coupe")
            s.torchOn = !turnOff
            return XAIChatMessage(isUser: false, text: s.torchOn ? s.t("Lampe allumée.", "Torch turned on.") : s.t("Lampe éteinte.", "Torch turned off."), actionLabel: nil, actionAppID: nil)
        }
        if low.contains("verrouille") || low.contains("lock") {
            s.lock()
            return XAIChatMessage(isUser: false, text: s.t("Écran verrouillé.", "Screen locked."), actionLabel: nil, actionAppID: nil)
        }
        if low.contains("wifi") || low.contains("wi-fi") {
            s.wifiOn.toggle()
            return XAIChatMessage(isUser: false, text: s.wifiOn ? s.t("Wi-Fi activé.", "Wi-Fi enabled.") : s.t("Wi-Fi désactivé.", "Wi-Fi disabled."), actionLabel: nil, actionAppID: nil)
        }
        if low.contains("bluetooth") {
            s.btOn.toggle()
            return XAIChatMessage(isUser: false, text: s.btOn ? s.t("Bluetooth activé.", "Bluetooth enabled.") : s.t("Bluetooth désactivé.", "Bluetooth disabled."), actionLabel: nil, actionAppID: nil)
        }
        if low.contains("avion") || low.contains("airplane") {
            s.airplaneOn.toggle()
            return XAIChatMessage(isUser: false, text: s.airplaneOn ? s.t("Mode avion activé.", "Airplane mode on.") : s.t("Mode avion désactivé.", "Airplane mode off."), actionLabel: nil, actionAppID: nil)
        }
        if low.contains("concentration") || low.contains("focus") {
            s.focusOn.toggle()
            return XAIChatMessage(isUser: false, text: s.focusOn ? s.t("Mode concentration activé.", "Focus mode on.") : s.t("Mode concentration désactivé.", "Focus mode off."), actionLabel: nil, actionAppID: nil)
        }

        // 4. Ouvrir une application
        let appMap: [(keywords: [String], id: String, fr: String, en: String)] = [
            (["réglage", "reglage", "setting"], "settings", "Réglages", "Settings"),
            (["note"], "notes", "Notes", "Notes"),
            (["caméra", "camera"], "camera", "Caméra", "Camera"),
            (["photo", "galerie", "gallery"], "photos", "Photos", "Photos"),
            (["système", "systeme", "system"], "system", "Système", "System"),
            (["horloge", "clock", "alarme", "alarm"], "clock", "Horloge", "Clock"),
            (["calcul", "calc"], "calculator", "Calculatrice", "Calculator")
        ]
        if low.contains("ouvre") || low.contains("lance") || low.contains("open") {
            for entry in appMap {
                if entry.keywords.contains(where: { low.contains($0) }) {
                    return XAIChatMessage(
                        isUser: false,
                        text: s.t("Je peux ouvrir \(entry.fr) tout de suite.", "Ready to open \(entry.en)."),
                        actionLabel: s.t("Ouvrir \(entry.fr)", "Open \(entry.en)"),
                        actionAppID: entry.id
                    )
                }
            }
        }

        // 5. État réel du téléphone
        if low.contains("batterie") || low.contains("battery") {
            UIDevice.current.isBatteryMonitoringEnabled = true
            let raw = UIDevice.current.batteryLevel
            let pct = raw < 0 ? 100 : max(0, min(100, Int((raw * 100).rounded())))
            return XAIChatMessage(
                isUser: false,
                text: s.t("Batterie actuelle : \(pct) %.", "Current battery: \(pct)%."),
                actionLabel: s.t("Voir Système", "Open System"),
                actionAppID: "system"
            )
        }
        if low.contains("heure") || low.contains("time") {
            let f = DateFormatter()
            f.dateFormat = "HH:mm:ss"
            return XAIChatMessage(
                isUser: false,
                text: s.t("Il est \(f.string(from: Date())).", "It is \(f.string(from: Date()))."),
                actionLabel: s.t("Ouvrir Horloge", "Open Clock"),
                actionAppID: "clock"
            )
        }
        if low.contains("date") || low.contains("jour") || low.contains("day") {
            let f = DateFormatter()
            f.locale = Locale(identifier: s.language == .fr ? "fr_FR" : "en_US")
            f.dateStyle = .full
            return XAIChatMessage(isUser: false, text: f.string(from: Date()).capitalized, actionLabel: nil, actionAppID: nil)
        }
        if low.contains("combien") && low.contains("photo") {
            return XAIChatMessage(
                isUser: false,
                text: s.t("Tu as \(s.photos.count) photo(s) dans XOS.", "You have \(s.photos.count) photo(s) in XOS."),
                actionLabel: s.t("Ouvrir Photos", "Open Photos"),
                actionAppID: "photos"
            )
        }
        if low.contains("combien") && low.contains("note") {
            return XAIChatMessage(
                isUser: false,
                text: s.t("Tu as \(s.notes.count) note(s) enregistrée(s).", "You have \(s.notes.count) saved note(s)."),
                actionLabel: s.t("Ouvrir Notes", "Open Notes"),
                actionAppID: "notes"
            )
        }

        // 6. Notification directe
        if low.hasPrefix("notif") {
            let msg = input.replacingOccurrences(of: "notif", with: "", options: .caseInsensitive)
                .trimmingCharacters(in: CharacterSet(charactersIn: " :"))
            let finalMsg = msg.isEmpty ? s.t("Notification envoyée depuis X-AI.", "Notification sent from X-AI.") : msg
            s.showXOSNotification(title: "X-AI", message: finalMsg, symbol: "sparkles", appID: "xai")
            return XAIChatMessage(isUser: false, text: s.t("Notification envoyée.", "Notification sent."), actionLabel: nil, actionAppID: nil)
        }

        // 7. Calcul mathématique instantané
        if let val = XOSCalcEngine.evaluate(input, isDegrees: true), !val.isNaN, !val.isInfinite {
            let str = floor(val) == val ? String(format: "%.0f", val) : String(format: "%.6g", val)
            s.addCalcHistory(expression: input, result: str)
            return XAIChatMessage(
                isUser: false,
                text: "\(input) = \(str)",
                actionLabel: s.t("Ouvrir Calculatrice", "Open Calculator"),
                actionAppID: "calculator"
            )
        }

        // 8. Aide générale
        return XAIChatMessage(
            isUser: false,
            text: s.t(
                "Je fonctionne en local sur XOS. Essaie : « 24 * 17 », « minuteur 5 min », « note : idées », « mode sombre », « batterie » ou « ouvre réglages ».",
                "I run locally on XOS. Try: \"24 * 17\", \"timer 5 min\", \"note: ideas\", \"dark mode\", \"battery\", or \"open settings\"."
            ),
            actionLabel: nil,
            actionAppID: nil
        )
    }
}
