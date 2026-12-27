import SwiftUI

/// Pages disponibles dans la lame latérale A1 du Centre de contrôle XOS
private enum XOSCCBladePage: String, CaseIterable, Identifiable, Codable {
    case controls = "controls"
    case media = "media"
    case apps = "apps"

    var id: String { rawValue }

    var icon: String {
        switch self {
        case .controls: return "slider.vertical.3"
        case .media: return "music.note"
        case .apps: return "square.grid.2x2"
        }
    }

    func title(lang: XOSLanguage) -> String {
        switch self {
        case .controls: return lang == .fr ? "Contrôles" : "Controls"
        case .media: return lang == .fr ? "Média" : "Media"
        case .apps: return lang == .fr ? "Apps" : "Apps"
        }
    }
}

/// Centre de contrôle A1 propre à XOS :
/// - Lame fine en verre fumé ancrée sur le bord droit (36 % par défaut, réglable : 36 / 42 / 48 %)
/// - Arrière-plan flouté à gauche (app en cours ou accueil) — taper à gauche ferme le panneau
/// - Multi-pages (icônes cliquables en haut + glissement gauche/droite)
/// - Personnalisable directement depuis le bouton crayon/+ en bas (ajouter, retirer, réordonner, largeur)
struct ControlCenterView: View {
    @EnvironmentObject var s: XOSState

    @State private var pages: [XOSCCBladePage] = ControlCenterView.loadPages()
    @State private var widthRatio: Double = ControlCenterView.loadWidthRatio()
    @State private var activePageIndex: Int = 0
    @State private var isEditing: Bool = false
    @State private var isPlayingDemo: Bool = false
    @State private var demoTrackIndex: Int = 0
    @State private var swipeOffset: CGFloat = 0

    private let demoTracks = ["Midnight Glass", "Quiet Signal", "Aero Drift"]
    private let widthChoices: [Double] = [0.36, 0.42, 0.48]

    private var activePage: XOSCCBladePage {
        guard !pages.isEmpty else { return .controls }
        let safeIdx = min(max(0, activePageIndex), pages.count - 1)
        return pages[safeIdx]
    }

