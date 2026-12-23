import SwiftUI

/// Étape 2 de XOS : Écran de verrouillage
/// - Grande horloge centrée en haut (style iOS)
/// - Jour abrégé à gauche (ex: mer.), numéro du jour en bas au centre (ex: 23), mois abrégé à droite (ex: déc.)
/// - Raccourcis personnalisables en bas (par défaut Lampe à gauche, Caméra à droite ; désactivables dans Réglages)
/// - Glisser vers le haut pour déverrouiller ou saisir le code
struct LockView: View {
    @EnvironmentObject var s: XOSState
    @State private var showAuth = false
    @State private var passwordInput = ""
    @State private var authError: String? = nil
    @State private var showCameraOverlay = false
    @State private var unlockDragY: CGFloat = 0

    var body: some View {
        ZStack {
            if !showAuth {
                lockedContent
                    .transition(.opacity)
            } else {
                authContent
                    .transition(.opacity.combined(with: .scale(scale: 0.96)))
            }

            if showCameraOverlay {
                CameraView(onClose: { showCameraOverlay = false }, onOpenPhotos: nil)
                    .transition(.move(edge: .trailing).combined(with: .opacity))
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .contentShape(Rectangle())
        .gesture(
            DragGesture(minimumDistance: 10)
                .onChanged { v in
                    guard !showAuth && !showCameraOverlay else { return }
                    let dy = v.translation.height
                    let dx = v.translation.width
                    if dy < 0 && abs(dy) > abs(dx) * 0.7 {
                        unlockDragY = dy
                    } else if dy >= 0 {
                        unlockDragY = 0
                    }
                }
                .onEnded { v in
                    guard !showAuth && !showCameraOverlay else {
                        unlockDragY = 0
                        return
                    }
                    let dy = v.translation.height
                    let pred = v.predictedEndTranslation.height
                    if dy < -125 || (dy < -40 && pred < -260) {
                        withAnimation(.spring(response: 0.34, dampingFraction: 0.86)) {
                            unlockDragY = 0
                            attemptUnlock()
                        }
                    } else {
                        withAnimation(.spring(response: 0.42, dampingFraction: 0.78)) {
                            unlockDragY = 0
                        }
                    }
                }
        )
        .animation(.spring(response: 0.4, dampingFraction: 0.86), value: showAuth)
        .animation(.spring(response: 0.36, dampingFraction: 0.88), value: showCameraOverlay)
        .onChange(of: s.unlockRequestID) { _ in
            if !showAuth && !showCameraOverlay {
                attemptUnlock()
            }
        }
    }

    private var unlockProgress: CGFloat {
        min(1.0, max(0.0, -unlockDragY / 240.0))
    }

    // MARK: - Écran verrouillé (XOS Parallax Lift continu)
    private var lockedContent: some View {
        let p = unlockProgress
        return VStack(spacing: 0) {
            TimelineView(.everyMinute) { ctx in
                VStack(spacing: 8) {
                    HStack(alignment: .center, spacing: 18) {
                        Text(weekdayShort(ctx.date))
                            .font(.system(size: 18, weight: .medium))
                            .opacity(0.75)
                            .frame(minWidth: 46, alignment: .trailing)

                        Text(timeText(ctx.date))
                            .font(.system(size: 86, weight: .thin, design: .rounded))
                            .tracking(-3)

                        Text(monthShort(ctx.date))
                            .font(.system(size: 18, weight: .medium))
                            .opacity(0.75)
                            .frame(minWidth: 46, alignment: .leading)
                    }

                    Text(dayNumber(ctx.date))
                        .font(.system(size: 22, weight: .semibold, design: .rounded))
                        .foregroundStyle(s.accentColor)
                }
            }
            .padding(.top, 92)
            .offset(y: unlockDragY * 0.52)
            .scaleEffect(1.0 - p * 0.08)
            .opacity(1.0 - Double(p) * 0.62)

            if !s.notifications.isEmpty {
                ScrollView(showsIndicators: false) {
                    XOSNotificationStackList(isLockScreen: true)
                        .padding(.horizontal, 18)
                        .padding(.top, 18)
                        .padding(.bottom, 12)
                }
                .frame(maxHeight: 310)
                .offset(y: unlockDragY * 0.30)
                .opacity(1.0 - Double(p) * 0.72)
            }

            Spacer()

            // Indicateur lumineux discret de progression XOS (visible uniquement pendant le glissement)
            if p > 0.03 {
                Capsule()
                    .fill(s.accentColor)
                    .frame(width: 44 + p * 84, height: 4)
                    .shadow(color: s.accentColor.opacity(0.65), radius: 8)
                    .opacity(Double(min(1.0, p * 1.4)))
                    .padding(.bottom, 12)
            }

            // Raccourcis bas (personnalisables : lampe, caméra ou rien)
            HStack {
                shortcutButton(for: s.leftShortcut)
                Spacer()
                shortcutButton(for: s.rightShortcut)
            }
            .padding(.horizontal, 34)
            .padding(.bottom, 62)
            .opacity(max(0.0, 1.0 - Double(p) * 1.5))
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(
            RadialGradient(
                colors: [
                    s.accentColor.opacity(Double(p) * 0.22),
                    Color.clear
                ],
                center: .bottom,
                startRadius: 20,
                endRadius: 420
            )
            .ignoresSafeArea()
        )
    }

    @ViewBuilder
    private func shortcutButton(for shortcut: XOSLockShortcut) -> some View {
        switch shortcut {
        case .none:
            Color.clear.frame(width: 54, height: 54)
        case .flashlight:
            Button {
                s.torchOn.toggle()
            } label: {
                Image(systemName: s.torchOn ? "flashlight.on.fill" : "flashlight.off.fill")
                    .font(.system(size: 21))
                    .foregroundStyle(s.torchOn ? .white : .primary)
                    .frame(width: 54, height: 54)
                    .background(
                        s.torchOn ? AnyShapeStyle(s.accentColor) : AnyShapeStyle(Color.primary.opacity(0.1)),
                        in: Circle()
                    )
                    .overlay(Circle().stroke(Color.primary.opacity(0.16), lineWidth: 1))
            }
            .buttonStyle(.plain)
        case .camera:
            Button {
                showCameraOverlay = true
            } label: {
                Image(systemName: "camera.fill")
                    .font(.system(size: 20))
                    .foregroundStyle(.primary)
                    .frame(width: 54, height: 54)
                    .background(Color.primary.opacity(0.1), in: Circle())
                    .overlay(Circle().stroke(Color.primary.opacity(0.16), lineWidth: 1))
            }
            .buttonStyle(.plain)
        }
    }

    // MARK: - Authentification (PIN 4 / 6 / Mot de passe)
    @ViewBuilder
    private var authContent: some View {
        VStack(spacing: 18) {
            Spacer()

            if s.lockType == .password {
                VStack(spacing: 18) {
                    Text(s.t("Mot de passe", "Password"))
                        .font(.system(size: 24, weight: .light))

                    SecureField(s.t("Saisis ton mot de passe", "Enter password"), text: $passwordInput)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .padding(16)
                        .background(Color.primary.opacity(0.08), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                        .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).stroke(s.accentColor.opacity(0.5)))
                        .padding(.horizontal, 28)

                    if let authError {
                        Text(authError)
                            .font(.caption)
                            .foregroundStyle(.red)
                    }

                    Button {
                        if s.checkSecret(passwordInput) {
                            passwordInput = ""
                            authError = nil
                            showAuth = false
                            s.unlock()
                        } else {
                            authError = s.t("Mot de passe incorrect", "Incorrect password")
                            passwordInput = ""
                        }
                    } label: {
                        Text(s.t("Déverrouiller", "Unlock"))
                            .font(.headline)
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity)
                            .frame(height: 52)
                            .background(s.accentColor, in: Capsule())
                    }
                    .buttonStyle(.plain)
                    .padding(.horizontal, 28)
                }
            } else {
                let len = s.lockType == .pin6 ? 6 : 4
                PinPadView(
                    length: len,
                    title: s.t("Code", "Passcode"),
                    errorText: authError,
                    accent: s.accentColor
                ) { code in
                    if s.checkSecret(code) {
                        authError = nil
                        showAuth = false
                        s.unlock()
                        return true
                    } else {
                        authError = s.t("Code incorrect", "Incorrect passcode")
                        return false
                    }
                }
            }

            Button(s.t("Annuler", "Cancel")) {
                passwordInput = ""
                authError = nil
                showAuth = false
            }
            .foregroundStyle(s.accentColor)
            .padding(.top, 10)

            Spacer()
        }
        .padding(.bottom, 28)
    }

    private func attemptUnlock() {
        if s.lockType == .none {
            s.unlock()
        } else {
            authError = nil
            showAuth = true
        }
    }

    private func locale() -> Locale {
        Locale(identifier: s.language == .fr ? "fr_FR" : "en_US")
    }

    private func timeText(_ d: Date) -> String {
        let f = DateFormatter()
        f.locale = locale()
        f.dateFormat = "HH:mm"
        return f.string(from: d)
    }

    private func weekdayShort(_ d: Date) -> String {
        let f = DateFormatter()
        f.locale = locale()
        f.dateFormat = "EEE"
        return f.string(from: d).lowercased()
    }

    private func dayNumber(_ d: Date) -> String {
        let f = DateFormatter()
        f.locale = locale()
        f.dateFormat = "d"
        return f.string(from: d)
    }

    private func monthShort(_ d: Date) -> String {
        let f = DateFormatter()
        f.locale = locale()
        f.dateFormat = "MMM"
        return f.string(from: d).lowercased()
    }
}
