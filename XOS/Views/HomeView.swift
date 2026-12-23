import SwiftUI

struct HomeView: View {
    @EnvironmentObject var s: XOSState

    var body: some View {
        ScrollView {
            VStack(spacing: 22) {
                hero

                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 4), spacing: 22) {
                    ForEach(xApps) { app in
                        Button { s.openApp(app.id) } label: { AppTile(app: app) }
                            .buttonStyle(.plain)
                    }
                }

                Text("Récemment")
                    .font(.caption)
                    .textCase(.uppercase)
                    .tracking(1.2)
                    .opacity(0.55)
                    .frame(maxWidth: .infinity, alignment: .leading)

                recentRow
            }
            .padding(.horizontal, 18)
            .padding(.top, 112)
            .padding(.bottom, 110)
        }
        .scrollIndicators(.hidden)
    }

    private var hero: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("Bonjour \(s.name)").font(.callout).opacity(0.7)
            TimelineView(.everyMinute) { ctx in
                VStack(alignment: .leading, spacing: 4) {
                    Text(xTime(ctx.date))
                        .font(.system(size: 52, weight: .ultraLight))
                        .tracking(-2)
                    Text(xDate(ctx.date)).font(.footnote).opacity(0.6)
                }
            }
        }
        .padding(22)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 30, style: .continuous))
    }

    @ViewBuilder
    private var recentRow: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 10) {
                if s.recent.isEmpty {
                    Text("Rien pour l’instant").font(.footnote).opacity(0.6)
                }
                ForEach(s.recent, id: \.self) { id in
                    if let app = xApps.first(where: { $0.id == id }) {
                        Button { s.openApp(id) } label: {
                            Text("\(app.glyph) \(app.name)")
                                .font(.footnote)
                                .padding(.horizontal, 14)
                                .padding(.vertical, 10)
                                .background(.ultraThinMaterial, in: Capsule())
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }
}

struct AppTile: View {
    let app: XApp

    var body: some View {
        VStack(spacing: 10) {
            RoundedRectangle(cornerRadius: 26, style: .continuous)
                .fill(LinearGradient(colors: app.colors, startPoint: .topLeading, endPoint: .bottomTrailing))
                .frame(width: 76, height: 76)
                .overlay(Text(app.glyph).font(.system(size: 30)).foregroundStyle(.white))
                .shadow(color: .black.opacity(0.4), radius: 12, y: 8)
            Text(app.name).font(.system(size: 13)).opacity(0.85)
        }
    }
}
