import SwiftUI
import Contacts

private enum XOSSearchTab: String, CaseIterable {
    case all
    case recent
}

private enum XOSSearchKind {
    case app
    case note
    case setting
    case bookmark
    case web
    case contact
}

private struct XOSSearchItem: Identifiable {
    let id: String
    let kind: XOSSearchKind
    let badgeFr: String
    let badgeEn: String
    let title: String
    let subtitle: String
    let icon: String
    let color: Color
    let secondaryColor: Color
    let action: () -> Void
}

/// Page de recherche globale XOS placée à gauche de l'écran d'accueil (page -1)
/// - Mix 1B (détails : badge catégorie, icône, titre, aperçu) + 1C (verre fumé coloré lumineux)
/// - 1 seule barre de recherche 100 % XOS (ouvre le clavier XOS instantanément)
/// - Sélecteur anguleux TOUT | RÉCENTS non-iOS
/// - Tous les résultats en blocs carrés (2 par ligne)
struct XOSSearchView: View {
    @EnvironmentObject var s: XOSState
    @State private var query: String = ""
    @State private var selectedTab: XOSSearchTab = .all

    private let columns = [
        GridItem(.flexible(), spacing: 12),
        GridItem(.flexible(), spacing: 12)
    ]

    @State private var webSuggestions: [String] = []
    @State private var contactHits: [CNContact] = []

    var body: some View {
        searchContent
            .task(id: query) { await runSearch() }
    }

    private func runSearch() async {
        let q = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !q.isEmpty else {
            webSuggestions = []
            contactHits = []
            return
        }
        // Attend un court instant : si l'utilisateur continue d'écrire, cette recherche est annulée
        try? await Task.sleep(nanoseconds: 300_000_000)
        guard !Task.isCancelled else { return }
        let web = await XOSWebSuggest.fetch(q)
        let contacts = await XOSContactSearch.search(q)
        guard !Task.isCancelled else { return }
        webSuggestions = web
        contactHits = contacts
    }

    private func makeWebItem(_ text: String) -> XOSSearchItem {
        XOSSearchItem(
            id: "web:\(text)",
            kind: .web,
            badgeFr: "Web",
            badgeEn: "Web",
            title: text,
            subtitle: s.t("Rechercher sur le web", "Search the web"),
            icon: "globe",
            color: s.accentColor,
            secondaryColor: Color(hex: "06b6d4"),
            action: {
                let encoded = text.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? text
                if let url = URL(string: "https://www.google.com/search?q=\(encoded)") {
                    UIApplication.shared.open(url)
                }
            }
        )
    }

    private func makeContactItem(_ contact: CNContact) -> XOSSearchItem {
        let name = [contact.givenName, contact.familyName].filter { !$0.isEmpty }.joined(separator: " ")
        let phone = contact.phoneNumbers.first?.value.stringValue ?? ""
        return XOSSearchItem(
            id: "contact:\(contact.identifier)",
            kind: .contact,
            badgeFr: "Contact",
            badgeEn: "Contact",
            title: name,
            subtitle: phone.isEmpty ? s.t("Pas de numéro", "No number") : phone,
            icon: "person.crop.circle.fill",
            color: s.accentColor,
            secondaryColor: Color(hex: "22c55e"),
            action: {
                let digits = phone.filter { $0.isNumber || $0 == "+" }
                if !digits.isEmpty, let url = URL(string: "tel://" + digits) {
                    UIApplication.shared.open(url)
                }
            }
        )
    }

