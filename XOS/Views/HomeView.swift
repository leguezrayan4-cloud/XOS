import SwiftUI

/// Fusion Pixel "At a Glance" (Android) + icônes adaptatives Material You + Dock flottant en verre (iOS).
struct HomeView: View {
    @EnvironmentObject var s: XOSState

    var body: some View {
        VStack(spacing: 0) {
            // En-tête épuré style Pixel "At a Glance"
            HStack(alignment: .top) {
                TimelineView(.everyMinute) { ctx in
                    VStack(alignment: .leading, spacing: 2) {
                        Text(xDate(ctx.date))
                            .font(.system(size: 13, weight: .semibold))
                            .opacity(0.68)
                        Text(xTime(ctx.date))
                            .font(.system(size: 56, weight: .ultraLight, design: .rounded))
                            .tracking(-2.5)
                    }
                }

                Spacer()

                HStack(spacing: 8) {
                    Button {
                        s.openBrowser()
                    } label: {
                        Image(systemName: "square.grid.2x2")
                            .font(.system(size: 16, weight: .medium))
                            .frame(width: 40, height: 40)
                            .background(.ultraThinMaterial, in: Circle())
                            .overlay(Circle().stroke(Color.white.opacity(0.18)))
                    }
                    .buttonStyle(.plain)

                    Button {
                        withAnimation { s.showCC.toggle() }
                    } label: {
                        Image(systemName: "slider.horizontal.3")
                            .font(.system(size: 16, weight: .medium))
                            .frame(width: 40, height: 40)
                            .background(.ultraThinMaterial, in: Circle())
                            .overlay(Circle().stroke(Color.white.opacity(0.18)))
                    }
                    .buttonStyle(.plain)
                }
                .padding(.top, 6)
            }
            .padding(.horizontal, 24)
            .padding(.top, 84)

            Spacer()

            // Grille principale avec support icônes dynamiques (Material You) ou couleurs vives (iOS)
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 14), count: 2), spacing: 22) {
                ForEach(xApps) { app in
                    Button { s.openApp(app.id) } label: {
                        AppTile(app: app, dynamic: s.dynamicIcons, accent: s.accentColor, accent2: s.accentColor2)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 26)

            Spacer()

            // Barre de recherche / accès X-AI discrète (style Pixel/iOS)
            Button { s.openApp("ai") } label: {
                HStack(spacing: 10) {
                    Image(systemName: "sparkles")
                        .font(.system(size: 14))
                        .foregroundStyle(s.accentColor)
                    Text("X-AI")
                        .font(.system(size: 14, weight: .medium))
                        .opacity(0.75)
                    Spacer()
                }
                .padding(.horizontal, 18)
                .frame(height: 44)
                .background(.ultraThinMaterial, in: Capsule())
                .overlay(Capsule().stroke(Color.white.opacity(0.16)))
            }
            .buttonStyle(.plain)
            .padding(.horizontal, 26)
            .padding(.bottom, 14)

            // Dock flottant en verre (iOS)
            HStack(spacing: 18) {
                ForEach(xApps) { app in
                    Button { s.openApp(app.id) } label: {
                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                            .fill(
                                s.dynamicIcons
                                    ? AnyShapeStyle(s.accentColor.opacity(0.22))
                                    : AnyShapeStyle(LinearGradient(colors: app.colors, startPoint: .topLeading, endPoint: .bottomTrailing))
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: 18, style: .continuous)
                                    .stroke(Color.white.opacity(0.22), lineWidth: 1)
                            )
                            .frame(width: 54, height: 54)
                            .overlay(
                                Image(systemName: app.symbol)
                                    .font(.system(size: 22, weight: .medium))
                                    .foregroundStyle(s.dynamicIcons ? s.accentColor : .white)
                            )
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 18)
            .padding(.vertical, 12)
            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 30, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 30, style: .continuous).stroke(Color.white.opacity(0.16)))
            .padding(.bottom, 54)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

struct AppTile: View {
    let app: XApp
    let dynamic: Bool
    let accent: Color
    let accent2: Color

    var body: some View {
        VStack(spacing: 10) {
            RoundedRectangle(cornerRadius: 28, style: .continuous)
                .fill(
                    dynamic
                        ? AnyShapeStyle(LinearGradient(colors: [accent.opacity(0.28), accent2.opacity(0.16)], startPoint: .topLeading, endPoint: .bottomTrailing))
                        : AnyShapeStyle(LinearGradient(colors: app.colors, startPoint: .topLeading, endPoint: .bottomTrailing))
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 28, style: .continuous)
                        .stroke(Color.white.opacity(dynamic ? 0.22 : 0.28), lineWidth: 1)
                )
                .frame(maxWidth: .infinity)
                .frame(height: 104)
                .overlay(
                    Image(systemName: app.symbol)
                        .font(.system(size: 34, weight: .medium))
                        .foregroundStyle(dynamic ? accent : .white)
                )
                .shadow(color: .black.opacity(0.35), radius: 14, y: 8)

            Text(app.name)
                .font(.system(size: 13, weight: .medium))
                .opacity(0.88)
        }
    }
}
