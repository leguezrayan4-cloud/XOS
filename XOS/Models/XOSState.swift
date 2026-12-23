import SwiftUI
import Combine

enum XOSScreen: Equatable { case setup, lock, home, pano, browser, app }

struct XApp: Identifiable, Hashable {
    let id: String
    let name: String
    let symbol: String
    let c1: String
    let c2: String
    var colors: [Color] { [Color(hex: c1), Color(hex: c2)] }
}

let xApps: [XApp] = [
    XApp(id: "ai", name: "X-AI", symbol: "sparkles", c1: "38bdf8", c2: "6366f1"),
    XApp(id: "notes", name: "Notes", symbol: "note.text", c1: "fbbf24", c2: "f97316"),
    XApp(id: "settings", name: "Réglages", symbol: "gearshape.fill", c1: "64748b", c2: "334155"),
    XApp(id: "system", name: "Système", symbol: "cpu.fill", c1: "8b5cf6", c2: "6366f1")
]

/// Palettes inspirées de Material You (Android) + verre profond (iOS)
struct XTheme: Identifiable {
    let id: Int
    let title: String
    let accent1: String
    let accent2: String
    let bgTop: String
    let bgBottom: String
    let tileText: String
}

let xThemes: [XTheme] = [
    XTheme(id: 0, title: "Obsidienne", accent1: "38bdf8", accent2: "818cf8", bgTop: "0b0f1e", bgBottom: "04050b", tileText: "04101c"),
    XTheme(id: 1, title: "Émeraude",   accent1: "a3e635", accent2: "34d399", bgTop: "091713", bgBottom: "040807", tileText: "07160d"),
    XTheme(id: 2, title: "Titan",      accent1: "e2e8f0", accent2: "94a3b8", bgTop: "14161b", bgBottom: "060709", tileText: "0a0c10"),
    XTheme(id: 3, title: "Aurore",     accent1: "fb7185", accent2: "fb923c", bgTop: "1c0b16", bgBottom: "070409", tileText: "1c070d")
]

struct NoteItem: Identifiable, Codable {
    var id = UUID()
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
    @Published var accent: Int
    @Published var recent: [String] = []
    @Published var openAppID: String? = nil
    @Published var showCC = false
    @Published var brightness: Double = 1.0
    @Published var wifiOn = true
    @Published var fiveGOn = true
    @Published var btOn = true
    @Published var airplaneOn = false
    @Published var torchOn = false
    @Published var focusOn = false
    @Published var dynamicIcons = true
    @Published var notes: [NoteItem] = []
    @Published var chat: [ChatMsg] = []

    var theme: XTheme { xThemes[max(0, min(accent, xThemes.count - 1))] }
    var accentColor: Color { Color(hex: theme.accent1) }
    var accentColor2: Color { Color(hex: theme.accent2) }
    var accentOnColor: Color { Color(hex: theme.tileText) }

    init() {
        let d = UserDefaults.standard
        accent = d.integer(forKey: "accent")
        dynamicIcons = d.object(forKey: "dynamicIcons") as? Bool ?? true
        if let raw = d.data(forKey: "xos_notes"),
           let decoded = try? JSONDecoder().decode([NoteItem].self, from: raw) {
            notes = decoded
        }
        screen = d.bool(forKey: "setupDone") ? .lock : .setup
    }

    var isSetup: Bool { UserDefaults.standard.bool(forKey: "setupDone") }
    var hasPin: Bool {
        guard let p = UserDefaults.standard.string(forKey: "pin") else { return false }
        return p.count == 4
    }

    func finishSetup(pin: String?, accent: Int) {
        let d = UserDefaults.standard
        if let pin = pin, pin.count == 4 {
            d.set(pin, forKey: "pin")
        } else {
            d.removeObject(forKey: "pin")
        }
        d.set(accent, forKey: "accent")
        d.set(true, forKey: "setupDone")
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

    func openBrowser() {
        showCC = false
        screen = .browser
    }

    func closeBrowser() {
        if let id = openAppID, recent.contains(id) {
            screen = .app
        } else {
            screen = .home
        }
    }

    func closeCard(_ id: String) {
        recent.removeAll { $0 == id }
        if recent.isEmpty { goHome() }
    }

    func setAccent(_ i: Int) {
        accent = i
        UserDefaults.standard.set(i, forKey: "accent")
    }

    func toggleDynamicIcons() {
        dynamicIcons.toggle()
        UserDefaults.standard.set(dynamicIcons, forKey: "dynamicIcons")
    }

    func saveNotes() {
        if let data = try? JSONEncoder().encode(notes) {
            UserDefaults.standard.set(data, forKey: "xos_notes")
        }
    }

    func resetAll() {
        let d = UserDefaults.standard
        ["setupDone", "pin", "accent", "dynamicIcons", "xos_notes"].forEach { d.removeObject(forKey: $0) }
        accent = 0
        dynamicIcons = true
        recent = []
        notes = []
        chat = []
        openAppID = nil
        showCC = false
        screen = .setup
    }
}
