import SwiftUI

/// Étape 4 de XOS : Application Réglages
/// Grandes cartes de réglages avec aperçu en direct en haut.
/// Aucune option de réinitialisation du démarrage.
struct SettingsView: View {
    @EnvironmentObject var s: XOSState

    @State private var showLockEditor = false
    @State private var pendingLockType: XOSLockType = .pin4
    @State private var firstSecret: String? = nil
    @State private var passwordInput = ""
    @State private var lockError: String? = nil

    var body: some View {
        ZStack {
            VStack(spacing: 0) {
                // En-tête
                HStack {
                    Button {
                        withAnimation(.spring(response: 0.36, dampingFraction: 0.86)) {
                            s.goHome()
                        }
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: "chevron.left")
                                .font(.system(size: 15, weight: .semibold))
                            Text(s.t("Accueil", "Home"))
                                .font(.subheadline.weight(.medium))
                        }
                        .foregroundStyle(s.accentColor)
                    }
                    .buttonStyle(.plain)

                    Spacer()

                    Text(s.t("Réglages", "Settings"))
                        .font(.headline.weight(.semibold))

                    Spacer()

                    Color.clear.frame(width: 64, height: 20)
                }
                .padding(.horizontal, 20)
                .padding(.top, 14)
                .padding(.bottom, 12)

                ScrollView {
                    VStack(spacing: 16) {
                        livePreviewCard
                        appearanceCard
                        wallpaperCard
                        homeScreenCard
                        widgetsCard
                        lockScreenCard
                        notificationsCard
                        panoramaCard
                        languageCard
                    }
                    .padding(.horizontal, 18)
                    .padding(.bottom, 36)
                }
                .scrollIndicators(.hidden)
            .frame(maxWidth: .infinity)
            }

