import SwiftUI
import Combine

enum XOSScreen: Equatable { case setup, lock, home, pano, app }

struct XApp: Identifiable, Hashable {
    let id: String
    let name: String
    let glyph: String
    let c1: String
    let c2: String
    var colors: [Color] { [Color(hex: c1), Color(hex: c2)] }
}

let xApps: [XApp] = [
    XApp(id: "ai", name: "X-AI", glyph: "✦", c1: "38bdf8", c2: "6366f1"),
    XApp(id: "notes", name: "Notes", glyph: "▤", c1: "fbbf24", c2: "f43f5e"),
    XApp(id: "settings", name: "Réglages", glyph: "◎", c1: "34d399", c2: "0ea5e9"),
    XApp(id: "system", name: "Système", glyph: "⌬", c1: "a78bfa", c2: "ec4899")
]

let xAccents: [(String, String)] = [("38bdf8", "818cf8"), ("f472b6", "fb923c"), ("34d399", "22d3ee")]

struct NoteItem: Identifiable {
    let id = UUID()
    var title: String
    var body: String
}

struct ChatMsg: Identifiable {
    let id = UUID()
    let me: Bool
    let text: String
}

final class XOSState: ObservableObject {
    @Published var screen: XOSScreen
    @Published var name: String
    @Published var accent: Int
    @Published var recent: [String] = []
    @Published var openAppID: String? = nil
    @Published var showCC = false
    @Published var brightness: Double = 1
    @Published var notes: [NoteItem] = [NoteItem(title: "Bienvenue", body: "Ta première note sur XOS ✨")]
    @Published var chat: [ChatMsg] = [ChatMsg(me: false, text: "Salut 👋 Je suis X-AI. Pose-moi une question !")]

    var accentColor: Color { Color(hex: xAccents[accent].0) }
    var accentColor2: Color { Color(hex: xAccents[accent].1) }

    init() {
        let d = UserDefaults.standard
        name = d.string(forKey: "name") ?? ""
        accent = d.integer(forKey: "accent")
        screen = d.bool(forKey: "setupDone") ? .lock : .setup
    }

    var isSetup: Bool { UserDefaults.standard.bool(forKey: "setupDone") }

    func finishSetup(name: String, pin: String, accent: Int) {
        let d = UserDefaults.standard
        d.set(name, forKey: "name")
        d.set(pin, forKey: "pin") // Prototype : passer au Keychain avant publication
        d.set(accent, forKey: "accent")
        d.set(true, forKey: "setupDone")
        self.name = name
        self.accent = accent
        screen = .lock
    }

    func checkPin(_ pin: String) -> Bool {
        UserDefaults.standard.string(forKey: "pin") == pin
    }

    func unlock() { screen = .home }

    func lock() {
        showCC = false
        openAppID = nil
        screen = .lock
    }

    func goHome() {
        openAppID = nil
        screen = .home
    }

    func openApp(_ id: String) {
        recent.removeAll { $0 == id }
        recent.insert(id, at: 0)
        if recent.count > 8 { recent = Array(recent.prefix(8)) }
        openAppID = id
        screen = .app
    }

    func openPano() {
        guard !recent.isEmpty else { return }
        screen = .pano
    }

    func closeCard(_ id: String) {
        recent.removeAll { $0 == id }
        if recent.isEmpty { goHome() }
    }

    func setAccent(_ i: Int) {
        accent = i
        UserDefaults.standard.set(i, forKey: "accent")
    }

    func resetAll() {
        let d = UserDefaults.standard
        ["setupDone", "name", "pin", "accent"].forEach { d.removeObject(forKey: $0) }
        name = ""
        accent = 0
        recent = []
        openAppID = nil
        showCC = false
        screen = .setup
    }
}
