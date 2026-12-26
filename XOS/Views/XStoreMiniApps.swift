import SwiftUI

/// Mini-applications intégrées réellement installées et ouvertes depuis X Store.
/// Chaque app reprend l'identité visuelle XOS (verre fumé, coins asymétriques, couleur d'accent).
struct XStoreMiniAppView: View {
    @EnvironmentObject var s: XOSState
    let appID: String

    var body: some View {
        switch appID {
        case "store_music":
            XMusicMiniApp()
        case "store_files":
            XFilesMiniApp()
        case "store_calendar":
            XCalendarMiniApp()
        case "store_translate":
            XTranslateMiniApp()
        case "store_maps":
            XMapsMiniApp()
        case "store_mail":
            XMailMiniApp()
        default:
            VStack(spacing: 14) {
                Spacer()
                Image(systemName: "app.dashed")
                    .font(.system(size: 48, weight: .light))
                    .foregroundStyle(s.accentColor)
                Text("App X Store")
                    .font(.title3.weight(.semibold))
                Spacer()
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }
}

// MARK: - X Music
private struct XMusicMiniApp: View {
    @EnvironmentObject var s: XOSState
    @State private var currentIndex = 0
    @State private var isPlaying = false
    @State private var progress: Double = 0.34
    @State private var ticker = Timer.publish(every: 1.0, on: .main, in: .common).autoconnect()

    private let tracks: [(title: String, artist: String, duration: Int)] = [
        ("Midnight Glass", "XOS Studio", 214),
        ("Cloud Horizon", "Aero Drift", 188),
        ("Neon Dunes", "Essaouira Waves", 242),
        ("Quiet Signal", "Atelier Nuit", 196)
    ]

    var body: some View {
        let track = tracks[currentIndex]
        VStack(spacing: 18) {
            Text("X Music")
                .font(.title2.weight(.bold))
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.top, 12)

            // Carte lecteur
            VStack(spacing: 14) {
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [Color(hex: "ec4899"), Color(hex: "8b5cf6")],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(height: 180)
                    .overlay(
                        Image(systemName: isPlaying ? "waveform" : "music.note")
                            .font(.system(size: 56, weight: .light))
                            .foregroundStyle(.white.opacity(0.92))
                    )

                VStack(spacing: 4) {
                    Text(track.title)
                        .font(.title3.weight(.bold))
                    Text(track.artist)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }

                VStack(spacing: 6) {
                    Slider(value: $progress, in: 0...1)
                        .tint(s.accentColor)
                    HStack {
                        Text(formatSec(Int(progress * Double(track.duration))))
                        Spacer()
                        Text(formatSec(track.duration))
                    }
                    .font(.caption2.monospacedDigit())
                    .foregroundStyle(.secondary)
                }

                HStack(spacing: 32) {
                    Button {
                        XOSHaptics.light()
                        currentIndex = (currentIndex - 1 + tracks.count) % tracks.count
                        progress = 0
                    } label: {
                        Image(systemName: "backward.fill").font(.title3)
                    }
                    .buttonStyle(.plain)

                    Button {
                        XOSHaptics.medium()
                        isPlaying.toggle()
                    } label: {
                        Image(systemName: isPlaying ? "pause.fill" : "play.fill")
                            .font(.title2)
                            .foregroundStyle(.white)
                            .frame(width: 58, height: 58)
                            .background(s.accentColor, in: Circle())
                    }
                    .buttonStyle(.plain)

                    Button {
                        XOSHaptics.light()
                        currentIndex = (currentIndex + 1) % tracks.count
                        progress = 0
                    } label: {
                        Image(systemName: "forward.fill").font(.title3)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(18)
            .xosCard(isDark: s.isDark, accent: s.accentColor, corner: 26, sharp: 6, glowIntensity: 0.72)

            // Playlist
            ScrollView {
                VStack(spacing: 8) {
                    ForEach(Array(tracks.enumerated()), id: \.offset) { idx, item in
                        Button {
                            XOSHaptics.select()
                            currentIndex = idx
                            progress = 0
                            isPlaying = true
                        } label: {
                            HStack(spacing: 12) {
                                Image(systemName: idx == currentIndex && isPlaying ? "speaker.wave.2.fill" : "music.note")
                                    .foregroundStyle(idx == currentIndex ? s.accentColor : .secondary)
                                    .frame(width: 24)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(item.title)
                                        .font(.subheadline.weight(idx == currentIndex ? .bold : .medium))
                                    Text(item.artist)
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                                Spacer()
                                Text(formatSec(item.duration))
                                    .font(.caption.monospacedDigit())
                                    .foregroundStyle(.secondary)
                            }
                            .padding(.horizontal, 14)
                            .padding(.vertical, 10)
                            .xosCard(isDark: s.isDark, accent: s.accentColor, corner: 16, sharp: 4, glowIntensity: idx == currentIndex ? 0.75 : 0.35)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .scrollIndicators(.hidden)
        }
        .padding(.horizontal, 18)
        .onReceive(ticker) { _ in
            guard isPlaying else { return }
            let step = 1.0 / Double(max(1, tracks[currentIndex].duration))
            if progress + step >= 1.0 {
                currentIndex = (currentIndex + 1) % tracks.count
                progress = 0
            } else {
                progress += step
            }
        }
    }

    private func formatSec(_ sec: Int) -> String {
        String(format: "%d:%02d", sec / 60, sec % 60)
    }
}

// MARK: - X Files
private struct XFilesMiniApp: View {
    @EnvironmentObject var s: XOSState
    @State private var searchText = ""

    private var entries: [(name: String, info: String, icon: String)] {
        let base: [(String, String, String)] = [
            (s.t("Photos XOS", "XOS Photos"), "\(s.photos.count) \(s.t("élément(s)", "item(s)"))", "photo.on.rectangle.angled"),
            (s.t("Notes", "Notes"), "\(s.notes.count) \(s.t("note(s)", "note(s)"))", "note.text"),
            (s.t("Apps installées", "Installed apps"), "\(s.storeApps.filter(\.isInstalled).count) \(s.t("app(s)", "app(s)"))", "app.badge.checkmark"),
            (s.t("Téléchargements", "Downloads"), s.t("Dossier local vide", "Empty local folder"), "arrow.down.circle"),
            (s.t("Documents", "Documents"), s.t("Prêt pour le cloud XOS", "Ready for XOS cloud"), "doc.text")
        ]
        let q = searchText.trimmingCharacters(in: .whitespaces).lowercased()
        if q.isEmpty { return base }
        return base.filter { $0.0.lowercased().contains(q) }
    }

    var body: some View {
        VStack(spacing: 14) {
            Text("X Files")
                .font(.title2.weight(.bold))
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.top, 12)

            HStack(spacing: 8) {
                Image(systemName: "magnifyingglass").foregroundStyle(.secondary)
                XOSTextField(id: "xfiles_search", placeholder: s.t("Rechercher un dossier...", "Search folder..."), text: $searchText)
            }
            .padding(.horizontal, 14)
            .frame(height: 42)
            .xosCard(isDark: s.isDark, accent: s.accentColor, corner: 16, sharp: 4, glowIntensity: 0.5)

            ScrollView {
                VStack(spacing: 10) {
                    ForEach(entries, id: \.name) { entry in
                        HStack(spacing: 12) {
                            Image(systemName: entry.icon)
                                .font(.title3)
                                .foregroundStyle(s.accentColor)
                                .frame(width: 42, height: 42)
                                .background(s.accentColor.opacity(0.14), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                            VStack(alignment: .leading, spacing: 2) {
                                Text(entry.name)
                                    .font(.subheadline.weight(.semibold))
                                Text(entry.info)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            Image(systemName: "chevron.right")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        .padding(12)
                        .xosCard(isDark: s.isDark, accent: s.accentColor, corner: 18, sharp: 5, glowIntensity: 0.55)
                    }
                }
                .padding(.bottom, 28)
            }
            .scrollIndicators(.hidden)
        }
        .padding(.horizontal, 18)
    }
}

// MARK: - X Calendar
private struct XCalendarMiniApp: View {
    @EnvironmentObject var s: XOSState
    @State private var events: [String] = []
    @State private var newEvent = ""

    var body: some View {
        VStack(spacing: 14) {
            Text("X Calendar")
                .font(.title2.weight(.bold))
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.top, 12)

            VStack(alignment: .leading, spacing: 4) {
                Text(XOSFormatters.fullDate(Date(), localeID: s.language == .fr ? "fr_FR" : "en_US"))
                    .font(.headline)
                    .foregroundStyle(s.accentColor)
                Text(s.t("Aujourd'hui", "Today"))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(16)
            .xosCard(isDark: s.isDark, accent: s.accentColor, corner: 22, sharp: 5, glowIntensity: 0.65)

            HStack(spacing: 8) {
                XOSTextField(id: "xcalendar_add", placeholder: s.t("Ajouter un rappel...", "Add reminder..."), text: $newEvent)
                    .padding(.horizontal, 12)
                    .frame(height: 42)
                    .xosCard(isDark: s.isDark, accent: s.accentColor, corner: 14, sharp: 4, glowIntensity: 0.45)

                Button {
                    let trimmed = newEvent.trimmingCharacters(in: .whitespaces)
                    guard !trimmed.isEmpty else { return }
                    XOSHaptics.light()
                    events.insert(trimmed, at: 0)
                    newEvent = ""
                } label: {
                    Image(systemName: "plus")
                        .font(.headline)
                        .foregroundStyle(.white)
                        .frame(width: 42, height: 42)
                        .background(s.accentColor, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                }
                .buttonStyle(.plain)
            }

            ScrollView {
                VStack(spacing: 10) {
                    if events.isEmpty {
                        Text(s.t("Aucun rappel ajouté.", "No reminders yet."))
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .padding(.top, 24)
                    } else {
                        ForEach(Array(events.enumerated()), id: \.offset) { idx, title in
                            HStack(spacing: 12) {
                                Circle().fill(s.accentColor).frame(width: 8, height: 8)
                                Text(title).font(.subheadline.weight(.medium))
                                Spacer()
                                Button {
                                    events.remove(at: idx)
                                } label: {
                                    Image(systemName: "trash")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                                .buttonStyle(.plain)
                            }
                            .padding(14)
                            .xosCard(isDark: s.isDark, accent: s.accentColor, corner: 16, sharp: 4, glowIntensity: 0.5)
                        }
                    }
                }
            }
            .scrollIndicators(.hidden)
        }
        .padding(.horizontal, 18)
    }
}

// MARK: - X Translate
private struct XTranslateMiniApp: View {
    @EnvironmentObject var s: XOSState
    @State private var inputText = ""
    @State private var direction = 0 // 0: FR->EN, 1: EN->FR

    private var translatedText: String {
        let raw = inputText.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !raw.isEmpty else { return "" }
        let frToEn: [String: String] = [
            "bonjour": "Hello",
            "merci": "Thank you",
            "salut": "Hi",
            "oui": "Yes",
            "non": "No",
            "comment ça va": "How are you",
            "au revoir": "Goodbye",
            "demain": "Tomorrow"
        ]
        if direction == 0 {
            return frToEn[raw] ?? "[EN] \(inputText)"
        } else {
            let enToFr = Dictionary(uniqueKeysWithValues: frToEn.map { ($0.value.lowercased(), $0.key.capitalized) })
            return enToFr[raw] ?? "[FR] \(inputText)"
        }
    }

    var body: some View {
        VStack(spacing: 14) {
            Text("X Translate")
                .font(.title2.weight(.bold))
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.top, 12)

            HStack {
                Text(direction == 0 ? "Français" : "English")
                    .font(.subheadline.weight(.semibold))
                Spacer()
                Button {
                    XOSHaptics.select()
                    direction = direction == 0 ? 1 : 0
                } label: {
                    Image(systemName: "arrow.left.arrow.right")
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(s.accentColor)
                        .padding(8)
                        .background(s.accentColor.opacity(0.14), in: Circle())
                }
                .buttonStyle(.plain)
                Spacer()
                Text(direction == 0 ? "English" : "Français")
                    .font(.subheadline.weight(.semibold))
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 8)
            .xosCard(isDark: s.isDark, accent: s.accentColor, corner: 16, sharp: 4, glowIntensity: 0.55)

            XOSTextField(id: "xtranslate_input", placeholder: s.t("Saisis un mot ou une phrase...", "Enter a word or phrase..."), text: $inputText)
                .padding(14)
                .xosCard(isDark: s.isDark, accent: s.accentColor, corner: 18, sharp: 5, glowIntensity: 0.5)

            VStack(alignment: .leading, spacing: 6) {
                Text(s.t("Traduction", "Translation"))
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(s.accentColor)
                Text(translatedText.isEmpty ? "—" : translatedText)
                    .font(.title3.weight(.semibold))
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(16)
            .xosCard(isDark: s.isDark, accent: s.accentColor, corner: 20, sharp: 5, glowIntensity: 0.65)

            Spacer()
        }
        .padding(.horizontal, 18)
    }
}

// MARK: - X Maps
private struct XMapsMiniApp: View {
    @EnvironmentObject var s: XOSState
    @State private var query = ""

    private let favorites: [(name: String, subtitle: String)] = [
        ("Essaouira", "Maroc · Atlantique"),
        ("Marrakech", "Maroc · Médina"),
        ("Casablanca", "Maroc · Côte"),
        ("Paris", "France · Centre")
    ]

    var body: some View {
        VStack(spacing: 14) {
            Text("X Maps")
                .font(.title2.weight(.bold))
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.top, 12)

            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [Color(hex: "0f172a"), Color(hex: "1e3a5f")],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .frame(height: 190)
                .overlay(
                    VStack(spacing: 8) {
                        Image(systemName: "location.north.circle.fill")
                            .font(.system(size: 40))
                            .foregroundStyle(s.accentColor)
                        Text(s.t("Aperçu carte vectorielle locale", "Local vector map preview"))
                            .font(.caption.weight(.medium))
                            .foregroundStyle(.white.opacity(0.85))
                    }
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 24, style: .continuous)
                        .stroke(s.accentColor.opacity(0.45), lineWidth: 1)
                )

            HStack(spacing: 8) {
                Image(systemName: "magnifyingglass").foregroundStyle(.secondary)
                XOSTextField(id: "xmaps_search", placeholder: s.t("Rechercher un lieu...", "Search a place..."), text: $query)
            }
            .padding(.horizontal, 14)
            .frame(height: 42)
            .xosCard(isDark: s.isDark, accent: s.accentColor, corner: 16, sharp: 4, glowIntensity: 0.45)

            ScrollView {
                VStack(spacing: 10) {
                    ForEach(favorites.filter { query.isEmpty || $0.name.lowercased().contains(query.lowercased()) }, id: \.name) { place in
                        HStack(spacing: 12) {
                            Image(systemName: "mappin.circle.fill")
                                .font(.title3)
                                .foregroundStyle(s.accentColor)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(place.name).font(.subheadline.weight(.semibold))
                                Text(place.subtitle).font(.caption).foregroundStyle(.secondary)
                            }
                            Spacer()
                        }
                        .padding(14)
                        .xosCard(isDark: s.isDark, accent: s.accentColor, corner: 16, sharp: 4, glowIntensity: 0.5)
                    }
                }
            }
            .scrollIndicators(.hidden)
        }
        .padding(.horizontal, 18)
    }
}

// MARK: - X Mail
private struct XMailMiniApp: View {
    @EnvironmentObject var s: XOSState
    @State private var readIDs: Set<Int> = []

    private let messages: [(id: Int, sender: String, subject: String, preview: String)] = [
        (1, "XOS Team", "Bienvenue sur X Mail", "Ta boîte de réception locale est prête et sans distraction."),
        (2, "X Store", "Mise à jour prête", "Les nouvelles apps installées apparaissent directement sur ton écran d'accueil."),
        (3, "Système", "Sécurité active", "Face ID protège le déverrouillage et les installations.")
    ]

    var body: some View {
        VStack(spacing: 14) {
            Text("X Mail")
                .font(.title2.weight(.bold))
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.top, 12)

            ScrollView {
                VStack(spacing: 10) {
                    ForEach(messages, id: \.id) { msg in
                        let isRead = readIDs.contains(msg.id)
                        Button {
                            XOSHaptics.light()
                            readIDs.insert(msg.id)
                        } label: {
                            HStack(alignment: .top, spacing: 10) {
                                Circle()
                                    .fill(isRead ? Color.clear : s.accentColor)
                                    .frame(width: 8, height: 8)
                                    .padding(.top, 6)
                                VStack(alignment: .leading, spacing: 3) {
                                    Text(msg.sender)
                                        .font(.subheadline.weight(isRead ? .medium : .bold))
                                    Text(msg.subject)
                                        .font(.caption.weight(.semibold))
                                        .foregroundStyle(isRead ? .secondary : .primary)
                                    Text(msg.preview)
                                        .font(.caption2)
                                        .foregroundStyle(.secondary)
                                        .lineLimit(2)
                                }
                                Spacer()
                            }
                            .padding(14)
                            .xosCard(isDark: s.isDark, accent: s.accentColor, corner: 18, sharp: 5, glowIntensity: isRead ? 0.35 : 0.68)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .scrollIndicators(.hidden)
        }
        .padding(.horizontal, 18)
    }
}
