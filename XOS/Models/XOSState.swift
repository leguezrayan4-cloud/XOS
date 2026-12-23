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

enum XOSCCTile: String, CaseIterable, Identifiable {
    case wifi, fiveG, bluetooth, airplane, torch, darkMode, focus, rotation
    var id: String { rawValue }
}

enum XOSIconStyle: String, CaseIterable, Identifiable {
    case accent
    case glass
    case color
    case minimal
    var id: String { rawValue }
}

enum XOSPanoramaOrientation: String, CaseIterable, Identifiable {
    case vertical, horizontal
    var id: String { rawValue }
}

enum XOSPanoramaReleaseMode: String, CaseIterable, Identifiable {
    case immediate, inertia
    var id: String { rawValue }
}

enum XOSPanoramaRevealOrder: String, CaseIterable, Identifiable {
    case random, top, bottom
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
    XOSAppItem(id: "camera",   nameFr: "Caméra",   nameEn: "Camera",   symbol: "camera.fill",               c1: "38bdf8", c2: "2563eb"),
    XOSAppItem(id: "photos",   nameFr: "Photos",   nameEn: "Photos",   symbol: "photo.on.rectangle.angled", c1: "ec4899", c2: "f97316"),
    XOSAppItem(id: "system",   nameFr: "Système",  nameEn: "System",   symbol: "cpu.fill",                  c1: "8b5cf6", c2: "6366f1"),
    XOSAppItem(id: "clock",      nameFr: "Horloge",       nameEn: "Clock",      symbol: "clock.fill",          c1: "0ea5e9", c2: "0284c7"),
    XOSAppItem(id: "calculator", nameFr: "Calculatrice",  nameEn: "Calculator", symbol: "function",            c1: "f97316", c2: "ea580c"),
    XOSAppItem(id: "xai",        nameFr: "X-AI",          nameEn: "X-AI",       symbol: "sparkles",            c1: "06b6d4", c2: "6366f1")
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

struct XOSPhotoItem: Identifiable, Codable, Equatable {
    var id: UUID = UUID()
    var filename: String
    var createdAt: Date = Date()
    var isFavorite: Bool = false
    var caption: String = ""
    var isFrontCamera: Bool = false
    var flashUsed: Bool = false
    var filterName: String = "Normal"
}

struct XOSNoteItem: Identifiable, Codable, Equatable {
    var id: UUID = UUID()
    var title: String = ""
    var body: String = ""
    var folder: String = "Général"
    var isPinned: Bool = false
    var colorIndex: Int = 0 // 0 = neutre, 1..5 = teintes XOS
    var updatedAt: Date = Date()
}

struct XOSWorldClock: Identifiable, Codable, Equatable {
    var id: UUID = UUID()
    var city: String
    var timeZoneID: String
}

struct XOSAlarm: Identifiable, Codable, Equatable {
    var id: UUID = UUID()
    var hour: Int
    var minute: Int
    var label: String = ""
    var isEnabled: Bool = true
    var repeatDays: [Int] = [] // 1 = Lun ... 7 = Dim
}

struct XOSNotification: Identifiable, Codable, Equatable {
    var id: UUID = UUID()
    var appID: String
    var title: String
    var message: String
    var symbol: String
    var createdAt: Date = Date()
    var isRead: Bool = false
}

struct XOSBanner: Identifiable, Equatable {
    var id: UUID = UUID()
    var notificationID: UUID? = nil
    var appID: String = "system"
    var title: String
    var message: String
    var symbol: String
}

struct XOSCalcHistoryItem: Identifiable, Codable, Equatable {
    var id: UUID = UUID()
    var expression: String
    var result: String
    var createdAt: Date = Date()
}

final class XOSState: ObservableObject {
    @Published var setupDone: Bool
    @Published var isUnlocked: Bool = false
    @Published var openAppID: String? = nil
    @Published var recentApps: [String] = []
    @Published var showPano: Bool = false
    @Published var panoramaOrientation: XOSPanoramaOrientation = .vertical
    @Published var panoramaReleaseMode: XOSPanoramaReleaseMode = .immediate
    @Published var panoramaRevealEnabled: Bool = true
    @Published var panoramaFadeDuration: Double = 0.28
    @Published var panoramaRevealInterval: Double = 0.48
    @Published var panoramaRevealOrder: XOSPanoramaRevealOrder = .random

