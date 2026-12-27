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
    @State private var searchQuery: String = ""
    @State private var selectedCategory: String = "ALL"

    private var installedApps: [XOSStoreApp] {
        s.storeApps.filter { $0.isInstalled }
    }

    private var pendingUpdates: [XOSStoreApp] {
        s.storeApps.filter { $0.hasUpdate }
    }

    private var storeCategories: [String] {
        var seen = Set<String>()
        var out: [String] = []
        for app in s.storeApps {
            let cat = s.language == .fr ? app.categoryFr : app.categoryEn
            if !seen.contains(cat) {
                seen.insert(cat)
                out.append(cat)
            }
        }
        return out
    }

    private var filteredApps: [XOSStoreApp] {
        s.storeApps.filter { app in
            let cat = s.language == .fr ? app.categoryFr : app.categoryEn
            let catOK = selectedCategory == "ALL" || cat == selectedCategory
            let q = searchQuery.trimmingCharacters(in: .whitespacesAndNewlines)
            if q.isEmpty { return catOK }
            let desc = s.language == .fr ? app.descriptionFr : app.descriptionEn
            return catOK && (
                app.name.localizedCaseInsensitiveContains(q) ||
                cat.localizedCaseInsensitiveContains(q) ||
                desc.localizedCaseInsensitiveContains(q)
            )
        }
    }

    private var featuredApp: XOSStoreApp? {
        s.storeApps.first { !$0.isInstalled } ?? s.storeApps.first
    }

    /// App dont la fiche détaillée est ouverte
    @State private var detailAppID: String? = nil

    var body: some View {
        storeContent
            .xosModal(
                isPresented: Binding(get: { detailAppID != nil }, set: { if !$0 { detailAppID = nil } }),
                title: detailAppID.flatMap { id in s.storeApps.first(where: { $0.id == id })?.name } ?? s.t("Application", "App")
            ) {
                detailSheet
            }
    }

    var storeContent: some View {
        VStack(spacing: 0) {
            headerBar

            tabPicker
                .padding(.horizontal, 18)
                .padding(.bottom, 12)

            if !s.hasInternetConnection {
                offlineBanner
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
        .xosDialog(
            isPresented: Binding(
                get: { pendingInstallApp != nil },
                set: { if !$0 { pendingInstallApp = nil } }
            ),
            title: s.t("Installer l’application ?", "Install app?"),
            message: pendingInstallApp.map {
                "\($0.name) (\(String(format: "%.1f", $0.sizeMB)) Mo) — \(s.t("elle apparaîtra sur ton écran d’accueil.", "it will appear on your Home screen."))"
            },
            cancelTitle: s.t("Annuler", "Cancel"),
            actions: [
                XOSModalAction(title: s.t("Installer", "Install"), isPrimary: true) {
                    if let app = pendingInstallApp {
                        confirmAndStartInstall(app)
                        pendingInstallApp = nil
                    }
                }
            ]
        )
    }

    private var headerBar: some View {
        HStack(alignment: .center, spacing: 12) {
            ZStack {
                XOSAsymmetricShape(corner: 12, sharp: 3)
                    .fill(
                        LinearGradient(
                            colors: [s.accentColor, s.accentColor.opacity(0.60)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: 38, height: 38)
                Image(systemName: "bag.fill")
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(.white)
            }

            VStack(alignment: .leading, spacing: 1) {
                Text("X Store")
                    .font(.title3.weight(.bold))
                Text(s.t("Boutique officielle XOS", "Official XOS store"))
                    .font(.caption2)
                    .foregroundStyle(Color.secondary)
            }

            Spacer()

            HStack(spacing: 6) {
                Image(systemName: "square.stack.3d.up.fill")
                    .font(.caption2)
                    .foregroundStyle(s.accentColor)
                Text("\(installedApps.count)/\(s.storeApps.count)")
                    .font(.caption.weight(.semibold))
                    .monospacedDigit()
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .xosCard(isDark: s.isDark, accent: s.accentColor, corner: 12, sharp: 3, glowIntensity: 0.5)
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

    // MARK: - Onglet 1 : Boutique (page d'accueil premium X Store)
    private var catalogSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            // Barre de recherche 100 % XOS (ouvre le clavier XOS)
            HStack(spacing: 10) {
                Image(systemName: "magnifyingglass")
                    .font(.subheadline)
                    .foregroundStyle(s.accentColor)
                XOSTextField(
                    id: "xstore-search",
                    placeholder: s.t("Rechercher une app, catégorie…", "Search apps, categories…"),
                    text: $searchQuery
                )
            }
            .padding(.horizontal, 14)
            .frame(height: 44)
            .xosCard(isDark: s.isDark, accent: s.accentColor, corner: 16, sharp: 4, glowIntensity: 0.55)

            // Carte vedette "À la une" (affichée hors recherche)
            if searchQuery.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
               selectedCategory == "ALL",
               let hero = featuredApp {
                featuredHeroCard(hero)
            }

            // Filtres par catégorie
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    categoryChip("ALL", title: s.t("Toutes", "All"))
                    ForEach(storeCategories, id: \.self) { cat in
                        categoryChip(cat, title: cat)
                    }
                }
            }

            // Carrousel horizontal rapide (hors recherche)
            if searchQuery.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
               selectedCategory == "ALL",
               s.storeApps.count >= 2 {
                VStack(alignment: .leading, spacing: 10) {
                    HStack {
                        Text(s.t("Découvrir", "Discover"))
                            .font(.headline.weight(.bold))
                            .foregroundStyle(s.isDark ? Color.white : Color.black)
                        Spacer()
                        Button {
                            XOSHaptics.light()
                            withAnimation(XOSMotion.shared.micro) {
                                selectedCategory = "ALL"
                            }
                        } label: {
                            HStack(spacing: 3) {
                                Text(s.t("Voir tout", "See all"))
                                    .font(.caption.weight(.semibold))
                                Image(systemName: "chevron.right")
                                    .font(.system(size: 10, weight: .bold))
                            }
                            .foregroundStyle(s.accentColor)
                        }
                        .buttonStyle(.plain)
                    }
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 12) {
                            ForEach(s.storeApps.prefix(5)) { app in
                                discoverShelfCard(app)
                            }
                        }
                    }
                }
            }

            // Liste du catalogue
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Text(searchQuery.isEmpty ? s.t("Toutes les apps", "All apps") : s.t("Résultats", "Results"))
                        .font(.subheadline.weight(.bold))
                    Spacer()
                    Text("\(filteredApps.count)")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(s.accentColor)
                }

                if filteredApps.isEmpty {
                    VStack(spacing: 10) {
                        Image(systemName: "magnifyingglass")
                            .font(.system(size: 30, weight: .ultraLight))
                            .foregroundStyle(s.accentColor)
                        Text(s.t("Aucune app ne correspond à ta recherche.", "No matching apps found."))
                            .font(.caption)
                            .foregroundStyle(Color.secondary)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 28)
                    .xosCard(isDark: s.isDark, accent: s.accentColor, corner: 20, sharp: 5, glowIntensity: 0.45)
                } else {
                    ForEach(filteredApps) { app in
                        catalogRowCard(app)
                    }
                }
            }
        }
    }

    private func categorySymbol(for value: String) -> String {
        let lower = value.lowercased()
        if value == "ALL" { return "square.grid.2x2.fill" }
        if lower.contains("outil") || lower.contains("tool") || lower.contains("util") { return "wrench.and.screwdriver.fill" }
        if lower.contains("jeu") || lower.contains("game") { return "gamecontroller.fill" }
        if lower.contains("créa") || lower.contains("creat") || lower.contains("photo") || lower.contains("design") { return "paintpalette.fill" }
        if lower.contains("musi") || lower.contains("audio") || lower.contains("méd") { return "waveform" }
        if lower.contains("prod") || lower.contains("note") || lower.contains("bure") { return "checklist" }
        if lower.contains("ia") || lower.contains("ai") { return "sparkles" }
        return "app.fill"
    }

    private func categoryChip(_ value: String, title: String) -> some View {
        let active = selectedCategory == value
        let symbol = categorySymbol(for: value)
        return Button {
            XOSHaptics.select()
            withAnimation(XOSMotion.shared.micro) {
                selectedCategory = value
            }
        } label: {
            HStack(spacing: 6) {
                Image(systemName: symbol)
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(active ? Color.white : s.accentColor)
                Text(title)
                    .font(.caption.weight(.semibold))
                    .lineLimit(1)
            }
            .padding(.horizontal, 13)
            .frame(height: 34)
        }
        .buttonStyle(XOSSmokedButtonStyle(isDark: s.isDark, accent: s.accentColor, isPrimary: active, corner: 12, sharp: 3))
    }

    private func featuredHeroCard(_ app: XOSStoreApp) -> some View {
        let c1 = Color(hex: app.c1)
        let c2 = Color(hex: app.c2)
        let shape = XOSAsymmetricShape(corner: 26, sharp: 6)
        return VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text(s.t("À LA UNE · SÉLECTION XOS", "FEATURED · XOS PICK"))
                    .font(.system(size: 10, weight: .bold, design: .rounded))
                    .tracking(0.6)
                    .foregroundStyle(Color.white.opacity(0.95))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(Color.white.opacity(0.18), in: XOSAsymmetricShape(corner: 9, sharp: 2))
                Spacer()
                Text("v\(app.currentVersion)")
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(Color.white.opacity(0.82))
            }

            HStack(spacing: 16) {
                storeIcon(app)
                    .scaleEffect(1.22)
                    .shadow(color: c1.opacity(0.6), radius: 12, y: 4)

                VStack(alignment: .leading, spacing: 4) {
                    Text(app.name)
                        .font(.title2.weight(.bold))
                        .foregroundStyle(Color.white)
                        .lineLimit(1)
                    Text(s.language == .fr ? app.descriptionFr : app.descriptionEn)
                        .font(.subheadline)
                        .foregroundStyle(Color.white.opacity(0.88))
                        .lineLimit(2)
                }
                Spacer(minLength: 0)
            }
            .contentShape(Rectangle())
            .onTapGesture { detailAppID = app.id }

            HStack {
                actionControl(for: app)
                Spacer()
                Text("\(s.language == .fr ? app.categoryFr : app.categoryEn) · \(String(format: "%.1f", app.sizeMB)) Mo")
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(Color.white.opacity(0.84))
            }
        }
        .padding(18)
        .background(
            ZStack {
                shape.fill(
                    LinearGradient(
                        colors: [Color(hex: "0d5e7a").opacity(0.94), c1.opacity(0.75), c2.opacity(0.78)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                shape.fill(
                    RadialGradient(
                        colors: [Color.cyan.opacity(0.32), Color.clear],
                        center: .topLeading,
                        startRadius: 4,
                        endRadius: 190
                    )
                )
            }
            .overlay(
                shape.stroke(
                    LinearGradient(
                        colors: [Color.cyan.opacity(0.85), Color.white.opacity(0.24), c2.opacity(0.9)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 1.35
                )
            )
        )
        .shadow(color: c1.opacity(0.30), radius: 18, y: 8)
    }

    private func appRating(for app: XOSStoreApp) -> String {
        let base = abs(app.id.hashValue) % 4
        switch base {
        case 0: return "4.9"
        case 1: return "4.8"
        case 2: return "4.7"
        default: return "4.8"
        }
    }

    private func discoverShelfCard(_ app: XOSStoreApp) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 10) {
                storeIcon(app)
                VStack(alignment: .leading, spacing: 2) {
                    Text(app.name)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(s.isDark ? Color.white : Color.black)
                        .lineLimit(1)
                    Text(s.language == .fr ? app.categoryFr : app.categoryEn)
                        .font(.caption2)
                        .foregroundStyle(Color.secondary)
                        .lineLimit(1)
                }
                Spacer(minLength: 0)
            }
            .contentShape(Rectangle())
            .onTapGesture { detailAppID = app.id }
            HStack {
                actionControl(for: app)
                Spacer()
                if app.isInstalled {
                    Image(systemName: "checkmark.seal.fill")
                        .font(.caption)
                        .foregroundStyle(s.accentColor)
                }
            }
        }
        .padding(12)
        .frame(width: 186)
        .xosCard(isDark: s.isDark, accent: Color(hex: app.c1), corner: 20, sharp: 5, glowIntensity: 0.72)
    }

    private func catalogRowCard(_ app: XOSStoreApp) -> some View {
        HStack(spacing: 12) {
            storeIcon(app)

            VStack(alignment: .leading, spacing: 2) {
                Text(app.name)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(s.isDark ? Color.white : Color.black)
                    .lineLimit(1)
                Text(s.language == .fr ? app.descriptionFr : app.descriptionEn)
                    .font(.caption)
                    .foregroundStyle(Color.secondary)
                    .lineLimit(1)
            }

            Spacer(minLength: 4)

            HStack(spacing: 3) {
                Text(appRating(for: app))
                    .font(.caption.weight(.bold))
                    .foregroundStyle(s.isDark ? Color.white.opacity(0.9) : Color.black.opacity(0.85))
                Image(systemName: "star.fill")
                    .font(.system(size: 10))
                    .foregroundStyle(Color.yellow)
            }
            .padding(.trailing, 4)

            actionControl(for: app)
        }
        .padding(13)
        .xosCard(isDark: s.isDark, accent: Color(hex: app.c1), corner: 20, sharp: 5, glowIntensity: 0.66)
    }

    @ViewBuilder
    private func actionControl(for app: XOSStoreApp) -> some View {
        if let progress = s.installingProgress[app.id] {
            HStack(spacing: 8) {
                XOSInstallGridView(
                    progress: progress,
                    accent: s.accentColor,
                    cornerRadius: 12,
                    gridSize: 5,
                    showPercentage: true,
                    fontSize: 11
                )
                .frame(width: 48, height: 48)

                Button {
                    s.cancelInstallStoreApp(app.id)
                } label: {
                    Text(s.t("Annuler", "Cancel"))
                        .font(.caption.weight(.bold))
                        .padding(.horizontal, 10)
                        .frame(height: 30)
                }
                .buttonStyle(XOSSmokedButtonStyle(isDark: s.isDark, accent: s.accentColor, isPrimary: false, corner: 10, sharp: 3))
            }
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


extension XStoreView {
    /// Fiche détaillée d'une app : description, nouveautés, aperçus et bouton d'action
    @ViewBuilder
    var detailSheet: some View {
        if let id = detailAppID, let app = s.storeApps.first(where: { $0.id == id }) {
            VStack(alignment: .leading, spacing: 16) {
                HStack(spacing: 14) {
                    storeIcon(app)
                        .scaleEffect(1.2)
                    VStack(alignment: .leading, spacing: 4) {
                        Text(app.name)
                            .font(.title3.weight(.bold))
                        Text("\(s.language == .fr ? app.categoryFr : app.categoryEn) · \(String(format: "%.1f", app.sizeMB)) Mo · v\(app.latestVersion)")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    Spacer(minLength: 0)
                }

                Text(s.language == .fr ? app.descriptionFr : app.descriptionEn)
                    .font(.subheadline)

                Text(s.t("Aperçus", "Previews"))
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 12) {
                        ForEach(0..<3, id: \.self) { i in
                            RoundedRectangle(cornerRadius: 22, style: .continuous)
                                .fill(LinearGradient(colors: [Color(hex: app.c1), Color(hex: app.c2)], startPoint: .topLeading, endPoint: .bottomTrailing))
                                .overlay(
                                    Image(systemName: app.symbol)
                                        .font(.system(size: 38, weight: .semibold))
                                        .foregroundStyle(.white.opacity(i == 0 ? 0.95 : 0.7))
                                )
                                .frame(width: 150, height: 260)
                        }
                    }
                }

                Text(s.t("Nouveautés", "What's new"))
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
                Text(s.language == .fr ? app.releaseNotesFr : app.releaseNotesEn)
                    .font(.caption)

                HStack {
                    actionControl(for: app)
                    Spacer()
                }
            }
            .padding()
        }
    }
}