    var body: some View {
        GeometryReader { geo in
            let bladeWidth = max(142, min(geo.size.width * 0.56, geo.size.width * CGFloat(widthRatio)))

            ZStack(alignment: .trailing) {
                // Côté gauche : app en cours ou fond d'écran flouté — taper ferme immédiatement la lame
                Rectangle()
                    .fill(.ultraThinMaterial)
                    .overlay(Color.black.opacity(s.isDark ? 0.24 : 0.12))
                    .ignoresSafeArea()
                    .contentShape(Rectangle())
                    .onTapGesture {
                        XOSHaptics.light()
                        withAnimation(.spring(response: 0.30, dampingFraction: 0.90)) {
                            isEditing = false
                            s.showCC = false
                        }
                    }

                // Lame verticale A1 ancrée à droite
                VStack(spacing: 14) {
                    // Sélecteur de pages en haut de la lame (cliquable)
                    if pages.count > 1 && !isEditing {
                        HStack(spacing: 6) {
                            ForEach(Array(pages.enumerated()), id: \.element.id) { idx, page in
                                let selected = idx == activePageIndex
                                Button {
                                    XOSHaptics.select()
                                    withAnimation(.spring(response: 0.26, dampingFraction: 0.88)) {
                                        activePageIndex = idx
                                    }
                                } label: {
                                    Image(systemName: page.icon)
                                        .font(.system(size: 12, weight: .semibold))
                                        .foregroundStyle(selected ? s.accentColor : Color.primary.opacity(0.48))
                                        .frame(maxWidth: .infinity)
                                        .frame(height: 28)
                                        .background(
                                            Capsule()
                                                .fill(selected ? s.accentColor.opacity(0.20) : Color.clear)
                                        )
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .padding(3)
                        .background(
                            Capsule()
                                .fill(s.isDark ? Color.white.opacity(0.06) : Color.black.opacity(0.05))
                        )
                    } else if isEditing {
                        Text(s.t("Pages", "Pages"))
                            .font(.caption.weight(.bold))
                            .foregroundStyle(s.accentColor)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }

                    // Contenu principal de la page active
                    Group {
                        if isEditing {
                            editPanel
                        } else {
                            switch activePage {
                            case .controls:
                                controlsPage
                            case .media:
                                mediaPage
                            case .apps:
                                appsPage
                            }
                        }
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .offset(x: swipeOffset * 0.22)

                    // Barre d'actions discrète en bas de la lame
                    HStack(spacing: 0) {
                        bottomIconButton(icon: "gearshape") {
                            s.showCC = false
                            s.openApp("settings")
                        }
                        Spacer()
                        bottomIconButton(
                            icon: isEditing ? "checkmark.circle.fill" : "plus.circle",
                            highlighted: isEditing
                        ) {
                            XOSHaptics.select()
                            withAnimation(.spring(response: 0.28, dampingFraction: 0.86)) {
                                isEditing.toggle()
                            }
                        }
                        Spacer()
                        bottomIconButton(icon: "power") {
                            XOSHaptics.medium()
                            s.lock()
                        }
                    }
                    .padding(.top, 4)
                    .padding(.horizontal, 4)
                }
                .padding(.top, 54)
                .padding(.bottom, 26)
                .padding(.horizontal, 12)
                .frame(width: bladeWidth, height: geo.size.height)
                .background(
                    UnevenBladeShape(radius: 30)
                        .fill(.ultraThinMaterial)
                        .overlay(
                            UnevenBladeShape(radius: 30)
                                .fill(s.isDark ? Color(hex: "0d1118").opacity(0.76) : Color.white.opacity(0.72))
                        )
                        .overlay(
                            UnevenBladeShape(radius: 30)
                                .stroke(
                                    LinearGradient(
                                        colors: [s.accentColor.opacity(0.45), Color.white.opacity(s.isDark ? 0.14 : 0.35), s.accentColor.opacity(0.2)],
                                        startPoint: .topLeading,
                                        endPoint: .bottomTrailing
                                    ),
                                    lineWidth: 1
                                )
                        )
                )
                .shadow(color: .black.opacity(0.32), radius: 22, x: -6, y: 0)
                .ignoresSafeArea()
                .simultaneousGesture(
                    DragGesture(minimumDistance: 18)
                        .onChanged { v in
                            guard !isEditing, pages.count > 1 else { return }
                            guard abs(v.translation.width) > abs(v.translation.height) * 1.25 else { return }
                            swipeOffset = v.translation.width
                        }
                        .onEnded { v in
                            guard !isEditing, pages.count > 1 else {
                                swipeOffset = 0
                                return
                            }
                            let dx = v.translation.width
                            withAnimation(.spring(response: 0.28, dampingFraction: 0.88)) {
                                if dx < -36 && activePageIndex < pages.count - 1 {
                                    XOSHaptics.select()
                                    activePageIndex += 1
                                } else if dx > 36 && activePageIndex > 0 {
                                    XOSHaptics.select()
                                    activePageIndex -= 1
                                }
                                swipeOffset = 0
                            }
                        }
                )
            }
        }
        .ignoresSafeArea()
    }

    // MARK: - Page 1 : Contrôles essentiels A1 (2 colonnes d'icônes + 2 curseurs verticaux très fins)
    private var controlsPage: some View {
        VStack(spacing: 16) {
            LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 12) {
                ForEach(s.ccTiles) { tile in
                    a1Toggle(tile)
                        .draggable(tile.rawValue)
                        .dropDestination(for: String.self) { items, _ in
                            guard let raw = items.first else { return false }
                            s.moveCCTile(raw, onto: tile)
                            return true
                        }
                }
            }

            // Deux curseurs verticaux très fins façon lame A1
            HStack(spacing: 18) {
                XOSThinVerticalSlider(
                    icon: s.volume <= 0.01 ? "speaker.slash.fill" : "speaker.wave.2.fill",
                    value: Binding(get: { s.volume }, set: { s.setVolume($0) }),
                    accent: s.accentColor,
                    isDark: s.isDark
                )
                XOSThinVerticalSlider(
                    icon: "sun.max.fill",
                    value: Binding(get: { s.brightness }, set: { s.setBrightness($0) }),
                    accent: s.accentColor,
                    isDark: s.isDark
                )
            }
            .padding(.top, 8)
            .frame(maxHeight: .infinity)
        }
    }

    // MARK: - Page 2 : Média & Minuteur rapide
    private var mediaPage: some View {
        VStack(spacing: 16) {
            VStack(spacing: 10) {
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [s.accentColor.opacity(0.65), Color(hex: "1d2433")],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(height: 92)
                    .overlay(
                        Image(systemName: isPlayingDemo ? "waveform" : "music.note")
                            .font(.system(size: 30, weight: .light))
                            .foregroundStyle(.white)
                    )

                Text(demoTracks[demoTrackIndex])
                    .font(.caption.weight(.semibold))
                    .lineLimit(1)

                HStack(spacing: 14) {
                    Button {
                        XOSHaptics.light()
                        demoTrackIndex = (demoTrackIndex - 1 + demoTracks.count) % demoTracks.count
                    } label: {
                        Image(systemName: "backward.fill").font(.caption)
                    }
                    .buttonStyle(.plain)

                    Button {
                        XOSHaptics.medium()
                        isPlayingDemo.toggle()
                    } label: {
                        Image(systemName: isPlayingDemo ? "pause.fill" : "play.fill")
                            .font(.subheadline)
                            .foregroundStyle(.white)
                            .frame(width: 38, height: 38)
                            .background(s.accentColor, in: Circle())
                    }
                    .buttonStyle(.plain)

                    Button {
                        XOSHaptics.light()
                        demoTrackIndex = (demoTrackIndex + 1) % demoTracks.count
                    } label: {
                        Image(systemName: "forward.fill").font(.caption)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(10)
            .background(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill(s.isDark ? Color.white.opacity(0.06) : Color.black.opacity(0.05))
            )

            // Focus / Ne pas déranger
            Button {
                XOSHaptics.select()
                s.focusOn.toggle()
            } label: {
                VStack(spacing: 5) {
                    Image(systemName: "moon.stars.fill")
                        .font(.system(size: 18, weight: .semibold))
                    Text(s.t("Silence", "Focus"))
                        .font(.caption2.weight(.medium))
                }
                .foregroundStyle(s.focusOn ? s.accentColor : .primary.opacity(0.75))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12)
                .background(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(s.focusOn ? s.accentColor.opacity(0.20) : Color.primary.opacity(0.07))
                )
            }
            .buttonStyle(.plain)

            // Raccourcis Minuteur
            VStack(spacing: 6) {
                Text(s.t("Minuteur", "Timer"))
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(.secondary)
                ForEach([1, 5, 10], id: \.self) { mins in
                    Button {
                        XOSHaptics.light()
                        s.showCC = false
                        s.openApp("clock")
                    } label: {
                        Text("\(mins) min")
                            .font(.caption.weight(.semibold))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 8)
                            .background(
                                RoundedRectangle(cornerRadius: 10, style: .continuous)
                                    .fill(Color.primary.opacity(0.08))
                            )
                    }
                    .buttonStyle(.plain)
                }
            }

            Spacer(minLength: 0)
        }
    }

    // MARK: - Page 3 : Raccourcis d'apps rapides
    private var appsPage: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 10) {
                ForEach(s.allAvailableApps, id: \.id) { app in
                    Button {
                        XOSHaptics.light()
                        s.showCC = false
                        s.openApp(app.id)
                    } label: {
                        VStack(spacing: 5) {
                            ZStack {
                                RoundedRectangle(cornerRadius: 14, style: .continuous)
                                    .fill(
                                        LinearGradient(
                                            colors: [Color(hex: app.c1), Color(hex: app.c2)],
                                            startPoint: .topLeading,
                                            endPoint: .bottomTrailing
                                        )
                                    )
                                    .frame(width: 44, height: 44)
                                Image(systemName: app.symbol)
                                    .font(.system(size: 19, weight: .semibold))
                                    .foregroundStyle(.white)
                            }
                            Text(s.appName(app))
                                .font(.caption2.weight(.medium))
                                .foregroundStyle(.primary.opacity(0.86))
                                .lineLimit(1)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 4)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    // MARK: - Édition directe (ajouter, retirer, réordonner les pages + largeur de la lame)
    private var editPanel: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 12) {
                VStack(spacing: 6) {
                    Text(s.t("Largeur", "Width"))
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(.secondary)
                    ForEach(widthChoices, id: \.self) { choice in
                        let selected = abs(widthRatio - choice) < 0.01
                        Button {
                            XOSHaptics.select()
                            withAnimation(.spring(response: 0.28, dampingFraction: 0.86)) {
                                widthRatio = choice
                                UserDefaults.standard.set(choice, forKey: "xos_cc_a1_width_v2")
                            }
                        } label: {
                            Text("\(Int((choice * 100).rounded())) %")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(selected ? .white : .primary)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 7)
                                .background(
                                    Capsule()
                                        .fill(selected ? s.accentColor : Color.primary.opacity(0.08))
                                )
                        }
                        .buttonStyle(.plain)
                    }
                }

                Divider().opacity(0.3)

                ForEach(XOSCCBladePage.allCases) { page in
                    let isEnabled = pages.contains(page)
                    let idx = pages.firstIndex(of: page)
                    VStack(spacing: 5) {
                        Button {
                            XOSHaptics.select()
                            if isEnabled {
                                if pages.count > 1 {
                                    pages.removeAll { $0 == page }
                                }
                            } else {
                                pages.append(page)
                            }
                            activePageIndex = min(activePageIndex, max(0, pages.count - 1))
                            persistPages()
                        } label: {
                            HStack(spacing: 6) {
                                Image(systemName: page.icon)
                                    .font(.caption)
                                Text(page.title(lang: s.language))
                                    .font(.caption2.weight(.semibold))
                                    .lineLimit(1)
                                Spacer(minLength: 2)
                                Image(systemName: isEnabled ? "checkmark.circle.fill" : "plus.circle")
                                    .font(.caption)
                                    .foregroundStyle(isEnabled ? s.accentColor : .secondary)
                            }
                            .padding(.horizontal, 8)
                            .padding(.vertical, 8)
                            .background(
                                RoundedRectangle(cornerRadius: 10, style: .continuous)
                                    .fill(isEnabled ? s.accentColor.opacity(0.16) : Color.primary.opacity(0.06))
                            )
                        }
                        .buttonStyle(.plain)

                        if isEnabled, let i = idx, pages.count > 1 {
                            HStack(spacing: 8) {
                                if i > 0 {
                                    Button {
                                        XOSHaptics.light()
                                        pages.swapAt(i, i - 1)
                                        persistPages()
                                    } label: {
                                        Image(systemName: "arrow.up")
                                            .font(.caption2.weight(.bold))
                                            .frame(maxWidth: .infinity)
                                            .padding(.vertical, 4)
                                            .background(Color.primary.opacity(0.08), in: Capsule())
                                    }
                                    .buttonStyle(.plain)
                                }
                                if i < pages.count - 1 {
                                    Button {
                                        XOSHaptics.light()
                                        pages.swapAt(i, i + 1)
                                        persistPages()
                                    } label: {
                                        Image(systemName: "arrow.down")
                                            .font(.caption2.weight(.bold))
                                            .frame(maxWidth: .infinity)
                                            .padding(.vertical, 4)
                                            .background(Color.primary.opacity(0.08), in: Capsule())
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    private func a1Toggle(_ tile: XOSCCTile) -> some View {
        let active = isTileActive(tile)
        return Button {
            XOSHaptics.select()
            withAnimation(.spring(response: 0.24, dampingFraction: 0.8)) {
                toggleTileState(tile)
            }
        } label: {
            VStack(spacing: 5) {
                ZStack {
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(active ? s.accentColor.opacity(0.24) : Color.primary.opacity(0.09))
                        .overlay(
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .stroke(active ? s.accentColor.opacity(0.85) : Color.white.opacity(s.isDark ? 0.12 : 0.22), lineWidth: 1)
                        )
                        .frame(width: 48, height: 48)
                    Image(systemName: tileIcon(tile))
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundStyle(active ? s.accentColor : .primary.opacity(0.82))
                }
                Text(tileShortTitle(tile))
                    .font(.system(size: 10, weight: .medium))
                    .foregroundStyle(active ? .primary : .secondary)
                    .lineLimit(1)
            }
        }
        .buttonStyle(.plain)
    }

    private func bottomIconButton(icon: String, highlighted: Bool = false, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: icon)
                .font(.system(size: 18, weight: .medium))
                .foregroundStyle(highlighted ? s.accentColor : .primary.opacity(0.80))
                .frame(width: 36, height: 36)
        }
        .buttonStyle(.plain)
    }

    private func isTileActive(_ tile: XOSCCTile) -> Bool {
        switch tile {
        case .wifi: return !s.airplaneOn && s.wifiOn
        case .fiveG: return !s.airplaneOn && s.fiveGOn
        case .bluetooth: return !s.airplaneOn && s.btOn
        case .airplane: return s.airplaneOn
        case .torch: return s.torchOn
        case .darkMode: return s.isDark
        case .focus: return s.focusOn
        case .rotation: return s.rotationLocked
        }
    }

    private func toggleTileState(_ tile: XOSCCTile) {
        switch tile {
        case .wifi:
            s.airplaneOn = false
            s.wifiOn.toggle()
        case .fiveG:
            s.airplaneOn = false
            s.fiveGOn.toggle()
        case .bluetooth:
            s.airplaneOn = false
            s.btOn.toggle()
        case .airplane:
            s.airplaneOn.toggle()
            if s.airplaneOn {
                s.wifiOn = false
                s.fiveGOn = false
                s.btOn = false
            }
        case .torch:
            s.torchOn.toggle()
        case .darkMode:
            s.setDarkMode(!s.isDark)
        case .focus:
            s.focusOn.toggle()
        case .rotation:
            s.rotationLocked.toggle()
        }
    }

    private func tileIcon(_ tile: XOSCCTile) -> String {
        switch tile {
        case .wifi: return s.wifiOn && !s.airplaneOn ? "wifi" : "wifi.slash"
        case .fiveG: return "antenna.radiowaves.left.and.right"
        case .bluetooth: return "dot.radiowaves.left.and.right"
        case .airplane: return "airplane"
        case .torch: return s.torchOn ? "flashlight.on.fill" : "flashlight.off.fill"
        case .darkMode: return s.isDark ? "moon.fill" : "sun.max.fill"
        case .focus: return "moon.stars.fill"
        case .rotation: return "lock.rotation"
        }
    }

    private func tileShortTitle(_ tile: XOSCCTile) -> String {
        switch tile {
        case .wifi: return "Wi-Fi"
        case .fiveG: return "5G"
        case .bluetooth: return "BT"
        case .airplane: return s.t("Avion", "Flight")
        case .torch: return s.t("Torche", "Torch")
        case .darkMode: return s.t("Sombre", "Dark")
        case .focus: return s.t("Silence", "Focus")
        case .rotation: return s.t("Rotat.", "Lock")
        }
    }

    private func persistPages() {
        let raw = pages.map(\.rawValue)
        UserDefaults.standard.set(raw, forKey: "xos_cc_a1_pages")
    }

    private static func loadPages() -> [XOSCCBladePage] {
        if let saved = UserDefaults.standard.stringArray(forKey: "xos_cc_a1_pages"), !saved.isEmpty {
            let parsed = saved.compactMap { XOSCCBladePage(rawValue: $0) }
            if !parsed.isEmpty { return parsed }
        }
        return [.controls, .media, .apps]
    }

    private static func loadWidthRatio() -> Double {
        let saved = UserDefaults.standard.double(forKey: "xos_cc_a1_width_v2")
        if saved >= 0.34 && saved <= 0.52 { return saved }
        return 0.48
    }
}

/// Forme de la lame A1 : coins arrondis uniquement côté gauche (ancrée proprement au bord droit de l'écran)
private struct UnevenBladeShape: Shape {
    let radius: CGFloat
    func path(in rect: CGRect) -> Path {
        var path = Path()
        let r = min(radius, min(rect.width, rect.height) / 2)
        path.move(to: CGPoint(x: rect.maxX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.minX + r, y: rect.minY))
        path.addQuadCurve(to: CGPoint(x: rect.minX, y: rect.minY + r), control: CGPoint(x: rect.minX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.minX, y: rect.maxY - r))
        path.addQuadCurve(to: CGPoint(x: rect.minX + r, y: rect.maxY), control: CGPoint(x: rect.minX, y: rect.maxY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        path.closeSubpath()
        return path
    }
}

/// Curseur vertical ultra-fin signature A1
private struct XOSThinVerticalSlider: View {
    let icon: String
    @Binding var value: Double
    let accent: Color
    let isDark: Bool

    var body: some View {
        VStack(spacing: 10) {
            Image(systemName: icon)
                .font(.system(size: 16, weight: .medium))
                .foregroundStyle(.primary.opacity(0.85))

            GeometryReader { geo in
                let h = max(60, geo.size.height)
                let clamped = min(1.0, max(0.0, value))
                let fillH = h * CGFloat(clamped)

                ZStack(alignment: .bottom) {
                    Capsule()
                        .fill(isDark ? Color.white.opacity(0.14) : Color.black.opacity(0.12))
                        .frame(width: 8, height: h)

                    Capsule()
                        .fill(
                            LinearGradient(
                                colors: [accent, Color.white.opacity(0.92)],
                                startPoint: .bottom,
                                endPoint: .top
                            )
                        )
                        .frame(width: 8, height: max(8, fillH))
                        .shadow(color: accent.opacity(0.45), radius: 6, y: 0)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .contentShape(Rectangle())
                .gesture(
                    DragGesture(minimumDistance: 0)
                        .onChanged { v in
                            let ratio = 1.0 - Double(v.location.y / h)
                            value = min(1.0, max(0.0, ratio))
                        }
                )
            }
        }
    }
}