    @Published var language: XOSLanguage
    @Published var isDark: Bool
    @Published var accentIndex: Int
    @Published var lockType: XOSLockType
    @Published var leftShortcut: XOSLockShortcut
    @Published var rightShortcut: XOSLockShortcut
    @Published var torchOn: Bool = false

    // Centre de contrôle / Réglages rapides (personnalisable)
    @Published var showCC: Bool = false
    @Published var brightness: Double = 1.0
    @Published var volume: Double = 0.7
    @Published var wifiOn: Bool = true
    @Published var fiveGOn: Bool = true
    @Published var btOn: Bool = true
    @Published var airplaneOn: Bool = false
    @Published var focusOn: Bool = false
    @Published var rotationLocked: Bool = false
    @Published var enabledCCTiles: [XOSCCTile] = [.wifi, .fiveG, .bluetooth, .airplane, .torch, .darkMode, .focus, .rotation]

    // Personnalisation de l'écran d'accueil
    @Published var iconShape: XOSIconShape
    @Published var iconStyle: XOSIconStyle
    @Published var gridColumns: Int
    @Published var gridRows: Int
    @Published var showAppLabels: Bool

    // Photos XOS (galerie locale)
    @Published var photos: [XOSPhotoItem] = []

    // Notes XOS (persistance locale)
    @Published var notes: [XOSNoteItem] = []
    @Published var noteFolders: [String] = ["Général", "Idées", "Travail"]
    @Published var notesGridMode: Bool = false

    // Horloge XOS (persistance locale + exécution en arrière-plan interne)
    @Published var worldClocks: [XOSWorldClock] = []
    @Published var alarms: [XOSAlarm] = []
    @Published var timerTotalSeconds: Int = 300
    @Published var timerRemainingSeconds: Int = 300
    @Published var timerRunning: Bool = false
    @Published var stopwatchElapsed: TimeInterval = 0
    @Published var stopwatchRunning: Bool = false
    @Published var stopwatchLaps: [TimeInterval] = []
    private var clockTickTimer: Timer?
    private var stopwatchStartDate: Date?
    private var stopwatchBaseElapsed: TimeInterval = 0
    private var lastAlarmTriggerKey: String = ""

    // Système complet de notifications XOS
    @Published var notifications: [XOSNotification] = []
    @Published var showNC: Bool = false
    @Published var activeBanner: XOSBanner? = nil
    @Published var notifBannersEnabled: Bool = true
    @Published var notifBadgesEnabled: Bool = true
    @Published var notifHapticsEnabled: Bool = true

    // Calculatrice XOS (historique local)
    @Published var calcHistory: [XOSCalcHistoryItem] = []
    private var bannerDismissWork: DispatchWorkItem?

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
        panoramaOrientation = XOSPanoramaOrientation(rawValue: d.string(forKey: "xos_pano_orientation") ?? "vertical") ?? .vertical
        panoramaReleaseMode = XOSPanoramaReleaseMode(rawValue: d.string(forKey: "xos_pano_release") ?? "immediate") ?? .immediate
        panoramaRevealEnabled = d.object(forKey: "xos_pano_reveal_enabled") as? Bool ?? true
        let savedFade = d.object(forKey: "xos_pano_fade") as? Double
        panoramaFadeDuration = min(1.0, max(0.08, savedFade ?? 0.28))
        let savedInterval = d.object(forKey: "xos_pano_interval") as? Double
        panoramaRevealInterval = min(1.5, max(0.1, savedInterval ?? 0.48))
        panoramaRevealOrder = XOSPanoramaRevealOrder(rawValue: d.string(forKey: "xos_pano_order") ?? "random") ?? .random

        if let data = d.data(forKey: "xos_photos"),
           let decoded = try? JSONDecoder().decode([XOSPhotoItem].self, from: data) {
            photos = decoded
        }
        if let ndata = d.data(forKey: "xos_notes"),
           let ndecoded = try? JSONDecoder().decode([XOSNoteItem].self, from: ndata) {
            notes = ndecoded
        }
        if let folders = d.stringArray(forKey: "xos_note_folders"), !folders.isEmpty {
            noteFolders = folders
        }
        notesGridMode = d.bool(forKey: "xos_notes_grid")
        if let rawTiles = d.stringArray(forKey: "xos_cc_tiles") {
            let parsed = rawTiles.compactMap { XOSCCTile(rawValue: $0) }
            if !parsed.isEmpty { enabledCCTiles = parsed }
        }
        let savedVol = d.object(forKey: "xos_volume") as? Double
        if let savedVol { volume = savedVol }
        let savedBright = d.object(forKey: "xos_brightness") as? Double
        if let savedBright { brightness = savedBright }

