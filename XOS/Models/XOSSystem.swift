import SwiftUI

/// Design system XOS — constantes "système" exactes d'iOS.
/// But : avoir UNE seule source de vérité pour couleurs / typographie / formes / boutons,
/// pour que tout le style du clone se change à un seul endroit plus tard.
enum XOSSystem {

    // MARK: - Couleurs sémantiques (dynamiques clair/sombre, identiques à UIKit)
    enum Colors {
        static let background = Color(uiColor: .systemBackground)
        static let secondaryBackground = Color(uiColor: .secondarySystemBackground)
        static let tertiaryBackground = Color(uiColor: .tertiarySystemBackground)
        static let groupedBackground = Color(uiColor: .systemGroupedBackground)
        static let secondaryGroupedBackground = Color(uiColor: .secondarySystemGroupedBackground)

        static let label = Color(uiColor: .label)
        static let secondaryLabel = Color(uiColor: .secondaryLabel)
        static let tertiaryLabel = Color(uiColor: .tertiaryLabel)
        static let placeholderText = Color(uiColor: .placeholderText)

        static let separator = Color(uiColor: .separator)
        static let opaqueSeparator = Color(uiColor: .opaqueSeparator)

        static let link = Color(uiColor: .link)
        static let systemFill = Color(uiColor: .systemFill)
        static let secondarySystemFill = Color(uiColor: .secondarySystemFill)

        // Palette "system" (identique aux couleurs nommées d'UIKit)
        static let blue = Color(uiColor: .systemBlue)
        static let green = Color(uiColor: .systemGreen)
        static let red = Color(uiColor: .systemRed)
        static let orange = Color(uiColor: .systemOrange)
        static let yellow = Color(uiColor: .systemYellow)
        static let pink = Color(uiColor: .systemPink)
        static let purple = Color(uiColor: .systemPurple)
        static let teal = Color(uiColor: .systemTeal)
        static let indigo = Color(uiColor: .systemIndigo)
        static let gray = Color(uiColor: .systemGray)
    }

    // MARK: - Typographie (SF Pro = police système par défaut, tailles HIG)
    enum Typography {
        static let largeTitle = Font.system(.largeTitle, design: .default).weight(.bold)
        static let title1 = Font.system(.title, design: .default).weight(.bold)
        static let title2 = Font.system(.title2, design: .default).weight(.bold)
        static let title3 = Font.system(.title3, design: .default).weight(.semibold)
        static let headline = Font.system(.headline, design: .default)
        static let body = Font.system(.body, design: .default)
        static let callout = Font.system(.callout, design: .default)
        static let subheadline = Font.system(.subheadline, design: .default)
        static let footnote = Font.system(.footnote, design: .default)
        static let caption1 = Font.system(.caption, design: .default)
        static let caption2 = Font.system(.caption2, design: .default)
    }

    // MARK: - Rayons de coin standard HIG
    enum Radius {
        static let small: CGFloat = 8       // petits éléments (badges, champs compacts)
        static let medium: CGFloat = 10     // cellules de liste, petites cartes
        static let large: CGFloat = 14      // cartes, feuilles de réglages
        static let xLarge: CGFloat = 20     // grandes cartes, modales
        static let sheet: CGFloat = 38.5    // coin de feuille modale plein écran (valeur réelle iOS)
        static let continuous = true        // iOS utilise toujours des coins "squircle" (style .continuous)
    }

    // MARK: - Espacements standard HIG
    enum Spacing {
        static let xs: CGFloat = 4
        static let s: CGFloat = 8
        static let m: CGFloat = 12
        static let l: CGFloat = 16
        static let xl: CGFloat = 20
        static let xxl: CGFloat = 24
        /// Marge de bord standard d'un écran iOS (listes, formulaires)
        static let screenMargin: CGFloat = 16
    }

    // MARK: - Ombres (très subtiles sur iOS : jamais de grosse ombre dramatique)
    enum Shadow {
        static let card = (color: Color.black.opacity(0.08), radius: CGFloat(10), y: CGFloat(3))
        static let floating = (color: Color.black.opacity(0.14), radius: CGFloat(20), y: CGFloat(8))
    }
}

// MARK: - Forme "squircle" standard (coins continus comme les icônes/cartes iOS)
extension View {
    /// Coin iOS standard : RoundedRectangle en style .continuous, jamais .circular.
    func xosCornerRadius(_ radius: CGFloat) -> some View {
        self.clipShape(RoundedRectangle(cornerRadius: radius, style: .continuous))
    }

    /// Carte de réglages/liste groupée, identique visuellement à une UITableView groupée.
    func xosCardStyle() -> some View {
        self
            .background(XOSSystem.Colors.secondaryGroupedBackground)
            .xosCornerRadius(XOSSystem.Radius.large)
    }
}

// MARK: - Bouton standard (mimique .bordered / .borderedProminent d'UIKit)
struct XOSFilledButtonStyle: ButtonStyle {
    var tint: Color = XOSSystem.Colors.blue
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(XOSSystem.Typography.body.weight(.semibold))
            .foregroundStyle(.white)
            .padding(.vertical, 12)
            .frame(maxWidth: .infinity)
            .background(tint.opacity(configuration.isPressed ? 0.75 : 1))
            .xosCornerRadius(XOSSystem.Radius.large)
            .animation(.snappy(duration: 0.18), value: configuration.isPressed)
    }
}

struct XOSPlainCellButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .background(
                XOSSystem.Colors.systemFill
                    .opacity(configuration.isPressed ? 1 : 0)
            )
            .animation(.snappy(duration: 0.12), value: configuration.isPressed)
    }
}

extension ButtonStyle where Self == XOSFilledButtonStyle {
    static var xosFilled: XOSFilledButtonStyle { XOSFilledButtonStyle() }
    static func xosFilled(tint: Color) -> XOSFilledButtonStyle { XOSFilledButtonStyle(tint: tint) }
}

extension ButtonStyle where Self == XOSPlainCellButtonStyle {
    /// Effet de surbrillance gris au toucher, identique à une cellule UITableView.
    static var xosCell: XOSPlainCellButtonStyle { XOSPlainCellButtonStyle() }
}
