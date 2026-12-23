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
    @Published var language: XOSLanguage
    @Published var isDark: Bool
    @Published var accentIndex: Int
    @Published var lockType: XOSLockType
    @Published var leftShortcut: XOSLockShortcut
    @Published var rightShortcut: XOSLockShortcut
    @Published var torchOn: Bool = false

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
        isUnlocked = true
    }

    func lock() {
        isUnlocked = false
    }

    func setLockShortcuts(left: XOSLockShortcut, right: XOSLockShortcut) {
        leftShortcut = left
        rightShortcut = right
        UserDefaults.standard.set(left.rawValue, forKey: "xos_lock_left")
        UserDefaults.standard.set(right.rawValue, forKey: "xos_lock_right")
    }

    func resetSetup() {
        let d = UserDefaults.standard
        ["xos_setup_done", "xos_lock_secret", "xos_lock_type"].forEach { d.removeObject(forKey: $0) }
        lockType = .none
        torchOn = false
        isUnlocked = false
        setupDone = false
    }

    func t(_ fr: String, _ en: String) -> String {
        language == .fr ? fr : en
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
