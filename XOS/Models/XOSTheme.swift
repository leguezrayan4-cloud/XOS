import SwiftUI

/// Système visuel unique de XOS — Style 1 : Verre fumé à fort contraste
/// - Forme signature asymétrique : 3 coins droits + coin inférieur droit très arrondi (assorti au Coin X)
/// - Verre fumé sombre (ou perle fumée en mode clair)
/// - Fine bordure blanche/argentée avec reflet électrique sur le coin arrondi
/// - Compatible iOS 16+ (dessiné en Path pur, zéro dépendance iOS 17)

struct XOSAsymmetricShape: Shape {
    var corner: CGFloat = 28
    var sharp: CGFloat = 6

    func path(in rect: CGRect) -> Path {
        let w = rect.width
        let h = rect.height
        let s = min(sharp, min(w, h) * 0.2)
        let r = min(corner, min(w, h) * 0.65)

        var p = Path()
        // Départ coin haut-gauche
        p.move(to: CGPoint(x: s, y: 0))
        // Haut -> coin haut-droit
        p.addLine(to: CGPoint(x: w - s, y: 0))
        p.addQuadCurve(to: CGPoint(x: w, y: s), control: CGPoint(x: w, y: 0))
        // Droite -> coin bas-droit (TRÈS ARRONDI — signature XOS)
        p.addLine(to: CGPoint(x: w, y: h - r))
        p.addQuadCurve(to: CGPoint(x: w - r, y: h), control: CGPoint(x: w, y: h))
        // Bas -> coin bas-gauche
        p.addLine(to: CGPoint(x: s, y: h))
        p.addQuadCurve(to: CGPoint(x: 0, y: h - s), control: CGPoint(x: 0, y: h))
        // Gauche -> fermeture haut-gauche
        p.addLine(to: CGPoint(x: 0, y: s))
        p.addQuadCurve(to: CGPoint(x: s, y: 0), control: CGPoint(x: 0, y: 0))
        p.closeSubpath()
        return p
    }
}

struct XOSSmokedCardModifier: ViewModifier {
    let isDark: Bool
    let accent: Color
    var corner: CGFloat = 28
    var sharp: CGFloat = 6
    var glowIntensity: Double = 1.0

