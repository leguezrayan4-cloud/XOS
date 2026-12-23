import SwiftUI
import UIKit

/// Étape 3 de XOS : Écran d'accueil
/// - Barre de statut : heure en haut à gauche, réseau + batterie en haut à droite
/// - Grille par défaut : 4 colonnes × 4 lignes (personnalisable dans Réglages)
/// - Icônes par défaut : carrés à 100 % (forme, style et libellés personnalisables dans Réglages)
struct HomeView: View {
    @EnvironmentObject var s: XOSState

    var body: some View {
        GeometryReader { geo in
            let cols = max(2, min(s.gridColumns, 6))
            let rows = max(2, min(s.gridRows, 7))
            let totalSlots = cols * rows
            let spacing: CGFloat = cols >= 5 ? 10 : 14
            let horizontalPadding: CGFloat = 20
            let usableWidth = max(120, geo.size.width - horizontalPadding * 2 - spacing * CGFloat(cols - 1))
            let tileSize = min(84, floor(usableWidth / CGFloat(cols)))

            VStack(spacing: 0) {
                statusBar
                    .padding(.horizontal, 22)
                    .padding(.top, 14)
                    .padding(.bottom, 22)

                let gridItems = Array(repeating: GridItem(.flexible(), spacing: spacing), count: cols)

                LazyVGrid(columns: gridItems, spacing: 22) {
                    ForEach(0..<totalSlots, id: \.self) { index in
                        if index < xBaseApps.count {
                            let app = xBaseApps[index]
                            Button {
                                withAnimation(.spring(response: 0.36, dampingFraction: 0.86)) {
                                    s.openApp(app.id)
                                }
                            } label: {
                                XOSAppIconTile(
                                    app: app,
                                    label: s.appName(app),
                                    size: tileSize,
                                    shape: s.iconShape,
                                    style: s.iconStyle,
                                    accent: s.accentColor,
                                    showLabel: s.showAppLabels,
                                    badgeCount: s.badgeCount(for: app.id)
                                )
                            }
                            .buttonStyle(.plain)
                        } else {
                            // Emplacement libre (respecte la grille 4×4 par défaut)
                            VStack(spacing: 6) {
                                Color.clear
                                    .frame(width: tileSize, height: tileSize)
                                if s.showAppLabels {
                                    Text(" ")
                                        .font(.system(size: 11))
                                }
                            }
                        }
                    }
                }
                .padding(.horizontal, horizontalPadding)

                Spacer()
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }

    // MARK: - Barre de statut (Heure à gauche, réseau & batterie à droite)
    private var statusBar: some View {
        TimelineView(.everyMinute) { ctx in
            HStack(spacing: 8) {
                Text(timeString(ctx.date))
                    .font(.system(size: 15, weight: .semibold, design: .rounded))
                    .monospacedDigit()

                Spacer()

                Image(systemName: "wifi")
                    .font(.system(size: 13, weight: .semibold))
                    .opacity(0.85)

                Text("5G")
                    .font(.system(size: 12, weight: .bold))
                    .opacity(0.85)

                batteryView
            }
            .foregroundStyle(.primary)
        }
    }

    private var batteryView: some View {
        let level = currentBatteryPercent()
        return HStack(spacing: 4) {
            Text("\(level)%")
                .font(.system(size: 12, weight: .medium))
                .monospacedDigit()
                .opacity(0.85)

            ZStack(alignment: .leading) {
                RoundedRectangle(cornerRadius: 3)
                    .stroke(Color.primary.opacity(0.65), lineWidth: 1)
                    .frame(width: 22, height: 11)
                RoundedRectangle(cornerRadius: 1.5)
                    .fill(level <= 20 ? Color.red : Color.primary)
                    .frame(width: max(2, 18 * CGFloat(level) / 100), height: 7)
                    .padding(.leading, 2)
            }
        }
    }

    private func currentBatteryPercent() -> Int {
        UIDevice.current.isBatteryMonitoringEnabled = true
        let raw = UIDevice.current.batteryLevel
        if raw < 0 { return 100 }
        return max(0, min(100, Int((raw * 100).rounded())))
    }

    private func timeString(_ d: Date) -> String {
        let f = DateFormatter()
        f.locale = Locale(identifier: s.language == .fr ? "fr_FR" : "en_US")
        f.dateFormat = "HH:mm"
        return f.string(from: d)
    }
}

struct XOSAppIconTile: View {
    let app: XOSAppItem
    let label: String
    let size: CGFloat
    let shape: XOSIconShape
    let style: XOSIconStyle
    let accent: Color
    let showLabel: Bool
    var badgeCount: Int = 0

    var body: some View {
        let r = shape.radius(for: size)
        VStack(spacing: 6) {
            ZStack(alignment: .topTrailing) {
                ZStack {
                    iconBackground(radius: r)
                    Image(systemName: app.symbol)
                        .font(.system(size: size * 0.4, weight: .medium))
                        .foregroundStyle(iconForeground)
                }
                .frame(width: size, height: size)

                if badgeCount > 0 {
                    Text(badgeCount > 99 ? "99+" : "\(badgeCount)")
                        .font(.system(size: 11, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                        .padding(.horizontal, badgeCount > 9 ? 6 : 0)
                        .frame(minWidth: 20, minHeight: 20)
                        .background(Color.red, in: Capsule())
                        .overlay(Capsule().stroke(Color.black.opacity(0.18), lineWidth: 1))
                        .offset(x: 6, y: -6)
                        .transition(.scale(scale: 0.5).combined(with: .opacity))
                }
            }

            if showLabel {
                Text(label)
                    .font(.system(size: 11, weight: .medium))
                    .lineLimit(1)
                    .opacity(0.9)
            }
        }
    }

    @ViewBuilder
    private func iconBackground(radius r: CGFloat) -> some View {
        let rect = RoundedRectangle(cornerRadius: r, style: .continuous)
        switch style {
        case .color:
            rect.fill(
                LinearGradient(
                    colors: [Color(hex: app.c1), Color(hex: app.c2)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            )
        case .accent:
            rect.fill(accent.opacity(0.22))
                .overlay(rect.stroke(accent.opacity(0.55), lineWidth: 1))
        case .glass:
            rect.fill(.ultraThinMaterial)
                .overlay(rect.stroke(Color.primary.opacity(0.2), lineWidth: 1))
        case .minimal:
            rect.fill(Color.primary.opacity(0.08))
                .overlay(rect.stroke(Color.primary.opacity(0.14), lineWidth: 1))
        }
    }

    private var iconForeground: Color {
        switch style {
        case .color: return .white
        case .accent: return accent
        case .glass, .minimal: return .primary
        }
    }
}
