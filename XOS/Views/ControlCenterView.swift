import SwiftUI

/// Étape 9 de XOS : Centre de contrôle / Réglages rapides
/// - Glisser depuis le haut pour ouvrir, glisser vers le haut pour fermer
/// - Tuiles pilules personnalisables (activer, masquer, réordonner)
/// - Curseurs épais Luminosité et Volume + raccourcis bas (applis actives, Réglages, Verrouiller)
struct ControlCenterView: View {
    @EnvironmentObject var s: XOSState
    @State private var isEditing = false

    private let cols = [
        GridItem(.flexible(), spacing: 10),
        GridItem(.flexible(), spacing: 10)
    ]

    var body: some View {
        ZStack(alignment: .top) {
            // Voile cliquable pour fermer
            Rectangle()
                .fill(.ultraThinMaterial)
                .opacity(0.65)
                .overlay(Color.black.opacity(s.isDark ? 0.14 : 0.06))
                .ignoresSafeArea()
                .onTapGesture {
                    withAnimation(.spring(response: 0.36, dampingFraction: 0.88)) {
                        s.showCC = false
                    }
                }

            VStack(spacing: 14) {
                // En-tête
                HStack {
                    Text(s.t("Contrôle", "Control"))
                        .font(.subheadline.weight(.semibold))
                        .opacity(0.8)

                    Spacer()

                    Button {
                        withAnimation(.spring(response: 0.32, dampingFraction: 0.85)) {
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

                // Curseurs épais verticaux façon iOS (Luminosité & Volume)
                if !isEditing {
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
                }

                // Tuiles actives (ou mode édition complet)
                if isEditing {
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
                } else {
                    LazyVGrid(columns: cols, spacing: 10) {
                        ForEach(s.enabledCCTiles) { tile in
                            tileButton(tile)
                        }
                    }
                }

                // Raccourcis rapides (Calculatrice, Appareil photo, Minuteur)
                if !isEditing {
                    HStack(spacing: 10) {
                        quickAppButton(icon: "function", title: s.t("Calc.", "Calc.")) {
                            s.showCC = false
                            s.openApp("calculator")
                        }
                        quickAppButton(icon: "camera.fill", title: s.t("Caméra", "Camera")) {
                            s.showCC = false
                            s.openApp("camera")
                        }
                        quickAppButton(icon: "timer", title: s.t("Minuteur", "Timer")) {
                            s.showCC = false
                            s.openApp("clock")
                        }
                    }
                }

                // Barre inférieure (applis actives, Réglages, Verrouiller)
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
                        s.showCC = false
                        s.openApp("settings")
                    } label: {
                        Image(systemName: "gearshape.fill")
                            .font(.subheadline)
                            .frame(width: 40, height: 40)
                            .background(Color.primary.opacity(0.09), in: Circle())
                    }
                    .buttonStyle(.plain)

                    Button {
                        s.lock()
                    } label: {
                        Image(systemName: "lock.fill")
                            .font(.subheadline)
                            .foregroundStyle(.white)
                            .frame(width: 40, height: 40)
                            .background(s.accentColor, in: Circle())
                    }
                    .buttonStyle(.plain)
                }
                .padding(.top, 2)

                // Poignée discrète
                Capsule()
                    .fill(Color.primary.opacity(0.28))
                    .frame(width: 42, height: 4)
                    .padding(.top, 4)
            }
            .padding(.top, 56)
            .padding(.horizontal, 18)
            .padding(.bottom, 16)
            .frame(maxWidth: .infinity)
            .xosCard(isDark: s.isDark, accent: s.accentColor, corner: 36, sharp: 6, glowIntensity: 0.9)

            .ignoresSafeArea(edges: .top)
        }
    }

    private func sliderPill(icon: String, value: Binding<Double>, range: ClosedRange<Double>) -> some View {
        let pct = Int((value.wrappedValue * 100).rounded())
        return HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(s.accentColor)
                .frame(width: 22)
            Slider(value: value, in: range)
                .tint(s.accentColor)
            Text("\(pct)%")
                .font(.caption.weight(.semibold))
                .monospacedDigit()
                .frame(width: 38, alignment: .trailing)
                .opacity(0.85)
        }
        .padding(.horizontal, 14)
        .frame(height: 44)
        .background(Color.primary.opacity(0.08), in: Capsule())
    }