    func body(content: Content) -> some View {
        let shape = XOSAsymmetricShape(corner: corner, sharp: sharp)
        content
            .background(
                ZStack {
                    shape.fill(.ultraThinMaterial)
                    shape.fill(
                        LinearGradient(
                            colors: isDark
                                ? [Color(hex: "181c26").opacity(0.68), Color(hex: "0b0e14").opacity(0.76)]
                                : [Color.white.opacity(0.62), Color(hex: "e9eef5").opacity(0.72)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    // Reflet lumineux concentré dans le coin inférieur droit arrondi
                    shape.fill(
                        RadialGradient(
                            colors: [
                                accent.opacity((isDark ? 0.24 : 0.14) * glowIntensity),
                                Color.clear
                            ],
                            center: .bottomTrailing,
                            startRadius: 2,
                            endRadius: 120
                        )
                    )
                }
            )
            .overlay(
                shape.stroke(
                    LinearGradient(
                        colors: [
                            isDark ? Color.white.opacity(0.32) : Color.black.opacity(0.14),
                            isDark ? Color.white.opacity(0.08) : Color.black.opacity(0.05),
                            accent.opacity((isDark ? 0.78 : 0.62) * glowIntensity)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 1.25
                )
            )
            .shadow(
                color: isDark ? Color.black.opacity(0.38) : accent.opacity(0.12 * glowIntensity),
                radius: 10,
                x: 2,
                y: 5
            )
    }
}

struct XOSSmokedButtonStyle: ButtonStyle {
    let isDark: Bool
    let accent: Color
    var isPrimary: Bool = false
    var corner: CGFloat = 18
    var sharp: CGFloat = 4

    func makeBody(configuration: Configuration) -> some View {
        let shape = XOSAsymmetricShape(corner: corner, sharp: sharp)
        configuration.label
            .foregroundStyle(isPrimary ? Color.white : (isDark ? Color.white : Color.black))
            .background(
                ZStack {
                    if isPrimary {
                        shape.fill(
                            LinearGradient(
                                colors: [accent, accent.opacity(0.82)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                    } else {
                        shape.fill(
                            LinearGradient(
                                colors: isDark
                                    ? [Color(hex: "232730"), Color(hex: "14171e")]
                                    : [Color.white, Color(hex: "e6ebf2")],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                    }
                }
            )
            .overlay(
                shape.stroke(
                    LinearGradient(
                        colors: isPrimary
                            ? [Color.white.opacity(0.5), Color.white.opacity(0.15)]
                            : [
                                isDark ? Color.white.opacity(0.28) : Color.black.opacity(0.12),
                                accent.opacity(0.65)
                            ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 1.1
                )
            )
            .shadow(
                color: isPrimary ? accent.opacity(configuration.isPressed ? 0.25 : 0.42) : Color.black.opacity(isDark ? 0.3 : 0.08),
                radius: configuration.isPressed ? 4 : 10,
                y: configuration.isPressed ? 2 : 5
            )
            .scaleEffect(configuration.isPressed ? 0.96 : 1.0)
            .animation(.spring(response: 0.22, dampingFraction: 0.72), value: configuration.isPressed)
    }
}

/// Fond d'écran dynamique XOS (Défaut, Dégradé prédéfini/personnalisé, ou Photo locale / importée)
struct XOSWallpaperBackground: View {
    @EnvironmentObject var s: XOSState
    var isLockScreen: Bool = false

    var body: some View {
        let mode = isLockScreen ? s.lockWallpaperMode : s.wallpaperMode
        let gradIndex = isLockScreen ? s.lockWallpaperGradientIndex : s.wallpaperGradientIndex
        let customGrad = isLockScreen ? s.lockWallpaperCustomGradient : s.wallpaperCustomGradient
        let photoID = isLockScreen ? s.lockWallpaperPhotoID : s.wallpaperPhotoID

        ZStack {
            if mode == .photo,
               let id = photoID,
               let photo = s.photos.first(where: { $0.id == id }),
               let img = s.loadPhotoImage(photo.filename) {
                GeometryReader { geo in
                    Image(uiImage: img)
                        .resizable()
                        .scaledToFill()
                        .frame(width: geo.size.width, height: geo.size.height)
                        .clipped()
                }
                .blur(radius: s.wallpaperBlur > 0.5 ? s.wallpaperBlur : 0)
                .overlay(Color.black.opacity(s.wallpaperDim))
            } else if mode == .gradient {
                if customGrad {
                    LinearGradient(
                        colors: [Color(hex: s.customGradColor1Hex), Color(hex: s.customGradColor2Hex)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                    .blur(radius: s.wallpaperBlur > 0.5 ? s.wallpaperBlur * 0.4 : 0)
                    .overlay(Color.black.opacity(s.wallpaperDim * 0.5))
                } else {
                    let g = xWallpaperGradients[max(0, min(gradIndex, xWallpaperGradients.count - 1))]
                    LinearGradient(
                        colors: g.colors,
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                    .blur(radius: s.wallpaperBlur > 0.5 ? s.wallpaperBlur * 0.4 : 0)
                    .overlay(
                        RadialGradient(
                            colors: [s.accentColor.opacity(0.18), Color.clear],
                            center: .bottomTrailing,
                            startRadius: 20,
                            endRadius: 420
                        )
                    )
                    .overlay(Color.black.opacity(s.wallpaperDim * 0.45))
                }
            } else {
                s.isDark ? Color(hex: "07080c") : Color(hex: "f4f5f8")
            }
        }
        .ignoresSafeArea()
    }
}

extension View {
    func xosCard(
        isDark: Bool,
        accent: Color,
        corner: CGFloat = 28,
        sharp: CGFloat = 6,
        glowIntensity: Double = 1.0
    ) -> some View {
        modifier(XOSSmokedCardModifier(
            isDark: isDark,
            accent: accent,
            corner: corner,
            sharp: sharp,
            glowIntensity: glowIntensity
        ))
    }
}
