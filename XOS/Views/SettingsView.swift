import SwiftUI
import PhotosUI

/// Étape 4 de XOS : Application Réglages
/// Grandes cartes de réglages avec aperçu en direct en haut.
/// Aucune option de réinitialisation du démarrage.
private enum XOSSettingsPage: String, Identifiable {
    case wifi, display, home, keyboard, lock, notifications, general
    var id: String { rawValue }
}

struct SettingsView: View {
    @EnvironmentObject var s: XOSState
    @ObservedObject private var motion = XOSMotion.shared
    @State private var motionDemoPulse: Bool = false

    @State private var activePage: XOSSettingsPage? = nil
    @State private var showLockEditor = false
    @State private var showProfileEditor = false
    @State private var draftProfileName = ""
    @State private var draftProfileSubtitle = ""
    @State private var pickedAvatarItem: PhotosPickerItem? = nil
    @State private var pendingLockType: XOSLockType = .pin4
    @State private var firstSecret: String? = nil
    @State private var passwordInput = ""
    @State private var lockError: String? = nil
    @State private var searchText = ""
    @State private var wallpaperTarget: XOSWallpaperTarget = .both
    @State private var pickedWallpaperItem: PhotosPickerItem? = nil
    @State private var pendingWiFiNetwork: String? = nil
    @State private var wifiPasswordDraft: String = ""
    @State private var showWiFiPasswordAlert: Bool = false

