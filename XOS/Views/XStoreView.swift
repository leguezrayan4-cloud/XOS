import SwiftUI

enum XStoreTab: String, CaseIterable, Identifiable {
    case catalog, installed, updates
    var id: String { rawValue }
}

/// Application X Store (Style 1 : verre fumé asymétrique)
/// - Catalogue d'apps téléchargeables (sans toucher aux apps de base)
/// - Gestion des apps installées : sélection multiple, Tout sélectionner, suppression groupée
/// - Centre de mises à jour : recherche, mise à jour individuelle et "Tout mettre à jour"
/// Note : données de démonstration locales en attendant un serveur distant.
struct XStoreView: View {
    @EnvironmentObject var s: XOSState

    @State private var tab: XStoreTab = .catalog
    @State private var selectedIDs: Set<String> = []
    @State private var busyIDs: Set<String> = []
    @State private var isCheckingUpdates = false
    @State private var isUpdatingAll = false
    @State private var updateProgress: Double = 0
    @State private var pendingInstallApp: XOSStoreApp? = nil

    private var installedApps: [XOSStoreApp] {
        s.storeApps.filter { $0.isInstalled }
    }

    private var pendingUpdates: [XOSStoreApp] {
        s.storeApps.filter { $0.hasUpdate }
    }

    var body: some View {
        VStack(spacing: 0) {
            headerBar

            tabPicker
                .padding(.horizontal, 18)
                .padding(.bottom, 12)

            if !s.hasInternetConnection {
                offlineBanner
                    .padding(.horizontal, 18)
                    .padding(.bottom, 12)
            } else {
                demoNoticeBanner
                    .padding(.horizontal, 18)
                    .padding(.bottom, 12)
            }

            ScrollView {
                VStack(spacing: 14) {
                    switch tab {
                    case .catalog:
                        catalogSection
                    case .installed:
                        installedSection
                    case .updates:
                        updatesSection
                    }
                }
                .padding(.horizontal, 18)
                .padding(.bottom, 48)
            }
            .scrollIndicators(.hidden)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .alert(
            s.t("Installer l’application ?", "Install app?"),
            isPresented: Binding(
                get: { pendingInstallApp != nil },
                set: { if !$0 { pendingInstallApp = nil } }
            ),
            presenting: pendingInstallApp
        ) { app in
            Button(s.t("Installer", "Install")) {
                confirmAndStartInstall(app)
                pendingInstallApp = nil
            }
            Button(s.t("Annuler", "Cancel"), role: .cancel) {
                pendingInstallApp = nil
            }
        } message: { app in
            Text("\(app.name) (\(String(format: "%.1f", app.sizeMB)) Mo) — \(s.t("elle apparaîtra sur ton écran d’accueil.", "it will appear on your Home screen."))")
        }
    }

    private var headerBar: some View {
        HStack {
            Color.clear.frame(width: 34, height: 1)

            Spacer()

            Text("X Store")
                .font(.headline.weight(.semibold))

            Spacer()

            Color.clear.frame(width: 64, height: 20)
        }
        .padding(.horizontal, 18)
        .padding(.top, 14)
        .padding(.bottom, 12)
    }

    private var tabPicker: some View {
        HStack(spacing: 8) {
            tabPill(.catalog, title: s.t("Boutique", "Store"))
            tabPill(.installed, title: "\(s.t("Mes apps", "My apps")) (\(installedApps.count))")
            tabPill(.updates, title: pendingUpdates.isEmpty ? s.t("Mises à jour", "Updates") : "\(s.t("MàJ", "Updates")) (\(pendingUpdates.count))")
        }
    }

    private func tabPill(_ item: XStoreTab, title: String) -> some View {
        let active = tab == item
        return Button {
            withAnimation(.spring(response: 0.28, dampingFraction: 0.84)) {
                tab = item
            }
        } label: {
            Text(title)
                .font(.caption.weight(.semibold))
                .lineLimit(1)
                .minimumScaleFactor(0.8)
                .frame(maxWidth: .infinity)
                .frame(height: 36)
        }
        .buttonStyle(XOSSmokedButtonStyle(isDark: s.isDark, accent: s.accentColor, isPrimary: active, corner: 12, sharp: 4))
    }

    private var offlineBanner: some View {
        HStack(spacing: 10) {
            Image(systemName: "wifi.slash")
                .font(.caption.weight(.bold))
                .foregroundStyle(.red)
            VStack(alignment: .leading, spacing: 2) {
                Text(s.t("Aucune connexion Internet", "No Internet connection"))
                    .font(.caption.weight(.semibold))
                Text(s.t("Active le Wi-Fi ou la 5G pour installer des apps.", "Enable Wi-Fi or 5G to install apps."))
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Button(s.t("Réglages", "Settings")) {
                s.openApp("settings")
            }
            .font(.caption2.weight(.bold))
            .foregroundStyle(s.accentColor)
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 9)
        .xosCard(isDark: s.isDark, accent: .red, corner: 14, sharp: 4, glowIntensity: 0.65)
    }

    private var demoNoticeBanner: some View {
        HStack(spacing: 8) {
            Image(systemName: "info.circle.fill")
                .font(.caption)
                .foregroundStyle(s.accentColor)
            Text(s.t("Mode démo local — prêt à connecter à ton serveur plus tard.", "Local demo mode — ready for your server later."))
                .font(.caption2)
                .foregroundStyle(.secondary)
            Spacer()
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .xosCard(isDark: s.isDark, accent: s.accentColor, corner: 14, sharp: 4, glowIntensity: 0.5)
    }

    // MARK: - Onglet 1 : Boutique
    private var catalogSection: some View {
        ForEach(s.storeApps) { app in
            HStack(spacing: 12) {
                storeIcon(app)

                VStack(alignment: .leading, spacing: 3) {
                    Text(app.name)
                        .font(.subheadline.weight(.semibold))
                    Text("\(s.language == .fr ? app.categoryFr : app.categoryEn) · v\(app.currentVersion) · \(String(format: "%.1f", app.sizeMB)) Mo")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                    Text(s.language == .fr ? app.descriptionFr : app.descriptionEn)
                        .font(.caption)
                        .opacity(0.75)
                        .lineLimit(2)
                }

                Spacer(minLength: 4)

                if let progress = s.installingProgress[app.id] {
                    VStack(spacing: 4) {
                        Text("\(Int((progress * 100).rounded()))%")
                            .font(.caption2.weight(.bold))
                            .monospacedDigit()
                            .foregroundStyle(s.accentColor)
                        ZStack(alignment: .leading) {
                            Capsule()
                                .fill(Color.primary.opacity(0.14))
                                .frame(width: 66, height: 6)
                            Capsule()
                                .fill(s.accentColor)
                                .frame(width: max(6, 66 * CGFloat(progress)), height: 6)
                        }
                    }
                    .frame(width: 72)
                } else if app.isInstalled {
                    Button {
                        XOSHaptics.light()
                        s.openApp(app.id)
                    } label: {
                        Text(s.t("Ouvrir", "Open"))
                            .font(.caption.weight(.bold))
                            .padding(.horizontal, 14)
                            .frame(height: 32)
                    }
                    .buttonStyle(XOSSmokedButtonStyle(isDark: s.isDark, accent: s.accentColor, isPrimary: false, corner: 10, sharp: 3))
                } else {
                    Button {
                        guard s.hasInternetConnection else {
                            XOSHaptics.medium()
                            return
                        }
                        pendingInstallApp = app
                    } label: {
                        Text(s.t("Obtenir", "Get"))
                            .font(.caption.weight(.bold))
                            .padding(.horizontal, 14)
                            .frame(height: 32)
                    }
                    .buttonStyle(XOSSmokedButtonStyle(isDark: s.isDark, accent: s.accentColor, isPrimary: true, corner: 10, sharp: 3))
                    .opacity(s.hasInternetConnection ? 1.0 : 0.45)
                }
            }
            .padding(14)
            .xosCard(isDark: s.isDark, accent: s.accentColor, corner: 24, sharp: 5, glowIntensity: 0.72)
        }
    }

    // MARK: - Onglet 2 : Mes apps (sélection multiple + suppression groupée)
    private var installedSection: some View {
        VStack(spacing: 12) {
            if installedApps.isEmpty {
                VStack(spacing: 12) {
                    Image(systemName: "tray")
                        .font(.system(size: 36, weight: .ultraLight))
                        .foregroundStyle(s.accentColor)
                    Text(s.t("Aucune app téléchargée pour l’instant.", "No downloaded apps yet."))
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                    Button {
                        tab = .catalog
                    } label: {
                        Text(s.t("Aller à la boutique", "Browse store"))
                            .font(.caption.weight(.semibold))
                            .padding(.horizontal, 18)
                            .frame(height: 38)
                    }
                    .buttonStyle(XOSSmokedButtonStyle(isDark: s.isDark, accent: s.accentColor, isPrimary: true, corner: 14, sharp: 4))
                }
                .padding(28)
                .frame(maxWidth: .infinity)
                .xosCard(isDark: s.isDark, accent: s.accentColor, corner: 26, sharp: 6, glowIntensity: 0.7)
            } else {
                // Barre de sélection groupée
                HStack(spacing: 10) {
                    let allSelected = selectedIDs.count == installedApps.count && !installedApps.isEmpty
                    Button {
                        if allSelected {
                            selectedIDs.removeAll()
                        } else {
                            selectedIDs = Set(installedApps.map(\.id))
                        }
                    } label: {
                        Label(
                            allSelected ? s.t("Tout désélectionner", "Deselect all") : s.t("Tout sélectionner", "Select all"),
                            systemImage: allSelected ? "checkmark.square.fill" : "square"
                        )
                        .font(.caption.weight(.semibold))
                        .padding(.horizontal, 12)
                        .frame(height: 36)
                    }
                    .buttonStyle(XOSSmokedButtonStyle(isDark: s.isDark, accent: s.accentColor, corner: 12, sharp: 4))

                    Spacer()

                    if !selectedIDs.isEmpty {
                        Button {
                            withAnimation(.spring(response: 0.3, dampingFraction: 0.85)) {
                                s.uninstallStoreApps(selectedIDs)
                                selectedIDs.removeAll()
                            }
                        } label: {
                            Label("\(s.t("Supprimer", "Delete")) (\(selectedIDs.count))", systemImage: "trash.fill")
                                .font(.caption.weight(.bold))
                                .padding(.horizontal, 12)
                                .frame(height: 36)
                        }
                        .buttonStyle(XOSSmokedButtonStyle(isDark: s.isDark, accent: .red, isPrimary: true, corner: 12, sharp: 4))
                    }
                }

                ForEach(installedApps) { app in
                    let isSelected = selectedIDs.contains(app.id)
                    HStack(spacing: 12) {
                        Button {
                            if isSelected {
                                selectedIDs.remove(app.id)
                            } else {
                                selectedIDs.insert(app.id)
                            }
                        } label: {
                            Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                                .font(.title3)
                                .foregroundStyle(isSelected ? s.accentColor : .secondary.opacity(0.6))
                        }
                        .buttonStyle(.plain)

                        storeIcon(app)

                        VStack(alignment: .leading, spacing: 2) {
                            Text(app.name)
                                .font(.subheadline.weight(.semibold))
                            Text("v\(app.currentVersion) · \(String(format: "%.1f", app.sizeMB)) Mo")
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                        }
                        Spacer()

                        if app.hasUpdate {
                            Text(s.t("MàJ dispo", "Update"))
                                .font(.caption2.weight(.semibold))
                                .foregroundStyle(s.accentColor)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 4)
                                .background(s.accentColor.opacity(0.16), in: Capsule())
                        }
                    }
                    .padding(14)
                    .xosCard(isDark: s.isDark, accent: isSelected ? s.accentColor : Color.gray, corner: 22, sharp: 5, glowIntensity: isSelected ? 1.0 : 0.45)
                    .contentShape(Rectangle())
                    .onTapGesture {
                        if isSelected { selectedIDs.remove(app.id) } else { selectedIDs.insert(app.id) }
                    }
                }
            }
        }
    }

    // MARK: - Onglet 3 : Mises à jour
    private var updatesSection: some View {
        VStack(spacing: 14) {
            VStack(spacing: 12) {
                HStack {
                    VStack(alignment: .leading, spacing: 3) {
                        Text(s.t("Centre de mises à jour", "Update center"))
                            .font(.subheadline.weight(.semibold))
                        if let last = s.storeLastChecked {
                            Text("\(s.t("Dernière vérification :", "Last checked:")) \(timeText(last))")
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                        } else {
                            Text(s.t("Vérifie si tes apps ont une nouvelle version.", "Check if your apps have a new version."))
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                        }
                    }
                    Spacer()
                }

                HStack(spacing: 10) {
                    Button {
                        runUpdateCheck()
                    } label: {
                        HStack(spacing: 6) {
                            if isCheckingUpdates {
                                XOSLoader(size: 16, color: .white)
                            } else {
                                Image(systemName: "arrow.triangle.2.circlepath")
                            }
                            Text(isCheckingUpdates ? s.t("Recherche…", "Checking…") : s.t("Rechercher", "Check"))
                                .font(.caption.weight(.bold))
                        }
                        .frame(maxWidth: .infinity)
                        .frame(height: 40)
                    }
                    .buttonStyle(XOSSmokedButtonStyle(isDark: s.isDark, accent: s.accentColor, isPrimary: pendingUpdates.isEmpty, corner: 14, sharp: 4))
                    .disabled(isCheckingUpdates || isUpdatingAll)

                    if !pendingUpdates.isEmpty {
                        Button {
                            runUpdateAll()
                        } label: {
                            Text(isUpdatingAll ? s.t("Mise à jour…", "Updating…") : s.t("Tout mettre à jour", "Update all"))
                                .font(.caption.weight(.bold))
                                .frame(maxWidth: .infinity)
                                .frame(height: 40)
                        }
                        .buttonStyle(XOSSmokedButtonStyle(isDark: s.isDark, accent: s.accentColor, isPrimary: true, corner: 14, sharp: 4))
                        .disabled(isUpdatingAll || isCheckingUpdates)
                    }
                }

                if isUpdatingAll {
                    XOSProgressBar(value: updateProgress, color: s.accentColor, isDark: s.isDark)
                }
            }
            .padding(16)
            .xosCard(isDark: s.isDark, accent: s.accentColor, corner: 26, sharp: 6, glowIntensity: 0.9)

            if pendingUpdates.isEmpty {
                VStack(spacing: 10) {
                    Image(systemName: "checkmark.seal.fill")
                        .font(.system(size: 36))
                        .foregroundStyle(s.accentColor)
                    Text(s.t("Toutes tes apps sont à jour", "All your apps are up to date"))
                        .font(.subheadline.weight(.medium))
                }
                .padding(28)
                .frame(maxWidth: .infinity)
                .xosCard(isDark: s.isDark, accent: s.accentColor, corner: 24, sharp: 5, glowIntensity: 0.6)
            } else {
                ForEach(pendingUpdates) { app in
                    VStack(alignment: .leading, spacing: 10) {
                        HStack(spacing: 12) {
                            storeIcon(app)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(app.name)
                                    .font(.subheadline.weight(.semibold))
                                Text("v\(app.currentVersion) → v\(app.latestVersion) · \(String(format: "%.1f", app.sizeMB)) Mo")
                                    .font(.caption2.weight(.semibold))
                                    .foregroundStyle(s.accentColor)
                            }
                            Spacer()
                            if busyIDs.contains(app.id) || isUpdatingAll {
                                XOSLoader(size: 18, color: s.accentColor)
                            } else {
                                Button {
                                    updateSingleWithAnimation(app.id)
                                } label: {
                                    Text(s.t("Mettre à jour", "Update"))
                                        .font(.caption.weight(.bold))
                                        .padding(.horizontal, 12)
                                        .frame(height: 32)
                                }
                                .buttonStyle(XOSSmokedButtonStyle(isDark: s.isDark, accent: s.accentColor, isPrimary: true, corner: 10, sharp: 3))
                            }
                        }

                        Text(s.language == .fr ? app.releaseNotesFr : app.releaseNotesEn)
                            .font(.caption)
                            .opacity(0.75)
                    }
                    .padding(14)
                    .xosCard(isDark: s.isDark, accent: s.accentColor, corner: 24, sharp: 5, glowIntensity: 0.8)
                }
            }
        }
    }

    private func storeIcon(_ app: XOSStoreApp) -> some View {
        ZStack {
            XOSAsymmetricShape(corner: 16, sharp: 4)
                .fill(LinearGradient(colors: [Color(hex: app.c1), Color(hex: app.c2)], startPoint: .topLeading, endPoint: .bottomTrailing))
                .frame(width: 48, height: 48)
            Image(systemName: app.symbol)
                .font(.system(size: 21, weight: .semibold))
                .foregroundStyle(.white)
        }
    }

    private func confirmAndStartInstall(_ app: XOSStoreApp) {
        guard s.hasInternetConnection else { return }
        if s.faceIDEnabled && XOSBiometrics.availableType() != .none {
            XOSBiometrics.authenticate(reason: s.t("Installer \(app.name)", "Install \(app.name)")) { ok in
                if ok {
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.84)) {
                        s.beginInstallStoreApp(app.id)
                    }
                }
            }
        } else {
            withAnimation(.spring(response: 0.3, dampingFraction: 0.84)) {
                s.beginInstallStoreApp(app.id)
            }
        }
    }

    private func updateSingleWithAnimation(_ id: String) {
        busyIDs.insert(id)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.7) {
            busyIDs.remove(id)
            withAnimation(.spring(response: 0.3, dampingFraction: 0.84)) {
                s.updateStoreApp(id)
            }
        }
    }

    private func runUpdateCheck() {
        isCheckingUpdates = true
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.9) {
            isCheckingUpdates = false
            withAnimation(.spring(response: 0.32, dampingFraction: 0.84)) {
                s.simulateServerUpdateCheck()
            }
        }
    }

    private func runUpdateAll() {
        isUpdatingAll = true
        updateProgress = 0.15
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) {
            withAnimation(.easeInOut(duration: 0.4)) { updateProgress = 0.6 }
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.9) {
            withAnimation(.easeInOut(duration: 0.3)) { updateProgress = 1.0 }
            withAnimation(.spring(response: 0.32, dampingFraction: 0.84)) {
                s.updateAllStoreApps()
                isUpdatingAll = false
            }
        }
    }

    private func timeText(_ d: Date) -> String {
        let f = DateFormatter()
        f.dateFormat = "HH:mm"
        return f.string(from: d)
    }
}