            if showLockEditor {
                lockEditorSheet
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .animation(.spring(response: 0.36, dampingFraction: 0.88), value: showLockEditor)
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

            HStack(spacing: 14) {
                ForEach(xAccents) { item in
                    Button {
                        withAnimation(.easeInOut(duration: 0.2)) {
                            s.setAccent(item.id)
                        }
                    } label: {
                        Circle()
                            .fill(item.color)
                            .frame(width: 36, height: 36)
                            .overlay(
                                Circle()
                                    .stroke(Color.primary, lineWidth: s.accentIndex == item.id ? 2.5 : 0)
                                    .padding(-3)
                            )
                    }
                    .buttonStyle(.plain)
                }
                Spacer()
            }
            .padding(.top, 4)
        }
    }

    // MARK: - Fond d'écran
    private var wallpaperCard: some View {
        settingsCard(title: s.t("Fond d’écran", "Wallpaper"), icon: "photo.fill") {
            HStack(spacing: 8) {
                pillOption(title: s.t("Défaut", "Default"), icon: nil, selected: s.wallpaperMode == .systemDefault) {
                    s.setWallpaper(mode: .systemDefault)
                }
                pillOption(title: s.t("Dégradé", "Gradient"), icon: nil, selected: s.wallpaperMode == .gradient) {
                    s.setWallpaper(mode: .gradient, gradientIndex: s.wallpaperGradientIndex)
                }
                pillOption(title: s.t("Photo", "Photo"), icon: nil, selected: s.wallpaperMode == .photo) {
                    if let first = s.photos.first {
                        s.setWallpaper(mode: .photo, photoID: s.wallpaperPhotoID ?? first.id)
                    } else {
                        s.openApp("camera")
                    }
                }
            }

            if s.wallpaperMode == .gradient {
                LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
                    ForEach(xWallpaperGradients) { g in
                        let selected = s.wallpaperGradientIndex == g.id
                        Button {
                            s.setWallpaper(mode: .gradient, gradientIndex: g.id)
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
            } else if s.wallpaperMode == .photo {
                if s.photos.isEmpty {
                    Text(s.t("Prends une photo dans Caméra pour l’utiliser en fond d’écran.", "Take a photo in Camera to use it as wallpaper."))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                } else {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 10) {
                            ForEach(s.photos.prefix(12)) { photo in
                                let selected = s.wallpaperPhotoID == photo.id
                                Button {
                                    s.setWallpaper(mode: .photo, photoID: photo.id)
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
        }
    }

    // MARK: - Widgets de l'Accueil
    private var widgetsCard: some View {
        settingsCard(title: s.t("Widgets de l’Accueil", "Home widgets"), icon: "rectangle.grid.1x2.fill") {
            VStack(spacing: 12) {
                Toggle(s.t("Widget Heure", "Clock widget"), isOn: Binding(
                    get: { s.showHomeClockWidget },
                    set: { s.setHomeWidgets(clock: $0) }
                ))
                .tint(s.accentColor)

                Toggle(s.t("Widget Batterie", "Battery widget"), isOn: Binding(
                    get: { s.showHomeBatteryWidget },
                    set: { s.setHomeWidgets(battery: $0) }
                ))
                .tint(s.accentColor)

                Toggle(s.t("Widget Minuteur", "Timer widget"), isOn: Binding(
                    get: { s.showHomeTimerWidget },
                    set: { s.setHomeWidgets(timer: $0) }
                ))
                .tint(s.accentColor)

                Divider().opacity(0.2)

                Button {
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.85)) {
                        s.resetAppOrder()
                    }
                } label: {
                    Label(s.t("Réinitialiser l’ordre des icônes", "Reset icon order"), systemImage: "arrow.counterclockwise")
                        .font(.caption.weight(.semibold))
                        .frame(maxWidth: .infinity)
                        .frame(height: 38)
                }
                .buttonStyle(XOSSmokedButtonStyle(isDark: s.isDark, accent: s.accentColor, corner: 14, sharp: 4))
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
                    Stepper("\(s.gridColumns)", value: Binding(
                        get: { s.gridColumns },
                        set: { s.setHomeCustomization(cols: max(3, min(5, $0))) }
                    ), in: 3...5)
                    .labelsHidden()
                    Text("\(s.gridColumns)")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(s.accentColor)
                        .frame(width: 22)
                }

                HStack {
                    Text(s.t("Lignes", "Rows"))
                        .font(.subheadline)
                    Spacer()
                    Stepper("\(s.gridRows)", value: Binding(
                        get: { s.gridRows },
                        set: { s.setHomeCustomization(rows: max(3, min(6, $0))) }
                    ), in: 3...6)
                    .labelsHidden()
                    Text("\(s.gridRows)")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(s.accentColor)
                        .frame(width: 22)
                }

                Toggle(s.t("Afficher les noms", "Show app names"), isOn: Binding(
                    get: { s.showAppLabels },
                    set: { s.setHomeCustomization(showLabels: $0) }
                ))
                .tint(s.accentColor)
            }
            .padding(.top, 2)
        }
    }

    // MARK: - Écran de verrouillage
    private var lockScreenCard: some View {
        settingsCard(title: s.t("Écran de verrouillage", "Lock screen"), icon: "lock.fill") {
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
                Toggle(s.t("Bannières dynamiques", "Dynamic banners"), isOn: Binding(
                    get: { s.notifBannersEnabled },
                    set: { s.setNotifBanners($0) }
                ))
                .tint(s.accentColor)

                Toggle(s.t("Badges sur les icônes", "App icon badges"), isOn: Binding(
                    get: { s.notifBadgesEnabled },
                    set: { s.setNotifBadges($0) }
                ))
                .tint(s.accentColor)

                Toggle(s.t("Vibrations", "Haptics"), isOn: Binding(
                    get: { s.notifHapticsEnabled },
                    set: { s.setNotifHaptics($0) }
                ))
                .tint(s.accentColor)

                Toggle(s.t("Masquer le contenu verrouillé", "Hide content when locked"), isOn: Binding(
                    get: { s.notifHideContentLocked },
                    set: { s.setNotifHideContentLocked($0) }
                ))
                .tint(s.accentColor)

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

    // MARK: - X-Panorama
    private var panoramaCard: some View {
        settingsCard(title: s.t("X-Panorama", "X-Panorama"), icon: "circle.dotted.3.connected.to.circle") {
            Text(s.t("Orientation de l’anneau", "Ring orientation"))
                .font(.subheadline.weight(.medium))
            HStack(spacing: 10) {
                pillOption(title: s.t("Verticale", "Vertical"), icon: "rectangle.portrait", selected: s.panoramaOrientation == .vertical) {
                    s.setPanoramaOrientation(.vertical)
                }
                pillOption(title: s.t("Horizontale", "Horizontal"), icon: "rectangle", selected: s.panoramaOrientation == .horizontal) {
                    s.setPanoramaOrientation(.horizontal)
                }
            }

            Text(s.t("Après le relâchement", "After release"))
                .font(.subheadline.weight(.medium)).padding(.top, 4)
            HStack(spacing: 10) {
                pillOption(title: s.t("Arrêt immédiat", "Stop"), icon: "pause.fill", selected: s.panoramaReleaseMode == .immediate) {
                    s.setPanoramaReleaseMode(.immediate)
                }
                pillOption(title: s.t("Inertie", "Inertia"), icon: "wind", selected: s.panoramaReleaseMode == .inertia) {
                    s.setPanoramaReleaseMode(.inertia)
                }
            }

            Divider().overlay(Color.primary.opacity(0.08)).padding(.vertical, 3)
            Toggle(isOn: Binding(get: { s.panoramaRevealEnabled }, set: { s.setPanoramaRevealEnabled($0) })) {
                VStack(alignment: .leading, spacing: 3) {
                    Text(s.t("Apparition progressive", "Progressive reveal")).font(.subheadline.weight(.semibold))
                    Text(s.t("Les cartes apparaissent une par une sans bloquer la rotation.", "Cards appear one by one without blocking rotation.")).font(.caption).foregroundStyle(.secondary)
                }
            }
            .tint(s.accentColor)

            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text(s.t("Durée du fondu", "Fade duration")).font(.subheadline)
                    Spacer()
                    Text(String(format: "%.2f s", s.panoramaFadeDuration)).font(.caption.monospacedDigit()).foregroundStyle(s.accentColor)
                }
                Slider(value: Binding(get: { s.panoramaFadeDuration }, set: { s.setPanoramaFadeDuration($0) }), in: 0.08...1.0, step: 0.04).tint(s.accentColor)
            }
            .disabled(!s.panoramaRevealEnabled)

            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text(s.t("Intervalle entre les cartes", "Interval between cards")).font(.subheadline)
                    Spacer()
                    Text(String(format: "%.2f s", s.panoramaRevealInterval)).font(.caption.monospacedDigit()).foregroundStyle(s.accentColor)
                }
                Slider(value: Binding(get: { s.panoramaRevealInterval }, set: { s.setPanoramaRevealInterval($0) }), in: 0.1...1.5, step: 0.05).tint(s.accentColor)
            }
            .disabled(!s.panoramaRevealEnabled)

            Text(s.t("Ordre d’apparition", "Reveal order")).font(.subheadline.weight(.medium))
            VStack(spacing: 8) {
                pillOption(title: s.t("Aléatoire", "Random"), icon: "shuffle", selected: s.panoramaRevealOrder == .random) { s.setPanoramaRevealOrder(.random) }
                HStack(spacing: 10) {
                    pillOption(title: s.t("Depuis le haut", "From top"), icon: "arrow.down.to.line", selected: s.panoramaRevealOrder == .top) { s.setPanoramaRevealOrder(.top) }
                    pillOption(title: s.t("Depuis le bas", "From bottom"), icon: "arrow.up.to.line", selected: s.panoramaRevealOrder == .bottom) { s.setPanoramaRevealOrder(.bottom) }
                }
            }
            .disabled(!s.panoramaRevealEnabled)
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

                    SecureField(s.t("Minimum 4 caractères", "At least 4 characters"), text: $passwordInput)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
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
