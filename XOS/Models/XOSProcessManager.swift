import SwiftUI
import UIKit

/// Les 5 états exacts du cycle de vie d'une app façon iOS
enum XOSAppLifecycleState: String {
    case notRunning
    case inactive
    case active
    case background
    case suspended
}

/// Niveau de confiance d'une app dans XOS
enum XOSAppTrustLevel {
    case system      // Apps système intégrées de confiance (droits de fond privilégiés)
    case thirdParty  // Futures apps tierces / non système
}

/// Gestionnaire de processus invisible façon iOS (cycle de vie 5 états + Jetsam sur alerte mémoire réelle)
final class XOSProcessManager: ObservableObject {
    @Published private(set) var states: [String: XOSAppLifecycleState] = [:]
    @Published private(set) var aliveAppIDs: [String] = []

    private var lastActiveDates: [String: Date] = [:]
    private var activeBackgroundTasks: Set<String> = []
    private var suspendWorkItems: [String: DispatchWorkItem] = [:]
    private var memoryObserver: NSObjectProtocol?

    private static let trustedSystemAppIDs: Set<String> = [
        "settings", "notes", "calculator", "browser", "weather",
        "clock", "camera", "photos", "xstore", "xai", "system",
        "files", "calendar", "contacts", "mail", "messages", "maps", "music"
    ]

    init() {
        memoryObserver = NotificationCenter.default.addObserver(
            forName: UIApplication.didReceiveMemoryWarningNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            self?.handleMemoryWarning()
        }
    }

    deinit {
        if let observer = memoryObserver {
            NotificationCenter.default.removeObserver(observer)
        }
        suspendWorkItems.values.forEach { $0.cancel() }
    }

    func state(of appID: String) -> XOSAppLifecycleState {
        states[appID] ?? .notRunning
    }

    func trustLevel(for appID: String) -> XOSAppTrustLevel {
        if Self.trustedSystemAppIDs.contains(appID) || xBaseApps.contains(where: { $0.id == appID }) {
            return .system
        }
        return .thirdParty
    }

    /// Active une app au premier plan (et place l'ancienne en arrière-plan)
    func activate(_ appID: String, replacing previousID: String? = nil) {
        if let prev = previousID, prev != appID {
            moveToBackground(prev)
        }
        cancelSuspend(for: appID)
        if !aliveAppIDs.contains(appID) {
            aliveAppIDs.insert(appID, at: 0)
        } else {
            aliveAppIDs.removeAll { $0 == appID }
            aliveAppIDs.insert(appID, at: 0)
        }
        lastActiveDates[appID] = Date()
        states[appID] = .active
    }

    /// Passe l'app au premier plan en état Inactive (Centre de contrôle, Notifications, Panorama, alerte)
    func setInactive(_ appID: String?) {
        guard let appID, aliveAppIDs.contains(appID) else { return }
        if states[appID] == .active {
            states[appID] = .inactive
        }
    }

    /// Restaure une app Inactive en Active
    func resumeActive(_ appID: String?) {
        guard let appID, aliveAppIDs.contains(appID) else { return }
        cancelSuspend(for: appID)
        lastActiveDates[appID] = Date()
        states[appID] = .active
    }

    /// Passe une app en Background puis en Suspended après son délai de grâce (sauf tâche de fond active)
    func moveToBackground(_ appID: String?) {
        guard let appID, aliveAppIDs.contains(appID) else { return }
        cancelSuspend(for: appID)
        states[appID] = .background

        // Les apps système avec tâche active (ex: minuteur Horloge) restent en background
        if activeBackgroundTasks.contains(appID) && trustLevel(for: appID) == .system {
            return
        }

        let grace: TimeInterval = trustLevel(for: appID) == .system ? 8.0 : 3.0
        let work = DispatchWorkItem { [weak self] in
            guard let self else { return }
            guard self.states[appID] == .background else { return }
            if self.activeBackgroundTasks.contains(appID) && self.trustLevel(for: appID) == .system {
                return
            }
            self.states[appID] = .suspended
            self.suspendWorkItems.removeValue(forKey: appID)
        }
        suspendWorkItems[appID] = work
        DispatchQueue.main.asyncAfter(deadline: .now() + grace, execute: work)
    }

    /// Marque ou retire une tâche de fond active autorisée (minuteur, rafraîchissement météo, X-AI, X-Store, etc.)
    func setBackgroundTaskActive(_ active: Bool, for appID: String) {
        if active {
            activeBackgroundTasks.insert(appID)
            if states[appID] == .suspended && trustLevel(for: appID) == .system {
                states[appID] = .background
            }
            cancelSuspend(for: appID)
        } else {
            activeBackgroundTasks.remove(appID)
            if states[appID] == .background {
                moveToBackground(appID)
            }
        }
    }

    /// Fermeture forcée par l'utilisateur (carte glissée vers le haut dans Panorama)
    func terminate(_ appID: String) {
        cancelSuspend(for: appID)
        activeBackgroundTasks.remove(appID)
        aliveAppIDs.removeAll { $0 == appID }
        lastActiveDates.removeValue(forKey: appID)
        states[appID] = .notRunning
    }

    /// Éjection silencieuse Jetsam quand iOS signale un manque de RAM :
    /// 1) Apps tierces suspendues les plus anciennes
    /// 2) Apps système suspendues les plus anciennes
    /// Les apps actives, inactives ou avec tâche de fond active ne sont pas coupées en premier.
    func handleMemoryWarning() {
        let suspendedCandidates = aliveAppIDs.filter { states[$0] == .suspended }
        let sorted = suspendedCandidates.sorted { a, b in
            let ta = trustLevel(for: a)
            let tb = trustLevel(for: b)
            if ta != tb {
                return ta == .thirdParty
            }
            let da = lastActiveDates[a] ?? .distantPast
            let db = lastActiveDates[b] ?? .distantPast
            return da < db
        }

        // Libère la moitié des apps suspendues les plus anciennes (au moins 1 si disponible)
        let evictCount = max(sorted.isEmpty ? 0 : 1, (sorted.count + 1) / 2)
        for appID in sorted.prefix(evictCount) {
            cancelSuspend(for: appID)
            aliveAppIDs.removeAll { $0 == appID }
            lastActiveDates.removeValue(forKey: appID)
            states[appID] = .notRunning
        }
    }

    private func cancelSuspend(for appID: String) {
        suspendWorkItems[appID]?.cancel()
        suspendWorkItems.removeValue(forKey: appID)
    }
}