        if let wcData = d.data(forKey: "xos_world_clocks"),
           let wc = try? JSONDecoder().decode([XOSWorldClock].self, from: wcData), !wc.isEmpty {
            worldClocks = wc
        } else {
            let localTZ = TimeZone.current
            let cityName = localTZ.identifier.split(separator: "/").last.map {
                String($0).replacingOccurrences(of: "_", with: " ")
            } ?? "Local"
            worldClocks = [XOSWorldClock(city: cityName, timeZoneID: localTZ.identifier)]
        }
        if let alData = d.data(forKey: "xos_alarms"),
           let al = try? JSONDecoder().decode([XOSAlarm].self, from: alData) {
            alarms = al
        }
        if let nfData = d.data(forKey: "xos_notifications"),
           let nf = try? JSONDecoder().decode([XOSNotification].self, from: nfData) {
            notifications = nf
        }
        notifBannersEnabled = d.object(forKey: "xos_notif_banners") as? Bool ?? true
        notifBadgesEnabled = d.object(forKey: "xos_notif_badges") as? Bool ?? true
        notifHapticsEnabled = d.object(forKey: "xos_notif_haptics") as? Bool ?? true
        if let chData = d.data(forKey: "xos_calc_history"),
           let ch = try? JSONDecoder().decode([XOSCalcHistoryItem].self, from: chData) {
            calcHistory = ch
        }
        startClockEngine()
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
        showCC = false
        showNC = false
        showPano = false
        openAppID = nil
        isUnlocked = false
    }

    func openApp(_ id: String) {
        recentApps.removeAll { $0 == id }
        recentApps.insert(id, at: 0)
        if recentApps.count > 8 {
            recentApps = Array(recentApps.prefix(8))
        }
        showPano = false
        showNC = false
        openAppID = id
        markAppNotificationsRead(id)
    }

    func goHome() {
        showPano = false
        openAppID = nil
    }

    func openPano() {
        if recentApps.isEmpty {
            // Ouvre le panorama avec les applis de base uniquement si aucune n'est lancée
            showPano = true
        } else {
            showPano = true
        }
    }

    func closePano() {
        showPano = false
    }

    func closeAppCard(_ id: String) {
        recentApps.removeAll { $0 == id }
        if openAppID == id {
            openAppID = nil
        }
        if recentApps.isEmpty {
            showPano = false
        }
    }

    func closeAllApps() {
        recentApps.removeAll()
        openAppID = nil
        showPano = false
    }

    func setPanoramaOrientation(_ value: XOSPanoramaOrientation) {
        panoramaOrientation = value
        UserDefaults.standard.set(value.rawValue, forKey: "xos_pano_orientation")
    }

    func setPanoramaReleaseMode(_ value: XOSPanoramaReleaseMode) {
        panoramaReleaseMode = value
        UserDefaults.standard.set(value.rawValue, forKey: "xos_pano_release")
    }

    func setPanoramaRevealEnabled(_ value: Bool) {
        panoramaRevealEnabled = value
        UserDefaults.standard.set(value, forKey: "xos_pano_reveal_enabled")
    }

    func setPanoramaFadeDuration(_ value: Double) {
        panoramaFadeDuration = min(1.0, max(0.08, value))
        UserDefaults.standard.set(panoramaFadeDuration, forKey: "xos_pano_fade")
    }

    func setPanoramaRevealInterval(_ value: Double) {
        panoramaRevealInterval = min(1.5, max(0.1, value))
        UserDefaults.standard.set(panoramaRevealInterval, forKey: "xos_pano_interval")
    }