    var body: some View {
        ZStack {
            VStack(spacing: 0) {
                HStack {
                    if activePage != nil {
                        Button {
                            withAnimation(.spring(response: 0.32, dampingFraction: 0.88)) {
                                activePage = nil
                            }
                        } label: {
                            HStack(spacing: 4) {
                                Image(systemName: "chevron.left")
                                    .font(.subheadline.weight(.semibold))
                                Text(s.t("Réglages", "Settings"))
                                    .font(.subheadline.weight(.medium))
                            }
                            .foregroundStyle(s.accentColor)
                        }
                        .buttonStyle(.plain)
                        Spacer()
                        Text(pageTitle(for: activePage))
                            .font(.headline.weight(.semibold))
                        Spacer()
                        Color.clear.frame(width: 72, height: 1)
                    } else {
                        Text(s.t("Réglages", "Settings"))
                            .font(.system(size: 32, weight: .bold, design: .rounded))
                            .foregroundStyle(s.isDark ? Color.white : Color.black)
                        Spacer()
                    }
                }
                .padding(.horizontal, 18)
                .padding(.top, 6)
                .padding(.bottom, 10)

                ZStack {
                    if let page = activePage {
                        ScrollView {
                            VStack(spacing: 16) {
                                subPageContent(page)
                            }
                            .padding(.horizontal, 18)
                            .padding(.top, 4)
                            .padding(.bottom, 82)
                        }
                        .scrollIndicators(.hidden)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .transition(.opacity)
                    } else if !searchText.trimmingCharacters(in: .whitespaces).isEmpty {
                        ScrollView {
                            VStack(spacing: 16) {
                                searchResultsContent
                            }
                            .padding(.horizontal, 18)
                            .padding(.top, 4)
                            .padding(.bottom, 96)
                        }
                        .id("settings_search_results")
                        .scrollIndicators(.hidden)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .transition(.opacity)
                    } else {
                        ScrollView {
                            VStack(spacing: 16) {
                                mainHubContent
                            }
                            .padding(.horizontal, 18)
                            .padding(.top, 4)
                            .padding(.bottom, 96)
                        }
                        .id("settings_main_hub")
                        .scrollIndicators(.hidden)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .transition(.opacity)
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }

            if activePage == nil {
                VStack {
                    Spacer()
                    HStack(spacing: 10) {
                        Image(systemName: "magnifyingglass")
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(s.accentColor.opacity(0.9))
                        XOSTextField(
                            id: "settings_search",
                            placeholder: s.t("Rechercher", "Search"),
                            text: $searchText
                        )
                        if !searchText.isEmpty {
                            Button { searchText = "" } label: {
                                Image(systemName: "xmark.circle.fill")
                                    .foregroundStyle(.secondary)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.horizontal, 16)
                    .frame(height: 46)
                    .xosCard(isDark: s.isDark, accent: s.accentColor, corner: 22, sharp: 6, glowIntensity: 0.9)
                    .padding(.leading, 18)
                    .padding(.trailing, 58)
                    .padding(.bottom, 14)
                }
            }

            if showLockEditor {
                lockEditorSheet
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .animation(.spring(response: 0.36, dampingFraction: 0.88), value: showLockEditor)
        .xosModal(isPresented: $showProfileEditor, title: s.t("Profil XOS", "XOS Profile")) {
            profileEditorSheet
        }
        .xosDialog(
            isPresented: $showWiFiPasswordAlert,
            title: pendingWiFiNetwork ?? "Wi-Fi",
            message: s.t("Saisis n’importe quel mot de passe pour simuler la connexion à ce réseau.", "Enter any password to simulate joining this network."),
            textFieldPlaceholder: s.t("Mot de passe (simulé)", "Password (simulated)"),
            textFieldIsSecure: true,
            textBinding: $wifiPasswordDraft,
            cancelTitle: s.t("Annuler", "Cancel"),
            actions: [
                XOSModalAction(title: s.t("Se connecter", "Join"), isPrimary: true) {
                    if let net = pendingWiFiNetwork {
                        s.connectWiFi(net)
                    }
                    wifiPasswordDraft = ""
                    pendingWiFiNetwork = nil
                }
            ]
        )
    }

    private var mainHubContent: some View {
        VStack(spacing: 16) {
            Button {
                draftProfileName = s.profileName
                draftProfileSubtitle = s.profileSubtitle
                showProfileEditor = true
            } label: {
                HStack(spacing: 14) {
                    profileAvatarView(size: 56)
                    VStack(alignment: .leading, spacing: 3) {
                        Text(s.profileName)
                            .font(.headline.weight(.semibold))
                            .foregroundStyle(s.isDark ? .white : .black)
                            .lineLimit(1)
                        Text(s.profileSubtitle)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                    }
                    Spacer()
                    Image(systemName: "chevron.right")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)
                }
                .padding(14)
                .xosCard(isDark: s.isDark, accent: s.accentColor, corner: 24, sharp: 6, glowIntensity: 0.8)
            }
            .buttonStyle(.plain)

            VStack(spacing: 0) {
                toggleRow(icon: "airplane", title: s.t("Mode Avion", "Airplane Mode"), isOn: $s.airplaneOn)
                rowDivider
                navRow(
                    icon: "wifi",
                    title: "Wi-Fi",
                    status: s.airplaneOn ? s.t("Désactivé", "Off") : (s.wifiOn ? (s.connectedWiFiNetwork ?? s.t("Non connecté", "Not connected")) : s.t("Non", "Off")),
                    page: .wifi
                )
                rowDivider
                toggleRow(icon: "dot.radiowaves.left.and.right", title: "Bluetooth", status: s.btOn ? s.t("Activé", "On") : s.t("Non connecté", "Off"), isOn: $s.btOn)
                rowDivider
                toggleRow(icon: "antenna.radiowaves.left.and.right", title: s.t("Données cellulaires", "Cellular"), status: s.fiveGOn ? "5G" : s.t("Non", "Off"), isOn: $s.fiveGOn)
                rowDivider
                toggleRow(icon: "personalhotspot", title: s.t("Partage de connexion", "Personal Hotspot"), status: s.hotspotOn ? s.t("Actif", "On") : s.t("Non", "Off"), isOn: Binding(get: { s.hotspotOn }, set: { s.setHotspot($0) }))
                rowDivider
                infoRow(icon: "battery.100", title: s.t("Batterie", "Battery"), value: "\(batteryLevelText())%")
                rowDivider
                toggleRow(icon: "network.badge.shield.half.filled", title: "VPN", isOn: Binding(get: { s.vpnOn }, set: { s.setVPN($0) }))
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 4)
            .xosCard(isDark: s.isDark, accent: s.accentColor, corner: 24, sharp: 6, glowIntensity: 0.72)

            VStack(spacing: 0) {
                navRow(icon: "gearshape.fill", title: s.t("Général", "General"), page: .general)
                rowDivider
                navRow(icon: "sun.max.fill", title: s.t("Affichage et fond d’écran", "Display & Wallpaper"), page: .display)
                rowDivider
                navRow(icon: "square.grid.2x2.fill", title: s.t("Écran d’accueil", "Home Screen"), page: .home)
                rowDivider
                navRow(icon: "keyboard", title: s.t("Clavier XOS", "XOS Keyboard"), page: .keyboard)
                rowDivider
                navRow(icon: "faceid", title: s.t("Écran verrouillé et Face ID", "Lock Screen & Face ID"), page: .lock)
                rowDivider
                navRow(icon: "bell.badge.fill", title: s.t("Notifications", "Notifications"), page: .notifications)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 4)
            .xosCard(isDark: s.isDark, accent: s.accentColor, corner: 24, sharp: 6, glowIntensity: 0.72)
        }
    }

    @ViewBuilder
    private func subPageContent(_ page: XOSSettingsPage) -> some View {
        switch page {
        case .wifi:
            AnyView(Group {
            wifiSubPage
            })
        case .display:
            AnyView(Group {
            livePreviewCard
            obsidianStyleCard
            motionStyleCard
            appearanceCard
            wallpaperCard
            })
        case .home:
            AnyView(Group {
            homeScreenCard
            navBarCard
            controlStyleCard
            })
        case .keyboard:
            AnyView(Group {
            keyboardStyleCard
            })
        case .lock:
            AnyView(Group {
            lockScreenCard
            })
        case .notifications:
            AnyView(Group {
            notificationsCard
            })
        case .general:
            AnyView(Group {
            languageCard
            settingsCard(title: s.t("À propos de XOS", "About XOS"), icon: "info.circle.fill") {
                VStack(spacing: 8) {
                    HStack {
                        Text(s.t("Système", "System")).foregroundStyle(.secondary)
                        Spacer()
                        Text("XOS 1.0").fontWeight(.semibold)
                    }
                    HStack {
                        Text(s.t("Apps dans le dock", "Dock apps")).foregroundStyle(.secondary)
                        Spacer()
                        Text("\(s.dockAppIDs.count) / 4").fontWeight(.semibold)
                    }
                    Button {
                        s.setDockAppIDs(["camera", "photos", "settings", "xstore"])
                    } label: {
                        Text(s.t("Réinitialiser le dock par défaut", "Reset default dock"))
                            .font(.caption.weight(.semibold))
                            .frame(maxWidth: .infinity)
                            .frame(height: 36)
                    }
                    .buttonStyle(XOSSmokedButtonStyle(isDark: s.isDark, accent: s.accentColor, corner: 12, sharp: 4))
                    .padding(.top, 4)
                }
            }
            })
        }
    }

    private var searchResultsContent: some View {
        VStack(spacing: 14) {
            if matchesAny(["Profil", "Profile", "Compte", "Account", "Nom", "Photo", s.profileName]) {
                Button {
                    draftProfileName = s.profileName
                    draftProfileSubtitle = s.profileSubtitle
                    showProfileEditor = true
                } label: {
                    HStack(spacing: 14) {
                        profileAvatarView(size: 48)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(s.profileName).font(.headline.weight(.semibold)).foregroundStyle(s.isDark ? .white : .black)
                            Text(s.profileSubtitle).font(.caption).foregroundStyle(.secondary)
                        }
                        Spacer()
                        Image(systemName: "chevron.right").font(.caption.weight(.semibold)).foregroundStyle(.secondary)
                    }
                    .padding(12)
                    .xosCard(isDark: s.isDark, accent: s.accentColor, corner: 22, sharp: 6, glowIntensity: 0.78)
                }
                .buttonStyle(.plain)
            }
            if matchesAny(["Avion", "Airplane", "Wi-Fi", "Wifi", "Bluetooth", "Cellulaire", "Cellular", "5G", "Partage", "Hotspot", "Batterie", "Battery", "VPN", "Réseau", "Network"]) {
                VStack(spacing: 0) {
                    if matchesAny(["Avion", "Airplane", "Réseau", "Network"]) {
                        toggleRow(icon: "airplane", title: s.t("Mode Avion", "Airplane Mode"), isOn: $s.airplaneOn)
                    }
                    if matchesAny(["Wi-Fi", "Wifi", "Réseau", "Network"]) {
                        toggleRow(icon: "wifi", title: "Wi-Fi", status: s.wifiOn ? s.t("Activé", "On") : s.t("Non connecté", "Off"), isOn: $s.wifiOn)
                    }
                    if matchesAny(["Bluetooth", "Réseau", "Network"]) {
                        toggleRow(icon: "dot.radiowaves.left.and.right", title: "Bluetooth", status: s.btOn ? s.t("Activé", "On") : s.t("Non connecté", "Off"), isOn: $s.btOn)
                    }
                    if matchesAny(["Cellulaire", "Cellular", "5G", "Réseau", "Network"]) {
                        toggleRow(icon: "antenna.radiowaves.left.and.right", title: s.t("Données cellulaires", "Cellular"), status: s.fiveGOn ? "5G" : s.t("Non", "Off"), isOn: $s.fiveGOn)
                    }
                    if matchesAny(["Partage", "Hotspot", "Réseau", "Network"]) {
                        toggleRow(icon: "personalhotspot", title: s.t("Partage de connexion", "Personal Hotspot"), status: s.hotspotOn ? s.t("Actif", "On") : s.t("Non", "Off"), isOn: Binding(get: { s.hotspotOn }, set: { s.setHotspot($0) }))
                    }
                    if matchesAny(["Batterie", "Battery"]) {
                        infoRow(icon: "battery.100", title: s.t("Batterie", "Battery"), value: "\(batteryLevelText())%")
                    }
                    if matchesAny(["VPN", "Réseau", "Network"]) {
                        toggleRow(icon: "network.badge.shield.half.filled", title: "VPN", isOn: Binding(get: { s.vpnOn }, set: { s.setVPN($0) }))
                    }
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 4)
                .xosCard(isDark: s.isDark, accent: s.accentColor, corner: 22, sharp: 6, glowIntensity: 0.72)
            }
            if matchesAny(["Apparence", "Appearance", "Couleur", "Accent", "Sombre", "Clair", "Dark", "Light"]) { appearanceCard }
            if matchesAny(["Fond", "Wallpaper", "Dégradé", "Photo", "Flou"]) { wallpaperCard }
            if matchesAny(["Accueil", "Home", "Icône", "Grille", "Dock"]) { homeScreenCard }
            if matchesAny(["Barre", "Bar", "Navigation", "Encoche", "Notch", "Arc", "Segment", "Couleur", "iOS", "Adaptation"]) { navBarCard }
            if matchesAny(["Obsidian", "Titanium", "Cyber", "Ember", "Verre", "Style", "Thème", "Theme", "A2", "A3", "A4"]) { obsidianStyleCard }
            if matchesAny(["Fluidité", "Fluid", "Animation", "Animations", "Vitesse", "Speed", "Haptique", "Haptics", "Vibration", "Vibrations", "Retours", "Transitions"]) { motionStyleCard }
            if matchesAny(["Interrupteur", "Toggle", "Curseur", "Slider", "Style", "Contrôle", "Control", "Verre", "Bloc"]) { controlStyleCard }
            if matchesAny(["Clavier", "Keyboard", "Touche", "AZERTY", "Néon", "Neon"]) { keyboardStyleCard }
            if matchesAny(["Verrouillage", "Lock", "Code", "Face ID", "Raccourci"]) { lockScreenCard }
            if matchesAny(["Notifications", "Bannière", "Badge", "Vibration", "Masquer"]) { notificationsCard }
            if matchesAny(["Langue", "Language", "Français", "English"]) { languageCard }
        }
    }

    private var profileEditorSheet: some View {
        ScrollView {
            VStack(spacing: 16) {
                HStack(spacing: 14) {
                    profileAvatarView(size: 62)
                    VStack(alignment: .leading, spacing: 6) {
                        PhotosPicker(selection: $pickedAvatarItem, matching: .images) {
                            Text(s.t("Choisir une photo", "Choose photo"))
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(s.accentColor)
                        }
                        .onChange(of: pickedAvatarItem) { newItem in
                            guard let newItem else { return }
                            Task {
                                if let data = try? await newItem.loadTransferable(type: Data.self) {
                                    await MainActor.run {
                                        s.setProfileAvatar(data)
                                        pickedAvatarItem = nil
                                    }
                                }
                            }
                        }
                        if s.profileAvatarData != nil {
                            Button(s.t("Retirer la photo", "Remove photo"), role: .destructive) {
                                s.setProfileAvatar(nil)
                            }
                            .font(.caption)
                        }
                    }
                    Spacer()
                }

                VStack(alignment: .leading, spacing: 8) {
                    Text(s.t("Identité", "Identity"))
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)
                    XOSTextField(id: "settings_profile_name", placeholder: s.t("Nom", "Name"), text: $draftProfileName)
                        .padding(.horizontal, 12)
                        .frame(height: 40)
                        .xosCard(isDark: s.isDark, accent: s.accentColor, corner: 12, sharp: 3, glowIntensity: 0.45)
                    XOSTextField(id: "settings_profile_subtitle", placeholder: s.t("Sous-titre", "Subtitle"), text: $draftProfileSubtitle)
                        .padding(.horizontal, 12)
                        .frame(height: 40)
                        .xosCard(isDark: s.isDark, accent: s.accentColor, corner: 12, sharp: 3, glowIntensity: 0.45)
                }

                HStack(spacing: 10) {
                    Button {
                        XOSHaptics.light()
                        showProfileEditor = false
                    } label: {
                        Text(s.t("Annuler", "Cancel"))
                            .font(.subheadline.weight(.medium))
                            .frame(maxWidth: .infinity)
                            .frame(height: 42)
                    }
                    .buttonStyle(XOSSmokedButtonStyle(isDark: s.isDark, accent: s.accentColor, isPrimary: false, corner: 12, sharp: 3))

                    Button {
                        XOSHaptics.light()
                        s.setProfile(name: draftProfileName, subtitle: draftProfileSubtitle)
                        showProfileEditor = false
                    } label: {
                        Text(s.t("Enregistrer", "Save"))
                            .font(.subheadline.weight(.semibold))
                            .frame(maxWidth: .infinity)
                            .frame(height: 42)
                    }
                    .buttonStyle(XOSSmokedButtonStyle(isDark: s.isDark, accent: s.accentColor, isPrimary: true, corner: 12, sharp: 3))
                }
            }
            .padding(16)
        }
    }

    @ViewBuilder
    private func profileAvatarView(size: CGFloat) -> some View {
        if let data = s.profileAvatarData, let ui = UIImage(data: data) {
            Image(uiImage: ui)
                .resizable()
                .scaledToFill()
                .frame(width: size, height: size)
                .clipShape(Circle())
                .overlay(Circle().stroke(s.accentColor.opacity(0.6), lineWidth: 1.5))
        } else {
            let initials = s.profileName
                .split(separator: " ")
                .prefix(2)
                .compactMap { $0.first }
                .map(String.init)
                .joined()
                .uppercased()
            ZStack {
                Circle().fill(s.accentColor.opacity(0.24)).frame(width: size, height: size)
                Text(initials.isEmpty ? "X" : initials)
                    .font(.system(size: size * 0.36, weight: .bold, design: .rounded))
                    .foregroundStyle(s.accentColor)
            }
            .overlay(Circle().stroke(s.accentColor.opacity(0.5), lineWidth: 1.2))
        }
    }

    private func iconBadge(_ systemName: String) -> some View {
        Image(systemName: systemName)
            .font(.system(size: 14, weight: .semibold))
            .foregroundStyle(.white)
            .frame(width: 28, height: 28)
            .background(s.accentColor.opacity(0.88), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
    }

    private var rowDivider: some View {
        Divider().padding(.leading, 42).opacity(0.35)
    }

    private func toggleRow(icon: String, title: String, status: String? = nil, isOn: Binding<Bool>) -> some View {
        HStack(spacing: 12) {
            iconBadge(icon)
            Text(title).font(.subheadline.weight(.medium))
            Spacer()
            if let status {
                Text(status).font(.caption).foregroundStyle(.secondary)
            }
            XOSToggle(isOn: isOn, style: s.controlStyle, accent: s.accentColor, isDark: s.isDark)
        }
        .frame(minHeight: 46)
    }

    private func infoRow(icon: String, title: String, value: String) -> some View {
        HStack(spacing: 12) {
            iconBadge(icon)
            Text(title).font(.subheadline.weight(.medium))
            Spacer()
            Text(value).font(.caption.weight(.semibold)).foregroundStyle(.secondary)
        }
        .frame(minHeight: 46)
    }

    private func navRow(icon: String, title: String, status: String? = nil, page: XOSSettingsPage) -> some View {
        Button {
            XOSHaptics.light()
            s.keyboard.dismiss()
            withAnimation(.easeInOut(duration: 0.22)) {
                activePage = page
            }
        } label: {
            HStack(spacing: 12) {
                iconBadge(icon)
                Text(title).font(.subheadline.weight(.medium)).foregroundStyle(s.isDark ? .white : .black)
                Spacer()
                if let status {
                    Text(status)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
                Image(systemName: "chevron.right").font(.caption.weight(.semibold)).foregroundStyle(.secondary)
            }
            .frame(minHeight: 46)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private func pageTitle(for page: XOSSettingsPage?) -> String {
        switch page {
        case .wifi: return "Wi-Fi"
        case .display: return s.t("Affichage", "Display")
        case .home: return s.t("Accueil", "Home")
        case .keyboard: return s.t("Clavier XOS", "XOS Keyboard")
        case .lock: return s.t("Verrouillage", "Lock Screen")
        case .notifications: return s.t("Notifications", "Notifications")
        case .general: return s.t("Général", "General")
        case .none: return s.t("Réglages", "Settings")
        }
    }

    private func batteryLevelText() -> Int {
        UIDevice.current.isBatteryMonitoringEnabled = true
        let raw = UIDevice.current.batteryLevel
        return raw < 0 ? 100 : max(0, min(100, Int((raw * 100).rounded())))
    }


    // MARK: - Sous-page Wi-Fi (inspirée de l'image 2, simulation réseau XOS)
    private var wifiSubPage: some View {
        let simulatedOther: [(name: String, locked: Bool)] = [
            ("XOS_Fiber_Pro", true),
            ("Box_Studio_5G", true),
            ("Café_XOS_Free", false)
        ]
        return VStack(alignment: .leading, spacing: 18) {
            VStack(alignment: .leading, spacing: 14) {
                HStack(spacing: 12) {
                    Image(systemName: "wifi")
                        .font(.system(size: 24, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(width: 48, height: 48)
                        .background(s.accentColor.opacity(0.92), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    Spacer()
                }
                Text("Wi-Fi")
                    .font(.title2.weight(.bold))
                Text(s.t(
                    "Connecte-toi à un réseau simulé XOS. Si le Wi-Fi est déconnecté et les données cellulaires coupées, le Navigateur affichera « Aucune connexion ».",
                    "Connect to a simulated XOS network. If Wi-Fi is disconnected and cellular is off, Browser will show No Connection."
                ))
                .font(.caption)
                .foregroundStyle(.secondary)

                Divider().opacity(0.35)

                HStack {
                    Text("Wi-Fi").font(.subheadline.weight(.semibold))
                    Spacer()
                    XOSToggle(isOn: $s.wifiOn, style: s.controlStyle, accent: s.accentColor, isDark: s.isDark)
                        .onChange(of: s.wifiOn) { enabled in
                            if !enabled { s.disconnectWiFi() }
                        }
                }

                if s.wifiOn, let active = s.connectedWiFiNetwork {
                    Divider().opacity(0.35)
                    HStack(spacing: 10) {
                        Image(systemName: "checkmark")
                            .font(.subheadline.weight(.bold))
                            .foregroundStyle(s.accentColor)
                        Text(active)
                            .font(.subheadline.weight(.medium))
                            .lineLimit(1)
                        Spacer()
                        Image(systemName: "lock.fill").font(.caption2).foregroundStyle(.secondary)
                        Image(systemName: "wifi").font(.caption).foregroundStyle(.secondary)
                        Button {
                            s.forgetWiFi(active)
                        } label: {
                            Image(systemName: "info.circle")
                                .font(.subheadline)
                                .foregroundStyle(s.accentColor)
                        }
                        .buttonStyle(.plain)
                    }
                    .frame(minHeight: 34)
                }
            }
            .padding(16)
            .xosCard(isDark: s.isDark, accent: s.accentColor, corner: 24, sharp: 6, glowIntensity: 0.78)

            if s.wifiOn {
                let known = s.knownWiFiNetworks.filter { $0 != s.connectedWiFiNetwork }
                if !known.isEmpty {
                    VStack(alignment: .leading, spacing: 8) {
                        Text(s.t("Réseaux connus", "Known Networks"))
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.secondary)
                            .padding(.leading, 8)
                        VStack(spacing: 0) {
                            ForEach(Array(known.enumerated()), id: \.element) { i, net in
                                if i > 0 { Divider().padding(.leading, 14).opacity(0.35) }
                                Button {
                                    s.connectWiFi(net)
                                } label: {
                                    HStack(spacing: 10) {
                                        Text(net).font(.subheadline).foregroundStyle(s.isDark ? .white : .black)
                                        Spacer()
                                        Image(systemName: "lock.fill").font(.caption2).foregroundStyle(.secondary)
                                        Image(systemName: "wifi").font(.caption).foregroundStyle(.secondary)
                                        Button {
                                            s.forgetWiFi(net)
                                        } label: {
                                            Image(systemName: "info.circle").foregroundStyle(s.accentColor)
                                        }
                                        .buttonStyle(.plain)
                                    }
                                    .frame(minHeight: 44)
                                    .contentShape(Rectangle())
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .padding(.horizontal, 14)
                        .xosCard(isDark: s.isDark, accent: s.accentColor, corner: 20, sharp: 5, glowIntensity: 0.65)
                    }
                }

                VStack(alignment: .leading, spacing: 8) {
                    Text(s.t("Autres réseaux", "Other Networks"))
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)
                        .padding(.leading, 8)
                    VStack(spacing: 0) {
                        let others = simulatedOther.filter { $0.name != s.connectedWiFiNetwork && !s.knownWiFiNetworks.contains($0.name) }
                        ForEach(Array(others.enumerated()), id: \.element.name) { i, item in
                            if i > 0 { Divider().padding(.leading, 14).opacity(0.35) }
                            Button {
                                if item.locked {
                                    pendingWiFiNetwork = item.name
                                    wifiPasswordDraft = ""
                                    showWiFiPasswordAlert = true
                                } else {
                                    s.connectWiFi(item.name)
                                }
                            } label: {
                                HStack(spacing: 10) {
                                    Text(item.name).font(.subheadline).foregroundStyle(s.isDark ? .white : .black)
                                    Spacer()
                                    if item.locked {
                                        Image(systemName: "lock.fill").font(.caption2).foregroundStyle(.secondary)
                                    }
                                    Image(systemName: "wifi").font(.caption).foregroundStyle(.secondary)
                                }
                                .frame(minHeight: 44)
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                        }
                        if s.connectedWiFiNetwork != nil {
                            Divider().padding(.leading, 14).opacity(0.35)
                            Button {
                                s.disconnectWiFi()
                            } label: {
                                HStack {
                                    Text(s.t("Se déconnecter du Wi-Fi actuel", "Disconnect current Wi-Fi"))
                                        .font(.subheadline.weight(.medium))
                                        .foregroundStyle(.red)
                                    Spacer()
                                }
                                .frame(minHeight: 44)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.horizontal, 14)
                    .xosCard(isDark: s.isDark, accent: s.accentColor, corner: 20, sharp: 5, glowIntensity: 0.65)
                }
            }
        }
    }

    // MARK: - Aperçu en direct
    private var livePreviewCard: some View {
        VStack(spacing: 14) {
            HStack {
                Text(s.t("Aperçu en direct", "Live preview"))
                    .font(.caption.weight(.semibold))
                    .textCase(.uppercase)
                    .tracking(1)
                    .opacity(0.6)
                Spacer()
                Text("\(s.gridColumns)×\(s.gridRows)")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(s.accentColor)
            }

            LazyVGrid(
                columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: 4),
                spacing: 12
            ) {
                ForEach(s.orderedApps) { app in
                    XOSAppIconTile(
                        app: app,
                        label: s.appName(app),
                        size: 46,
                        shape: s.iconShape,
                        style: s.iconStyle,
                        accent: s.accentColor,
                        showLabel: s.showAppLabels
                    )
                    .frame(maxWidth: .infinity)
                }
            }
            .padding(.vertical, 6)

            // Mini-aperçu des raccourcis de verrouillage
            HStack {
                miniShortcutBadge(s.leftShortcut)
                Spacer()
                Text(s.t("Verrouillage", "Lock"))
                    .font(.caption2)
                    .opacity(0.5)
                Spacer()
                miniShortcutBadge(s.rightShortcut)
            }
            .padding(.horizontal, 8)
            .padding(.top, 4)
        }
        .padding(18)
        .frame(maxWidth: .infinity)
        .xosCard(isDark: s.isDark, accent: s.accentColor, corner: 30, sharp: 6, glowIntensity: 1.15)
    }

    @ViewBuilder
    private func miniShortcutBadge(_ shortcut: XOSLockShortcut) -> some View {
        switch shortcut {
        case .none:
            Text("—").font(.caption2).opacity(0.35).frame(width: 28, height: 28)
        case .flashlight:
            Image(systemName: "flashlight.off.fill")
                .font(.caption2)
                .frame(width: 28, height: 28)
                .background(Color.primary.opacity(0.1), in: Circle())
        case .camera:
            Image(systemName: "camera.fill")
                .font(.caption2)
                .frame(width: 28, height: 28)
                .background(Color.primary.opacity(0.1), in: Circle())
        }
    }

    // MARK: - Apparence
    private var appearanceCard: some View {
        settingsCard(title: s.t("Apparence", "Appearance"), icon: "paintpalette.fill") {
            HStack(spacing: 10) {
                pillOption(title: s.t("Sombre", "Dark"), icon: "moon.fill", selected: s.isDark) {
                    s.setDarkMode(true)
                }
                pillOption(title: s.t("Clair", "Light"), icon: "sun.max.fill", selected: !s.isDark) {
                    s.setDarkMode(false)
                }
            }

            HStack(spacing: 10) {
                ForEach(xAccents) { item in
                    Button {
                        withAnimation(.easeInOut(duration: 0.2)) {
                            s.setAccent(item.id)
                        }
                    } label: {
                        Circle()
                            .fill(item.color)
                            .frame(width: 32, height: 32)
                            .overlay(
                                Circle()
                                    .stroke(Color.primary, lineWidth: s.accentIndex == item.id ? 2.5 : 0)
                                    .padding(-3)
                            )
                    }
                    .buttonStyle(.plain)
                }
                Spacer()
                XOSColorSwatchPicker(
                    title: "",
                    selection: Binding(
                        get: { s.useCustomAccent ? Color(hex: s.customAccentHex) : s.accentColor },
                        set: { s.setCustomAccent(hex: $0.toHex()) }
                    )
                )
                .frame(width: 68)
            }
            .padding(.top, 4)
            if s.useCustomAccent {
                Text(s.t("Couleur personnalisée active", "Custom accent active"))
                    .font(.caption2)
                    .foregroundStyle(s.accentColor)
            }
        }
    }

    // MARK: - Fond d'écran (séparé Verrouillé / Accueil, dégradé perso, import iPhone, flou & assombrissement)
    private var wallpaperCard: some View {
        let activeMode: XOSWallpaperMode = wallpaperTarget == .lock ? s.lockWallpaperMode : s.wallpaperMode
        let activeGradIdx: Int = wallpaperTarget == .lock ? s.lockWallpaperGradientIndex : s.wallpaperGradientIndex
        let activeCustomGrad: Bool = wallpaperTarget == .lock ? s.lockWallpaperCustomGradient : s.wallpaperCustomGradient
        let activePhotoID: UUID? = wallpaperTarget == .lock ? s.lockWallpaperPhotoID : s.wallpaperPhotoID

        return settingsCard(title: s.t("Fond d’écran", "Wallpaper"), icon: "photo.fill") {
            // Cible : Les deux / Verrouillé / Accueil
            HStack(spacing: 8) {
                pillOption(title: s.t("Les deux", "Both"), icon: nil, selected: wallpaperTarget == .both) {
                    wallpaperTarget = .both
                }
                pillOption(title: s.t("Verrouillé", "Lock"), icon: nil, selected: wallpaperTarget == .lock) {
                    wallpaperTarget = .lock
                }
                pillOption(title: s.t("Accueil", "Home"), icon: nil, selected: wallpaperTarget == .home) {
                    wallpaperTarget = .home
                }
            }

            // Type : Défaut / Dégradé / Photo
            HStack(spacing: 8) {
                pillOption(title: s.t("Défaut", "Default"), icon: nil, selected: activeMode == .systemDefault) {
                    s.setWallpaper(mode: .systemDefault, customGradient: false, target: wallpaperTarget)
                }
                pillOption(title: s.t("Dégradé", "Gradient"), icon: nil, selected: activeMode == .gradient) {
                    s.setWallpaper(mode: .gradient, gradientIndex: activeGradIdx, customGradient: activeCustomGrad, target: wallpaperTarget)
                }
                pillOption(title: s.t("Photo", "Photo"), icon: nil, selected: activeMode == .photo) {
                    if let first = s.photos.first {
                        s.setWallpaper(mode: .photo, photoID: activePhotoID ?? first.id, target: wallpaperTarget)
                    } else {
                        s.openApp("camera")
                    }
                }
            }

            // Bouton import depuis la photothèque iPhone
            PhotosPicker(selection: $pickedWallpaperItem, matching: .images) {
                HStack(spacing: 8) {
                    Image(systemName: "photo.badge.plus")
                        .font(.subheadline.weight(.semibold))
                    Text(s.t("Importer une image de l’iPhone", "Import image from iPhone"))
                        .font(.subheadline.weight(.medium))
                }
                .frame(maxWidth: .infinity)
                .frame(height: 40)
                .foregroundStyle(s.accentColor)
                .background(s.accentColor.opacity(0.14), in: XOSAsymmetricShape(corner: 14, sharp: 4))
                .overlay(XOSAsymmetricShape(corner: 14, sharp: 4).stroke(s.accentColor.opacity(0.45), lineWidth: 1))
            }
            .onChange(of: pickedWallpaperItem) { newItem in
                guard let newItem else { return }
                Task {
                    if let data = try? await newItem.loadTransferable(type: Data.self),
                       let uiImg = UIImage(data: data) {
                        await MainActor.run {
                            if let id = s.saveImportedPhoto(uiImg) {
                                s.setWallpaper(mode: .photo, photoID: id, target: wallpaperTarget)
                            }
                            pickedWallpaperItem = nil
                        }
                    }
                }
            }

            if activeMode == .gradient {
                LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
                    ForEach(xWallpaperGradients) { g in
                        let selected = !activeCustomGrad && activeGradIdx == g.id
                        Button {
                            s.setWallpaper(mode: .gradient, gradientIndex: g.id, customGradient: false, target: wallpaperTarget)
                        } label: {
                            VStack(spacing: 6) {
                                LinearGradient(colors: g.colors, startPoint: .topLeading, endPoint: .bottomTrailing)
                                    .frame(height: 52)
                                    .clipShape(XOSAsymmetricShape(corner: 14, sharp: 3))
                                    .overlay(
                                        XOSAsymmetricShape(corner: 14, sharp: 3)
                                            .stroke(selected ? s.accentColor : Color.primary.opacity(0.16), lineWidth: selected ? 2.2 : 1)
                                    )
                                Text(s.language == .fr ? g.nameFr : g.nameEn)
                                    .font(.caption2.weight(.medium))
                                    .lineLimit(1)
                            }
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.top, 4)

                // Dégradé personnalisé
                VStack(alignment: .leading, spacing: 8) {
                    Button {
                        s.setWallpaper(mode: .gradient, customGradient: true, target: wallpaperTarget)
                    } label: {
                        HStack {
                            Image(systemName: "slider.horizontal.3")
                            Text(s.t("Dégradé personnalisé", "Custom gradient"))
                                .font(.caption.weight(.semibold))
                            Spacer()
                            if activeCustomGrad {
                                Image(systemName: "checkmark.circle.fill")
                                    .foregroundStyle(s.accentColor)
                            }
                        }
                        .padding(.horizontal, 12)
                        .frame(height: 36)
                        .background(
                            LinearGradient(
                                colors: [Color(hex: s.customGradColor1Hex).opacity(0.45), Color(hex: s.customGradColor2Hex).opacity(0.45)],
                                startPoint: .leading,
                                endPoint: .trailing
                            ),
                            in: XOSAsymmetricShape(corner: 12, sharp: 3)
                        )
                    }
                    .buttonStyle(.plain)

                    if activeCustomGrad {
                        VStack(spacing: 10) {
                            XOSColorSwatchPicker(
                                title: s.t("Couleur 1", "Color 1"),
                                selection: Binding(
                                    get: { Color(hex: s.customGradColor1Hex) },
                                    set: { s.setCustomGradientColors(hex1: $0.toHex(), hex2: s.customGradColor2Hex) }
                                )
                            )
                            XOSColorSwatchPicker(
                                title: s.t("Couleur 2", "Color 2"),
                                selection: Binding(
                                    get: { Color(hex: s.customGradColor2Hex) },
                                    set: { s.setCustomGradientColors(hex1: s.customGradColor1Hex, hex2: $0.toHex()) }
                                )
                            )
                        }
                        .font(.caption)
                    }
                }
            } else if activeMode == .photo {
                if s.photos.isEmpty {
                    Text(s.t("Prends ou importe une photo pour l’utiliser en fond d’écran.", "Take or import a photo to use it as wallpaper."))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                } else {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 10) {
                            ForEach(s.photos.prefix(12)) { photo in
                                let selected = activePhotoID == photo.id
                                Button {
                                    s.setWallpaper(mode: .photo, photoID: photo.id, target: wallpaperTarget)
                                } label: {
                                    if let img = s.loadPhotoImage(photo.filename) {
                                        Image(uiImage: img)
                                            .resizable()
                                            .scaledToFill()
                                            .frame(width: 60, height: 82)
                                            .clipShape(XOSAsymmetricShape(corner: 14, sharp: 3))
                                            .overlay(
                                                XOSAsymmetricShape(corner: 14, sharp: 3)
                                                    .stroke(selected ? s.accentColor : Color.primary.opacity(0.18), lineWidth: selected ? 2.4 : 1)
                                            )
                                    }
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .padding(.vertical, 2)
                    }
                }
            }

            Divider().opacity(0.2)

            // Réglages Assombrissement & Flou
            VStack(spacing: 8) {
                HStack {
                    Text(s.t("Assombrissement", "Dimming"))
                        .font(.caption)
                    Spacer()
                    Text("\(Int((s.wallpaperDim * 100).rounded()))%")
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(s.accentColor)
                }
                XOSSlider(
                    value: Binding(
                        get: { s.wallpaperDim },
                        set: { s.setWallpaperEffects(dim: $0) }
                    ),
                    range: 0.0...0.7,
                    style: s.controlStyle,
                    accent: s.accentColor,
                    isDark: s.isDark
                )

                HStack {
                    Text(s.t("Flou", "Blur"))
                        .font(.caption)
                    Spacer()
                    Text("\(Int(s.wallpaperBlur.rounded()))")
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(s.accentColor)
                }
                XOSSlider(
                    value: Binding(
                        get: { s.wallpaperBlur },
                        set: { s.setWallpaperEffects(blur: $0) }
                    ),
                    range: 0.0...24.0,
                    style: s.controlStyle,
                    accent: s.accentColor,
                    isDark: s.isDark
                )
            }
        }
    }

    // MARK: - Barre de navigation XOS (3 styles, forme centrale, couleur & adaptation iOS)
    private var navBarCard: some View {
        settingsCard(title: s.t("Barre de navigation", "Navigation bar"), icon: "minus") {
            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    Spacer()
                    XOSNavBarGraphic(
                        style: s.navBarStyle,
                        notchShape: s.navNotchShape,
                        color: s.navBarColor,
                        pressed: false
                    )
                    Spacer()
                }
                .frame(height: 36)
                .background(
                    (s.isDark ? Color.black.opacity(0.28) : Color.white.opacity(0.55)),
                    in: RoundedRectangle(cornerRadius: 14, style: .continuous)
                )

                VStack(spacing: 8) {
                    HStack(spacing: 8) {
                        pillOption(title: s.t("Encoche", "Notched"), icon: nil, selected: s.navBarStyle == .notched) {
                            XOSHaptics.select()
                            withAnimation(.spring(response: 0.28, dampingFraction: 0.85)) {
                                s.setNavBarStyle(.notched)
                            }
                        }
                        pillOption(title: s.t("Segmentée", "Segmented"), icon: nil, selected: s.navBarStyle == .segmented) {
                            XOSHaptics.select()
                            withAnimation(.spring(response: 0.28, dampingFraction: 0.85)) {
                                s.setNavBarStyle(.segmented)
                            }
                        }
                    }
                    HStack(spacing: 8) {
                        pillOption(title: s.t("Arc", "Arc"), icon: nil, selected: s.navBarStyle == .arc) {
                            XOSHaptics.select()
                            withAnimation(.spring(response: 0.28, dampingFraction: 0.85)) {
                                s.setNavBarStyle(.arc)
                            }
                        }
                        pillOption(title: "iOS", icon: nil, selected: s.navBarStyle == .ios) {
                            XOSHaptics.select()
                            withAnimation(.spring(response: 0.28, dampingFraction: 0.85)) {
                                s.setNavBarStyle(.ios)
                            }
                        }
                    }
                }

                if s.navBarStyle == .notched {
                    VStack(alignment: .leading, spacing: 8) {
                        Text(s.t("Forme au centre", "Center shape"))
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.secondary)
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 8) {
                                ForEach(XOSNavNotchShape.allCases) { sh in
                                    let label: String = {
                                        switch sh {
                                        case .dot: return s.t("Point", "Dot")
                                        case .square: return s.t("Carré", "Square")
                                        case .diamond: return s.t("Losange", "Diamond")
                                        case .pill: return s.t("Pilule", "Pill")
                                        case .star: return s.t("Étoile", "Star")
                                        }
                                    }()
                                    pillOption(title: label, icon: nil, selected: s.navNotchShape == sh) {
                                        XOSHaptics.select()
                                        withAnimation(.spring(response: 0.28, dampingFraction: 0.85)) {
                                            s.setNavNotchShape(sh)
                                        }
                                    }
                                }
                            }
                        }
                    }
                }

                HStack(spacing: 8) {
                    pillOption(title: s.t("Adaptatif", "Adaptive"), icon: nil, selected: s.navBarColorMode == .adaptive) {
                        XOSHaptics.select()
                        s.setNavBarColorMode(.adaptive)
                    }
                    pillOption(title: s.t("Accent", "Accent"), icon: nil, selected: s.navBarColorMode == .accent) {
                        XOSHaptics.select()
                        s.setNavBarColorMode(.accent)
                    }
                    XOSColorSwatchPicker(
                        title: s.t("Perso", "Custom"),
                        selection: Binding(
                            get: { Color(hex: s.navBarCustomHex) },
                            set: { s.setNavBarCustomColor($0) }
                        )
                    )
                    .frame(maxWidth: 160)
                }

                HStack(spacing: 12) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(s.t("Adaptation d’XOS sous iOS", "Adapt XOS for iOS"))
                            .font(.subheadline.weight(.medium))
                        Text(s.t("Remonte la barre pour éviter celle d’iOS", "Raises the bar above iOS Home indicator"))
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    XOSToggle(
                        isOn: Binding(
                            get: { s.adaptForIOS },
                            set: { s.setAdaptForIOS($0) }
                        ),
                        style: s.controlStyle,
                        accent: s.accentColor,
                        isDark: s.isDark
                    )
                }
            }
        }
    }


    // MARK: - Fluidité & retours haptiques globaux (100 % XOS Style 1 angulaire)
    private var motionStyleCard: some View {
        settingsCard(title: s.t("Fluidité & Retours", "Motion & Haptics"), icon: "waveform.path.ecg") {
            VStack(alignment: .leading, spacing: 12) {
                Text(s.t("Règle la vitesse des transitions et des gestes partout dans XOS.", "Adjusts transition speed and gesture feel across all of XOS."))
                    .font(.caption2)
                    .foregroundStyle(Color.secondary)

                // Sélecteur angulaire Style 1 (FLUIDE | VIVE | RÉDUITE)
                HStack(spacing: 6) {
                    motionSegmentButton(.fluid, label: s.t("FLUIDE", "FLUID"))
                    motionSegmentButton(.snappy, label: s.t("VIVE", "SNAPPY"))
                    motionSegmentButton(.reduced, label: s.t("RÉDUITE", "REDUCED"))
                }

                // Aperçu visuel en direct du profil sélectionné
                HStack(spacing: 10) {
                    Text(s.t("Aperçu", "Preview"))
                        .font(.system(size: 10, weight: .bold))
                        .foregroundStyle(Color.secondary)
                        .tracking(0.8)

                    GeometryReader { geo in
                        let travel = max(0, geo.size.width - 26)
                        ZStack(alignment: .leading) {
                            XOSAsymmetricShape(corner: 6, sharp: 2)
                                .fill(s.isDark ? Color.white.opacity(0.08) : Color.black.opacity(0.08))
                                .frame(height: 6)

                            XOSAsymmetricShape(corner: 6, sharp: 2)
                                .fill(
                                    LinearGradient(
                                        colors: [s.accentColor.opacity(0.65), s.accentColor],
                                        startPoint: .leading,
                                        endPoint: .trailing
                                    )
                                )
                                .frame(width: 26, height: 6)
                                .shadow(color: s.accentColor.opacity(0.55), radius: 6)
                                .offset(x: motionDemoPulse ? travel : 0)
                        }
                        .frame(maxHeight: .infinity, alignment: .center)
                    }
                    .frame(height: 16)
                }
                .padding(.top, 2)

                // Bascule haptique globale
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(s.t("Retours haptiques", "Haptic feedback"))
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(s.isDark ? Color.white : Color.black)
                        Text(s.t("Vibrations légères sur boutons, tiroirs et onglets", "Light vibrations on buttons, panels and tabs"))
                            .font(.caption2)
                            .foregroundStyle(Color.secondary)
                    }
                    Spacer()
                    XOSToggle(
                        isOn: Binding(
                            get: { motion.hapticsEnabled },
                            set: { newVal in
                                motion.hapticsEnabled = newVal
                                if newVal { XOSHaptics.success() }
                            }
                        ),
                        style: s.controlStyle,
                        accent: s.accentColor,
                        isDark: s.isDark
                    )
                }
                .padding(.top, 4)
            }
        }
    }

    private func motionSegmentButton(_ profile: XOSMotionProfile, label: String) -> some View {
        let selected: Bool = motion.profile == profile
        let isDark: Bool = s.isDark
        let shape = XOSAsymmetricShape(corner: 12, sharp: 3)

        let textColor: Color = selected
            ? .white
            : (isDark ? Color.white.opacity(0.68) : Color.black.opacity(0.68))

        let fillColor: Color
        if selected {
            fillColor = s.accentColor.opacity(isDark ? 0.32 : 0.88)
        } else {
            fillColor = isDark ? Color.white.opacity(0.06) : Color.black.opacity(0.06)
        }

        let strokeColor: Color
        if selected {
            strokeColor = s.accentColor
        } else {
            strokeColor = isDark ? Color.white.opacity(0.14) : Color.black.opacity(0.12)
        }
        let strokeWidth: CGFloat = selected ? 1.2 : 0.8

        let previewAnim: Animation
        switch profile {
        case .fluid:
            previewAnim = .spring(response: 0.32, dampingFraction: 0.82)
        case .snappy:
            previewAnim = .spring(response: 0.18, dampingFraction: 0.94)
        case .reduced:
            previewAnim = .easeOut(duration: 0.12)
        }

        return Button {
            motion.profile = profile
            XOSHaptics.select()
            withAnimation(previewAnim) {
                motionDemoPulse.toggle()
            }
        } label: {
            Text(label)
                .font(.system(size: 11, weight: .bold))
                .tracking(0.8)
                .foregroundStyle(textColor)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 9)
                .background(
                    shape
                        .fill(fillColor)
                        .overlay(shape.stroke(strokeColor, lineWidth: strokeWidth))
                )
        }
        .buttonStyle(.plain)
    }

    // MARK: - Sous-style global Obsidian Glass (A2 / A3 défaut / A4)
    private var obsidianStyleCard: some View {
        settingsCard(title: s.t("Style Obsidian Glass", "Obsidian Glass style"), icon: "sparkles.rectangle.stack.fill") {
            VStack(alignment: .leading, spacing: 12) {
                Text(s.t("Appliqué à toutes les cartes et apps de XOS", "Applied to all cards and apps across XOS"))
                    .font(.caption2)
                    .foregroundStyle(Color.secondary)

                VStack(spacing: 8) {
                    obsidianOptionRow(
                        style: .titaniumFrost,
                        code: "A3",
                        title: s.t("Titanium Frost (défaut)", "Titanium Frost (default)"),
                        subtitle: s.t("Ardoise givrée, reflet platine et bleu acier", "Frosted slate, platinum sheen and steel blue"),
                        swatch: Color(hex: "7ea2be")
                    )
                    obsidianOptionRow(
                        style: .cyberEdge,
                        code: "A2",
                        title: "Cyber Edge",
                        subtitle: s.t("Noir pur avec bords lumineux accent et halo", "Pure black with vivid glowing accent edges"),
                        swatch: s.accentColor
                    )
                    obsidianOptionRow(
                        style: .deepEmber,
                        code: "A4",
                        title: "Deep Ember",
                        subtitle: s.t("Obsidienne chaude, bronze et bordure bi-ton", "Warm obsidian, bronze and dual-tone edge"),
                        swatch: Color(hex: "f59e0b")
                    )
                }
            }
        }
    }

    private func obsidianOptionRow(
        style: XOSObsidianSubStyle,
        code: String,
        title: String,
        subtitle: String,
        swatch: Color
    ) -> some View {
        let selected = s.obsidianStyle == style
        return Button {
            XOSHaptics.select()
            withAnimation(.spring(response: 0.28, dampingFraction: 0.88)) {
                s.setObsidianStyle(style)
            }
        } label: {
            HStack(spacing: 12) {
                ZStack {
                    XOSAsymmetricShape(corner: 10, sharp: 3)
                        .fill(swatch.opacity(selected ? 0.30 : 0.14))
                        .overlay(
                            XOSAsymmetricShape(corner: 10, sharp: 3)
                                .stroke(swatch.opacity(selected ? 0.95 : 0.45), lineWidth: selected ? 1.5 : 1)
                        )
                        .frame(width: 40, height: 34)
                    Text(code)
                        .font(.caption.weight(.bold))
                        .foregroundStyle(selected ? .white : swatch)
                }

                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(s.isDark ? .white : .black)
                    Text(subtitle)
                        .font(.caption2)
                        .foregroundStyle(Color.secondary)
                        .lineLimit(1)
                }

                Spacer()

                if selected {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.subheadline)
                        .foregroundStyle(swatch)
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 9)
            .background(
                XOSAsymmetricShape(corner: 14, sharp: 4)
                    .fill(selected ? swatch.opacity(0.10) : (s.isDark ? Color.white.opacity(0.04) : Color.black.opacity(0.04)))
            )
        }
        .buttonStyle(.plain)
    }

    // MARK: - Style des contrôles XOS (A : Verre fumé / C : Bloc OFF | ON)
    private var controlStyleCard: some View {
        settingsCard(title: s.t("Style des contrôles XOS", "XOS control style"), icon: "switch.2") {
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 8) {
                    pillOption(
                        title: s.t("A — Verre fumé", "A — Smoked glass"),
                        icon: nil,
                        selected: s.controlStyle == .smokedGlass
                    ) {
                        XOSHaptics.select()
                        s.setControlStyle(.smokedGlass)
                    }
                    pillOption(
                        title: s.t("C — Bloc OFF | ON", "C — Block OFF | ON"),
                        icon: nil,
                        selected: s.controlStyle == .segmentedBlock
                    ) {
                        XOSHaptics.select()
                        s.setControlStyle(.segmentedBlock)
                    }
                }

                HStack {
                    Text(s.t("Aperçu en direct", "Live preview"))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Spacer()
                    XOSToggle(
                        isOn: .constant(true),
                        style: s.controlStyle,
                        accent: s.accentColor,
                        isDark: s.isDark,
                        haptic: false
                    )
                }
            }
        }
    }

    // MARK: - Section Clavier XOS (100 % XOS, zéro clavier iOS)
    private var keyboardStyleCard: some View {
        settingsCard(title: s.t("Clavier XOS", "XOS keyboard"), icon: "keyboard") {
            VStack(alignment: .leading, spacing: 14) {
                VStack(alignment: .leading, spacing: 6) {
                    Text(s.t("Style visuel", "Visual style"))
                        .font(.caption)
                        .opacity(0.65)
                    HStack(spacing: 8) {
                        pillOption(
                            title: s.t("A — Verre fumé", "A — Smoked glass"),
                            icon: nil,
                            selected: s.keyboardStyle == .smokedGlass
                        ) {
                            XOSHaptics.select()
                            s.setKeyboardStyle(.smokedGlass)
                        }
                        pillOption(
                            title: s.t("B — Néon minimaliste", "B — Neon minimal"),
                            icon: nil,
                            selected: s.keyboardStyle == .neonMinimal
                        ) {
                            XOSHaptics.select()
                            s.setKeyboardStyle(.neonMinimal)
                        }
                    }
                }

                VStack(alignment: .leading, spacing: 6) {
                    Text(s.t("Disposition (choisie ici, sans bascule)", "Layout (chosen here, no switch key)"))
                        .font(.caption)
                        .opacity(0.65)
                    HStack(spacing: 8) {
                        pillOption(
                            title: "AZERTY",
                            icon: nil,
                            selected: s.keyboardLayout == .azerty
                        ) {
                            XOSHaptics.select()
                            s.setKeyboardLayout(.azerty)
                        }
                        pillOption(
                            title: "QWERTY",
                            icon: nil,
                            selected: s.keyboardLayout == .qwerty
                        ) {
                            XOSHaptics.select()
                            s.setKeyboardLayout(.qwerty)
                        }
                    }
                }

                VStack(spacing: 10) {
                    Toggle(
                        s.t("Ligne de chiffres (0–9)", "Number row (0–9)"),
                        isOn: Binding(get: { s.keyboardShowNumberRow }, set: { s.setKeyboardShowNumberRow($0) })
                    )
                    .font(.subheadline)
                    .tint(s.accentColor)

                    Toggle(
                        s.t("Barre de suggestions", "Suggestions bar"),
                        isOn: Binding(get: { s.keyboardShowSuggestions }, set: { s.setKeyboardShowSuggestions($0) })
                    )
                    .font(.subheadline)
                    .tint(s.accentColor)

                    Toggle(
                        s.t("Barre d’outils (coller, copier, effacer)", "Toolbar (paste, copy, clear)"),
                        isOn: Binding(get: { s.keyboardShowToolbar }, set: { s.setKeyboardShowToolbar($0) })
                    )
                    .font(.subheadline)
                    .tint(s.accentColor)

                    Toggle(
                        s.t("Bouton fermer le clavier", "Close keyboard button"),
                        isOn: Binding(get: { s.keyboardShowCloseButton }, set: { s.setKeyboardShowCloseButton($0) })
                    )
                    .font(.subheadline)
                    .tint(s.accentColor)
                }

                Text(s.t("Tu peux aussi fermer le clavier en touchant le vide au-dessus. Maintiens une lettre (e, a, c…) pour les accents.", "You can also dismiss the keyboard by tapping above it. Long-press a letter (e, a, c…) for accents."))
                    .font(.caption2)
                    .foregroundStyle(.secondary)

                XOSKeyboardPreview()
            }
        }
    }

    // MARK: - Écran d'accueil
    private var homeScreenCard: some View {
        settingsCard(title: s.t("Écran d’accueil", "Home screen"), icon: "square.grid.2x2.fill") {
            // Forme des icônes
            VStack(alignment: .leading, spacing: 8) {
                Text(s.t("Forme des icônes", "Icon shape"))
                    .font(.caption)
                    .opacity(0.65)
                HStack(spacing: 8) {
                    shapePill(.square, title: s.t("Carré", "Square"))
                    shapePill(.soft, title: s.t("Doux", "Soft"))
                    shapePill(.rounded, title: s.t("Arrondi", "Rounded"))
                    shapePill(.circle, title: s.t("Rond", "Circle"))
                }
            }

            // Style des icônes
            VStack(alignment: .leading, spacing: 8) {
                Text(s.t("Style des icônes", "Icon style"))
                    .font(.caption)
                    .opacity(0.65)
                HStack(spacing: 8) {
                    stylePill(.color, title: s.t("Couleur", "Color"))
                    stylePill(.accent, title: "Accent")
                    stylePill(.glass, title: s.t("Verre", "Glass"))
                    stylePill(.minimal, title: "Minimal")
                }
            }

            // Grille colonnes & lignes
            VStack(spacing: 10) {
                HStack {
                    Text(s.t("Colonnes", "Columns"))
                        .font(.subheadline)
                    Spacer()
                    XOSStepper(value: Binding(
                        get: { s.gridColumns },
                        set: { s.setHomeCustomization(cols: max(3, min(5, $0))) }
                    ), range: 3...5)
                }

                HStack {
                    Text(s.t("Lignes", "Rows"))
                        .font(.subheadline)
                    Spacer()
                    XOSStepper(value: Binding(
                        get: { s.gridRows },
                        set: { s.setHomeCustomization(rows: max(3, min(6, $0))) }
                    ), range: 3...6)
                }

                XOSToggleRow(title: s.t("Afficher les noms", "Show app names"), isOn: Binding(
                    get: { s.showAppLabels },
                    set: { s.setHomeCustomization(showLabels: $0) }
                ))
            }
            .padding(.top, 2)
        }
    }

    // MARK: - Écran de verrouillage
    private var lockScreenCard: some View {
        settingsCard(title: s.t("Écran de verrouillage", "Lock screen"), icon: "lock.fill") {
            toggleRow(
                icon: "faceid",
                title: "Face ID",
                isOn: Binding(get: { s.faceIDEnabled }, set: { s.setFaceIDEnabled($0) })
            )

            VStack(alignment: .leading, spacing: 8) {
                Text(s.t("Raccourci gauche", "Left shortcut"))
                    .font(.caption)
                    .opacity(0.65)
                shortcutPicker(selection: s.leftShortcut) { chosen in
                    s.setLockShortcuts(left: chosen, right: s.rightShortcut)
                }
            }

            VStack(alignment: .leading, spacing: 8) {
                Text(s.t("Raccourci droite", "Right shortcut"))
                    .font(.caption)
                    .opacity(0.65)
                shortcutPicker(selection: s.rightShortcut) { chosen in
                    s.setLockShortcuts(left: s.leftShortcut, right: chosen)
                }
            }

            Divider().opacity(0.2)

            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text(s.t("Type de code", "Passcode type"))
                        .font(.caption)
                        .opacity(0.65)
                    Spacer()
                    Text(lockTypeLabel(s.lockType))
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(s.accentColor)
                }

                LazyVGrid(columns: [GridItem(.flexible(), spacing: 8), GridItem(.flexible(), spacing: 8)], spacing: 8) {
                    lockChoiceButton(.none, title: s.t("Aucun", "None"))
                    lockChoiceButton(.pin4, title: s.t("4 chiffres", "4 digits"))
                    lockChoiceButton(.pin6, title: s.t("6 chiffres", "6 digits"))
                    lockChoiceButton(.password, title: s.t("Mot de passe", "Password"))
                }
            }
        }
    }

    // MARK: - Notifications
    private var notificationsCard: some View {
        settingsCard(title: s.t("Notifications", "Notifications"), icon: "bell.badge.fill") {
            VStack(spacing: 12) {
                XOSToggleRow(title: s.t("Bannières dynamiques", "Dynamic banners"), isOn: Binding(
                    get: { s.notifBannersEnabled },
                    set: { s.setNotifBanners($0) }
                ))

                XOSToggleRow(title: s.t("Badges sur les icônes", "App icon badges"), isOn: Binding(
                    get: { s.notifBadgesEnabled },
                    set: { s.setNotifBadges($0) }
                ))

                XOSToggleRow(title: s.t("Vibrations", "Haptics"), isOn: Binding(
                    get: { s.notifHapticsEnabled },
                    set: { s.setNotifHaptics($0) }
                ))

                XOSToggleRow(title: s.t("Masquer le contenu verrouillé", "Hide content when locked"), isOn: Binding(
                    get: { s.notifHideContentLocked },
                    set: { s.setNotifHideContentLocked($0) }
                ))

                Divider().opacity(0.2)

                Text(s.t("Par application", "Per app"))
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
                ForEach(s.allAvailableApps) { app in
                    VStack(alignment: .leading, spacing: 8) {
                        Text(s.appName(app))
                            .font(.subheadline.weight(.semibold))
                        XOSToggleRow(title: s.t("Autoriser les notifications", "Allow notifications"), isOn: Binding(
                            get: { !s.notifMutedApps.contains(app.id) },
                            set: { s.setAppNotifAllowed(app.id, $0) }
                        ))
                        XOSToggleRow(title: s.t("Bannière en haut", "Top banner"), isOn: Binding(
                            get: { !s.notifNoBannerApps.contains(app.id) },
                            set: { s.setAppBannerAllowed(app.id, $0) }
                        ))
                    }
                    .padding(.vertical, 4)
                }

                Divider().opacity(0.2)

                HStack(spacing: 10) {
                    Button {
                        s.showXOSNotification(
                            title: s.t("Aperçu XOS", "XOS Preview"),
                            message: s.t("Pilule dynamique et pile de notifications actives.", "Dynamic pill and notification stack active."),
                            symbol: "bell.fill",
                            appID: "settings"
                        )
                    } label: {
                        Label(s.t("Tester", "Test"), systemImage: "play.fill")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity)
                            .frame(height: 38)
                            .background(s.accentColor, in: Capsule())
                    }
                    .buttonStyle(.plain)

                    if !s.notifications.isEmpty {
                        Button {
                            withAnimation(.spring(response: 0.3, dampingFraction: 0.85)) {
                                s.clearAllNotifications()
                            }
                        } label: {
                            Text("\(s.t("Effacer", "Clear")) (\(s.notifications.count))")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(.primary)
                                .frame(maxWidth: .infinity)
                                .frame(height: 38)
                                .background(Color.primary.opacity(0.08), in: Capsule())
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }

    // MARK: - Langue
    private var languageCard: some View {
        settingsCard(title: s.t("Langue", "Language"), icon: "globe") {
            HStack(spacing: 10) {
                ForEach(XOSLanguage.allCases) { lang in
                    pillOption(title: lang.displayName, icon: nil, selected: s.language == lang) {
                        s.setLanguage(lang)
                    }
                }
            }
        }
    }

    // MARK: - Éditeur de nouveau code
    private var lockEditorSheet: some View {
        ZStack {
            (s.isDark ? Color(hex: "07080c") : Color(hex: "f4f5f8"))
                .ignoresSafeArea()

            VStack(spacing: 20) {
                Spacer()

                if pendingLockType == .password {
                    Text(firstSecret == nil
                         ? s.t("Nouveau mot de passe", "New password")
                         : s.t("Confirme le mot de passe", "Confirm password"))
                        .font(.system(size: 24, weight: .light))

                    XOSTextField(id: "settings_lock_password", placeholder: s.t("Minimum 4 caractères", "At least 4 characters"), text: $passwordInput, isSecure: true)
                        .padding(16)
                        .background(Color.primary.opacity(0.08), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                        .padding(.horizontal, 26)

                    if let lockError {
                        Text(lockError).font(.caption).foregroundStyle(.red)
                    }

                    Button {
                        let v = passwordInput.trimmingCharacters(in: .whitespaces)
                        guard v.count >= 4 else {
                            lockError = s.t("Minimum 4 caractères", "At least 4 characters")
                            return
                        }
                        if handleNewSecret(v) { passwordInput = "" }
                    } label: {
                        Text(firstSecret == nil ? s.t("Suivant", "Next") : s.t("Valider", "Save"))
                            .font(.headline)
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity)
                            .frame(height: 52)
                            .background(s.accentColor, in: Capsule())
                    }
                    .buttonStyle(.plain)
                    .padding(.horizontal, 26)
                } else {
                    let len = pendingLockType == .pin6 ? 6 : 4
                    PinPadView(
                        length: len,
                        title: firstSecret == nil
                            ? s.t("Nouveau code", "New passcode")
                            : s.t("Confirme ton code", "Confirm passcode"),
                        errorText: lockError,
                        accent: s.accentColor
                    ) { code in
                        handleNewSecret(code)
                    }
                    .id(firstSecret == nil ? "set-\(len)" : "confirm-set-\(len)")
                }

                Button(s.t("Annuler", "Cancel")) {
                    showLockEditor = false
                    firstSecret = nil
                    passwordInput = ""
                    lockError = nil
                }
                .foregroundStyle(s.accentColor)
                .padding(.top, 8)

                Spacer()
            }
        }
    }

    private func handleNewSecret(_ value: String) -> Bool {
        if let first = firstSecret {
            if value == first {
                s.updateLock(type: pendingLockType, secret: first)
                showLockEditor = false
                firstSecret = nil
                lockError = nil
                return true
            } else {
                firstSecret = nil
                lockError = s.t("Les codes ne correspondent pas", "Passcodes do not match")
                return false
            }
        } else {
            firstSecret = value
            lockError = nil
            return true
        }
    }

    private func matchesSearch(_ title: String) -> Bool {
        let q = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        if q.isEmpty { return true }
        return title.localizedCaseInsensitiveContains(q)
    }

    private func matchesAny(_ keywords: [String]) -> Bool {
        let q = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        if q.isEmpty { return true }
        return keywords.contains { $0.localizedCaseInsensitiveContains(q) }
    }

    private func sectionHeader(_ title: String) -> some View {
        HStack {
            Text(title)
                .font(.caption.weight(.bold))
                .textCase(.uppercase)
                .tracking(1.1)
                .foregroundStyle(s.accentColor)
            Spacer()
        }
        .padding(.horizontal, 6)
        .padding(.top, 4)
    }

    // MARK: - Helpers UI
    private var cardBackground: Color {
        s.isDark ? Color.white.opacity(0.06) : Color.black.opacity(0.045)
    }

    private func settingsCard<Content: View>(title: String, icon: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 8) {
                Image(systemName: icon)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(s.accentColor)
                Text(title)
                    .font(.headline.weight(.semibold))
            }
            content()
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .xosCard(isDark: s.isDark, accent: s.accentColor, corner: 26, sharp: 6, glowIntensity: 0.75)
    }

    private func pillOption(title: String, icon: String?, selected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 6) {
                if let icon {
                    Image(systemName: icon).font(.subheadline)
                }
                Text(title).font(.subheadline.weight(.medium))
            }
            .frame(maxWidth: .infinity)
            .frame(height: 44)
            .foregroundStyle(selected ? .white : .primary)
            .background(selected ? s.accentColor : Color.primary.opacity(0.07), in: XOSAsymmetricShape(corner: 16, sharp: 4))
            .overlay(XOSAsymmetricShape(corner: 16, sharp: 4).stroke(selected ? Color.white.opacity(0.35) : Color.primary.opacity(0.1), lineWidth: 1))
        }
        .buttonStyle(.plain)
    }

    private func shapePill(_ shape: XOSIconShape, title: String) -> some View {
        let selected = s.iconShape == shape
        return Button {
            withAnimation(.spring(response: 0.3, dampingFraction: 0.85)) {
                s.setHomeCustomization(shape: shape)
            }
        } label: {
            Text(title)
                .font(.caption.weight(.medium))
                .lineLimit(1)
                .minimumScaleFactor(0.75)
                .frame(maxWidth: .infinity)
                .frame(height: 36)
                .foregroundStyle(selected ? .white : .primary)
                .background(selected ? s.accentColor : Color.primary.opacity(0.07), in: Capsule())
        }
        .buttonStyle(.plain)
    }

    private func stylePill(_ style: XOSIconStyle, title: String) -> some View {
        let selected = s.iconStyle == style
        return Button {
            withAnimation(.easeInOut(duration: 0.2)) {
                s.setHomeCustomization(style: style)
            }
        } label: {
            Text(title)
                .font(.caption.weight(.medium))
                .lineLimit(1)
                .minimumScaleFactor(0.75)
                .frame(maxWidth: .infinity)
                .frame(height: 36)
                .foregroundStyle(selected ? .white : .primary)
                .background(selected ? s.accentColor : Color.primary.opacity(0.07), in: Capsule())
        }
        .buttonStyle(.plain)
    }

    private func shortcutPicker(selection: XOSLockShortcut, onSelect: @escaping (XOSLockShortcut) -> Void) -> some View {
        HStack(spacing: 8) {
            ForEach(XOSLockShortcut.allCases) { item in
                let selected = selection == item
                Button {
                    onSelect(item)
                } label: {
                    Text(shortcutLabel(item))
                        .font(.caption.weight(.medium))
                        .frame(maxWidth: .infinity)
                        .frame(height: 36)
                        .foregroundStyle(selected ? .white : .primary)
                        .background(selected ? s.accentColor : Color.primary.opacity(0.07), in: Capsule())
                }
                .buttonStyle(.plain)
            }
        }
    }

    private func lockChoiceButton(_ type: XOSLockType, title: String) -> some View {
        let selected = s.lockType == type
        return Button {
            if type == .none {
                s.updateLock(type: .none, secret: nil)
            } else {
                pendingLockType = type
                firstSecret = nil
                passwordInput = ""
                lockError = nil
                showLockEditor = true
            }
        } label: {
            Text(title)
                .font(.caption.weight(.semibold))
                .lineLimit(1)
                .minimumScaleFactor(0.75)
                .frame(maxWidth: .infinity)
                .frame(height: 40)
                .foregroundStyle(selected ? .white : .primary)
                .background(selected ? s.accentColor : Color.primary.opacity(0.07), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        }
        .buttonStyle(.plain)
    }

    private func shortcutLabel(_ item: XOSLockShortcut) -> String {
        switch item {
        case .none: return s.t("Aucun", "None")
        case .flashlight: return s.t("Lampe", "Torch")
        case .camera: return s.t("Caméra", "Camera")
        }
    }

    private func lockTypeLabel(_ type: XOSLockType) -> String {
        switch type {
        case .none: return s.t("Aucun", "None")
        case .pin4: return s.t("4 chiffres", "4 digits")
        case .pin6: return s.t("6 chiffres", "6 digits")
        case .password: return s.t("Mot de passe", "Password")
        }
    }
}
