import SwiftUI
import Combine

enum XOSLanguage: String, CaseIterable, Identifiable {
    case fr, en
    var id: String { rawValue }
    var displayName: String { self == .fr ? "Français" : "English" }
}

enum XOSLockType: String, CaseIterable, Identifiable {
    case none
    case pin4
    case pin6
    case password
    var id: String { rawValue }
}

/// Raccourcis personnalisables de l'écran de verrouillage (modifiables dans Réglages)
enum XOSLockShortcut: String, CaseIterable, Identifiable {
    case none
    case flashlight
    case camera
    var id: String { rawValue }
}

/// Personnalisation des icônes (carré 100 % par défaut)
enum XOSIconShape: String, CaseIterable, Identifiable {
    case square
    case soft
    case rounded
    case circle
    var id: String { rawValue }

    func radius(for size: CGFloat) -> CGFloat {
        switch self {
        case .square: return 0
        case .soft: return size * 0.14
        case .rounded: return size * 0.28
        case .circle: return size / 2
        }
    }
}

enum XOSIconStyle: String, CaseIterable, Identifiable {
    case accent
    case glass
    case color
    case minimal
    var id: String { rawValue }
}

struct XOSAppItem: Identifiable, Hashable {
    let id: String
    let nameFr: String
    let nameEn: String
    let symbol: String
    let c1: String
    let c2: String
}

let xBaseApps: [XOSAppItem] = [
    XOSAppItem(id: "settings", nameFr: "Réglages", nameEn: "Settings", symbol: "gearshape.fill", c1: "64748b", c2: "334155"),
    XOSAppItem(id: "notes",    nameFr: "Notes",    nameEn: "Notes",    symbol: "note.text",      c1: "f59e0b", c2: "ea580c"),
    XOSAppItem(id: "camera",   nameFr: "Caméra",   nameEn: "Camera",   symbol: "camera.fill",    c1: "38bdf8", c2: "2563eb"),
    XOSAppItem(id: "system",   nameFr: "Système",  nameEn: "System",   symbol: "cpu.fill",       c1: "8b5cf6", c2: "6366f1")
]

struct XOSAccent: Identifiable {
    let id: Int
    let hex: String
    var color: Color { Color(hex: hex) }
}

let xAccents: [XOSAccent] = [
    XOSAccent(id: 0, hex: "38bdf8"), // Bleu ciel
    XOSAccent(id: 1, hex: "818cf8"), // Indigo
    XOSAccent(id: 2, hex: "34d399"), // Émeraude
    XOSAccent(id: 3, hex: "fb7185"), // Corail
    XOSAccent(id: 4, hex: "f59e0b")  // Ambre
]

final class XOSState: ObservableObject {
    @Published var setupDone: Bool
    @Published var isUnlocked: Bool = false
    @Published var openAppID: String? = nil

    @Published var language: XOSLanguage
    @Published var isDark: Bool
    @Published var accentIndex: Int
    @Published var lockType: XOSLockType
    @Published var leftShortcut: XOSLockShortcut
    @Published var rightShortcut: XOSLockShortcut
    @Published var torchOn: Bool = false

    // Personnalisation de l'écran d'accueil
    @Published var iconShape: XOSIconShape
    @Published var iconStyle: XOSIconStyle
    @Published var gridColumns: Int
    @Published var gridRows: Int
    @Published var showAppLabels: Bool

    var accentColor: Color {
        xAccents[max(0, min(accentIndex, xAccents.count - 1))].color
    }

    init() {
        let d = UserDefaults.standard
        setupDone = d.bool(forKey: "xos_setup_done")
        language = XOSLanguage(rawValue: d.string(forKey: "xos_lang") ?? "fr") ?? .fr
        isDark = d.object(forKey: "xos_is_dark") as? Bool ?? true
        accentIndex = d.integer(forKey: "xos_accent")
        lockType = XOSLockType(rawValue: d.string(forKey: "xos_lock_type") ?? "none") ?? .none
        leftShortcut = XOSLockShortcut(rawValue: d.string(forKey: "xos_lock_left") ?? "flashlight") ?? .flashlight
        rightShortcut = XOSLockShortcut(rawValue: d.string(forKey: "xos_lock_right") ?? "camera") ?? .camera

        iconShape = XOSIconShape(rawValue: d.string(forKey: "xos_icon_shape") ?? "square") ?? .square
        iconStyle = XOSIconStyle(rawValue: d.string(forKey: "xos_icon_style") ?? "color") ?? .color
        let savedCols = d.integer(forKey: "xos_grid_cols")
        let savedRows = d.integer(forKey: "xos_grid_rows")
        gridColumns = savedCols > 0 ? savedCols : 4
        gridRows = savedRows > 0 ? savedRows : 4
        showAppLabels = d.object(forKey: "xos_show_labels") as? Bool ?? true
    }

