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
        case .rounded: return size * 0.225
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

struct XOSAppItem: Identifiable, Hashable {
    let id: String
    let nameFr: String
    let nameEn: String
    let symbol: String
    let c1: String
    let c2: String
}

let xBaseApps: [XOSAppItem] = [
    XOSAppItem(id: "settings", nameFr: "Réglages", nameEn: "Settings", symbol: "gearshape.fill",            c1: "64748b", c2: "334155"),
    XOSAppItem(id: "camera",   nameFr: "Caméra",   nameEn: "Camera",   symbol: "camera.fill",               c1: "38bdf8", c2: "2563eb"),
    XOSAppItem(id: "photos",   nameFr: "Photos",   nameEn: "Photos",   symbol: "photo.on.rectangle.angled", c1: "ec4899", c2: "f97316"),
    XOSAppItem(id: "system",   nameFr: "Système",  nameEn: "System",   symbol: "cpu.fill",                  c1: "8b5cf6", c2: "6366f1"),
    XOSAppItem(id: "xstore",   nameFr: "X Store",  nameEn: "X Store",  symbol: "bag.fill",                  c1: "2563eb", c2: "06b6d4")
]

enum XOSWallpaperMode: String, CaseIterable, Identifiable {
    case systemDefault = "default"
    case gradient = "gradient"
    case photo = "photo"
    var id: String { rawValue }
}

enum XOSWallpaperTarget: String, CaseIterable, Identifiable {
    case both, lock, home
    var id: String { rawValue }
}

struct XOSWallpaperGradient: Identifiable {
    let id: Int
    let nameFr: String
    let nameEn: String
    let hexes: [String]
    var colors: [Color] { hexes.map { Color(hex: $0) } }
}

let xWallpaperGradients: [XOSWallpaperGradient] = [
    XOSWallpaperGradient(id: 0, nameFr: "Obsidienne", nameEn: "Obsidian", hexes: ["0b1020", "1b2440", "080b12"]),
    XOSWallpaperGradient(id: 1, nameFr: "Atlantique", nameEn: "Atlantic", hexes: ["0c4a6e", "0284c7", "0f172a"]),
    XOSWallpaperGradient(id: 2, nameFr: "Aurore", nameEn: "Aurora", hexes: ["064e3b", "0d9488", "0f172a"]),
    XOSWallpaperGradient(id: 3, nameFr: "Crépuscule", nameEn: "Dusk", hexes: ["312e81", "6d28d9", "0f172a"]),
    XOSWallpaperGradient(id: 4, nameFr: "Ambre", nameEn: "Amber", hexes: ["7c2d12", "b45309", "111827"]),
    XOSWallpaperGradient(id: 5, nameFr: "Bordeaux", nameEn: "Crimson", hexes: ["4c0519", "9f1239", "09090b"])
]

struct XOSBookmark: Identifiable, Codable, Equatable {
    var id: UUID = UUID()
    var title: String
    var urlString: String
}

struct XOSStoreApp: Identifiable, Codable, Equatable {
    var id: String
    var name: String
    var categoryFr: String
    var categoryEn: String
    var descriptionFr: String
    var descriptionEn: String
    var symbol: String
    var c1: String
    var c2: String
    var sizeMB: Double
    var currentVersion: String
    var latestVersion: String
    var releaseNotesFr: String
    var releaseNotesEn: String
    var isInstalled: Bool = false

    var hasUpdate: Bool { isInstalled && currentVersion != latestVersion }
}

struct XOSHomeLayoutSnapshot: Identifiable, Codable, Equatable {
    var id: UUID = UUID()
    var name: String
    var slots: [String?]
    var savedAt: Date = Date()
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

/// Moteur léger dédié au minuteur pour éviter de redessiner tout XOS chaque seconde
final class XOSClockTicker: ObservableObject {
    @Published var timerRemainingSeconds: Int = 300
    @Published var timerRunning: Bool = false
}

/// Dossier de l'accueil : un nom et les apps qu'il regroupe
struct XOSFolder: Codable, Equatable {
    var name: String
    var appIDs: [String]
}

final class XOSState: ObservableObject {
    /// Positions exactes des icônes sur l'Accueil (non-@Published pour éviter tout lag de redessin)
    var iconFrames: [String: CGRect] = [:]
    /// Dernière icône exactement touchée par l'utilisateur (évite les conflits entre Accueil et Dock)
    var lastTappedIconFrames: [String: CGRect] = [:]

    // 5 moteurs indépendants XOS (architecture modulaire façon iOS)
    let themeEngine = XOSThemeEngine()
    let homeEngine = XOSHomeEngine()
    let navEngine = XOSNavEngine()
    let panelsEngine = XOSPanelsEngine()
    let clockEngine = XOSClockEngine()
    let clockTicker = XOSClockTicker()
    let gestureTracker = XOSGestureTracker()
    var timerRemainingSeconds: Int {
        get { clockTicker.timerRemainingSeconds }
        set { clockTicker.timerRemainingSeconds = newValue }
    }
    var timerRunning: Bool {
        get { clockTicker.timerRunning }
        set {
            clockTicker.timerRunning = newValue
            processManager.setBackgroundTaskActive(newValue, for: "clock")
        }
    }
    @Published var setupDone: Bool
    @Published var isUnlocked: Bool = false
    @Published var unlockRequestID: Int = 0
    @Published var hasSeenCornerUnlockHint: Bool = false
    @Published var faceIDEnabled: Bool = true
    @Published var navBarStyle: XOSNavBarStyle = .notched
    @Published var navNotchShape: XOSNavNotchShape = .dot
    @Published var navBarColorMode: XOSNavBarColorMode = .adaptive
    @Published var navBarCustomHex: String = "38bdf8"
    @Published var adaptForIOS: Bool = true
    @Published var controlStyle: XOSControlStyle = .smokedGlass
    @Published var obsidianStyle: XOSObsidianSubStyle = .titaniumFrost
    @Published var keyboardStyle: XOSKeyboardStyle = .smokedGlass
    @Published var keyboardLayout: XOSKeyboardLayout = .azerty
    @Published var keyboardShowNumberRow: Bool = false
    @Published var keyboardShowSuggestions: Bool = true
    @Published var keyboardShowToolbar: Bool = true
    @Published var keyboardShowCloseButton: Bool = true
    let keyboard = XOSKeyboardManager()
    let processManager = XOSProcessManager()
    @Published var isHomeEditing: Bool = false
    @Published var openAppID: String? = nil
    @Published var recentApps: [String] = []
    @Published var showPano: Bool = false

    @Published var language: XOSLanguage
    @Published var isDark: Bool
    @Published var accentIndex: Int
    @Published var useCustomAccent: Bool = false
    @Published var customAccentHex: String = "38bdf8"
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
    @Published var connectedWiFiNetwork: String? = "XOS_Home_5G"
    @Published var knownWiFiNetworks: [String] = ["XOS_Home_5G", "XOS_Home_2.4G"]

    /// Vrai si le navigateur simulé a accès au réseau (Wi-Fi connecté ou 5G active, hors Mode Avion).
    var hasInternetConnection: Bool {
        guard !airplaneOn else { return false }
        if wifiOn && connectedWiFiNetwork != nil { return true }
        if fiveGOn { return true }
        return false
    }
    @Published var btOn: Bool = true
    @Published var airplaneOn: Bool = false
    @Published var hotspotOn: Bool = false
    @Published var vpnOn: Bool = false
    @Published var focusOn: Bool = false

    // Profil utilisateur local (modifiable dans Réglages)
    @Published var profileName: String = "Utilisateur XOS"
    @Published var profileSubtitle: String = "Compte XOS"
    @Published var profileAvatarData: Data? = nil

    // Dock personnalisable (prêt pour l'étape HomeView / SetupView)
    @Published var dockAppIDs: [String] = ["camera", "photos", "settings", "xstore"]
    @Published var rotationLocked: Bool = false

