import SwiftUI

/// Navigateur d'applications : affiche toutes les pages ouvertes en grille
/// avec recherche rapide, fermeture individuelle, fermeture globale et bascule vers X-Panorama 3D.
struct AppBrowserView: View {
    @EnvironmentObject var s: XOSState
    @State private var query = ""

    private var filteredOpen: [XApp] {
        let open = s.recent.compactMap { id in xApps.first(where: { $0.id == id }) }
        guard !query.trimmingCharacters(in: .whitespaces).isEmpty else { return open }
        return open.filter { $0.name.localizedCaseInsensitiveContains(query) }
    }

    private var filteredAvailable: [XApp] {
        let closed = xApps.filter { !s.recent.contains($0.id) }
        guard !query.trimmingCharacters(in: .whitespaces).isEmpty else { return closed }
        return closed.filter { $0.name.localizedCaseInsensitiveContains(query) }
    }

    private let cols = [
        GridItem(.flexible(), spacing: 14),
        GridItem(.flexible(), spacing: 14)
    ]

    var body: some View {
        VStack(spacing: 16) {
            // En-tête
            HStack(spacing: 10) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Navigateur")
                        .font(.system(size: 24, weight: .light))
                    Text("\(s.recent.count) ouverte\(s.recent.count > 1 ? "s" : "")")
                        .font(.caption)
                        .opacity(0.6)
                }

                Spacer()

                if !s.recent.isEmpty {
                    Button {
                        s.openPano()
                    } label: {
                        HStack(spacing: 5) {
                            Image(systemName: "cube.transparent")
                                .font(.system(size: 13, weight: .semibold))
                            Text("3D")
                                .font(.caption.weight(.semibold))
                        }
                        .padding(.horizontal, 12)
                        .frame(height: 36)
                        .background(.ultraThinMaterial, in: Capsule())
                        .overlay(Capsule().stroke(Color.white.opacity(0.18)))
                    }
                    .buttonStyle(.plain)
                }

                Button {
                    s.closeBrowser()
                } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 13, weight: .bold))
                        .frame(width: 36, height: 36)
                        .background(.ultraThinMaterial, in: Circle())
                        .overlay(Circle().stroke(Color.white.opacity(0.18)))
                }
                .buttonStyle(.plain)
            }

            // Barre de recherche en pilule
            HStack(spacing: 8) {
                Image(systemName: "magnifyingglass")
                    .font(.system(size: 14))
                    .opacity(0.55)
                TextField("Rechercher…", text: $query)
                    .font(.subheadline)
                if !query.isEmpty {
                    Button { query = "" } label: {
                        Image(systemName: "xmark.circle.fill")
                            .opacity(0.5)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 14)
            .frame(height: 42)
            .background(Color.white.opacity(0.09), in: Capsule())

            // Grille des pages ouvertes + applis disponibles
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    if !filteredOpen.isEmpty {
                        LazyVGrid(columns: cols, spacing: 14) {
                            ForEach(filteredOpen) { app in
                                BrowserCard(
                                    app: app,
                                    isActive: s.openAppID == app.id,
                                    dynamic: s.dynamicIcons,
                                    accent: s.accentColor,
                                    onOpen: {
                                        s.openApp(app.id)
                                    },
                                    onClose: {
                                        s.closeCard(app.id)
                                    }
                                )
                            }
                        }
                    } else if s.recent.isEmpty {
                        VStack(spacing: 10) {
                            Image(systemName: "square.grid.2x2")
                                .font(.system(size: 32, weight: .light))
                                .opacity(0.4)
                            Text("Aucune page ouverte")
                                .font(.subheadline)
                                .opacity(0.55)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 36)
                    }

                    if !filteredAvailable.isEmpty {
                        VStack(alignment: .leading, spacing: 10) {
                            Text("OUVRIR")
                                .font(.caption2.weight(.semibold))
                                .tracking(1.2)
                                .opacity(0.5)

                            LazyVGrid(columns: cols, spacing: 12) {
                                ForEach(filteredAvailable) { app in
                                    Button {
                                        s.openApp(app.id)
                                    } label: {
                                        HStack(spacing: 10) {
                                            Image(systemName: app.symbol)
                                                .font(.system(size: 16, weight: .semibold))
                                                .foregroundStyle(s.dynamicIcons ? s.accentColor : .white)
                                                .frame(width: 36, height: 36)
                                                .background(
                                                    s.dynamicIcons
                                                        ? AnyShapeStyle(s.accentColor.opacity(0.2))
                                                        : AnyShapeStyle(LinearGradient(colors: app.colors, startPoint: .topLeading, endPoint: .bottomTrailing)),
                                                    in: RoundedRectangle(cornerRadius: 12, style: .continuous)
                                                )
                                            Text(app.name)
                                                .font(.system(size: 13, weight: .medium))
                                            Spacer()
                                        }
                                        .padding(10)
                                        .background(Color.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                                        .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).stroke(Color.white.opacity(0.1)))
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }
                    }
                }
                .padding(.bottom, 16)
            }
            .scrollIndicators(.hidden)

            // Barre inférieure
            HStack(spacing: 12) {
                Button {
                    s.goHome()
                } label: {
                    Label("Accueil", systemImage: "house.fill")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(s.accentOnColor)
                        .frame(maxWidth: .infinity)
                        .frame(height: 44)
                        .background(s.accentColor, in: Capsule())
                }
                .buttonStyle(.plain)

                if !s.recent.isEmpty {
                    Button {
                        s.recent = []
                        s.goHome()
                    } label: {
                        Image(systemName: "trash")
                            .font(.system(size: 16, weight: .semibold))
                            .frame(width: 44, height: 44)
                            .background(Color.white.opacity(0.12), in: Circle())
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .padding(.top, 64)
        .padding(.horizontal, 20)
        .padding(.bottom, 34)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(
            Color.black.opacity(0.72)
                .background(.ultraThinMaterial)
                .ignoresSafeArea()
        )
    }
}

private struct BrowserCard: View {
    let app: XApp
    let isActive: Bool
    let dynamic: Bool
    let accent: Color
    let onOpen: () -> Void
    let onClose: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                HStack(spacing: 6) {
                    Image(systemName: app.symbol)
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(dynamic ? accent : .white)
                    Text(app.name)
                        .font(.system(size: 13, weight: .semibold))
                        .lineLimit(1)
                }
                Spacer()
                Button(action: onClose) {
                    Image(systemName: "xmark")
                        .font(.system(size: 10, weight: .bold))
                        .frame(width: 22, height: 22)
                        .background(Color.white.opacity(0.16), in: Circle())
                }
                .buttonStyle(.plain)
            }

            Spacer()

            Image(systemName: app.symbol)
                .font(.system(size: 40, weight: .light))
                .foregroundStyle(dynamic ? accent : .white)
                .frame(maxWidth: .infinity)

            Spacer()

            HStack {
                if isActive {
                    Circle().fill(accent).frame(width: 6, height: 6)
                    Text("Active")
                        .font(.system(size: 10, weight: .medium))
                        .foregroundStyle(accent)
                }
                Spacer()
            }
            .frame(height: 12)
        }
        .padding(14)
        .frame(height: 186)
        .background(
            dynamic
                ? AnyShapeStyle(Color.white.opacity(0.08))
                : AnyShapeStyle(LinearGradient(colors: app.colors, startPoint: .topLeading, endPoint: .bottomTrailing)),
            in: RoundedRectangle(cornerRadius: 24, style: .continuous)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .stroke(isActive ? accent : Color.white.opacity(0.18), lineWidth: isActive ? 2 : 1)
        )
        .contentShape(Rectangle())
        .onTapGesture(perform: onOpen)
    }
}