    func finishSetup(lockType: XOSLockType, secret: String?) {
        let d = UserDefaults.standard
        d.set(language.rawValue, forKey: "xos_lang")
        d.set(isDark, forKey: "xos_is_dark")
        d.set(accentIndex, forKey: "xos_accent")
        d.set(lockType.rawValue, forKey: "xos_lock_type")
        if let secret = secret, !secret.isEmpty, lockType != .none {
            d.set(secret, forKey: "xos_lock_secret")
        } else {
            d.removeObject(forKey: "xos_lock_secret")
        }
        d.set(true, forKey: "xos_setup_done")
        self.lockType = lockType
        self.setupDone = true
        self.isUnlocked = false
    }

    func checkSecret(_ input: String) -> Bool {
        guard lockType != .none else { return true }
        return UserDefaults.standard.string(forKey: "xos_lock_secret") == input
    }

    func unlock() {
        torchOn = false
        openAppID = nil
        isUnlocked = true
    }

    func lock() {
        openAppID = nil
        isUnlocked = false
    }

    func openApp(_ id: String) {
        openAppID = id
    }

    func goHome() {
        openAppID = nil
    }

    func setLanguage(_ lang: XOSLanguage) {
        language = lang
        UserDefaults.standard.set(lang.rawValue, forKey: "xos_lang")
    }

    func setDarkMode(_ dark: Bool) {
        isDark = dark
        UserDefaults.standard.set(dark, forKey: "xos_is_dark")
    }

    func setAccent(_ index: Int) {
        accentIndex = index
        UserDefaults.standard.set(index, forKey: "xos_accent")
    }

    func updateLock(type: XOSLockType, secret: String?) {
        let d = UserDefaults.standard
        lockType = type
        d.set(type.rawValue, forKey: "xos_lock_type")
        if let secret = secret, !secret.isEmpty, type != .none {
            d.set(secret, forKey: "xos_lock_secret")
        } else {
            d.removeObject(forKey: "xos_lock_secret")
        }
    }

    func setLockShortcuts(left: XOSLockShortcut, right: XOSLockShortcut) {
        leftShortcut = left
        rightShortcut = right
        UserDefaults.standard.set(left.rawValue, forKey: "xos_lock_left")
        UserDefaults.standard.set(right.rawValue, forKey: "xos_lock_right")
    }

    func setHomeCustomization(shape: XOSIconShape? = nil, style: XOSIconStyle? = nil, cols: Int? = nil, rows: Int? = nil, showLabels: Bool? = nil) {
        let d = UserDefaults.standard
        if let shape { iconShape = shape; d.set(shape.rawValue, forKey: "xos_icon_shape") }
        if let style { iconStyle = style; d.set(style.rawValue, forKey: "xos_icon_style") }
        if let cols { gridColumns = cols; d.set(cols, forKey: "xos_grid_cols") }
        if let rows { gridRows = rows; d.set(rows, forKey: "xos_grid_rows") }
        if let showLabels { showAppLabels = showLabels; d.set(showLabels, forKey: "xos_show_labels") }
    }

    func resetSetup() {
        let d = UserDefaults.standard
        ["xos_setup_done", "xos_lock_secret", "xos_lock_type"].forEach { d.removeObject(forKey: $0) }
        lockType = .none
        torchOn = false
        openAppID = nil
        isUnlocked = false
        setupDone = false
    }

    func t(_ fr: String, _ en: String) -> String {
        language == .fr ? fr : en
    }

    func appName(_ app: XOSAppItem) -> String {
        language == .fr ? app.nameFr : app.nameEn
    }
}

extension Color {
    init(hex: String) {
        let v = UInt64(hex, radix: 16) ?? 0
        self.init(
            red: Double((v >> 16) & 0xFF) / 255,
            green: Double((v >> 8) & 0xFF) / 255,
            blue: Double(v & 0xFF) / 255
        )
    }
}