    var searchContent: some View {
        VStack(spacing: 14) {
            // Barre de recherche unique 100 % XOS (forme asymétrique + trait lumineux, zéro style iOS)
            HStack(spacing: 10) {
                ZStack {
                    RoundedRectangle(cornerRadius: 4, style: .continuous)
                        .fill(s.accentColor.opacity(0.22))
                        .frame(width: 28, height: 28)
                    Image(systemName: "magnifyingglass")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(s.accentColor)
                }

                XOSTextField(
                    id: "xos-global-search",
                    placeholder: s.t("Rechercher sur XOS…", "Search XOS…"),
                    text: $query
                )

                if !query.isEmpty {
                    Button {
                        XOSHaptics.light()
                        query = ""
                        s.keyboard.clear()
                    } label: {
                        Image(systemName: "xmark")
                            .font(.caption2.weight(.bold))
                            .foregroundStyle(s.isDark ? .white.opacity(0.8) : .black.opacity(0.7))
                            .frame(width: 24, height: 24)
                            .background(
                                RoundedRectangle(cornerRadius: 4, style: .continuous)
                                    .fill(s.isDark ? Color.white.opacity(0.10) : Color.black.opacity(0.08))
                            )
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 10)
            .frame(height: 46)
            .background(
                XOSAsymmetricShape(corner: 16, sharp: 3)
                    .fill(s.isDark ? Color(hex: "141923").opacity(0.86) : Color.white.opacity(0.86))
                    .overlay(
                        XOSAsymmetricShape(corner: 16, sharp: 3)
                            .stroke(
                                LinearGradient(
                                    colors: [s.accentColor.opacity(0.85), s.accentColor.opacity(0.25)],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                ),
                                lineWidth: 1.25
                            )
                    )
            )
            .shadow(color: s.accentColor.opacity(0.16), radius: 10, y: 3)

            // Sélecteur anguleux 100 % XOS : TOUT | RÉCENTS (pas de capsule ronde iOS)
            HStack(spacing: 8) {
                angularTabButton(.all, label: s.t("TOUT", "ALL"))
                angularTabButton(.recent, label: s.t("RÉCENTS", "RECENT"))
            }

            // Grille stricte 2 blocs carrés par ligne
            ScrollView {
                let items = displayedItems
                if items.isEmpty {
                    VStack(spacing: 10) {
                        Image(systemName: "square.grid.2x2")
                            .font(.system(size: 32, weight: .ultraLight))
                            .foregroundStyle(s.accentColor)
                        Text(selectedTab == .recent
                             ? s.t("Aucun élément récent pour le moment.", "No recent items yet.")
                             : s.t("Aucun résultat trouvé.", "No results found."))
                            .font(.caption)
                            .foregroundStyle(Color.secondary)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 48)
                    .xosCard(isDark: s.isDark, accent: s.accentColor, corner: 22, sharp: 5, glowIntensity: 0.45)
                } else {
                    LazyVGrid(columns: columns, spacing: 12) {
                        ForEach(items) { item in
                            searchSquareBlock(item)
                        }
                    }
                    .padding(.bottom, 120)
                }
            }
            .scrollIndicators(.hidden)
        }
        .padding(.horizontal, 16)
        .padding(.top, 16)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
    }

    private func angularTabButton(_ tab: XOSSearchTab, label: String) -> some View {
        let active = selectedTab == tab
        return Button {
            XOSHaptics.select()
            withAnimation(.spring(response: 0.24, dampingFraction: 0.88)) {
                selectedTab = tab
            }
        } label: {
            VStack(spacing: 4) {
                Text(label)
                    .font(.system(size: 11, weight: .bold, design: .rounded))
                    .tracking(1.0)
                    .foregroundStyle(active ? (s.isDark ? Color.white : Color.black) : Color.secondary)
                Rectangle()
                    .fill(active ? s.accentColor : Color.clear)
                    .frame(height: 2)
                    .shadow(color: active ? s.accentColor.opacity(0.8) : .clear, radius: 4)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 8)
            .background(
                XOSAsymmetricShape(corner: 10, sharp: 2)
                    .fill(active ? s.accentColor.opacity(s.isDark ? 0.16 : 0.12) : (s.isDark ? Color.white.opacity(0.04) : Color.black.opacity(0.04)))
                    .overlay(
                        XOSAsymmetricShape(corner: 10, sharp: 2)
                            .stroke(active ? s.accentColor.opacity(0.65) : (s.isDark ? Color.white.opacity(0.08) : Color.black.opacity(0.06)), lineWidth: 1)
                    )
            )
        }
        .buttonStyle(.plain)
    }

    /// Bloc carré hybride 1B (détails : badge + icône + titre + aperçu) + 1C (verre coloré lumineux)
    private func searchSquareBlock(_ item: XOSSearchItem) -> some View {
        let shape = XOSAsymmetricShape(corner: 22, sharp: 5)
        return GeometryReader { geo in
            Button {
                XOSHaptics.light()
                s.keyboard.dismiss()
                let rect = geo.frame(in: .named("XOSRootSpace"))
                if rect.width > 10 && rect.height > 10 {
                    switch item.kind {
                    case .app:
                        let rawID = item.id.replacingOccurrences(of: "app:", with: "")
                        s.lastTappedIconFrames[rawID] = rect
                    case .note:
                        s.lastTappedIconFrames["notes"] = rect
                    case .setting:
                        s.lastTappedIconFrames["settings"] = rect
                    case .bookmark:
                        s.lastTappedIconFrames["browser"] = rect
                    case .web, .contact:
                        break
                    }
                }
                withAnimation(XOSMotion.shared.appTransition) {
                    item.action()
                }
            } label: {
            VStack(alignment: .leading, spacing: 8) {
                HStack(alignment: .top) {
                    Text(s.language == .fr ? item.badgeFr : item.badgeEn)
                        .font(.system(size: 9, weight: .bold, design: .rounded))
                        .tracking(0.6)
                        .foregroundStyle(item.color)
                        .padding(.horizontal, 7)
                        .padding(.vertical, 3)
                        .background(
                            RoundedRectangle(cornerRadius: 4, style: .continuous)
                                .fill(item.color.opacity(s.isDark ? 0.20 : 0.14))
                        )
                    Spacer()
                }

                Spacer(minLength: 0)

                ZStack {
                    if item.kind == .app,
                       let assetName = XOSAppIconTile.customIconName(for: item.id.replacingOccurrences(of: "app:", with: "")),
                       UIImage(named: assetName) != nil {
                        Image(assetName)
                            .resizable()
                            .scaledToFill()
                            .frame(width: 40, height: 40)
                            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                            .overlay(
                                RoundedRectangle(cornerRadius: 10, style: .continuous)
                                    .stroke(Color.white.opacity(0.26), lineWidth: 0.8)
                            )
                            .shadow(color: Color.black.opacity(0.35), radius: 6, y: 2)
                    } else {
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .fill(
                                LinearGradient(
                                    colors: [item.color.opacity(0.92), item.secondaryColor.opacity(0.75)],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )
                            .frame(width: 40, height: 40)
                            .shadow(color: item.color.opacity(0.42), radius: 8, y: 3)
                        Image(systemName: item.icon)
                            .font(.system(size: 18, weight: .semibold))
                            .foregroundStyle(.white)
                    }
                }

                VStack(alignment: .leading, spacing: 2) {
                    Text(item.title)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(s.isDark ? Color.white : Color.black)
                        .lineLimit(1)
                    Text(item.subtitle)
                        .font(.caption2)
                        .foregroundStyle(Color.secondary)
                        .lineLimit(2)
                }
            }
            .padding(13)
            .frame(maxWidth: .infinity, minHeight: 146, alignment: .leading)
            .background(
                ZStack {
                    shape.fill(s.isDark ? Color(hex: "11151e").opacity(0.84) : Color.white.opacity(0.86))
                    shape.fill(
                        LinearGradient(
                            colors: [item.color.opacity(s.isDark ? 0.24 : 0.14), Color.clear],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    shape.fill(
                        RadialGradient(
                            colors: [item.color.opacity(s.isDark ? 0.26 : 0.12), Color.clear],
                            center: .bottomTrailing,
                            startRadius: 2,
                            endRadius: 110
                        )
                    )
                }
            )
            .overlay(
                shape.stroke(
                    LinearGradient(
                        colors: [item.color.opacity(0.85), s.isDark ? Color.white.opacity(0.10) : Color.black.opacity(0.06), item.secondaryColor.opacity(0.9)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 1.25
                )
            )
            .shadow(color: item.color.opacity(s.isDark ? 0.20 : 0.10), radius: 10, y: 4)
        }
            .buttonStyle(XOSIconPressButtonStyle())
        }
        .aspectRatio(1, contentMode: .fit)
    }

    private var displayedItems: [XOSSearchItem] {
        let q = query.trimmingCharacters(in: .whitespacesAndNewlines)
        let source = selectedTab == .recent ? recentItems : allItems
        guard !q.isEmpty else { return source }
        let extra = webSuggestions.map { makeWebItem($0) } + contactHits.map { makeContactItem($0) }
        return extra + allItems.filter {
            $0.title.localizedCaseInsensitiveContains(q) ||
            $0.subtitle.localizedCaseInsensitiveContains(q) ||
            $0.badgeFr.localizedCaseInsensitiveContains(q) ||
            $0.badgeEn.localizedCaseInsensitiveContains(q)
        }
    }

    private var recentItems: [XOSSearchItem] {
        var out: [XOSSearchItem] = []
        let lookup = Dictionary(uniqueKeysWithValues: xBaseApps.map { ($0.id, $0) })
        for id in s.recentApps.prefix(6) {
            if let app = lookup[id] {
                out.append(makeAppItem(app))
            }
        }
        for note in s.notes.prefix(4) {
            out.append(makeNoteItem(note))
        }
        for bm in s.browserBookmarks.prefix(4) {
            out.append(makeBookmarkItem(bm))
        }
        return out
    }

    private var allItems: [XOSSearchItem] {
        var out: [XOSSearchItem] = []

        // Apps de base + X-Store
        for app in xBaseApps {
            out.append(makeAppItem(app))
        }
        for app in s.storeApps where app.isInstalled && !xBaseApps.contains(where: { $0.id == app.id }) {
            out.append(
                XOSSearchItem(
                    id: "store-\(app.id)",
                    kind: .app,
                    badgeFr: "APP",
                    badgeEn: "APP",
                    title: app.name,
                    subtitle: s.language == .fr ? app.categoryFr : app.categoryEn,
                    icon: app.symbol,
                    color: Color(hex: app.c1),
                    secondaryColor: Color(hex: app.c2),
                    action: { s.openApp(app.id) }
                )
            )
        }

        // Notes
        for note in s.notes {
            out.append(makeNoteItem(note))
        }

        // Réglages clés
        let settingsCatalog: [(id: String, titleFr: String, titleEn: String, subFr: String, subEn: String, icon: String, hex: String)] = [
            ("set-obsidian", "Obsidian Glass", "Obsidian Glass", "A2 Cyber, A3 Titanium, A4 Ember", "A2 Cyber, A3 Titanium, A4 Ember", "sparkles.rectangle.stack.fill", "7ea2be"),
            ("set-wifi", "Wi-Fi & Réseau", "Wi-Fi & Network", s.wifiOn ? (s.connectedWiFiNetwork ?? "Activé") : "Désactivé", s.wifiOn ? (s.connectedWiFiNetwork ?? "On") : "Off", "wifi", "38bdf8"),
            ("set-keyboard", "Clavier XOS", "XOS Keyboard", "Styles A / B & aperçu du clic", "Styles A / B & click preview", "keyboard", "8b5cf6"),
            ("set-navbar", "Barre de navigation", "Navigation bar", "Forme, couleur & adaptation iOS", "Shape, color & iOS offset", "minus", "06b6d4"),
            ("set-controls", "Contrôles XOS", "XOS Controls", "Verre fumé A / Bloc OFF|ON C", "Smoked glass A / Block OFF|ON C", "switch.2", "14b8a6"),
            ("set-lock", "Verrouillage & Face ID", "Lock & Face ID", "Code, raccourcis et biométrie", "Passcode, shortcuts & biometrics", "lock.fill", "6366f1"),
            ("set-notif", "Notifications", "Notifications", "Bannières, badges et vibrations", "Banners, badges & haptics", "bell.badge.fill", "f43f5e"),
            ("set-system", "Système", "System", "Infos XOS et mises à jour", "XOS info & updates", "gearshape.2.fill", "64748b")
        ]
        for entry in settingsCatalog {
            let c = Color(hex: entry.hex)
            out.append(
                XOSSearchItem(
                    id: entry.id,
                    kind: .setting,
                    badgeFr: "RÉGLAGE",
                    badgeEn: "SETTING",
                    title: s.t(entry.titleFr, entry.titleEn),
                    subtitle: s.t(entry.subFr, entry.subEn),
                    icon: entry.icon,
                    color: c,
                    secondaryColor: c.opacity(0.65),
                    action: { s.openApp("settings") }
                )
            )
        }

        // Favoris du navigateur
        for bm in s.browserBookmarks {
            out.append(makeBookmarkItem(bm))
        }

        return out
    }

    private func makeAppItem(_ app: XOSAppItem) -> XOSSearchItem {
        XOSSearchItem(
            id: "app-\(app.id)",
            kind: .app,
            badgeFr: "APP",
            badgeEn: "APP",
            title: s.appName(app),
            subtitle: s.t("Ouvrir l’application", "Open application"),
            icon: app.symbol,
            color: Color(hex: app.c1),
            secondaryColor: Color(hex: app.c2),
            action: { s.openApp(app.id) }
        )
    }

    private func makeNoteItem(_ note: XOSNoteItem) -> XOSSearchItem {
        let preview = note.body.trimmingCharacters(in: .whitespacesAndNewlines)
        return XOSSearchItem(
            id: "note-\(note.id.uuidString)",
            kind: .note,
            badgeFr: "NOTE",
            badgeEn: "NOTE",
            title: note.title.isEmpty ? s.t("Note sans titre", "Untitled note") : note.title,
            subtitle: preview.isEmpty ? s.t("Note vide", "Empty note") : preview,
            icon: "note.text",
            color: Color(hex: "f59e0b"),
            secondaryColor: Color(hex: "ea580c"),
            action: { s.openApp("notes") }
        )
    }

    private func makeBookmarkItem(_ bm: XOSBookmark) -> XOSSearchItem {
        XOSSearchItem(
            id: "bm-\(bm.id.uuidString)",
            kind: .bookmark,
            badgeFr: "FAVORI",
            badgeEn: "BOOKMARK",
            title: bm.title,
            subtitle: bm.urlString,
            icon: "globe",
            color: Color(hex: "10b981"),
            secondaryColor: Color(hex: "06b6d4"),
            action: { s.openApp("browser") }
        )
    }
}
