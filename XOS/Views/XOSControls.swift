import SwiftUI

/// Styles de contrôles propres à XOS (sans aucun composant natif iOS)
enum XOSControlStyle: String, CaseIterable, Identifiable {
    case smokedGlass = "smokedGlass"       // A — Verre fumé asymétrique + curseur losange
    case segmentedBlock = "segmentedBlock" // C — Double bloc plat OFF | ON + barre segmentée

    var id: String { rawValue }
}

/// Interrupteur 100 % XOS (Style A : Verre fumé / Style C : Bloc OFF | ON)
struct XOSToggle: View {
    @Binding var isOn: Bool
    var style: XOSControlStyle = .smokedGlass
    var accent: Color = .cyan
    var isDark: Bool = true
    var haptic: Bool = true

    var body: some View {
        Button {
            if haptic { XOSHaptics.light() }
            withAnimation(.spring(response: 0.24, dampingFraction: 0.86)) {
                isOn.toggle()
            }
        } label: {
            Group {
                switch style {
                case .smokedGlass:
                    smokedGlassBody
                case .segmentedBlock:
                    segmentedBlockBody
                }
            }
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(.isButton)
        .accessibilityValue(isOn ? "ON" : "OFF")
    }

    private var smokedGlassBody: some View {
        let shape = XOSAsymmetricShape(corner: 15, sharp: 4)
        return ZStack(alignment: isOn ? .trailing : .leading) {
            shape
                .fill(
                    isOn
                        ? accent.opacity(isDark ? 0.26 : 0.22)
                        : (isDark ? Color.white.opacity(0.08) : Color.black.opacity(0.08))
                )
                .overlay(
                    shape.stroke(
                        isOn
                            ? accent.opacity(0.75)
                            : (isDark ? Color.white.opacity(0.18) : Color.black.opacity(0.14)),
                        lineWidth: 1.1
                    )
                )
            RoundedRectangle(cornerRadius: 4, style: .continuous)
                .fill(
                    isOn
                        ? LinearGradient(
                            colors: [Color.white.opacity(0.95), accent],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                        : LinearGradient(
                            colors: [
                                (isDark ? Color.white.opacity(0.55) : Color.black.opacity(0.45)),
                                (isDark ? Color.white.opacity(0.30) : Color.black.opacity(0.28))
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                )
                .frame(width: 15, height: 15)
                .rotationEffect(.degrees(45))
                .shadow(color: isOn ? accent.opacity(0.70) : .clear, radius: isOn ? 7 : 0)
                .padding(.horizontal, 9)
        }
        .frame(width: 58, height: 30)
    }

    private var segmentedBlockBody: some View {
        HStack(spacing: 2) {
            Text("OFF")
                .font(.system(size: 10, weight: .bold, design: .rounded))
                .foregroundStyle(!isOn ? (isDark ? .white : .black) : (isDark ? .white.opacity(0.40) : .black.opacity(0.35)))
                .frame(width: 34, height: 24)
                .background(
                    RoundedRectangle(cornerRadius: 5, style: .continuous)
                        .fill(!isOn ? (isDark ? Color.white.opacity(0.18) : Color.black.opacity(0.14)) : Color.clear)
                )
            Text("ON")
                .font(.system(size: 10, weight: .bold, design: .rounded))
                .foregroundStyle(isOn ? Color.black.opacity(0.88) : (isDark ? .white.opacity(0.40) : .black.opacity(0.35)))
                .frame(width: 34, height: 24)
                .background(
                    RoundedRectangle(cornerRadius: 5, style: .continuous)
                        .fill(isOn ? accent : Color.clear)
                )
        }
        .padding(3)
        .background(
            RoundedRectangle(cornerRadius: 7, style: .continuous)
                .fill(isDark ? Color.white.opacity(0.06) : Color.black.opacity(0.06))
                .overlay(
                    RoundedRectangle(cornerRadius: 7, style: .continuous)
                        .stroke(isDark ? Color.white.opacity(0.14) : Color.black.opacity(0.12), lineWidth: 1)
                )
        )
    }
}

/// Ligne libellé + interrupteur XOS connecté automatiquement au thème et au style choisi
struct XOSToggleRow: View {
    @EnvironmentObject var s: XOSState
    let title: String
    @Binding var isOn: Bool

    var body: some View {
        HStack(spacing: 12) {
            Text(title)
                .font(.subheadline)
                .foregroundStyle(s.isDark ? .white : .black)
            Spacer(minLength: 8)
            XOSToggle(isOn: $isOn, style: s.controlStyle, accent: s.accentColor, isDark: s.isDark)
        }
        .contentShape(Rectangle())
        .onTapGesture {
            XOSHaptics.light()
            withAnimation(.spring(response: 0.24, dampingFraction: 0.86)) {
                isOn.toggle()
            }
        }
    }
}

/// Curseur 100 % XOS (Style A : Verre fumé + diamant / Style C : barre segmentée)
struct XOSSlider: View {
    @Binding var value: Double
    let range: ClosedRange<Double>
    var step: Double? = nil
    var style: XOSControlStyle = .smokedGlass
    var accent: Color = .cyan
    var isDark: Bool = true
    var onEditingChanged: ((Bool) -> Void)? = nil

    private var normalized: Double {
        let span = range.upperBound - range.lowerBound
        guard span > 0 else { return 0 }
        return min(1, max(0, (value - range.lowerBound) / span))
    }

    var body: some View {
        GeometryReader { geo in
            let w = max(1, geo.size.width)
            Group {
                if style == .smokedGlass {
                    let trackShape = XOSAsymmetricShape(corner: 12, sharp: 4)
                    ZStack(alignment: .leading) {
                        trackShape
                            .fill(isDark ? Color.white.opacity(0.08) : Color.black.opacity(0.08))
                            .overlay(
                                trackShape.stroke(isDark ? Color.white.opacity(0.16) : Color.black.opacity(0.12), lineWidth: 1)
                            )
                            .frame(height: 24)

                        Capsule()
                            .fill(
                                LinearGradient(
                                    colors: [accent.opacity(0.55), accent],
                                    startPoint: .leading,
                                    endPoint: .trailing
                                )
                            )
                            .frame(width: max(8, (w - 16) * CGFloat(normalized)), height: 8)
                            .padding(.leading, 8)

                        RoundedRectangle(cornerRadius: 4, style: .continuous)
                            .fill(LinearGradient(colors: [.white, accent], startPoint: .topLeading, endPoint: .bottomTrailing))
                            .frame(width: 14, height: 14)
                            .rotationEffect(.degrees(45))
                            .shadow(color: accent.opacity(0.65), radius: 6)
                            .offset(x: max(2, min(w - 16, (w - 18) * CGFloat(normalized) + 2)))
                    }
                    .frame(height: 28)
                } else {
                    let segments = 10
                    let activeCount = Int((normalized * Double(segments)).rounded())
                    HStack(spacing: 4) {
                        ForEach(0..<segments, id: \.self) { idx in
                            let lit = idx < activeCount
                            RoundedRectangle(cornerRadius: 3, style: .continuous)
                                .fill(lit ? accent : (isDark ? Color.white.opacity(0.10) : Color.black.opacity(0.10)))
                                .frame(height: 16)
                                .shadow(color: lit ? accent.opacity(0.35) : .clear, radius: lit ? 3 : 0)
                        }
                    }
                    .padding(4)
                    .background(
                        RoundedRectangle(cornerRadius: 6, style: .continuous)
                            .fill(isDark ? Color.white.opacity(0.05) : Color.black.opacity(0.05))
                            .overlay(
                                RoundedRectangle(cornerRadius: 6, style: .continuous)
                                    .stroke(isDark ? Color.white.opacity(0.14) : Color.black.opacity(0.12), lineWidth: 1)
                            )
                    )
                    .frame(height: 28)
                }
            }
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { v in
                        onEditingChanged?(true)
                        updateValue(at: v.location.x, width: w)
                    }
                    .onEnded { v in
                        updateValue(at: v.location.x, width: w)
                        onEditingChanged?(false)
                    }
            )
        }
        .frame(height: 28)
    }

    private func updateValue(at x: CGFloat, width: CGFloat) {
        let ratio = min(1, max(0, Double(x / width)))
        var next = range.lowerBound + ratio * (range.upperBound - range.lowerBound)
        if let step, step > 0 {
            next = (next / step).rounded() * step
        }
        value = min(range.upperBound, max(range.lowerBound, next))
    }
}

/// Compteur - / valeur / + 100 % XOS (remplace Stepper)
struct XOSStepper: View {
    @EnvironmentObject var s: XOSState
    @Binding var value: Int
    let range: ClosedRange<Int>

    var body: some View {
        HStack(spacing: 6) {
            Button {
                guard value > range.lowerBound else { return }
                XOSHaptics.light()
                value -= 1
            } label: {
                Image(systemName: "minus")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(value > range.lowerBound ? (s.isDark ? .white : .black) : (s.isDark ? .white.opacity(0.3) : .black.opacity(0.3)))
                    .frame(width: 28, height: 26)
                    .background(buttonBackground)
            }
            .buttonStyle(.plain)

            Text("\(value)")
                .font(.subheadline.weight(.semibold))
                .monospacedDigit()
                .foregroundStyle(s.isDark ? .white : .black)
                .frame(minWidth: 26)

            Button {
                guard value < range.upperBound else { return }
                XOSHaptics.light()
                value += 1
            } label: {
                Image(systemName: "plus")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(value < range.upperBound ? (s.isDark ? .white : .black) : (s.isDark ? .white.opacity(0.3) : .black.opacity(0.3)))
                    .frame(width: 28, height: 26)
                    .background(buttonBackground)
            }
            .buttonStyle(.plain)
        }
    }

    private var buttonBackground: some View {
        Group {
            if s.controlStyle == .smokedGlass {
                XOSAsymmetricShape(corner: 8, sharp: 2)
                    .fill(s.isDark ? Color.white.opacity(0.10) : Color.black.opacity(0.08))
                    .overlay(XOSAsymmetricShape(corner: 8, sharp: 2).stroke(s.accentColor.opacity(0.35), lineWidth: 1))
            } else {
                RoundedRectangle(cornerRadius: 5, style: .continuous)
                    .fill(s.isDark ? Color.white.opacity(0.10) : Color.black.opacity(0.08))
            }
        }
    }
}

/// Sélecteur de couleur 100 % XOS (remplace ColorPicker)
struct XOSColorSwatchPicker: View {
    @EnvironmentObject var s: XOSState
    let title: String
    @Binding var selection: Color
    @State private var expanded: Bool = false

    private let palette: [String] = [
        "#38BDF8", "#0EA5E9", "#2563EB", "#6366F1", "#8B5CF6", "#A855F7",
        "#EC4899", "#F43F5E", "#EF4444", "#F97316", "#F59E0B", "#EAB308",
        "#22C55E", "#10B981", "#14B8A6", "#FFFFFF", "#94A3B8", "#0F172A"
    ]

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Button {
                XOSHaptics.light()
                withAnimation(.spring(response: 0.26, dampingFraction: 0.88)) {
                    expanded.toggle()
                }
            } label: {
                HStack(spacing: 10) {
                    Text(title)
                        .font(.subheadline)
                        .foregroundStyle(s.isDark ? .white : .black)
                    Spacer()
                    RoundedRectangle(cornerRadius: 6, style: .continuous)
                        .fill(selection)
                        .frame(width: 26, height: 22)
                        .overlay(
                            RoundedRectangle(cornerRadius: 6, style: .continuous)
                                .stroke(s.isDark ? Color.white.opacity(0.35) : Color.black.opacity(0.25), lineWidth: 1)
                        )
                    Image(systemName: expanded ? "chevron.up" : "chevron.down")
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(s.isDark ? .white.opacity(0.55) : .black.opacity(0.5))
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            if expanded {
                let cols = Array(repeating: GridItem(.flexible(), spacing: 8), count: 6)
                LazyVGrid(columns: cols, spacing: 8) {
                    ForEach(palette, id: \.self) { hex in
                        let c = Color(hex: hex)
                        let isSelected = selection.toHex().uppercased() == hex.uppercased()
                        Button {
                            XOSHaptics.light()
                            selection = c
                        } label: {
                            Circle()
                                .fill(c)
                                .frame(height: 28)
                                .overlay(
                                    Circle()
                                        .stroke(isSelected ? s.accentColor : (s.isDark ? Color.white.opacity(0.2) : Color.black.opacity(0.18)), lineWidth: isSelected ? 2.5 : 1)
                                )
                                .scaleEffect(isSelected ? 1.08 : 1.0)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.top, 4)
            }
        }
    }
}

/// Sélecteur vertical numérique 100 % XOS (remplace Picker roue et DatePicker)
struct XOSWheelPicker: View {
    @EnvironmentObject var s: XOSState
    let title: String
    let range: ClosedRange<Int>
    @Binding var selection: Int

    var body: some View {
        VStack(spacing: 6) {
            Button {
                XOSHaptics.light()
                let next = selection + 1
                selection = next > range.upperBound ? range.lowerBound : next
            } label: {
                Image(systemName: "chevron.up")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(s.accentColor)
                    .frame(width: 56, height: 28)
                    .background(
                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                            .fill(s.isDark ? Color.white.opacity(0.08) : Color.black.opacity(0.06))
                    )
            }
            .buttonStyle(.plain)

            VStack(spacing: 2) {
                Text(String(format: "%02d", selection))
                    .font(.system(size: 28, weight: .semibold, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(s.isDark ? .white : .black)
                Text(title)
                    .font(.caption2.weight(.medium))
                    .foregroundStyle(s.isDark ? .white.opacity(0.55) : .black.opacity(0.5))
            }
            .frame(width: 64, height: 58)
            .xosCard(isDark: s.isDark, accent: s.accentColor, corner: 14, sharp: 4, glowIntensity: 0.5)

            Button {
                XOSHaptics.light()
                let prev = selection - 1
                selection = prev < range.lowerBound ? range.upperBound : prev
            } label: {
                Image(systemName: "chevron.down")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(s.accentColor)
                    .frame(width: 56, height: 28)
                    .background(
                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                            .fill(s.isDark ? Color.white.opacity(0.08) : Color.black.opacity(0.06))
                    )
            }
            .buttonStyle(.plain)
        }
    }
}

/// Roue de chargement 100 % XOS (remplace ProgressView indéterminé)
struct XOSLoader: View {
    var size: CGFloat = 22
    var color: Color = .cyan
    @State private var rotate: Bool = false

    var body: some View {
        ZStack {
            Circle()
                .stroke(color.opacity(0.20), lineWidth: max(2, size * 0.11))
            Circle()
                .trim(from: 0.08, to: 0.36)
                .stroke(
                    AngularGradient(colors: [color.opacity(0.1), color], center: .center),
                    style: StrokeStyle(lineWidth: max(2, size * 0.11), lineCap: .round)
                )
                .rotationEffect(.degrees(rotate ? 360 : 0))
        }
        .frame(width: size, height: size)
        .onAppear {
            withAnimation(.linear(duration: 0.85).repeatForever(autoreverses: false)) {
                rotate = true
            }
        }
    }
}

/// Barre de progression 100 % XOS (remplace ProgressView(value:))
struct XOSProgressBar: View {
    var value: Double
    var color: Color = .cyan
    var isDark: Bool = true

    var body: some View {
        let clamped = min(1, max(0, value))
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Capsule()
                    .fill(isDark ? Color.white.opacity(0.12) : Color.black.opacity(0.10))
                Capsule()
                    .fill(LinearGradient(colors: [color.opacity(0.65), color], startPoint: .leading, endPoint: .trailing))
                    .frame(width: max(4, geo.size.width * CGFloat(clamped)))
            }
        }
        .frame(height: 6)
    }
}

/// Fenêtre modale centrée 100 % XOS — Style 1 : Carte flottante en verre fumé asymétrique
struct XOSModalOverlay<Content: View>: View {
    @EnvironmentObject var s: XOSState
    @Binding var isPresented: Bool
    var title: String = ""
    var maxHeightRatio: CGFloat = 0.78
    @ViewBuilder let content: () -> Content

    var body: some View {
        if isPresented {
            GeometryReader { geo in
                ZStack {
                    Color.black.opacity(s.isDark ? 0.56 : 0.36)
                        .ignoresSafeArea()
                        .onTapGesture {
                            close()
                        }

                    VStack(spacing: 0) {
                        if !title.isEmpty {
                            HStack {
                                Text(title)
                                    .font(.headline.weight(.semibold))
                                    .foregroundStyle(s.isDark ? .white : .black)
                                Spacer()
                                Button {
                                    close()
                                } label: {
                                    Image(systemName: "xmark")
                                        .font(.caption.weight(.bold))
                                        .foregroundStyle(s.isDark ? .white.opacity(0.85) : .black.opacity(0.75))
                                        .frame(width: 28, height: 28)
                                        .background(Circle().fill(s.isDark ? Color.white.opacity(0.10) : Color.black.opacity(0.08)))
                                }
                                .buttonStyle(.plain)
                            }
                            .padding(.horizontal, 18)
                            .padding(.top, 16)
                            .padding(.bottom, 10)
                            Divider().opacity(0.18)
                        }

                        content()
                            .frame(maxWidth: .infinity)
                    }
                    .frame(maxWidth: min(geo.size.width - 28, 430), maxHeight: geo.size.height * maxHeightRatio)
                    .xosCard(isDark: s.isDark, accent: s.accentColor, corner: 26, sharp: 6, glowIntensity: 0.9)
                    .shadow(color: .black.opacity(0.38), radius: 28, y: 12)
                    .padding(.horizontal, 14)
                    .transition(.scale(scale: 0.92).combined(with: .opacity))
                }
                .frame(width: geo.size.width, height: geo.size.height)
            }
            .zIndex(90)
        }
    }

    private func close() {
        XOSHaptics.light()
        withAnimation(.spring(response: 0.26, dampingFraction: 0.92)) {
            isPresented = false
        }
    }
}

/// Action pour XOSAlertOverlay / XOSDialogOverlay
struct XOSModalAction: Identifiable {
    let id = UUID()
    let title: String
    var isDestructive: Bool = false
    var isPrimary: Bool = false
    let handler: () -> Void
}

/// Alerte / confirmation centrée 100 % XOS — Style 1 : Carte flottante asymétrique
struct XOSDialogOverlay: View {
    @EnvironmentObject var s: XOSState
    @Binding var isPresented: Bool
    let title: String
    var message: String? = nil
    var textFieldPlaceholder: String? = nil
    var textFieldIsSecure: Bool = false
    var textBinding: Binding<String>? = nil
    var actions: [XOSModalAction]
    var cancelTitle: String = "Annuler"

    var body: some View {
        if isPresented {
            ZStack {
                Color.black.opacity(s.isDark ? 0.58 : 0.36)
                    .ignoresSafeArea()
                    .onTapGesture {
                        dismiss()
                    }

                VStack(spacing: 14) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .fill(s.accentColor.opacity(0.18))
                            .frame(width: 40, height: 40)
                        Circle()
                            .fill(s.accentColor)
                            .frame(width: 8, height: 8)
                            .offset(x: 11, y: -11)
                        Image(systemName: "square")
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(s.accentColor)
                    }

                    Text(title)
                        .font(.headline.weight(.semibold))
                        .foregroundStyle(s.isDark ? .white : .black)
                        .multilineTextAlignment(.center)

                    if let message, !message.isEmpty {
                        Text(message)
                            .font(.caption)
                            .foregroundStyle(s.isDark ? .white.opacity(0.68) : .black.opacity(0.62))
                            .multilineTextAlignment(.center)
                    }

                    if let textBinding, let placeholder = textFieldPlaceholder {
                        XOSTextField(
                            id: "dialog-\(title)",
                            placeholder: placeholder,
                            text: textBinding,
                            isSecure: textFieldIsSecure
                        )
                        .padding(.horizontal, 12)
                        .padding(.vertical, 10)
                        .background(
                            XOSAsymmetricShape(corner: 12, sharp: 3)
                                .fill(s.isDark ? Color.white.opacity(0.08) : Color.black.opacity(0.06))
                                .overlay(
                                    XOSAsymmetricShape(corner: 12, sharp: 3)
                                        .stroke(s.accentColor.opacity(0.45), lineWidth: 1)
                                )
                        )
                    }

                    VStack(spacing: 8) {
                        ForEach(actions) { act in
                            Button {
                                XOSHaptics.light()
                                let h = act.handler
                                dismiss()
                                h()
                            } label: {
                                Text(act.title)
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(
                                        act.isDestructive ? .white : (act.isPrimary ? Color.black.opacity(0.9) : (s.isDark ? .white : .black))
                                    )
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 11)
                                    .background(
                                        XOSAsymmetricShape(corner: 12, sharp: 3)
                                            .fill(
                                                act.isDestructive
                                                    ? Color.red.opacity(0.88)
                                                    : (act.isPrimary
                                                        ? s.accentColor
                                                        : (s.isDark ? Color.white.opacity(0.10) : Color.black.opacity(0.08)))
                                            )
                                    )
                            }
                            .buttonStyle(.plain)
                        }

                        Button {
                            dismiss()
                        } label: {
                            Text(cancelTitle)
                                .font(.subheadline.weight(.medium))
                                .foregroundStyle(s.isDark ? .white.opacity(0.75) : .black.opacity(0.7))
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 10)
                                .background(
                                    XOSAsymmetricShape(corner: 12, sharp: 3)
                                        .fill(s.isDark ? Color.white.opacity(0.06) : Color.black.opacity(0.05))
                                )
                        }
                        .buttonStyle(.plain)
                    }
                    .padding(.top, 4)
                }
                .padding(20)
                .frame(maxWidth: 320)
                .xosCard(isDark: s.isDark, accent: s.accentColor, corner: 24, sharp: 6, glowIntensity: 0.95)
                .shadow(color: .black.opacity(0.42), radius: 28, y: 12)
                .transition(.scale(scale: 0.90).combined(with: .opacity))
            }
            .zIndex(95)
        }
    }

    private func dismiss() {
        XOSHaptics.light()
        withAnimation(.spring(response: 0.24, dampingFraction: 0.92)) {
            isPresented = false
        }
    }
}

/// Extension pratique pour attacher une modale / alerte centrée XOS sur n'importe quelle vue
extension View {
    func xosModal<Content: View>(
        isPresented: Binding<Bool>,
        title: String = "",
        maxHeightRatio: CGFloat = 0.78,
        @ViewBuilder content: @escaping () -> Content
    ) -> some View {
        ZStack {
            self
            XOSModalOverlay(
                isPresented: isPresented,
                title: title,
                maxHeightRatio: maxHeightRatio,
                content: content
            )
        }
    }