    private func verticalControlBar(icon: String, value: Binding<Double>, range: ClosedRange<Double>) -> some View {
        let span = max(0.01, range.upperBound - range.lowerBound)
        let norm = min(1.0, max(0.0, (value.wrappedValue - range.lowerBound) / span))
        let pct = Int((value.wrappedValue * 100).rounded())

        return GeometryReader { geo in
            ZStack(alignment: .bottom) {
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .fill(Color.primary.opacity(0.1))

                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .fill(Color.white.opacity(s.isDark ? 0.92 : 0.98))
                    .frame(height: max(22, geo.size.height * CGFloat(norm)))

                VStack(spacing: 4) {
                    Spacer()
                    Image(systemName: icon)
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundStyle(norm > 0.35 ? Color.black.opacity(0.75) : s.accentColor)
                    Text("\(pct)%")
                        .font(.caption2.weight(.bold))
                        .monospacedDigit()
                        .foregroundStyle(norm > 0.22 ? Color.black.opacity(0.72) : .primary)
                }
                .padding(.bottom, 12)
            }
            .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { v in
                        let progress = 1.0 - min(1.0, max(0.0, v.location.y / max(1, geo.size.height)))
                        value.wrappedValue = range.lowerBound + Double(progress) * span
                    }
            )
        }
        .frame(height: 126)
    }

    private func quickAppButton(icon: String, title: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 4) {
                Image(systemName: icon)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(s.accentColor)
                Text(title)
                    .font(.caption2.weight(.medium))
            }
            .frame(maxWidth: .infinity)
            .frame(height: 52)
            .background(Color.primary.opacity(0.08), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        }
        .buttonStyle(.plain)
    }

    private func tileButton(_ tile: XOSCCTile) -> some View {
        let active = isTileActive(tile)
        return Button {
            XOSHaptics.select()
            toggleTileState(tile)
        } label: {
            HStack(spacing: 10) {
                Image(systemName: tileIcon(tile))
                    .font(.system(size: 16, weight: .semibold))
                Text(tileTitle(tile))
                    .font(.system(size: 13, weight: .semibold))
                    .lineLimit(1)
                Spacer()
            }
            .padding(.horizontal, 14)
            .frame(height: 52)
            .foregroundStyle(active ? .white : .primary.opacity(0.86))
            .background(
                active ? s.accentColor : Color.primary.opacity(0.09),
                in: RoundedRectangle(cornerRadius: 22, style: .continuous)
            )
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
        case .wifi: return "wifi"
        case .fiveG: return "antenna.radiowaves.left.and.right"
        case .bluetooth: return "dot.radiowaves.left.and.right"
        case .airplane: return "airplane"
        case .torch: return s.torchOn ? "flashlight.on.fill" : "flashlight.off.fill"
        case .darkMode: return s.isDark ? "moon.fill" : "sun.max.fill"
        case .focus: return "moon.stars.fill"
        case .rotation: return "lock.rotation"
        }
    }

    private func tileTitle(_ tile: XOSCCTile) -> String {
        switch tile {
        case .wifi: return "Wi-Fi"
        case .fiveG: return s.fiveGOn && !s.airplaneOn ? "5G" : "4G"
        case .bluetooth: return "Bluetooth"
        case .airplane: return s.t("Avion", "Airplane")
        case .torch: return s.t("Lampe", "Torch")
        case .darkMode: return s.isDark ? s.t("Sombre", "Dark") : s.t("Clair", "Light")
        case .focus: return "Focus"
        case .rotation: return s.t("Rotation", "Rotation")
        }
    }
}
