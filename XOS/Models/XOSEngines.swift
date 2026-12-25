import SwiftUI
import Combine
import LocalAuthentication
import AudioToolbox

/// Architecture modulaire XOS : 5 moteurs indépendants pour des performances niveau iOS
/// 1. XOSThemeEngine   — Apparence, accent, fonds d'écran, flou & assombrissement
/// 2. XOSHomeEngine    — Grille, trous, mode édition, ordre & taille des widgets
/// 3. XOSNavEngine     — App active, apps récentes vivantes, Panorama
/// 4. XOSPanelsEngine  — Notifications, Centre de contrôle, sliders & tuiles
/// 5. XOSClockEngine   — Minuteur isolé (les tics de 1 s ne redessinent pas tout l'OS)

final class XOSThemeEngine: ObservableObject {
    @Published var isDark: Bool = true
    @Published var accentIndex: Int = 0
    @Published var useCustomAccent: Bool = false
    @Published var customAccentHex: String = "38bdf8"
    @Published var wallpaperMode: XOSWallpaperMode = .systemDefault
    @Published var lockWallpaperMode: XOSWallpaperMode = .systemDefault
    @Published var wallpaperDim: Double = 0.22
    @Published var wallpaperBlur: Double = 0.0
}

final class XOSHomeEngine: ObservableObject {
    @Published var isEditing: Bool = false
    @Published var widgetOrder: [String] = ["clock", "battery", "timer"]
    @Published var widgetSize: XOSWidgetSize = .standard

    func moveWidget(_ id: String, direction: Int) {
        guard let idx = widgetOrder.firstIndex(of: id) else { return }
        let target = idx + direction
        guard target >= 0 && target < widgetOrder.count else { return }
        widgetOrder.swapAt(idx, target)
        UserDefaults.standard.set(widgetOrder, forKey: "xos_widget_order")
    }

    func loadSavedOrder() {
        if let saved = UserDefaults.standard.stringArray(forKey: "xos_widget_order"), !saved.isEmpty {
            let valid = saved.filter { ["clock", "battery", "timer"].contains($0) }
            let missing = ["clock", "battery", "timer"].filter { !valid.contains($0) }
            widgetOrder = valid + missing
        }
    }
}

final class XOSNavEngine: ObservableObject {
    @Published var openAppID: String? = nil
    @Published var showPano: Bool = false
    @Published var recentApps: [String] = []
}

final class XOSPanelsEngine: ObservableObject {
    @Published var showNC: Bool = false
    @Published var showCC: Bool = false
    @Published var brightness: Double = 1.0
    @Published var volume: Double = 0.7
}

final class XOSClockEngine: ObservableObject {
    @Published var timerRemainingSeconds: Int = 300
    @Published var timerRunning: Bool = false
}

/// Service biométrique réel (Face ID / Touch ID via LocalAuthentication)
enum XOSBiometrics {
    static func availableType() -> LABiometryType {
        let ctx = LAContext()
        var err: NSError?
        guard ctx.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: &err) else {
            return .none
        }
        return ctx.biometryType
    }

    static func authenticate(reason: String, completion: @escaping (Bool) -> Void) {
        let ctx = LAContext()
        var err: NSError?
        guard ctx.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: &err) else {
            DispatchQueue.main.async { completion(false) }
            return
        }
        // Protection anti-crash TCC : ne lance jamais Face ID sans NSFaceIDUsageDescription
        if ctx.biometryType == .faceID {
            let desc = Bundle.main.object(forInfoDictionaryKey: "NSFaceIDUsageDescription") as? String ?? ""
            guard !desc.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
                DispatchQueue.main.async { completion(false) }
                return
            }
        }
        ctx.evaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, localizedReason: reason) { success, _ in
            DispatchQueue.main.async {
                completion(success)
            }
        }
    }
}


/// Suivi live du geste Coin X (séparé de XOSState pour ne pas redessiner tout l'OS à chaque image)
final class XOSGestureTracker: ObservableObject {
    @Published var cornerDrag: CGSize = .zero
}

/// Retours haptiques et sons système légers (natifs iOS)
enum XOSHaptics {
    static func light() {
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
    }
    static func medium() {
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
    }
    static func select() {
        UISelectionFeedbackGenerator().selectionChanged()
    }
    static func tapSound() {
        AudioServicesPlaySystemSound(1104)
    }
    static func lockSound() {
        AudioServicesPlaySystemSound(1100)
    }
}


/// Styles de la barre de navigation XOS en bas de l'écran
enum XOSNavBarStyle: String, CaseIterable, Identifiable {
    case notched    // Barre coupée par une forme au centre (défaut)
    case segmented  // 3 traits horizontaux avec des trous
    case arc        // Petit arc de cercle courbé façon iOS
    var id: String { rawValue }
}

/// Forme centrale de la barre à encoche
enum XOSNavNotchShape: String, CaseIterable, Identifiable {
    case dot
    case square
    case diamond
    case pill
    case star
    var id: String { rawValue }
}

/// Mode de couleur de la barre de navigation
enum XOSNavBarColorMode: String, CaseIterable, Identifiable {
    case accent
    case adaptive
    case custom
    var id: String { rawValue }
}