    func xosDialog(
        isPresented: Binding<Bool>,
        title: String,
        message: String? = nil,
        textFieldPlaceholder: String? = nil,
        textFieldIsSecure: Bool = false,
        textBinding: Binding<String>? = nil,
        cancelTitle: String = "Annuler",
        actions: [XOSModalAction]
    ) -> some View {
        ZStack {
            self
            XOSDialogOverlay(
                isPresented: isPresented,
                title: title,
                message: message,
                textFieldPlaceholder: textFieldPlaceholder,
                textFieldIsSecure: textFieldIsSecure,
                textBinding: textBinding,
                actions: actions,
                cancelTitle: cancelTitle
            )
        }
    }
}

// MARK: - Animation universelle d'installation XOS (grille de carrés + vague diagonale)
/// Animation officielle d'installation XOS, réutilisable partout dans le système :
/// - Une grille de petits carrés remplit la zone (ex. l'icône d'une app)
/// - Une vague diagonale invisible balaie du haut-gauche vers le bas-droit en illuminant les carrés
/// - Le pourcentage d'avancement reste net et centré au milieu
struct XOSInstallGridView: View {
    let progress: Double
    let accent: Color
    var cornerRadius: CGFloat = 14
    var gridSize: Int = 6
    var showPercentage: Bool = true
    var fontSize: CGFloat = 12

