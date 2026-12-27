import SwiftUI
import Combine
import LocalAuthentication
import AudioToolbox

/// Architecture modulaire XOS : 5 moteurs indépendants pour des performances niveau iOS
/// 1. XOSThemeEngine   — Apparence, accent, fonds d'écran, flou & assombrissement
/// 2. XOSHomeEngine    — Grille, trous & mode édition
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

/// Profils globaux de fluidité et d'animations XOS
enum XOSMotionProfile: String, CaseIterable, Identifiable {
    case fluid   // Défaut : courbes souples et naturelles
    case snappy  // Vive : rapide, tendue et ultra-réactive
    case reduced // Réduite : sobre, sans rebond

    var id: String { rawValue }
}

/// Moteur global de fluidité et de retours haptiques XOS (persistant)
final class XOSMotion: ObservableObject {
    static let shared = XOSMotion()

    private let profileKey = "xos_motion_profile"
    private let hapticsKey = "xos_haptics_enabled"

    @Published var profile: XOSMotionProfile {
        didSet {
            UserDefaults.standard.set(profile.rawValue, forKey: profileKey)
        }
    }

    @Published var hapticsEnabled: Bool {
        didSet {
            UserDefaults.standard.set(hapticsEnabled, forKey: hapticsKey)
        }
    }

    private init() {
        let d = UserDefaults.standard
        if let raw = d.string(forKey: profileKey),
           let saved = XOSMotionProfile(rawValue: raw) {
            self.profile = saved
        } else {
            self.profile = .fluid
        }
        if d.object(forKey: hapticsKey) != nil {
            self.hapticsEnabled = d.bool(forKey: hapticsKey)
        } else {
            self.hapticsEnabled = true
        }
    }

    var isReduced: Bool { profile == .reduced }

    /// Retour élastique d'un panneau (centre de notifications, bannière) : même feeling qu'iOS
    var panelSnap: Animation {
        switch profile {
        case .fluid: return .spring(response: 0.46, dampingFraction: 0.80)
        case .snappy: return .spring(response: 0.32, dampingFraction: 0.92)
        case .reduced: return .easeOut(duration: 0.18)
        }
    }

    /// Glissé qui part vers le haut (fermeture d'une bannière)
    var panelDismiss: Animation {
        switch profile {
        case .fluid: return .spring(response: 0.36, dampingFraction: 0.92)
        case .snappy: return .spring(response: 0.26, dampingFraction: 0.96)
        case .reduced: return .easeIn(duration: 0.14)
        }
    }

    /// Ouverture / fermeture d'apps et Panorama
    /// iOS n'a quasiment pas de rebond sur le zoom d'ouverture d'app (ressort proche du critique) :
    /// dampingFraction élevé = pas d'overshoot visible, juste une décélération douce.
    var appTransition: Animation {
        switch profile {
        case .fluid:
            return .spring(response: 0.46, dampingFraction: 0.90)
        case .snappy:
            return .spring(response: 0.30, dampingFraction: 0.97)
        case .reduced:
            return .easeOut(duration: 0.16)
        }
    }

    /// Ressort "attrapé en vol" qui tient compte de la vitesse du geste au relâché (Centre de
    /// contrôle / notifications, tiroirs). Sans ça, un flick rapide et un relâché lent produisent
    /// la même courbe de retour, ce qui donne un effet de rattrapage saccadé.
    /// `velocity` : vitesse normalisée (en unités de progression 0→1 par seconde).
    func interactiveSnap(velocity: CGFloat) -> Animation {
        switch profile {
        case .fluid:
            return .interpolatingSpring(mass: 1.0, stiffness: 210, damping: 26, initialVelocity: velocity)
        case .snappy:
            return .interpolatingSpring(mass: 0.9, stiffness: 320, damping: 30, initialVelocity: velocity)
        case .reduced:
            return .easeOut(duration: 0.16)
        }
    }

    /// Panneaux (Centre de contrôle, Notifications, modales)
    var panel: Animation {
        switch profile {
        case .fluid:
            return .spring(response: 0.28, dampingFraction: 0.88)
        case .snappy:
            return .spring(response: 0.19, dampingFraction: 0.94)
        case .reduced:
            return .easeOut(duration: 0.12)
        }
    }

    /// Déverrouillage / verrouillage / Setup
    var unlock: Animation {
        switch profile {
        case .fluid:
            return .spring(response: 0.34, dampingFraction: 0.88)
        case .snappy:
            return .spring(response: 0.22, dampingFraction: 0.95)
        case .reduced:
            return .easeOut(duration: 0.15)
        }
    }

    /// Micro-interactions (boutons, onglets, toggles, clavier)
    var micro: Animation {
        switch profile {
        case .fluid:
            return .spring(response: 0.24, dampingFraction: 0.86)
        case .snappy:
            return .spring(response: 0.15, dampingFraction: 0.94)
        case .reduced:
            return .easeOut(duration: 0.10)
        }
    }
}

/// Retours haptiques et sons système légers (natifs iOS)
enum XOSHaptics {
    static func soft() {
        guard XOSMotion.shared.hapticsEnabled else { return }
        UIImpactFeedbackGenerator(style: .soft).impactOccurred()
    }
    static func light() {
        guard XOSMotion.shared.hapticsEnabled else { return }
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
    }
    static func medium() {
        guard XOSMotion.shared.hapticsEnabled else { return }
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
    }
    static func select() {
        guard XOSMotion.shared.hapticsEnabled else { return }
        UISelectionFeedbackGenerator().selectionChanged()
    }
    static func success() {
        guard XOSMotion.shared.hapticsEnabled else { return }
        UINotificationFeedbackGenerator().notificationOccurred(.success)
    }
    static func warning() {
        guard XOSMotion.shared.hapticsEnabled else { return }
        UINotificationFeedbackGenerator().notificationOccurred(.warning)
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
    case ios        // Barre Home Indicator exactement comme iOS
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