    // Personnalisation de l'écran d'accueil
    @Published var iconShape: XOSIconShape
    @Published var iconStyle: XOSIconStyle
    @Published var gridColumns: Int
    @Published var gridRows: Int
    @Published var showAppLabels: Bool
    @Published var appOrder: [String] = xBaseApps.map(\.id)
    @Published var homeSlots: [String?] = xBaseApps.map { Optional($0.id) }
    @Published var savedHomeLayouts: [XOSHomeLayoutSnapshot] = []
    @Published var homeLayoutUndoStack: [[String?]] = []
    @Published var homeLayoutRedoStack: [[String?]] = []

    // Fond d'écran XOS (Défaut, Dégradé, Photo)
    @Published var wallpaperMode: XOSWallpaperMode = .systemDefault
    @Published var wallpaperGradientIndex: Int = 0
    @Published var wallpaperPhotoID: UUID? = nil
    @Published var wallpaperCustomGradient: Bool = false
    @Published var lockWallpaperMode: XOSWallpaperMode = .systemDefault
    @Published var lockWallpaperGradientIndex: Int = 0
    @Published var lockWallpaperPhotoID: UUID? = nil
    @Published var lockWallpaperCustomGradient: Bool = false
    @Published var customGradColor1Hex: String = "0f172a"
    @Published var customGradColor2Hex: String = "38bdf8"
    @Published var wallpaperDim: Double = 0.22
    @Published var wallpaperBlur: Double = 0.0

    // Météo XOS (ville sélectionnée)
    @Published var weatherCity: String = "Essaouira"
    @Published var weatherLat: Double = 31.5085
    @Published var weatherLon: Double = -9.7595

    // Navigateur XOS (favoris locaux)
    @Published var browserBookmarks: [XOSBookmark] = []

    // X Store (catalogue local de démonstration — prêt pour futur serveur)
    @Published var storeApps: [XOSStoreApp] = []
    @Published var installingProgress: [String: Double] = [:]
    @Published var storeLastChecked: Date? = nil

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
    /// Apps dont les notifications sont coupées (aucune notification, ni bannière, ni badge)
    @Published var notifMutedApps: Set<String> = []
    /// Apps qui n'affichent pas de bannière (elles restent dans le centre de notifications)
    @Published var notifNoBannerApps: Set<String> = []
    /// Dossiers de l'accueil, indexés par leur identifiant « f:… » présent dans homeSlots
    @Published var folders: [String: XOSFolder] = [:]
    /// Dossier actuellement ouvert dans la fenêtre centrale
    @Published var openFolderID: String? = nil
    /// Ordre des tuiles du centre de contrôle (réorganisable par glisser)
    @Published var ccTiles: [XOSCCTile] = [.wifi, .fiveG, .airplane, .torch, .darkMode, .rotation]
    /// Distance tirée au-delà de l'ouverture du centre (même geste continu vers le verrouillage)
    @Published var ncPullDY: CGFloat = 0
    @Published var activeBanner: XOSBanner? = nil
    @Published var notifBannersEnabled: Bool = true
    @Published var notifBadgesEnabled: Bool = true
    @Published var notifHapticsEnabled: Bool = true
    @Published var notifHideContentLocked: Bool = true

    // Boîte faible vers la vue racine isolée de chaque app (jamais de fuite mémoire)
    final class WeakViewBox {
        weak var view: UIView?
        init(_ view: UIView) { self.view = view }
    }

    // Cache mémoire des captures d'écran exactes des apps (sélecteur fluide 60/120fps)
    var appSnapshots: [String: UIImage] = [:]
    // Registre des vues hôtes non transformées (sans Coin X, sans barre de statut, sans bordures noires)
    var appHostViews: [String: WeakViewBox] = [:]
    // Cache mémoire des photos / fonds d'écran (évite de relire le disque à chaque image)
    private let photoImageCache = NSCache<NSString, UIImage>()

    // Calculatrice XOS (historique local)
    @Published var calcHistory: [XOSCalcHistoryItem] = []
    private var bannerDismissWork: DispatchWorkItem?
    private var debouncedSaveWorks: [String: DispatchWorkItem] = [:]

    private func saveDebounced(_ value: Any, forKey key: String) {
        debouncedSaveWorks[key]?.cancel()
        let work = DispatchWorkItem {
            UserDefaults.standard.set(value, forKey: key)
        }
        debouncedSaveWorks[key] = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.25, execute: work)
    }

