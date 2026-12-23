import SwiftUI
import UIKit

/// Étape 7 de XOS : Application Système
/// - Cartes épurées avec jauges visuelles (cohérent avec Réglages)
/// - Infos réelles de l'appareil (modèle, iOS, batterie, stockage)
/// - État de XOS (version, applis, photos, espace local, thème actif)
/// - Section Mises à jour (recherche animée -> état à jour)
/// - Journal des versions (changelog)
struct SystemView: View {
    @EnvironmentObject var s: XOSState

    @State private var checkingUpdate = false
    @State private var lastChecked: Date? = nil
    @State private var updateResultShown = false

    private let appVersion = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "0.2"
    private let buildNumber = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "2"

    var body: some View {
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

                Text(s.t("Système", "System"))
                    .font(.headline.weight(.semibold))

                Spacer()

                Button {
                    s.lock()
                } label: {
                    Image(systemName: "lock.fill")
                        .font(.subheadline)
                        .frame(width: 34, height: 34)
                        .background(Color.primary.opacity(0.08), in: Circle())
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 18)
            .padding(.top, 14)
            .padding(.bottom, 12)

            ScrollView {
                VStack(spacing: 16) {
                    updateCard
                    xosStatusCard
                    deviceCard
                    changelogCard
                }
                .padding(.horizontal, 18)
                .padding(.bottom, 36)
            }
            .scrollIndicators(.hidden)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    // MARK: - Mises à jour
    private var updateCard: some View {
        card(title: s.t("Mises à jour", "Software Update"), icon: "arrow.triangle.2.circlepath.circle.fill") {
            HStack(spacing: 14) {
                ZStack {
                    Circle()
                        .fill(s.accentColor.opacity(0.16))
                        .frame(width: 48, height: 48)
                    if checkingUpdate {
                        ProgressView()
                            .tint(s.accentColor)
                    } else {
                        Image(systemName: "checkmark.seal.fill")
                            .font(.title2)
                            .foregroundStyle(s.accentColor)
                    }
                }

                VStack(alignment: .leading, spacing: 3) {
                    Text(checkingUpdate
                         ? s.t("Recherche en cours…", "Checking for updates…")
                         : (updateResultShown ? s.t("XOS est à jour", "XOS is up to date") : "XOS \(appVersion)"))
                        .font(.subheadline.weight(.semibold))
                    Text("Version \(appVersion) (Build \(buildNumber))")
                        .font(.caption)
                        .opacity(0.6)
                    if let d = lastChecked, !checkingUpdate {
                        Text("\(s.t("Vérifié à", "Checked at")) \(timeShort(d))")
                            .font(.caption2)
                            .opacity(0.45)
                    }
                }
                Spacer()
            }

            Button {
                checkForUpdates()
            } label: {
                Text(checkingUpdate
                     ? s.t("Vérification…", "Checking…")
                     : s.t("Rechercher une mise à jour", "Check for update"))
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .frame(height: 44)
                    .background(checkingUpdate ? s.accentColor.opacity(0.55) : s.accentColor, in: Capsule())
            }
            .buttonStyle(.plain)
            .disabled(checkingUpdate)
        }
    }

    // MARK: - État de XOS
    private var xosStatusCard: some View {
        card(title: s.t("État de XOS", "XOS Status"), icon: "cpu.fill") {
            LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
                statTile(label: s.t("Version", "Version"), value: "\(appVersion) (\(buildNumber))")
                statTile(label: s.t("Applis", "Apps"), value: "\(xBaseApps.count)")
                statTile(label: s.t("Photos", "Photos"), value: "\(s.photos.count)")
                statTile(label: s.t("Ouvertes", "Open"), value: "\(s.recentApps.count)")
            }

            Divider().opacity(0.18)

            HStack {
                Text(s.t("Thème actif", "Active theme"))
                    .font(.caption)
                    .opacity(0.65)
                Spacer()
                HStack(spacing: 6) {
                    Circle().fill(s.accentColor).frame(width: 10, height: 10)
                    Text("\(s.isDark ? s.t("Sombre", "Dark") : s.t("Clair", "Light")) · \(s.gridColumns)×\(s.gridRows)")
                        .font(.caption.weight(.semibold))
                }
            }

            HStack {
                Text(s.t("Espace photos XOS", "XOS photos storage"))
                    .font(.caption)
                    .opacity(0.65)
                Spacer()
                Text(formatBytes(xosPhotosSizeBytes()))
                    .font(.caption.weight(.semibold))
            }
        }
    }

    // MARK: - Appareil (vraies données iOS)
    private var deviceCard: some View {
        let battery = batteryPercent()
        let disk = diskUsage()
        let usedRatio = disk.total > 0 ? Double(disk.used) / Double(disk.total) : 0

        return card(title: s.t("Appareil", "Device"), icon: "iphone") {
            HStack {
                Text(UIDevice.current.model)
                    .font(.subheadline.weight(.semibold))
                Spacer()
                Text("iOS \(UIDevice.current.systemVersion)")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(s.accentColor)
            }

            gaugeRow(
                title: s.t("Batterie", "Battery"),
                valueText: "\(battery)%",
                ratio: Double(battery) / 100.0,
                tint: battery <= 20 ? .red : s.accentColor
            )

            gaugeRow(
                title: s.t("Stockage", "Storage"),
                valueText: "\(formatBytes(disk.used)) / \(formatBytes(disk.total))",
                ratio: usedRatio,
                tint: usedRatio > 0.88 ? .orange : s.accentColor
            )
        }
    }

