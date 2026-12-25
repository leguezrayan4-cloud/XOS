import SwiftUI

/// Étape 9 de XOS : Centre de contrôle (layout iOS + verre fumé XOS)
/// - Bloc Connectivité 2×2 en haut à gauche + curseurs Luminosité/Volume verticaux en haut à droite (façon iOS)
/// - Raccourcis circulaires en verre fumé (personnalisables en mode Éditer)
/// - Barre inférieure (applis actives, Verrouiller)
struct ControlCenterView: View {
    @EnvironmentObject var s: XOSState
    @State private var isEditing = false

    private let connectivityTiles: [XOSCCTile] = [.airplane, .fiveG, .wifi, .bluetooth]

    private var secondaryTiles: [XOSCCTile] {
        s.enabledCCTiles.filter { !connectivityTiles.contains($0) }
    }

    var body: some View {
        ZStack(alignment: .top) {
            // Voile cliquable pour fermer
            Rectangle()
                .fill(.ultraThinMaterial)
                .opacity(0.68)
                .overlay(Color.black.opacity(s.isDark ? 0.16 : 0.06))
                .ignoresSafeArea()
                .onTapGesture {
                    withAnimation(.spring(response: 0.34, dampingFraction: 0.88)) {
                        s.showCC = false
                    }
                }

            VStack(spacing: 14) {
                // En-tête compact
                HStack {
                    Text(s.t("Centre de contrôle", "Control Center"))
                        .font(.subheadline.weight(.semibold))
                        .opacity(0.85)

                    Spacer()

                    Button {
                        withAnimation(.spring(response: 0.3, dampingFraction: 0.85)) {
                            isEditing.toggle()
                        }
                    } label: {
                        HStack(spacing: 5) {
                            Image(systemName: isEditing ? "checkmark" : "pencil")
                                .font(.caption.weight(.bold))
                            Text(isEditing ? s.t("OK", "Done") : s.t("Éditer", "Edit"))
                                .font(.caption.weight(.semibold))
                        }
                        .padding(.horizontal, 12)
                        .frame(height: 30)
                        .foregroundStyle(isEditing ? .white : .primary)
                        .background(isEditing ? s.accentColor : Color.primary.opacity(0.1), in: Capsule())
                    }
                    .buttonStyle(.plain)
                }

                if isEditing {
                    editTilesList
                } else {
                    // Ligne principale façon iOS : Connectivité 2×2 (gauche) + Luminosité & Volume verticaux (droite)
                    HStack(spacing: 12) {
                        connectivityGrid
                            .frame(maxWidth: .infinity)
                            .frame(height: 152)

                        HStack(spacing: 12) {
                            verticalControlBar(
                                icon: "sun.max.fill",
                                value: Binding(get: { s.brightness }, set: { s.setBrightness($0) }),
                                range: 0.05...1.0
                            )
                            verticalControlBar(
                                icon: s.volume <= 0.01 ? "speaker.slash.fill" : "speaker.wave.2.fill",
                                value: Binding(get: { s.volume }, set: { s.setVolume($0) }),
                                range: 0.0...1.0
                            )
                        }
                        .frame(maxWidth: .infinity)
                        .frame(height: 152)
                    }

                    // Tuiles système circulaires (Lampe, Mode sombre, Concentration, Rotation)
                    if !secondaryTiles.isEmpty {
                        LazyVGrid(
                            columns: Array(repeating: GridItem(.flexible(), spacing: 12), count: 4),
                            spacing: 12
                        ) {
                            ForEach(secondaryTiles) { tile in
                                circleTileButton(tile)
                            }
                        }
                    }

                    // Raccourcis d'apps façon iOS (Calculatrice, Caméra, Minuteur, Réglages)
                    HStack(spacing: 12) {
                        quickCircleApp(icon: "function", title: s.t("Calc.", "Calc.")) {
                            s.showCC = false
                            s.openApp("calculator")
                        }
                        quickCircleApp(icon: "camera.fill", title: s.t("Caméra", "Camera")) {
                            s.showCC = false
                            s.openApp("camera")
                        }
                        quickCircleApp(icon: "timer", title: s.t("Minuteur", "Timer")) {
                            s.showCC = false
                            s.openApp("clock")
                        }
                        quickCircleApp(icon: "gearshape.fill", title: s.t("Réglages", "Settings")) {
                            s.showCC = false
                            s.openApp("settings")
                        }
                    }
                }

                // Barre inférieure (applis actives & Verrouiller)
                HStack(spacing: 10) {
                    Button {
                        s.showCC = false
                        s.openPano()
                    } label: {
                        HStack(spacing: 6) {
                            Circle().fill(s.accentColor).frame(width: 8, height: 8)
                            Text("\(s.recentApps.count) \(s.t("active(s)", "active"))")
                                .font(.caption.weight(.semibold))
                        }
                        .padding(.horizontal, 14)
                        .frame(height: 40)
                        .background(Color.primary.opacity(0.09), in: Capsule())
                    }
                    .buttonStyle(.plain)

                    Spacer()

                    Button {
                        XOSHaptics.medium()
                        s.lock()
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: "lock.fill")
                                .font(.caption.weight(.semibold))
                            Text(s.t("Verrouiller", "Lock"))
                                .font(.caption.weight(.semibold))
                        }
                        .foregroundStyle(.white)
                        .padding(.horizontal, 16)
                        .frame(height: 40)
                        .background(s.accentColor, in: Capsule())
                    }
                    .buttonStyle(.plain)
                }
                .padding(.top, 2)

                // Poignée discrète
                Capsule()
                    .fill(Color.primary.opacity(0.28))
                    .frame(width: 42, height: 4)
                    .padding(.top, 2)
            }
            .padding(.top, 46)
            .padding(.horizontal, 18)
            .padding(.bottom, 16)
            .frame(maxWidth: .infinity)
            .xosCard(isDark: s.isDark, accent: s.accentColor, corner: 34, sharp: 6, glowIntensity: 0.9)
            .ignoresSafeArea(edges: .top)
        }
    }

    // MARK: - Bloc Connectivité 2×2 façon iOS
    private var connectivityGrid: some View {
        let cols = [
            GridItem(.flexible(), spacing: 10),
            GridItem(.flexible(), spacing: 10)
        ]
        return LazyVGrid(columns: cols, spacing: 10) {
            ForEach(connectivityTiles) { tile in
                let active = isTileActive(tile)
                Button {
                    XOSHaptics.select()
                    withAnimation(.spring(response: 0.25, dampingFraction: 0.78)) {
                        toggleTileState(tile)
                    }
                } label: {
                    Image(systemName: tileIcon(tile))
                        .font(.system(size: 19, weight: .semibold))
                        .foregroundStyle(active ? .white : .primary.opacity(0.85))
                        .frame(width: 54, height: 54)
                        .background(
                            active ? s.accentColor : Color.primary.opacity(0.11),
                            in: Circle()
                        )
                        .overlay(
                            Circle().stroke(
                                active ? Color.white.opacity(0.32) : Color.primary.opacity(0.1),
                                lineWidth: 1
                            )
                        )
                }
                .buttonStyle(.plain)
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.primary.opacity(0.08), in: RoundedRectangle(cornerRadius: 24, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .stroke(Color.primary.opacity(0.1), lineWidth: 1)
        )
    }

    // MARK: - Liste d'édition des tuiles
    private var editTilesList: some View {
        VStack(spacing: 8) {
            ForEach(XOSCCTile.allCases) { tile in
                let enabled = s.enabledCCTiles.contains(tile)
                let canMoveUp = (s.enabledCCTiles.firstIndex(of: tile) ?? 0) > 0
                HStack(spacing: 10) {
                    Image(systemName: tileIcon(tile))
                        .font(.subheadline)
                        .foregroundStyle(enabled ? s.accentColor : .primary.opacity(0.45))
                        .frame(width: 26)
                    Text(tileTitle(tile))
                        .font(.subheadline.weight(.medium))
                    Spacer()
                    if enabled && canMoveUp {
                        Button {
                            withAnimation(.easeInOut(duration: 0.2)) {
                                s.moveCCTileUp(tile)
                            }
                        } label: {
                            Image(systemName: "arrow.up")
                                .font(.caption.weight(.bold))
                                .frame(width: 28, height: 28)
                                .background(Color.primary.opacity(0.1), in: Circle())
                        }
                        .buttonStyle(.plain)
                    }
                    if enabled && (s.enabledCCTiles.firstIndex(of: tile) ?? 999) < s.enabledCCTiles.count - 1 {
                        Button {
                            withAnimation(.easeInOut(duration: 0.2)) {
                                s.moveCCTileDown(tile)
                            }
                        } label: {
                            Image(systemName: "arrow.down")
                                .font(.caption.weight(.bold))
                                .frame(width: 28, height: 28)
                                .background(Color.primary.opacity(0.1), in: Circle())
                        }
                        .buttonStyle(.plain)
                    }
                    Button {
                        withAnimation(.easeInOut(duration: 0.2)) {
                            s.toggleCCTileEnabled(tile)
                        }
                    } label: {
                        Image(systemName: enabled ? "checkmark.circle.fill" : "circle")
                            .font(.title3)
                            .foregroundStyle(enabled ? s.accentColor : .primary.opacity(0.35))
                    }
                    .buttonStyle(.plain)
                }
                .padding(.horizontal, 12)
                .frame(height: 44)
                .background(Color.primary.opacity(0.06), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            }
        }
    }

    // MARK: - Curseurs épais verticaux façon iOS (Luminosité & Volume)
    private func verticalControlBar(icon: String, value: Binding<Double>, range: ClosedRange<Double>) -> some View {
        let span = max(0.01, range.upperBound - range.lowerBound)
        let norm = min(1.0, max(0.0, (value.wrappedValue - range.lowerBound) / span))
        let pct = Int((value.wrappedValue * 100).rounded())

        return GeometryReader { geo in
            ZStack(alignment: .bottom) {
                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .fill(Color.primary.opacity(0.1))

                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .fill(Color.white.opacity(s.isDark ? 0.94 : 0.98))
                    .frame(height: max(22, geo.size.height * CGFloat(norm)))

                VStack(spacing: 4) {
                    Spacer()
                    Image(systemName: icon)
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundStyle(norm > 0.32 ? Color.black.opacity(0.75) : s.accentColor)
                    Text("\(pct)%")
                        .font(.caption2.weight(.bold))
                        .monospacedDigit()
                        .foregroundStyle(norm > 0.20 ? Color.black.opacity(0.72) : .primary)
                }
                .padding(.bottom, 12)
            }
            .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .stroke(Color.primary.opacity(0.1), lineWidth: 1)
            )
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { v in
                        let progress = 1.0 - min(1.0, max(0.0, v.location.y / max(1, geo.size.height)))
                        value.wrappedValue = range.lowerBound + Double(progress) * span
                    }
            )
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private func circleTileButton(_ tile: XOSCCTile) -> some View {
        let active = isTileActive(tile)
        return Button {
            XOSHaptics.select()
            withAnimation(.spring(response: 0.25, dampingFraction: 0.78)) {
                toggleTileState(tile)
            }
        } label: {
            VStack(spacing: 6) {
                Image(systemName: tileIcon(tile))
                    .font(.system(size: 19, weight: .semibold))
                    .foregroundStyle(active ? .white : .primary.opacity(0.86))
                    .frame(width: 58, height: 58)
                    .background(
                        active ? s.accentColor : Color.primary.opacity(0.09),
                        in: Circle()
                    )
                    .overlay(
                        Circle().stroke(
                            active ? Color.white.opacity(0.32) : Color.primary.opacity(0.1),
                            lineWidth: 1
                        )
                    )
                Text(tileTitle(tile))
                    .font(.caption2.weight(.medium))
                    .lineLimit(1)
                    .minimumScaleFactor(0.82)
                    .opacity(0.8)
            }
            .frame(maxWidth: .infinity)
        }
        .buttonStyle(.plain)
    }

    private func quickCircleApp(icon: String, title: String, action: @escaping () -> Void) -> some View {
        Button {
            XOSHaptics.light()
            action()
        } label: {
            VStack(spacing: 6) {
                Image(systemName: icon)
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundStyle(s.accentColor)
                    .frame(width: 58, height: 58)
                    .background(Color.primary.opacity(0.08), in: Circle())
                    .overlay(Circle().stroke(Color.primary.opacity(0.1), lineWidth: 1))
                Text(title)
                    .font(.caption2.weight(.medium))
                    .lineLimit(1)
                    .opacity(0.8)
            }
            .frame(maxWidth: .infinity)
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
        case .rotation: return s.rotationLocked ? "lock.rotation" : "lock.rotation.open"
        }
    }

    private func tileTitle(_ tile: XOSCCTile) -> String {
        switch tile {
        case .wifi: return "Wi-Fi"
        case .fiveG: return "5G"
        case .bluetooth: return "Bluetooth"
        case .airplane: return s.t("Avion", "Airplane")
        case .torch: return s.t("Lampe", "Flash")
        case .darkMode: return s.isDark ? s.t("Sombre", "Dark") : s.t("Clair", "Light")
        case .focus: return s.t("Focus", "Focus")
        case .rotation: return s.t("Rotation", "Rotate")
        }
    }
}