    var accentColor: Color {
        if useCustomAccent {
            return Color(hex: customAccentHex)
        }
        return xAccents[max(0, min(accentIndex, xAccents.count - 1))].color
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

        iconShape = XOSIconShape(rawValue: d.string(forKey: "xos_icon_shape") ?? "rounded") ?? .rounded
        iconStyle = XOSIconStyle(rawValue: d.string(forKey: "xos_icon_style") ?? "color") ?? .color
        let savedCols = d.integer(forKey: "xos_grid_cols")
        let savedRows = d.integer(forKey: "xos_grid_rows")
        gridColumns = savedCols > 0 ? savedCols : 4
        gridRows = savedRows > 0 ? savedRows : 6
        showAppLabels = d.object(forKey: "xos_show_labels") as? Bool ?? true
        let defaultOrder = xBaseApps.map(\.id)
        if let savedOrder = d.stringArray(forKey: "xos_app_order") {
            let valid = savedOrder.filter { defaultOrder.contains($0) }
            let missing = defaultOrder.filter { !valid.contains($0) }
            appOrder = valid + missing
        } else {
            appOrder = defaultOrder
        }
        let loadedFolders: [String: XOSFolder] = {
            guard let data = d.data(forKey: "xos_folders"),
                  let decoded = try? JSONDecoder().decode([String: XOSFolder].self, from: data) else { return [:] }
            return decoded
        }()
        folders = loadedFolders
        if let slotsData = d.data(forKey: "xos_home_slots"),
           let decodedSlots = try? JSONDecoder().decode([String?].self, from: slotsData) {
            homeSlots = XOSState.normalizeSlots(decodedSlots, folders: loadedFolders)
        } else {
            homeSlots = appOrder.map { Optional($0) }
        }
        if let layoutsData = d.data(forKey: "xos_saved_home_layouts"),
           let decodedLayouts = try? JSONDecoder().decode([XOSHomeLayoutSnapshot].self, from: layoutsData) {
            savedHomeLayouts = decodedLayouts
        }

        wallpaperMode = XOSWallpaperMode(rawValue: d.string(forKey: "xos_wallpaper_mode") ?? "default") ?? .systemDefault
        wallpaperGradientIndex = max(0, min(d.integer(forKey: "xos_wallpaper_grad"), xWallpaperGradients.count - 1))
        if let rawPhotoID = d.string(forKey: "xos_wallpaper_photo_id") {
            wallpaperPhotoID = UUID(uuidString: rawPhotoID)
        }
        wallpaperCustomGradient = d.bool(forKey: "xos_wallpaper_custom_grad")
        lockWallpaperMode = XOSWallpaperMode(rawValue: d.string(forKey: "xos_lock_wp_mode") ?? (d.string(forKey: "xos_wallpaper_mode") ?? "default")) ?? .systemDefault
        if d.object(forKey: "xos_lock_wp_grad") != nil {
            lockWallpaperGradientIndex = max(0, min(d.integer(forKey: "xos_lock_wp_grad"), xWallpaperGradients.count - 1))
        } else {
            lockWallpaperGradientIndex = wallpaperGradientIndex
        }
        if let rawLockPhotoID = d.string(forKey: "xos_lock_wp_photo_id") {
            lockWallpaperPhotoID = UUID(uuidString: rawLockPhotoID)
        } else {
            lockWallpaperPhotoID = wallpaperPhotoID
        }
        lockWallpaperCustomGradient = d.object(forKey: "xos_lock_wp_custom_grad") as? Bool ?? wallpaperCustomGradient
        if let c1 = d.string(forKey: "xos_custom_grad_c1") { customGradColor1Hex = c1 }
        if let c2 = d.string(forKey: "xos_custom_grad_c2") { customGradColor2Hex = c2 }
        wallpaperDim = d.object(forKey: "xos_wp_dim") as? Double ?? 0.22
        wallpaperBlur = d.object(forKey: "xos_wp_blur") as? Double ?? 0.0
        hasSeenCornerUnlockHint = d.bool(forKey: "xos_seen_corner_hint")
        faceIDEnabled = d.object(forKey: "xos_faceid_enabled") as? Bool ?? true
        navBarStyle = XOSNavBarStyle(rawValue: d.string(forKey: "xos_navbar_style") ?? "notched") ?? .notched
        navNotchShape = XOSNavNotchShape(rawValue: d.string(forKey: "xos_nav_notch_shape") ?? "dot") ?? .dot
        navBarColorMode = XOSNavBarColorMode(rawValue: d.string(forKey: "xos_navbar_color_mode") ?? "adaptive") ?? .adaptive
        if let nch = d.string(forKey: "xos_navbar_custom_hex") { navBarCustomHex = nch }
        adaptForIOS = d.object(forKey: "xos_adapt_for_ios") as? Bool ?? true
        controlStyle = XOSControlStyle(rawValue: d.string(forKey: "xos_control_style") ?? "smokedGlass") ?? .smokedGlass
        let loadedObsidian = XOSObsidianSubStyle(rawValue: d.string(forKey: "xos_obsidian_style") ?? "titaniumFrost") ?? .titaniumFrost
        obsidianStyle = loadedObsidian
        XOSObsidianTheme.shared.subStyle = loadedObsidian
        keyboardStyle = XOSKeyboardStyle(rawValue: d.string(forKey: "xos_keyboard_style") ?? "smokedGlass") ?? .smokedGlass
        keyboardLayout = XOSKeyboardLayout(rawValue: d.string(forKey: "xos_keyboard_layout") ?? "azerty") ?? .azerty
        keyboardShowNumberRow = d.object(forKey: "xos_keyboard_number_row") as? Bool ?? false
        keyboardShowSuggestions = d.object(forKey: "xos_keyboard_suggestions") as? Bool ?? true
        keyboardShowToolbar = d.object(forKey: "xos_keyboard_toolbar") as? Bool ?? true
        keyboardShowCloseButton = d.object(forKey: "xos_keyboard_close_btn") as? Bool ?? true
        useCustomAccent = d.bool(forKey: "xos_use_custom_accent")
        if let cah = d.string(forKey: "xos_custom_accent_hex") { customAccentHex = cah }

        if let savedCity = d.string(forKey: "xos_weather_city"), !savedCity.isEmpty {
            weatherCity = savedCity
        }
        if let savedLat = d.object(forKey: "xos_weather_lat") as? Double,
           let savedLon = d.object(forKey: "xos_weather_lon") as? Double {
            weatherLat = savedLat
            weatherLon = savedLon
        }

        if let bmData = d.data(forKey: "xos_browser_bookmarks"),
           let bm = try? JSONDecoder().decode([XOSBookmark].self, from: bmData) {
            browserBookmarks = bm
        }
        let defaultCatalog = XOSState.defaultStoreCatalog()
        if let stData = d.data(forKey: "xos_store_apps"),
           let st = try? JSONDecoder().decode([XOSStoreApp].self, from: stData), !st.isEmpty {
            var merged = st
            for item in defaultCatalog where !merged.contains(where: { $0.id == item.id }) {
                merged.append(item)
            }
            storeApps = merged
        } else {
            storeApps = defaultCatalog
        }
        // Ajoute les apps X Store déjà installées sur l'écran d'accueil si absentes
        for stApp in storeApps where stApp.isInstalled && !homeSlots.contains(stApp.id) {
            if let hole = homeSlots.firstIndex(where: { $0 == nil }) {
                homeSlots[hole] = stApp.id
            } else {
                homeSlots.append(stApp.id)
            }
        }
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
        if let raw = d.stringArray(forKey: "xos_cc_tiles_v2") {
            let parsed = raw.compactMap { XOSCCTile(rawValue: $0) }
            if !parsed.isEmpty { ccTiles = parsed }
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
        notifMutedApps = Set(d.stringArray(forKey: "xos_notif_muted_apps") ?? [])
        notifNoBannerApps = Set(d.stringArray(forKey: "xos_notif_nobanner_apps") ?? [])
        notifBadgesEnabled = d.object(forKey: "xos_notif_badges") as? Bool ?? true
        notifHapticsEnabled = d.object(forKey: "xos_notif_haptics") as? Bool ?? true
        notifHideContentLocked = d.object(forKey: "xos_notif_hide_locked") as? Bool ?? true
        hotspotOn = d.bool(forKey: "xos_hotspot_on")
        if d.object(forKey: "xos_wifi_connected") != nil {
            let savedNet = d.string(forKey: "xos_wifi_connected") ?? ""
            connectedWiFiNetwork = savedNet.isEmpty ? nil : savedNet
        }
        if let savedKnown = d.stringArray(forKey: "xos_wifi_known"), !savedKnown.isEmpty {
            knownWiFiNetworks = savedKnown
        }
        vpnOn = d.bool(forKey: "xos_vpn_on")
        if let pn = d.string(forKey: "xos_profile_name"), !pn.trimmingCharacters(in: .whitespaces).isEmpty {
            profileName = pn
        }
        if let ps = d.string(forKey: "xos_profile_subtitle"), !ps.trimmingCharacters(in: .whitespaces).isEmpty {
            profileSubtitle = ps
        }
        profileAvatarData = d.data(forKey: "xos_profile_avatar")
        if let savedDock = d.stringArray(forKey: "xos_dock_ids"), !savedDock.isEmpty {
            let available = Set(allAvailableApps.map(\.id))
            var validDock = savedDock.filter { available.contains($0) }
            for base in xBaseApps.map(\.id) where validDock.count < 4 && !validDock.contains(base) {
                validDock.append(base)
            }
            dockAppIDs = Array(validDock.prefix(4))
        }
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

    @Published var softLockFromNC: Bool = false

    func requestUnlock() {
        if softLockFromNC {
            unlock()
            return
        }
        unlockRequestID += 1
    }

    func unlock() {
        torchOn = false
        openAppID = nil
        softLockFromNC = false
        if !hasSeenCornerUnlockHint {
            hasSeenCornerUnlockHint = true
            UserDefaults.standard.set(true, forKey: "xos_seen_corner_hint")
        }
        isUnlocked = true
    }

    func softLock() {
        showCC = false
        showNC = false
        showPano = false
        openAppID = nil
        softLockFromNC = true
        isUnlocked = false
    }

    func lock() {
        let previous = openAppID
        showCC = false
        showNC = false
        showPano = false
        openAppID = nil
        softLockFromNC = false
        isUnlocked = false
        processManager.moveToBackground(previous)
    }

    func registerAppHostView(_ view: UIView, for appID: String) {
        appHostViews[appID] = WeakViewBox(view)
    }


    /// Capture uniquement la vue hôte isolée de l'app (plein écran, sans transformation, sans Coin X ni barre de statut).
    func captureCurrentAppSnapshot() {
        guard let active = openAppID, active != "camera" else { return }
        guard let hostView = appHostViews[active]?.view,
              hostView.window != nil,
              hostView.bounds.width > 10,
              hostView.bounds.height > 10 else { return }
        let format = UIGraphicsImageRendererFormat()
        format.scale = min(UIScreen.main.scale, 2.0)
        format.opaque = true
        let renderer = UIGraphicsImageRenderer(bounds: hostView.bounds, format: format)
        let img = renderer.image { _ in
            hostView.drawHierarchy(in: hostView.bounds, afterScreenUpdates: false)
        }
        appSnapshots[active] = img
    }

    func openApp(_ id: String) {
        lastAppOpenedAt = Date()
        let previous = openAppID
        if previous != id {
            captureCurrentAppSnapshot()
        }
        recentApps.removeAll { $0 == id }
        recentApps.insert(id, at: 0)
        showPano = false
        showNC = false
        openAppID = id
        processManager.activate(id, replacing: previous)
        markAppNotificationsRead(id)
    }

    /// Moment de la dernière ouverture d'app (sert à ignorer le glissement qui a suivi le tap)
    var lastAppOpenedAt: Date = .distantPast

    func goHome() {
        let previous = openAppID
        captureCurrentAppSnapshot()
        showPano = false
        openAppID = nil
        processManager.moveToBackground(previous)
    }

    func openPano() {
        captureCurrentAppSnapshot()
        processManager.setInactive(openAppID)
        showPano = true
    }


    func closeAppCard(_ id: String) {
        processManager.terminate(id)
        appSnapshots.removeValue(forKey: id)
        appHostViews.removeValue(forKey: id)
        recentApps.removeAll { $0 == id }
        if openAppID == id {
            openAppID = nil
        }
        if recentApps.isEmpty {
            openAppID = nil
            showPano = false
        }
    }

    func closeAllApps() {
        for id in processManager.aliveAppIDs {
            processManager.terminate(id)
        }
        appSnapshots.removeAll()
        appHostViews.removeAll()
        recentApps.removeAll()
        openAppID = nil
        showPano = false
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
        useCustomAccent = false
        accentIndex = index
        let d = UserDefaults.standard
        d.set(false, forKey: "xos_use_custom_accent")
        d.set(index, forKey: "xos_accent")
    }

    func setCustomAccent(hex: String) {
        customAccentHex = hex
        useCustomAccent = true
        let d = UserDefaults.standard
        d.set(hex, forKey: "xos_custom_accent_hex")
        d.set(true, forKey: "xos_use_custom_accent")
    }

    func setFaceIDEnabled(_ enabled: Bool) {
        faceIDEnabled = enabled
        UserDefaults.standard.set(enabled, forKey: "xos_faceid_enabled")
    }

    var navBarColor: Color {
        switch navBarColorMode {
        case .accent:
            return accentColor
        case .adaptive:
            return (isDark || !isUnlocked || openAppID == nil) ? .white : .black
        case .custom:
            return Color(hex: navBarCustomHex)
        }
    }

    func setControlStyle(_ style: XOSControlStyle) {
        controlStyle = style
        UserDefaults.standard.set(style.rawValue, forKey: "xos_control_style")
    }

    func setObsidianStyle(_ style: XOSObsidianSubStyle) {
        obsidianStyle = style
        XOSObsidianTheme.shared.subStyle = style
        UserDefaults.standard.set(style.rawValue, forKey: "xos_obsidian_style")
    }

    func setKeyboardStyle(_ style: XOSKeyboardStyle) {
        keyboardStyle = style
        UserDefaults.standard.set(style.rawValue, forKey: "xos_keyboard_style")
    }

    func setKeyboardLayout(_ layout: XOSKeyboardLayout) {
        keyboardLayout = layout
        UserDefaults.standard.set(layout.rawValue, forKey: "xos_keyboard_layout")
    }

    func setKeyboardShowNumberRow(_ value: Bool) {
        keyboardShowNumberRow = value
        UserDefaults.standard.set(value, forKey: "xos_keyboard_number_row")
    }

    func setKeyboardShowSuggestions(_ value: Bool) {
        keyboardShowSuggestions = value
        UserDefaults.standard.set(value, forKey: "xos_keyboard_suggestions")
    }

    func setKeyboardShowToolbar(_ value: Bool) {
        keyboardShowToolbar = value
        UserDefaults.standard.set(value, forKey: "xos_keyboard_toolbar")
    }

    func setKeyboardShowCloseButton(_ value: Bool) {
        keyboardShowCloseButton = value
        UserDefaults.standard.set(value, forKey: "xos_keyboard_close_btn")
    }

    func setNavBarStyle(_ style: XOSNavBarStyle) {
        navBarStyle = style
        UserDefaults.standard.set(style.rawValue, forKey: "xos_navbar_style")
    }

    func setNavNotchShape(_ shape: XOSNavNotchShape) {
        navNotchShape = shape
        UserDefaults.standard.set(shape.rawValue, forKey: "xos_nav_notch_shape")
    }

    func setNavBarColorMode(_ mode: XOSNavBarColorMode) {
        navBarColorMode = mode
        UserDefaults.standard.set(mode.rawValue, forKey: "xos_navbar_color_mode")
    }

    func setNavBarCustomColor(_ color: Color) {
        let hex = color.toHex()
        navBarCustomHex = hex
        UserDefaults.standard.set(hex, forKey: "xos_navbar_custom_hex")
        navBarColorMode = .custom
        UserDefaults.standard.set(XOSNavBarColorMode.custom.rawValue, forKey: "xos_navbar_color_mode")
    }

    func setAdaptForIOS(_ enabled: Bool) {
        adaptForIOS = enabled
        UserDefaults.standard.set(enabled, forKey: "xos_adapt_for_ios")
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
            photoImageCache.setObject(image, forKey: filename as NSString)
            photos.insert(item, at: 0)
            persistPhotosMeta()
        }
    }

    func loadPhotoImage(_ filename: String) -> UIImage? {
        let key = filename as NSString
        if let cached = photoImageCache.object(forKey: key) {
            return cached
        }
        let url = photosDirectory.appendingPathComponent(filename)
        guard let data = try? Data(contentsOf: url), let img = UIImage(data: data) else { return nil }
        photoImageCache.setObject(img, forKey: key)
        return img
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
        photoImageCache.removeObject(forKey: file as NSString)
        let url = photosDirectory.appendingPathComponent(file)
        try? FileManager.default.removeItem(at: url)
        let deletedID = photos[idx].id
        photos.remove(at: idx)
        persistPhotosMeta()
        if wallpaperPhotoID == deletedID {
            setWallpaper(mode: .systemDefault, photoID: nil, target: .home)
        }
        if lockWallpaperPhotoID == deletedID {
            setWallpaper(mode: .systemDefault, photoID: nil, target: .lock)
        }
    }

    func clearFavoritePhotos() {
        for i in photos.indices {
            photos[i].isFavorite = false
        }
        persistPhotosMeta()
    }

    @discardableResult
    func saveImportedPhoto(_ image: UIImage) -> UUID? {
        let id = UUID()
        let filename = "\(id.uuidString).jpg"
        let url = photosDirectory.appendingPathComponent(filename)
        guard let data = image.jpegData(compressionQuality: 0.88) else { return nil }
        try? data.write(to: url, options: .atomic)
        let item = XOSPhotoItem(
            id: id,
            filename: filename,
            createdAt: Date(),
            isFavorite: false,
            caption: t("Importée", "Imported"),
            isFrontCamera: false,
            flashUsed: false,
            filterName: "Import"
        )
        photoImageCache.setObject(image, forKey: filename as NSString)
        photos.insert(item, at: 0)
        persistPhotosMeta()
        return id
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





    func setBrightness(_ value: Double) {
        brightness = max(0.05, min(1.0, value))
        saveDebounced(brightness, forKey: "xos_brightness")
        DispatchQueue.main.async {
            UIScreen.main.brightness = CGFloat(self.brightness)
        }
    }

    /// Déplace la tuile `raw` à la place de `target` et sauvegarde l'ordre
    func moveCCTile(_ raw: String, onto target: XOSCCTile) {
        guard let from = XOSCCTile(rawValue: raw), from != target,
              let fromIdx = ccTiles.firstIndex(of: from),
              let toIdx = ccTiles.firstIndex(of: target) else { return }
        ccTiles.remove(at: fromIdx)
        ccTiles.insert(from, at: toIdx)
        UserDefaults.standard.set(ccTiles.map(\.rawValue), forKey: "xos_cc_tiles_v2")
    }

    func setVolume(_ value: Double) {
        volume = max(0.0, min(1.0, value))
        saveDebounced(volume, forKey: "xos_volume")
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
        // App coupée : aucune notification (pas de centre, pas de bannière, pas de badge)
        if notifMutedApps.contains(appID) { return }
        let item = XOSNotification(appID: appID, title: title, message: message, symbol: symbol, createdAt: Date(), isRead: false)
        notifications.insert(item, at: 0)
        if notifications.count > 50 {
            notifications = Array(notifications.prefix(50))
        }
        persistNotifications()

        if haptic && notifHapticsEnabled && !focusOn {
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

        guard notifBannersEnabled && !focusOn && !notifNoBannerApps.contains(appID) else { return }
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

    func setAppNotifAllowed(_ appID: String, _ allowed: Bool) {
        if allowed { notifMutedApps.remove(appID) } else { notifMutedApps.insert(appID) }
        UserDefaults.standard.set(Array(notifMutedApps), forKey: "xos_notif_muted_apps")
    }

    func setAppBannerAllowed(_ appID: String, _ allowed: Bool) {
        if allowed { notifNoBannerApps.remove(appID) } else { notifNoBannerApps.insert(appID) }
        UserDefaults.standard.set(Array(notifNoBannerApps), forKey: "xos_notif_nobanner_apps")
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

    func setNotifHideContentLocked(_ enabled: Bool) {
        notifHideContentLocked = enabled
        UserDefaults.standard.set(enabled, forKey: "xos_notif_hide_locked")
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
                    self.clockEngine.timerRemainingSeconds = self.timerRemainingSeconds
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

    // MARK: - Ordre des icônes de l'Accueil
    var orderedApps: [XOSAppItem] {
        let lookup = Dictionary(uniqueKeysWithValues: xBaseApps.map { ($0.id, $0) })
        let ordered = appOrder.compactMap { lookup[$0] }
        let missing = xBaseApps.filter { !appOrder.contains($0.id) }
        return ordered + missing
    }



    // MARK: - Grille libre avec trous, décalage intelligent, historique & sauvegardes
    private static func normalizeSlots(_ raw: [String?], folders: [String: XOSFolder]) -> [String?] {
        let validIDs = Set(xBaseApps.map(\.id) + defaultStoreCatalog().map(\.id))
        // Apps rangées dans un dossier : elles ne reviennent jamais sur la grille
        let inFolders = Set(folders.values.flatMap { $0.appIDs })
        var seen = Set<String>()
        var result: [String?] = raw.map { entry in
            guard let id = entry, !seen.contains(id) else { return nil }
            if folders[id] != nil {
                seen.insert(id)
                return id
            }
            guard validIDs.contains(id), !inFolders.contains(id) else { return nil }
            seen.insert(id)
            return id
        }
        for app in xBaseApps where !seen.contains(app.id) && !inFolders.contains(app.id) {
            if let hole = result.firstIndex(where: { $0 == nil }) {
                result[hole] = app.id
            } else {
                result.append(app.id)
            }
            seen.insert(app.id)
        }
        return result
    }

    func persistFolders() {
        if let data = try? JSONEncoder().encode(folders) {
            UserDefaults.standard.set(data, forKey: "xos_folders")
        }
    }

    /// Glisser une app sur une autre (ou sur un dossier) : crée le dossier ou y ajoute l'app
    func mergeHomeSlots(from: Int, into: Int) {
        guard from != into, from >= 0, into >= 0, from < homeSlots.count, into < homeSlots.count,
              let moving = homeSlots[from], !moving.hasPrefix("f:"),
              let target = homeSlots[into] else { return }
        pushHomeUndoSnapshot()
        if folders[target] != nil {
            folders[target]?.appIDs.append(moving)
        } else {
            let token = "f:" + UUID().uuidString
            folders[token] = XOSFolder(name: t("Dossier", "Folder"), appIDs: [target, moving])
            homeSlots[into] = token
        }
        homeSlots[from] = nil
        homeSlots = XOSState.normalizeSlots(homeSlots, folders: folders)
        persistFolders()
        persistHomeSlots()
    }

    /// Bouton « Dossier + » : crée un dossier vide dans la première case libre
    func createEmptyFolder() {
        pushHomeUndoSnapshot()
        let token = "f:" + UUID().uuidString
        folders[token] = XOSFolder(name: t("Nouveau dossier", "New folder"), appIDs: [])
        if let hole = homeSlots.firstIndex(where: { $0 == nil }) {
            homeSlots[hole] = token
        } else {
            homeSlots.append(token)
        }
        homeSlots = XOSState.normalizeSlots(homeSlots, folders: folders)
        persistFolders()
        persistHomeSlots()
    }

    func renameFolder(_ token: String, to name: String) {
        guard folders[token] != nil else { return }
        folders[token]?.name = name
        persistFolders()
    }

    /// Retire une app du dossier. S'il ne reste qu'une app, le dossier disparaît et l'app revient à sa place.
    func removeAppFromFolder(_ appID: String, folder token: String) {
        guard var folder = folders[token] else { return }
        folder.appIDs.removeAll { $0 == appID }
        if folder.appIDs.count >= 2 {
            folders[token] = folder
        } else if let last = folder.appIDs.first, let slot = homeSlots.firstIndex(where: { $0 == token }) {
            homeSlots[slot] = last
            folders.removeValue(forKey: token)
        } else if folder.appIDs.isEmpty {
            if let slot = homeSlots.firstIndex(where: { $0 == token }) { homeSlots[slot] = nil }
            folders.removeValue(forKey: token)
        } else {
            folders[token] = folder
        }
        // L'app retirée revient sur la première case libre de l'accueil
        if !homeSlots.contains(where: { $0 == appID }) {
            if let hole = homeSlots.firstIndex(where: { $0 == nil }) {
                homeSlots[hole] = appID
            } else {
                homeSlots.append(appID)
            }
        }
        homeSlots = XOSState.normalizeSlots(homeSlots, folders: folders)
        persistFolders()
        persistHomeSlots()
    }

    private func persistHomeSlots() {
        // Trim trailing nils beyond minimum needed
        var trimmed = homeSlots
        while let last = trimmed.last, last == nil, trimmed.count > xBaseApps.count {
            trimmed.removeLast()
        }
        if let data = try? JSONEncoder().encode(trimmed) {
            UserDefaults.standard.set(data, forKey: "xos_home_slots")
        }
        appOrder = homeSlots.compactMap { $0 }
        UserDefaults.standard.set(appOrder, forKey: "xos_app_order")
    }

    func trimTrailingEmptyHomePages(slotsPerPage: Int) {
        guard slotsPerPage > 0 else { return }
        var slots = homeSlots
        while let last = slots.last, last == nil, slots.count > slotsPerPage {
            // Only trim if the entire last page is empty
            let totalPages = max(1, Int(ceil(Double(slots.count) / Double(slotsPerPage))))
            let lastPageStart = (totalPages - 1) * slotsPerPage
            let lastPageRange = lastPageStart..<slots.count
            if slots[lastPageRange].allSatisfy({ $0 == nil }) {
                slots.removeSubrange(lastPageRange)
            } else {
                break
            }
        }
        if slots != homeSlots {
            homeSlots = XOSState.normalizeSlots(slots, folders: folders)
            persistHomeSlots()
        }
    }

    private func persistSavedHomeLayouts() {
        if let data = try? JSONEncoder().encode(savedHomeLayouts) {
            UserDefaults.standard.set(data, forKey: "xos_saved_home_layouts")
        }
    }

    private func pushHomeUndoSnapshot() {
        homeLayoutUndoStack.append(homeSlots)
        if homeLayoutUndoStack.count > 30 {
            homeLayoutUndoStack.removeFirst()
        }
        homeLayoutRedoStack.removeAll()
    }

    var canUndoHomeLayout: Bool { !homeLayoutUndoStack.isEmpty }
    var canRedoHomeLayout: Bool { !homeLayoutRedoStack.isEmpty }

    func moveHomeApp(fromSlot: Int, toSlot: Int) {
        guard fromSlot != toSlot, fromSlot >= 0, toSlot >= 0 else { return }
        guard fromSlot < homeSlots.count, let movingID = homeSlots[fromSlot] else { return }

        pushHomeUndoSnapshot()

        var slots = homeSlots
        while slots.count <= toSlot {
            slots.append(nil)
        }

        // Libère la case d'origine (les trous sont conservés)
        slots[fromSlot] = nil

        if slots[toSlot] == nil {
            // Case vide -> pose directement
            slots[toSlot] = movingID
        } else {
            // Case occupée -> décale vers la case libre la plus proche dans la direction du déplacement
            let preferLeft = toSlot > fromSlot
            let firstDir = preferLeft ? -1 : 1
            let secondDir = -firstDir

            func findHole(from start: Int, step: Int) -> Int? {
                var idx = start + step
                while idx >= 0 && idx < slots.count {
                    if slots[idx] == nil { return idx }
                    idx += step
                }
                return nil
            }

            if let hole = findHole(from: toSlot, step: firstDir) {
                if hole < toSlot {
                    for i in hole..<toSlot {
                        slots[i] = slots[i + 1]
                    }
                } else {
                    for i in stride(from: hole, through: toSlot + 1, by: -1) {
                        slots[i] = slots[i - 1]
                    }
                }
                slots[toSlot] = movingID
            } else if let hole = findHole(from: toSlot, step: secondDir) {
                if hole < toSlot {
                    for i in hole..<toSlot {
                        slots[i] = slots[i + 1]
                    }
                } else {
                    for i in stride(from: hole, through: toSlot + 1, by: -1) {
                        slots[i] = slots[i - 1]
                    }
                }
                slots[toSlot] = movingID
            } else {
                // Aucun trou existant -> ajoute à la fin
                slots.append(nil)
                for i in stride(from: slots.count - 1, through: toSlot + 1, by: -1) {
                    slots[i] = slots[i - 1]
                }
                slots[toSlot] = movingID
            }
        }

        homeSlots = XOSState.normalizeSlots(slots, folders: folders)
        persistHomeSlots()
    }

    func undoHomeLayout() {
        guard let prev = homeLayoutUndoStack.popLast() else { return }
        homeLayoutRedoStack.append(homeSlots)
        homeSlots = XOSState.normalizeSlots(prev, folders: folders)
        persistHomeSlots()
    }

    func redoHomeLayout() {
        guard let next = homeLayoutRedoStack.popLast() else { return }
        homeLayoutUndoStack.append(homeSlots)
        homeSlots = XOSState.normalizeSlots(next, folders: folders)
        persistHomeSlots()
    }

    func saveHomeLayout(name: String) {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        let snap = XOSHomeLayoutSnapshot(name: trimmed, slots: homeSlots, savedAt: Date())
        savedHomeLayouts.insert(snap, at: 0)
        persistSavedHomeLayouts()
    }

    func loadHomeLayout(_ snapshot: XOSHomeLayoutSnapshot) {
        pushHomeUndoSnapshot()
        homeSlots = XOSState.normalizeSlots(snapshot.slots, folders: folders)
        persistHomeSlots()
    }

    func deleteHomeLayout(_ id: UUID) {
        savedHomeLayouts.removeAll { $0.id == id }
        persistSavedHomeLayouts()
    }

    // MARK: - Fond d'écran XOS
    func setWallpaper(
        mode: XOSWallpaperMode,
        gradientIndex: Int? = nil,
        photoID: UUID? = nil,
        customGradient: Bool? = nil,
        target: XOSWallpaperTarget = .both
    ) {
        let d = UserDefaults.standard
        if target == .home || target == .both {
            wallpaperMode = mode
            d.set(mode.rawValue, forKey: "xos_wallpaper_mode")
            if let gradientIndex {
                let clamped = max(0, min(gradientIndex, xWallpaperGradients.count - 1))
                wallpaperGradientIndex = clamped
                d.set(clamped, forKey: "xos_wallpaper_grad")
            }
            if let customGradient {
                wallpaperCustomGradient = customGradient
                d.set(customGradient, forKey: "xos_wallpaper_custom_grad")
            }
            if let photoID {
                wallpaperPhotoID = photoID
                d.set(photoID.uuidString, forKey: "xos_wallpaper_photo_id")
            } else if mode != .photo {
                wallpaperPhotoID = nil
                d.removeObject(forKey: "xos_wallpaper_photo_id")
            }
        }
        if target == .lock || target == .both {
            lockWallpaperMode = mode
            d.set(mode.rawValue, forKey: "xos_lock_wp_mode")
            if let gradientIndex {
                let clamped = max(0, min(gradientIndex, xWallpaperGradients.count - 1))
                lockWallpaperGradientIndex = clamped
                d.set(clamped, forKey: "xos_lock_wp_grad")
            }
            if let customGradient {
                lockWallpaperCustomGradient = customGradient
                d.set(customGradient, forKey: "xos_lock_wp_custom_grad")
            }
            if let photoID {
                lockWallpaperPhotoID = photoID
                d.set(photoID.uuidString, forKey: "xos_lock_wp_photo_id")
            } else if mode != .photo {
                lockWallpaperPhotoID = nil
                d.removeObject(forKey: "xos_lock_wp_photo_id")
            }
        }
    }

    func setCustomGradientColors(hex1: String, hex2: String) {
        customGradColor1Hex = hex1
        customGradColor2Hex = hex2
        let d = UserDefaults.standard
        d.set(hex1, forKey: "xos_custom_grad_c1")
        d.set(hex2, forKey: "xos_custom_grad_c2")
    }

    func setWallpaperEffects(dim: Double? = nil, blur: Double? = nil) {
        if let dim {
            wallpaperDim = max(0.0, min(0.7, dim))
            saveDebounced(wallpaperDim, forKey: "xos_wp_dim")
        }
        if let blur {
            wallpaperBlur = max(0.0, min(24.0, blur))
            saveDebounced(wallpaperBlur, forKey: "xos_wp_blur")
        }
    }

    // MARK: - Météo XOS
    func setWeatherLocation(city: String, lat: Double, lon: Double) {
        weatherCity = city
        weatherLat = lat
        weatherLon = lon
        let d = UserDefaults.standard
        d.set(city, forKey: "xos_weather_city")
        d.set(lat, forKey: "xos_weather_lat")
        d.set(lon, forKey: "xos_weather_lon")
    }

    // MARK: - Favoris du navigateur XOS
    func persistBookmarks() {
        if let data = try? JSONEncoder().encode(browserBookmarks) {
            UserDefaults.standard.set(data, forKey: "xos_browser_bookmarks")
        }
    }

    func isBookmarked(_ urlString: String) -> Bool {
        browserBookmarks.contains { $0.urlString == urlString }
    }

    func toggleBookmark(title: String, urlString: String) {
        if let idx = browserBookmarks.firstIndex(where: { $0.urlString == urlString }) {
            browserBookmarks.remove(at: idx)
        } else {
            let cleanTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
            browserBookmarks.insert(XOSBookmark(title: cleanTitle.isEmpty ? urlString : cleanTitle, urlString: urlString), at: 0)
        }
        persistBookmarks()
    }

    func removeBookmark(_ id: UUID) {
        browserBookmarks.removeAll { $0.id == id }
        persistBookmarks()
    }

    // MARK: - X Store (catalogue local de démonstration)
    static func defaultStoreCatalog() -> [XOSStoreApp] {
        [
            XOSStoreApp(
                id: "notes",
                name: "Notes",
                categoryFr: "Productivité",
                categoryEn: "Productivity",
                descriptionFr: "Bloc-notes rapide avec recherche et sauvegarde locale.",
                descriptionEn: "Fast notes app with search and local storage.",
                symbol: "note.text",
                c1: "f59e0b", c2: "ea580c",
                sizeMB: 6.4,
                currentVersion: "1.0", latestVersion: "1.0",
                releaseNotesFr: "Version à jour.",
                releaseNotesEn: "Up to date.",
                isInstalled: false
            ),
            XOSStoreApp(
                id: "clock",
                name: "Horloge",
                categoryFr: "Utilitaires",
                categoryEn: "Utilities",
                descriptionFr: "Horloge mondiale, minuteur et chronomètre.",
                descriptionEn: "World clock, timer, and stopwatch.",
                symbol: "clock.fill",
                c1: "0ea5e9", c2: "0284c7",
                sizeMB: 5.2,
                currentVersion: "1.0", latestVersion: "1.0",
                releaseNotesFr: "Version à jour.",
                releaseNotesEn: "Up to date.",
                isInstalled: false
            ),
            XOSStoreApp(
                id: "calculator",
                name: "Calculatrice",
                categoryFr: "Utilitaires",
                categoryEn: "Utilities",
                descriptionFr: "Calculatrice fluide avec historique des calculs.",
                descriptionEn: "Smooth calculator with calculation history.",
                symbol: "function",
                c1: "f97316", c2: "ea580c",
                sizeMB: 4.1,
                currentVersion: "1.0", latestVersion: "1.0",
                releaseNotesFr: "Version à jour.",
                releaseNotesEn: "Up to date.",
                isInstalled: false
            ),
            XOSStoreApp(
                id: "xai",
                name: "X-AI",
                categoryFr: "Intelligence",
                categoryEn: "Intelligence",
                descriptionFr: "Assistant intelligent intégré à XOS.",
                descriptionEn: "Smart assistant integrated with XOS.",
                symbol: "sparkles",
                c1: "06b6d4", c2: "6366f1",
                sizeMB: 19.8,
                currentVersion: "1.0", latestVersion: "1.0",
                releaseNotesFr: "Version à jour.",
                releaseNotesEn: "Up to date.",
                isInstalled: false
            ),
            XOSStoreApp(
                id: "weather",
                name: "Météo",
                categoryFr: "Informations",
                categoryEn: "Weather",
                descriptionFr: "Prévisions en direct et suivi des villes.",
                descriptionEn: "Live forecasts and saved cities.",
                symbol: "cloud.sun.fill",
                c1: "38bdf8", c2: "0369a1",
                sizeMB: 11.3,
                currentVersion: "1.0", latestVersion: "1.0",
                releaseNotesFr: "Version à jour.",
                releaseNotesEn: "Up to date.",
                isInstalled: false
            ),
            XOSStoreApp(
                id: "browser",
                name: "Navigateur",
                categoryFr: "Web",
                categoryEn: "Web",
                descriptionFr: "Navigateur léger avec favoris locaux.",
                descriptionEn: "Lightweight browser with local bookmarks.",
                symbol: "safari.fill",
                c1: "0ea5e9", c2: "2563eb",
                sizeMB: 16.5,
                currentVersion: "1.0", latestVersion: "1.0",
                releaseNotesFr: "Version à jour.",
                releaseNotesEn: "Up to date.",
                isInstalled: false
            ),
            XOSStoreApp(
                id: "store_music",
                name: "X Music",
                categoryFr: "Musique",
                categoryEn: "Music",
                descriptionFr: "Lecteur audio minimaliste avec listes de lecture locales.",
                descriptionEn: "Minimal audio player with local playlists.",
                symbol: "music.note",
                c1: "ec4899", c2: "8b5cf6",
                sizeMB: 18.4,
                currentVersion: "1.0", latestVersion: "1.2",
                releaseNotesFr: "Égaliseur amélioré et lecture en arrière-plan plus fluide.",
                releaseNotesEn: "Improved equalizer and smoother background playback.",
                isInstalled: false
            ),
            XOSStoreApp(
                id: "store_files",
                name: "X Files",
                categoryFr: "Utilitaires",
                categoryEn: "Utilities",
                descriptionFr: "Explorateur rapide de documents et dossiers locaux.",
                descriptionEn: "Fast local document and folder browser.",
                symbol: "folder.fill",
                c1: "0ea5e9", c2: "0369a1",
                sizeMB: 12.1,
                currentVersion: "1.0", latestVersion: "1.1",
                releaseNotesFr: "Aperçu PDF accéléré et tri par date.",
                releaseNotesEn: "Faster PDF preview and date sorting.",
                isInstalled: false
            ),
            XOSStoreApp(
                id: "store_calendar",
                name: "X Calendar",
                categoryFr: "Organisation",
                categoryEn: "Productivity",
                descriptionFr: "Agenda clair avec rappels colorés et vue semaine.",
                descriptionEn: "Clear calendar with colored reminders and week view.",
                symbol: "calendar",
                c1: "f59e0b", c2: "ea580c",
                sizeMB: 9.8,
                currentVersion: "1.0", latestVersion: "1.0",
                releaseNotesFr: "Version à jour.",
                releaseNotesEn: "Up to date.",
                isInstalled: false
            ),
            XOSStoreApp(
                id: "store_translate",
                name: "X Translate",
                categoryFr: "Langues",
                categoryEn: "Languages",
                descriptionFr: "Traduction instantanée français, anglais, arabe et espagnol.",
                descriptionEn: "Instant translation for French, English, Arabic, and Spanish.",
                symbol: "character.bubble.fill",
                c1: "10b981", c2: "0d9488",
                sizeMB: 24.6,
                currentVersion: "1.0", latestVersion: "1.0",
                releaseNotesFr: "Version à jour.",
                releaseNotesEn: "Up to date.",
                isInstalled: false
            ),
            XOSStoreApp(
                id: "store_maps",
                name: "X Maps",
                categoryFr: "Navigation",
                categoryEn: "Navigation",
                descriptionFr: "Cartes vectorielles et favoris de lieux.",
                descriptionEn: "Vector maps and favorite places.",
                symbol: "map.fill",
                c1: "34d399", c2: "0284c7",
                sizeMB: 31.2,
                currentVersion: "1.0", latestVersion: "1.0",
                releaseNotesFr: "Version à jour.",
                releaseNotesEn: "Up to date.",
                isInstalled: false
            ),
            XOSStoreApp(
                id: "store_mail",
                name: "X Mail",
                categoryFr: "Communication",
                categoryEn: "Communication",
                descriptionFr: "Boîte de réception épurée sans distraction.",
                descriptionEn: "Clean, distraction-free inbox.",
                symbol: "envelope.fill",
                c1: "6366f1", c2: "4338ca",
                sizeMB: 14.5,
                currentVersion: "1.0", latestVersion: "1.0",
                releaseNotesFr: "Version à jour.",
                releaseNotesEn: "Up to date.",
                isInstalled: false
            )
        ]
    }

    func persistStoreApps() {
        if let data = try? JSONEncoder().encode(storeApps) {
            UserDefaults.standard.set(data, forKey: "xos_store_apps")
        }
    }

    func isStoreApp(_ id: String) -> Bool {
        id.hasPrefix("store_") || storeApps.contains(where: { $0.id == id })
    }

    var allAvailableApps: [XOSAppItem] {
        let extras: [XOSAppItem] = storeApps
            .filter { $0.isInstalled || installingProgress[$0.id] != nil }
            .map {
                XOSAppItem(
                    id: $0.id,
                    nameFr: $0.name,
                    nameEn: $0.name,
                    symbol: $0.symbol,
                    c1: $0.c1,
                    c2: $0.c2
                )
            }
        return xBaseApps + extras
    }

    func beginInstallStoreApp(_ id: String) {
        guard hasInternetConnection else { return }
        guard let idx = storeApps.firstIndex(where: { $0.id == id }) else { return }
        guard installingProgress[id] == nil else { return }
        let appName = storeApps[idx].name
        let appSymbol = storeApps[idx].symbol

        installingProgress[id] = 0.08
        let steps: [(Double, Double)] = [
            (0.45, 0.28),
            (0.95, 0.56),
            (1.45, 0.82),
            (1.95, 1.00)
        ]
        for (delay, value) in steps {
            DispatchQueue.main.asyncAfter(deadline: .now() + delay) { [weak self] in
                guard let self, self.installingProgress[id] != nil else { return }
                if value >= 1.0 {
                    self.installingProgress.removeValue(forKey: id)
                    self.installStoreApp(id)
                    // L'icône apparaît sur l'accueil seulement maintenant, une fois installée
                    if !self.homeSlots.contains(id) {
                        if let hole = self.homeSlots.firstIndex(where: { $0 == nil }) {
                            self.homeSlots[hole] = id
                        } else {
                            self.homeSlots.append(id)
                        }
                        self.persistHomeSlots()
                    }
                    XOSHaptics.medium()
                    self.showXOSNotification(
                        title: appName,
                        message: self.t("Application installée sur l’écran d’accueil.", "App installed on your Home screen."),
                        symbol: appSymbol,
                        appID: id,
                        haptic: true
                    )
                } else {
                    self.installingProgress[id] = value
                }
            }
        }
    }

    /// Annule une installation en cours : l'app n'est pas installée et n'apparaît pas sur l'accueil
    func cancelInstallStoreApp(_ id: String) {
        guard installingProgress[id] != nil else { return }
        installingProgress.removeValue(forKey: id)
        XOSHaptics.light()
    }

    func installStoreApp(_ id: String) {
        guard let idx = storeApps.firstIndex(where: { $0.id == id }) else { return }
        storeApps[idx].isInstalled = true
        storeApps[idx].currentVersion = storeApps[idx].latestVersion
        if !homeSlots.contains(id) {
            if let hole = homeSlots.firstIndex(where: { $0 == nil }) {
                homeSlots[hole] = id
            } else {
                homeSlots.append(id)
            }
            persistHomeSlots()
        }
        persistStoreApps()
    }

    func uninstallStoreApps(_ ids: Set<String>) {
        for i in storeApps.indices where ids.contains(storeApps[i].id) {
            storeApps[i].isInstalled = false
        }
        for id in ids {
            installingProgress.removeValue(forKey: id)
            for slotIdx in homeSlots.indices where homeSlots[slotIdx] == id {
                homeSlots[slotIdx] = nil
            }
            recentApps.removeAll { $0 == id }
            if openAppID == id {
                openAppID = nil
            }
        }
        let cleanedDock = dockAppIDs.filter { !ids.contains($0) }
        if cleanedDock.count != dockAppIDs.count {
            let replacement = xBaseApps.map(\.id).filter { !cleanedDock.contains($0) }
            var nextDock = cleanedDock
            for r in replacement where nextDock.count < 4 {
                nextDock.append(r)
            }
            setDockAppIDs(nextDock)
        }
        persistHomeSlots()
        persistStoreApps()
    }

    func updateStoreApp(_ id: String) {
        guard let idx = storeApps.firstIndex(where: { $0.id == id }) else { return }
        storeApps[idx].currentVersion = storeApps[idx].latestVersion
        persistStoreApps()
    }

    func updateAllStoreApps() {
        for i in storeApps.indices where storeApps[i].hasUpdate {
            storeApps[i].currentVersion = storeApps[i].latestVersion
        }
        persistStoreApps()
    }

    func simulateServerUpdateCheck() {
        // Pour la démonstration : marque jusqu'à 2 apps installées comme ayant une nouvelle version si aucune n'est disponible
        let already = storeApps.filter { $0.hasUpdate }.count
        if already == 0 {
            var bumped = 0
            for i in storeApps.indices where storeApps[i].isInstalled && bumped < 2 {
                let parts = storeApps[i].currentVersion.split(separator: ".").compactMap { Int($0) }
                let major = parts.first ?? 1
                let minor = (parts.count > 1 ? parts[1] : 0) + 1
                storeApps[i].latestVersion = "\(major).\(minor)"
                storeApps[i].releaseNotesFr = "Améliorations de stabilité et performances."
                storeApps[i].releaseNotesEn = "Stability and performance improvements."
                bumped += 1
            }
            persistStoreApps()
        }
        storeLastChecked = Date()
    }

    // MARK: - Profil local, réseau & Dock personnalisable
    func setHotspot(_ on: Bool) {
        hotspotOn = on
        UserDefaults.standard.set(on, forKey: "xos_hotspot_on")
    }

    func setVPN(_ on: Bool) {
        vpnOn = on
        UserDefaults.standard.set(on, forKey: "xos_vpn_on")
    }

    func setProfile(name: String, subtitle: String) {
        let cleanName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanSub = subtitle.trimmingCharacters(in: .whitespacesAndNewlines)
        profileName = cleanName.isEmpty ? "Utilisateur XOS" : cleanName
        profileSubtitle = cleanSub.isEmpty ? "Compte XOS" : cleanSub
        UserDefaults.standard.set(profileName, forKey: "xos_profile_name")
        UserDefaults.standard.set(profileSubtitle, forKey: "xos_profile_subtitle")
    }

    func setProfileAvatar(_ data: Data?) {
        profileAvatarData = data
        if let data {
            UserDefaults.standard.set(data, forKey: "xos_profile_avatar")
        } else {
            UserDefaults.standard.removeObject(forKey: "xos_profile_avatar")
        }
    }

    func setDockAppIDs(_ ids: [String]) {
        let unique = ids.reduce(into: [String]()) { acc, id in
            if !acc.contains(id) { acc.append(id) }
        }
        dockAppIDs = Array(unique.prefix(4))
        UserDefaults.standard.set(dockAppIDs, forKey: "xos_dock_ids")
    }

    func swapDockSlots(_ a: Int, _ b: Int) {
        guard dockAppIDs.indices.contains(a), dockAppIDs.indices.contains(b), a != b else { return }
        var copy = dockAppIDs
        copy.swapAt(a, b)
        setDockAppIDs(copy)
    }



    func connectWiFi(_ network: String) {
        wifiOn = true
        connectedWiFiNetwork = network
        if !knownWiFiNetworks.contains(network) {
            knownWiFiNetworks.insert(network, at: 0)
        }
        UserDefaults.standard.set(network, forKey: "xos_wifi_connected")
        UserDefaults.standard.set(knownWiFiNetworks, forKey: "xos_wifi_known")
    }

    func disconnectWiFi() {
        connectedWiFiNetwork = nil
        UserDefaults.standard.set("", forKey: "xos_wifi_connected")
    }

    func forgetWiFi(_ network: String) {
        knownWiFiNetworks.removeAll { $0 == network }
        if connectedWiFiNetwork == network {
            connectedWiFiNetwork = nil
            UserDefaults.standard.set("", forKey: "xos_wifi_connected")
        }
        UserDefaults.standard.set(knownWiFiNetworks, forKey: "xos_wifi_known")
    }

}



extension Color {
    init(hex: String) {
        let clean = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        let v = UInt64(clean, radix: 16) ?? 0
        self.init(
            red: Double((v >> 16) & 0xFF) / 255,
            green: Double((v >> 8) & 0xFF) / 255,
            blue: Double(v & 0xFF) / 255
        )
    }

    func toHex() -> String {
        let ui = UIColor(self)
        var r: CGFloat = 0
        var g: CGFloat = 0
        var b: CGFloat = 0
        var a: CGFloat = 0
        guard ui.getRed(&r, green: &g, blue: &b, alpha: &a) else {
            return "38bdf8"
        }
        return String(format: "%02x%02x%02x", Int(round(r * 255)), Int(round(g * 255)), Int(round(b * 255)))
    }
}


enum XOSFormatters {
    private static var cache: [String: DateFormatter] = [:]
    static func string(_ date: Date, format: String, localeID: String) -> String {
        let key = "\(localeID)|\(format)"
        let f: DateFormatter
        if let existing = cache[key] {
            f = existing
        } else {
            let nf = DateFormatter()
            nf.locale = Locale(identifier: localeID)
            nf.dateFormat = format
            cache[key] = nf
            f = nf
        }
        return f.string(from: date)
    }

    static func fullDate(_ date: Date, localeID: String) -> String {
        let key = "\(localeID)|fullDate"
        let f: DateFormatter
        if let existing = cache[key] {
            f = existing
        } else {
            let nf = DateFormatter()
            nf.locale = Locale(identifier: localeID)
            nf.dateStyle = .full
            cache[key] = nf
            f = nf
        }
        return f.string(from: date).capitalized
    }

    static func shortDateTime(_ date: Date, localeID: String) -> String {
        let key = "\(localeID)|shortDateTime"
        let f: DateFormatter
        if let existing = cache[key] {
            f = existing
        } else {
            let nf = DateFormatter()
            nf.locale = Locale(identifier: localeID)
            nf.dateStyle = .short
            nf.timeStyle = .short
            cache[key] = nf
            f = nf
        }
        return f.string(from: date)
    }
}