    var body: some View {
        let clamped = min(1.0, max(0.0, progress))
        let pct = Int((clamped * 100).rounded())
        let shape = RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)

        TimelineView(.animation(minimumInterval: 1.0 / 30.0)) { context in
            let t = context.date.timeIntervalSinceReferenceDate
            let maxDiag = Double(max(1, (gridSize - 1) * 2))
            // Position continue de la vague (du coin haut-gauche au coin bas-droit, avec léger dépassement pour boucle fluide)
            let cycle = t.truncatingRemainder(dividingBy: 1.65) / 1.65
            let waveCenter = -1.6 + cycle * (maxDiag + 3.2)

            ZStack {
                shape
                    .fill(Color.black.opacity(0.68))

                GeometryReader { geo in
                    let pad: CGFloat = max(4, min(geo.size.width, geo.size.height) * 0.11)
                    let gap: CGFloat = max(2, min(geo.size.width, geo.size.height) * 0.045)
                    let totalGap = gap * CGFloat(gridSize - 1)
                    let usableW = max(8, geo.size.width - pad * 2 - totalGap)
                    let usableH = max(8, geo.size.height - pad * 2 - totalGap)
                    let cellW = usableW / CGFloat(gridSize)
                    let cellH = usableH / CGFloat(gridSize)

                    VStack(spacing: gap) {
                        ForEach(0..<gridSize, id: \.self) { row in
                            HStack(spacing: gap) {
                                ForEach(0..<gridSize, id: \.self) { col in
                                    let diag = Double(row + col)
                                    let dist = abs(diag - waveCenter)
                                    // Intensité de la vague diagonale (courbe douce autour du front invisible)
                                    let wave = max(0.0, 1.0 - dist / 2.2)
                                    let waveEased = wave * wave
                                    // Progression globale qui allume progressivement davantage de carrés
                                    let cellThreshold = (diag + Double(row % 2) * 0.2) / max(1.0, maxDiag)
                                    let isDone = clamped >= cellThreshold * 0.92
                                    let baseOpacity = isDone ? 0.34 : 0.12
                                    let glowOpacity = min(1.0, baseOpacity + waveEased * 0.88)
                                    let tileColor = waveEased > 0.28 || isDone ? accent : Color.white

                                    RoundedRectangle(cornerRadius: max(1.5, min(cellW, cellH) * 0.26), style: .continuous)
                                        .fill(tileColor.opacity(glowOpacity))
                                        .frame(width: cellW, height: cellH)
                                        .scaleEffect(0.86 + waveEased * 0.16)
                                }
                            }
                        }
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                }

                if showPercentage {
                    Text("\(pct)%")
                        .font(.system(size: fontSize, weight: .bold, design: .rounded))
                        .monospacedDigit()
                        .foregroundStyle(.white)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(
                            Capsule()
                                .fill(Color.black.opacity(0.62))
                                .overlay(
                                    Capsule()
                                        .stroke(accent.opacity(0.45), lineWidth: 0.7)
                                )
                        )
                }
            }
            .clipShape(shape)
            .overlay(
                shape.stroke(accent.opacity(0.35), lineWidth: 0.9)
            )
        }
    }
}