    func setPanoramaRevealOrder(_ value: XOSPanoramaRevealOrder) {
        panoramaRevealOrder = value
        UserDefaults.standard.set(value.rawValue, forKey: "xos_pano_order")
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

    // MARK: - Stockage local des photos XOS
    private var photosDirectory: URL {
        let base = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        let dir = base.appendingPathComponent("XOSPhotos", isDirectory: true)
        if !FileManager.default.fileExists(atPath: dir.path) {
            try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        }
        return dir
    }

    private func persistPhotosMeta() {
        if let data = try? JSONEncoder().encode(photos) {
            UserDefaults.standard.set(data, forKey: "xos_photos")
        }
    }

    func saveCapturedPhoto(_ image: UIImage, front: Bool, flash: Bool, filter: String) {
        let id = UUID()
        let filename = "\(id.uuidString).jpg"
        let url = photosDirectory.appendingPathComponent(filename)
        if let data = image.jpegData(compressionQuality: 0.88) {
            try? data.write(to: url, options: .atomic)
            let item = XOSPhotoItem(
                id: id,
                filename: filename,
                createdAt: Date(),
                isFavorite: false,
                caption: "",
                isFrontCamera: front,
                flashUsed: flash,
                filterName: filter
            )
            photos.insert(item, at: 0)
            persistPhotosMeta()
        }
    }

    func loadPhotoImage(_ filename: String) -> UIImage? {
        let url = photosDirectory.appendingPathComponent(filename)
        guard let data = try? Data(contentsOf: url) else { return nil }
        return UIImage(data: data)
    }

    func togglePhotoFavorite(_ id: UUID) {
        guard let idx = photos.firstIndex(where: { $0.id == id }) else { return }
        photos[idx].isFavorite.toggle()
        persistPhotosMeta()
    }

    func updatePhotoCaption(_ id: UUID, caption: String) {
        guard let idx = photos.firstIndex(where: { $0.id == id }) else { return }
        photos[idx].caption = caption
        persistPhotosMeta()
    }

    func deletePhoto(_ id: UUID) {
        guard let idx = photos.firstIndex(where: { $0.id == id }) else { return }
        let file = photos[idx].filename
        let url = photosDirectory.appendingPathComponent(file)
        try? FileManager.default.removeItem(at: url)
        photos.remove(at: idx)
        persistPhotosMeta()
    }

    // MARK: - Stockage local des notes XOS
    func persistNotes() {
        if let data = try? JSONEncoder().encode(notes) {
            UserDefaults.standard.set(data, forKey: "xos_notes")
        }
    }

    func setNotesGridMode(_ grid: Bool) {
        notesGridMode = grid
        UserDefaults.standard.set(grid, forKey: "xos_notes_grid")
    }

    func addNoteFolder(_ name: String) {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, !noteFolders.contains(trimmed) else { return }
        noteFolders.append(trimmed)
        UserDefaults.standard.set(noteFolders, forKey: "xos_note_folders")
    }

    func deleteNote(_ id: UUID) {
        notes.removeAll { $0.id == id }
        persistNotes()
    }

    func toggleNotePin(_ id: UUID) {
        guard let idx = notes.firstIndex(where: { $0.id == id }) else { return }
        notes[idx].isPinned.toggle()
        notes[idx].updatedAt = Date()
        persistNotes()
    }

    // MARK: - Centre de contrôle personnalisable
    func persistCCTiles() {
        UserDefaults.standard.set(enabledCCTiles.map(\.rawValue), forKey: "xos_cc_tiles")
    }

    func toggleCCTileEnabled(_ tile: XOSCCTile) {
        if let idx = enabledCCTiles.firstIndex(of: tile) {
            if enabledCCTiles.count > 1 {
                enabledCCTiles.remove(at: idx)
            }
        } else {
            enabledCCTiles.append(tile)
        }
        persistCCTiles()
    }

    func moveCCTileUp(_ tile: XOSCCTile) {
        guard let idx = enabledCCTiles.firstIndex(of: tile), idx > 0 else { return }
        enabledCCTiles.swapAt(idx, idx - 1)
        persistCCTiles()
    }

    func setBrightness(_ value: Double) {
        brightness = max(0.25, min(1.0, value))
        UserDefaults.standard.set(brightness, forKey: "xos_brightness")
    }

    func setVolume(_ value: Double) {
        volume = max(0.0, min(1.0, value))
        UserDefaults.standard.set(volume, forKey: "xos_volume")
    }

    // MARK: - Système complet de notifications XOS
    func persistNotifications() {
        if let data = try? JSONEncoder().encode(notifications) {
            UserDefaults.standard.set(data, forKey: "xos_notifications")
        }
    }

    func badgeCount(for appID: String) -> Int {
        guard notifBadgesEnabled else { return 0 }
        return notifications.filter { $0.appID == appID && !$0.isRead }.count
    }

    func groupedNotifications() -> [(appID: String, items: [XOSNotification])] {
        var order: [String] = []
        var dict: [String: [XOSNotification]] = [:]
        for n in notifications {
            if dict[n.appID] == nil {
                order.append(n.appID)
                dict[n.appID] = []
            }
            dict[n.appID]?.append(n)
        }
        return order.map { ($0, dict[$0] ?? []) }
    }

    func showXOSNotification(title: String, message: String, symbol: String = "bell.fill", appID: String = "system", haptic: Bool = true) {
        let item = XOSNotification(appID: appID, title: title, message: message, symbol: symbol, createdAt: Date(), isRead: false)
        notifications.insert(item, at: 0)
        if notifications.count > 50 {
            notifications = Array(notifications.prefix(50))
        }
        persistNotifications()

        if haptic && notifHapticsEnabled {
            let gen = UINotificationFeedbackGenerator()
            gen.prepare()
            gen.notificationOccurred(.warning)
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.32) {
                UIImpactFeedbackGenerator(style: .heavy).impactOccurred()
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) {
                UIImpactFeedbackGenerator(style: .medium).impactOccurred()
            }
        }

        guard notifBannersEnabled else { return }
        bannerDismissWork?.cancel()
        withAnimation(.spring(response: 0.42, dampingFraction: 0.8)) {
            activeBanner = XOSBanner(notificationID: item.id, appID: appID, title: title, message: message, symbol: symbol)
        }
        let work = DispatchWorkItem { [weak self] in
            withAnimation(.spring(response: 0.35, dampingFraction: 0.9)) {
                self?.activeBanner = nil
            }
        }
        bannerDismissWork = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 5.2, execute: work)
    }

    func dismissXOSNotification() {
        bannerDismissWork?.cancel()
        withAnimation(.spring(response: 0.32, dampingFraction: 0.9)) {
            activeBanner = nil
        }
    }

    func removeNotification(_ id: UUID) {
        notifications.removeAll { $0.id == id }
        persistNotifications()
    }

    func clearNotifications(for appID: String) {
        notifications.removeAll { $0.appID == appID }
        persistNotifications()
    }

    func clearAllNotifications() {
        notifications.removeAll()
        persistNotifications()
    }

    func markAppNotificationsRead(_ appID: String) {
        var changed = false
        for i in notifications.indices where notifications[i].appID == appID && !notifications[i].isRead {
            notifications[i].isRead = true
            changed = true
        }
        if changed { persistNotifications() }
    }

    func setNotifBanners(_ enabled: Bool) {
        notifBannersEnabled = enabled
        UserDefaults.standard.set(enabled, forKey: "xos_notif_banners")
        if !enabled { dismissXOSNotification() }
    }

    func setNotifBadges(_ enabled: Bool) {
        notifBadgesEnabled = enabled
        UserDefaults.standard.set(enabled, forKey: "xos_notif_badges")
    }

    func setNotifHaptics(_ enabled: Bool) {
        notifHapticsEnabled = enabled
        UserDefaults.standard.set(enabled, forKey: "xos_notif_haptics")
    }

    func markAllNotificationsRead() {
        var changed = false
        for i in notifications.indices where !notifications[i].isRead {
            notifications[i].isRead = true
            changed = true
        }
        if changed { persistNotifications() }
    }

    // MARK: - Horloge XOS (Monde, Alarmes, Chrono, Minuteur)
    private func startClockEngine() {
        clockTickTimer?.invalidate()
        clockTickTimer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] _ in
            guard let self = self else { return }
            self.checkAlarms()
            if self.timerRunning {
                if self.timerRemainingSeconds > 1 {
                    self.timerRemainingSeconds -= 1
                } else {
                    self.timerRemainingSeconds = 0
                    self.timerRunning = false
                    self.showXOSNotification(
                        title: self.t("Minuteur terminé", "Timer finished"),
                        message: self.t("Le compte à rebours est arrivé à 00:00.", "The countdown reached 00:00."),
                        symbol: "timer",
                        appID: "clock"
                    )
                }
            }
        }
    }

    private func checkAlarms() {
        let now = Date()
        let cal = Calendar.current
        let comps = cal.dateComponents([.year, .month, .day, .hour, .minute, .weekday], from: now)
        guard let y = comps.year, let m = comps.month, let d = comps.day,
              let h = comps.hour, let min = comps.minute, let wd = comps.weekday else { return }
        // Calendar weekday: 1 = Dim, 2 = Lun ... 7 = Sam -> XOS: 1 = Lun ... 7 = Dim
        let xosDay = wd == 1 ? 7 : wd - 1
        let minuteKey = "\(y)-\(m)-\(d)-\(h)-\(min)"
        guard minuteKey != lastAlarmTriggerKey else { return }

        var changed = false
        for i in alarms.indices {
            let al = alarms[i]
            guard al.isEnabled, al.hour == h, al.minute == min else { continue }
            if al.repeatDays.isEmpty || al.repeatDays.contains(xosDay) {
                lastAlarmTriggerKey = minuteKey
                let formatted = String(format: "%02d:%02d", al.hour, al.minute)
                let label = al.label.isEmpty ? t("Alarme", "Alarm") : al.label
                showXOSNotification(title: label, message: formatted, symbol: "alarm.fill", appID: "clock")
                if al.repeatDays.isEmpty {
                    alarms[i].isEnabled = false
                    changed = true
                }
                break
            }
        }
        if changed { persistAlarms() }
    }

    func persistWorldClocks() {
        if let data = try? JSONEncoder().encode(worldClocks) {
            UserDefaults.standard.set(data, forKey: "xos_world_clocks")
        }
    }

    func addWorldClock(city: String, timeZoneID: String) {
        guard !worldClocks.contains(where: { $0.timeZoneID == timeZoneID }) else { return }
        worldClocks.append(XOSWorldClock(city: city, timeZoneID: timeZoneID))
        persistWorldClocks()
    }

    func removeWorldClock(_ id: UUID) {
        worldClocks.removeAll { $0.id == id }
        persistWorldClocks()
    }

    func persistAlarms() {
        if let data = try? JSONEncoder().encode(alarms) {
            UserDefaults.standard.set(data, forKey: "xos_alarms")
        }
    }

    func addAlarm(_ alarm: XOSAlarm) {
        alarms.append(alarm)
        alarms.sort { ($0.hour * 60 + $0.minute) < ($1.hour * 60 + $1.minute) }
        persistAlarms()
    }

    func updateAlarm(_ alarm: XOSAlarm) {
        guard let idx = alarms.firstIndex(where: { $0.id == alarm.id }) else { return }
        alarms[idx] = alarm
        alarms.sort { ($0.hour * 60 + $0.minute) < ($1.hour * 60 + $1.minute) }
        persistAlarms()
    }

    func toggleAlarm(_ id: UUID) {
        guard let idx = alarms.firstIndex(where: { $0.id == id }) else { return }
        alarms[idx].isEnabled.toggle()
        persistAlarms()
    }

    func deleteAlarm(_ id: UUID) {
        alarms.removeAll { $0.id == id }
        persistAlarms()
    }

    // Minuteur
    func setTimerDuration(seconds: Int) {
        let clamped = max(1, seconds)
        timerTotalSeconds = clamped
        timerRemainingSeconds = clamped
        timerRunning = false
    }

    func startPauseTimer() {
        if timerRunning {
            timerRunning = false
        } else {
            if timerRemainingSeconds <= 0 {
                timerRemainingSeconds = max(1, timerTotalSeconds)
            }
            timerRunning = true
        }
    }

    func resetTimer() {
        timerRunning = false
        timerRemainingSeconds = timerTotalSeconds
    }

    // Chronomètre
    func currentStopwatchElapsed(now: Date = Date()) -> TimeInterval {
        if stopwatchRunning, let start = stopwatchStartDate {
            return stopwatchBaseElapsed + now.timeIntervalSince(start)
        }
        return stopwatchElapsed
    }

    func startPauseStopwatch() {
        if stopwatchRunning {
            stopwatchElapsed = currentStopwatchElapsed()
            stopwatchBaseElapsed = stopwatchElapsed
            stopwatchStartDate = nil
            stopwatchRunning = false
        } else {
            stopwatchBaseElapsed = stopwatchElapsed
            stopwatchStartDate = Date()
            stopwatchRunning = true
        }
    }

    func recordStopwatchLap() {
        let elapsed = currentStopwatchElapsed()
        stopwatchLaps.insert(elapsed, at: 0)
    }

    func resetStopwatch() {
        stopwatchRunning = false
        stopwatchStartDate = nil
        stopwatchElapsed = 0
        stopwatchBaseElapsed = 0
        stopwatchLaps.removeAll()
    }

    // MARK: - Calculatrice (historique local)
    func addCalcHistory(expression: String, result: String) {
        let item = XOSCalcHistoryItem(expression: expression, result: result, createdAt: Date())
        calcHistory.insert(item, at: 0)
        if calcHistory.count > 40 {
            calcHistory = Array(calcHistory.prefix(40))
        }
        if let data = try? JSONEncoder().encode(calcHistory) {
            UserDefaults.standard.set(data, forKey: "xos_calc_history")
        }
    }

    func clearCalcHistory() {
        calcHistory.removeAll()
        UserDefaults.standard.removeObject(forKey: "xos_calc_history")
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