    // MARK: - Journal des versions
    private var changelogCard: some View {
        let entries: [(String, String)] = [
            ("v0.2 · Étape 7", s.t("App Système, infos réelles, jauges et mises à jour.", "System app, live device info, gauges and updates.")),
            ("v0.2 · Étape 6", s.t("Caméra réelle (filtres, grille, flash) et app Photos.", "Real camera (filters, grid, flash) and Photos app.")),
            ("v0.1 · Étape 5", s.t("X-Panorama 3D infini à vitesse adaptative et Coin X.", "Infinite adaptive X-Panorama 3D and X Corner.")),
            ("v0.1 · Étape 4", s.t("Réglages avec aperçu en direct et personnalisation.", "Settings with live preview and customization.")),
            ("v0.1 · Étape 3", s.t("Écran d’accueil 4×4 et icônes carrées 100 %.", "4×4 home screen and 100% square icons.")),
            ("v0.1 · Étape 2", s.t("Écran de verrouillage avec date éclatée et raccourcis.", "Lock screen with split date and shortcuts.")),
            ("v0.1 · Étape 1", s.t("Démarrage Bienvenue, langue, thème et code.", "Welcome setup, language, theme and passcode."))
        ]

        return card(title: s.t("Journal des versions", "Changelog"), icon: "list.bullet.rectangle") {
            VStack(alignment: .leading, spacing: 10) {
                ForEach(entries, id: \.0) { ver, desc in
                    VStack(alignment: .leading, spacing: 2) {
                        Text(ver)
                            .font(.caption.weight(.bold))
                            .foregroundStyle(s.accentColor)
                        Text(desc)
                            .font(.caption)
                            .opacity(0.75)
                    }
                    if ver != entries.last?.0 {
                        Divider().opacity(0.14)
                    }
                }
            }
        }
    }

    // MARK: - Logique & Helpers
    private func checkForUpdates() {
        checkingUpdate = true
        updateResultShown = false
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.1) {
            checkingUpdate = false
            updateResultShown = true
            lastChecked = Date()
        }
    }

    private func batteryPercent() -> Int {
        UIDevice.current.isBatteryMonitoringEnabled = true
        let raw = UIDevice.current.batteryLevel
        if raw < 0 { return 100 }
        return max(0, min(100, Int((raw * 100).rounded())))
    }

    private func diskUsage() -> (used: Int64, total: Int64) {
        let home = URL(fileURLWithPath: NSHomeDirectory())
        if let vals = try? home.resourceValues(forKeys: [.volumeTotalCapacityKey, .volumeAvailableCapacityForImportantUsageKey]),
           let total = vals.volumeTotalCapacity,
           let free = vals.volumeAvailableCapacityForImportantUsage {
            let t = Int64(total)
            let f = Int64(free)
            return (max(0, t - f), t)
        }
        return (0, 0)
    }

    private func xosPhotosSizeBytes() -> Int64 {
        let base = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        let dir = base.appendingPathComponent("XOSPhotos", isDirectory: true)
        guard let urls = try? FileManager.default.contentsOfDirectory(at: dir, includingPropertiesForKeys: [.fileSizeKey]) else {
            return 0
        }
        var total: Int64 = 0
        for u in urls {
            let size = (try? u.resourceValues(forKeys: [.fileSizeKey]).fileSize) ?? 0
            total += Int64(size)
        }
        return total
    }

    private func formatBytes(_ bytes: Int64) -> String {
        let f = ByteCountFormatter()
        f.allowedUnits = [.useMB, .useGB]
        f.countStyle = .file
        return f.string(fromByteCount: bytes)
    }

    private func timeShort(_ d: Date) -> String {
        let f = DateFormatter()
        f.locale = Locale(identifier: s.language == .fr ? "fr_FR" : "en_US")
        f.dateFormat = "HH:mm"
        return f.string(from: d)
    }

    private var cardBg: Color {
        s.isDark ? Color.white.opacity(0.06) : Color.black.opacity(0.045)
    }

    private func card<Content: View>(title: String, icon: String, @ViewBuilder content: () -> Content) -> some View {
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
        .xosCard(isDark: s.isDark, accent: s.accentColor, corner: 26, sharp: 6, glowIntensity: 0.85)
        .overlay(RoundedRectangle(cornerRadius: 26, style: .continuous).stroke(Color.primary.opacity(0.08), lineWidth: 1))
    }

    private func statTile(label: String, value: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(label)
                .font(.caption2)
                .opacity(0.55)
            Text(value)
                .font(.subheadline.weight(.semibold))
                .monospacedDigit()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(Color.primary.opacity(0.06), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    private func gaugeRow(title: String, valueText: String, ratio: Double, tint: Color) -> some View {
        let clamped = max(0.02, min(1.0, ratio))
        return VStack(spacing: 6) {
            HStack {
                Text(title)
                    .font(.caption)
                    .opacity(0.7)
                Spacer()
                Text(valueText)
                    .font(.caption.weight(.semibold))
                    .monospacedDigit()
            }
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(Color.primary.opacity(0.1))
                    Capsule()
                        .fill(tint)
                        .frame(width: geo.size.width * CGFloat(clamped))
                }
            }
            .frame(height: 8)
        }
    }
}
