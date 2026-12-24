import SwiftUI
import LocalAuthentication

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
    @State private var isBiometricRunning = false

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
        .persistentSystemOverlays(.hidden)
        .animation(.spring(response: 0.4, dampingFraction: 0.86), value: showAuth)
        .animation(.spring(response: 0.36, dampingFraction: 0.88), value: showCameraOverlay)
        .onChange(of: s.unlockRequestID) { _ in
            if !showAuth && !showCameraOverlay {
                attemptUnlock()
            }
        }
    }

    // MARK: - Écran verrouillé (déverrouillage uniquement via le Coin X _|)
    private var lockedContent: some View {
        ZStack(alignment: .bottomTrailing) {
            VStack(spacing: 0) {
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

                Spacer()

                if !s.notifications.isEmpty {
                    ScrollView(showsIndicators: false) {
                        XOSNotificationStackList(isLockScreen: true)
                            .padding(.horizontal, 18)
                            .padding(.top, 6)
                            .padding(.bottom, 12)
                    }
                    .frame(maxHeight: 280)
                }

                // Raccourcis bas (personnalisables : lampe, caméra ou rien)
                HStack {
                    shortcutButton(for: s.leftShortcut)
                    Spacer()
                    shortcutButton(for: s.rightShortcut)
                }
                .padding(.horizontal, 34)
                .padding(.bottom, 62)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)

            // Message d'aide affiché la première fois à côté du Coin X
            if !s.hasSeenCornerUnlockHint {
                HStack(spacing: 6) {
                    Text(s.t("Glisse vers le haut pour déverrouiller", "Swipe up to unlock"))
                        .font(.caption.weight(.medium))
                        .foregroundStyle(.white.opacity(0.92))
                    Image(systemName: "arrow.up")
                        .font(.caption2.weight(.bold))
                        .foregroundStyle(s.accentColor)
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 7)
                .xosCard(isDark: true, accent: s.accentColor, corner: 14, sharp: 4, glowIntensity: 0.85)
                .padding(.trailing, 54)
                .padding(.bottom, 14)
                .allowsHitTesting(false)
                .transition(.opacity.combined(with: .move(edge: .trailing)))
            }
        }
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

            if s.faceIDEnabled && XOSBiometrics.availableType() != .none {
                let bioType = XOSBiometrics.availableType()
                Button {
                    triggerBiometrics()
                } label: {
                    HStack(spacing: 8) {
                        Image(systemName: bioType == .faceID ? "faceid" : "touchid")
                            .font(.subheadline.weight(.semibold))
                        Text(bioType == .faceID ? "Face ID" : "Touch ID")
                            .font(.subheadline.weight(.semibold))
                    }
                    .foregroundStyle(.white)
                    .padding(.horizontal, 22)
                    .frame(height: 44)
                    .background(s.accentColor.opacity(0.88), in: Capsule())
                }
                .buttonStyle(.plain)
                .padding(.top, 4)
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
            // Déclenche Face ID automatiquement dès l'ouverture de l'écran de code (comme sur iOS)
            if s.faceIDEnabled && XOSBiometrics.availableType() != .none {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.12) {
                    guard showAuth else { return }
                    triggerBiometrics()
                }
            }
        }
    }

    private func triggerBiometrics() {
        guard !isBiometricRunning, s.faceIDEnabled, XOSBiometrics.availableType() != .none else { return }
        isBiometricRunning = true
        XOSBiometrics.authenticate(reason: s.t("Déverrouiller XOS", "Unlock XOS")) { ok in
            isBiometricRunning = false
            if ok {
                passwordInput = ""
                authError = nil
                showAuth = false
                s.unlock()
            }
        }
    }

    private var localeID: String {
        s.language == .fr ? "fr_FR" : "en_US"
    }

    private func timeText(_ d: Date) -> String {
        XOSFormatters.string(d, format: "HH:mm", localeID: localeID)
    }

    private func weekdayShort(_ d: Date) -> String {
        XOSFormatters.string(d, format: "EEE", localeID: localeID).lowercased()
    }

    private func dayNumber(_ d: Date) -> String {
        XOSFormatters.string(d, format: "d", localeID: localeID)
    }

    private func monthShort(_ d: Date) -> String {
        XOSFormatters.string(d, format: "MMM", localeID: localeID).lowercased()
    }
}
