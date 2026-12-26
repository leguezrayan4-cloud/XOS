import SwiftUI
import LocalAuthentication

/// Étape 2 de XOS : Écran de verrouillage (structure iOS + verre fumé XOS)
/// - Cadenas animé, date complète au-dessus et grande horloge centrée façon iOS
/// - Raccourcis bas en verre fumé (Lampe, Caméra ou rien, personnalisables dans Réglages)
/// - Glisser vers le haut OU Coin X pour déverrouiller avec retour haptique
struct LockView: View {
    @EnvironmentObject var s: XOSState
    @State private var showAuth = false
    @State private var passwordInput = ""
    @State private var authError: String? = nil
    @State private var showCameraOverlay = false
    @State private var unlockDragY: CGFloat = 0
    @State private var isBiometricRunning = false
    @State private var lockIconUnlocked = false
    @State private var barIsActive = false
    @State private var barIdleWork: DispatchWorkItem? = nil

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
        .animation(.spring(response: 0.36, dampingFraction: 0.88), value: showAuth)
        .animation(.spring(response: 0.34, dampingFraction: 0.88), value: showCameraOverlay)
        .onChange(of: s.unlockRequestID) { _ in
            if !showAuth && !showCameraOverlay {
                attemptUnlock()
            }
        }
    }

    // MARK: - Écran verrouillé (style iOS + verre fumé XOS)
    private var lockedContent: some View {
        let dragProgress = min(1.0, max(0.0, Double(-unlockDragY) / 180.0))

        return ZStack(alignment: .bottomTrailing) {
            VStack(spacing: 0) {
                // Cadenas animé façon iOS
                Image(systemName: lockIconUnlocked ? "lock.open.fill" : "lock.fill")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(lockIconUnlocked ? s.accentColor : .white.opacity(0.92))
                    .frame(width: 30, height: 30)
                    .padding(.top, 54)
                    .scaleEffect(lockIconUnlocked ? 1.15 : 1.0)
                    .animation(.spring(response: 0.28, dampingFraction: 0.72), value: lockIconUnlocked)

                TimelineView(.everyMinute) { ctx in
                    VStack(spacing: 2) {
                        Text(fullDateText(ctx.date))
                            .font(.system(size: 20, weight: .semibold, design: .rounded))
                            .foregroundStyle(.white.opacity(0.94))
                            .shadow(color: .black.opacity(0.28), radius: 6, y: 2)

                        Text(timeText(ctx.date))
                            .font(.system(size: 90, weight: .bold, design: .rounded))
                            .monospacedDigit()
                            .tracking(-2)
                            .foregroundStyle(.white)
                            .shadow(color: .black.opacity(0.26), radius: 12, y: 4)
                    }
                    .padding(.top, 8)
                }

                Spacer()

                if !s.notifications.isEmpty {
                    ScrollView(showsIndicators: false) {
                        XOSNotificationStackList(isLockScreen: true)
                            .padding(.horizontal, 18)
                            .padding(.top, 6)
                            .padding(.bottom, 14)
                    }
                    .frame(maxHeight: 300)
                }

                // Raccourcis bas (verre fumé XOS)
                HStack {
                    shortcutButton(for: s.leftShortcut)
                    Spacer()
                    shortcutButton(for: s.rightShortcut)
                }
                .padding(.horizontal, 42)
                .padding(.bottom, 42)


            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .offset(y: min(0, unlockDragY * 0.48))
            .scaleEffect(1.0 - dragProgress * 0.04)
            .opacity(1.0 - dragProgress * 0.25)
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 12)
                    .onChanged { v in
                        wakeLockBar()
                        guard v.translation.height < 0 else {
                            unlockDragY = 0
                            return
                        }
                        unlockDragY = max(-76, v.translation.height * 0.65)
                    }
                    .onEnded { v in
                        let shouldUnlock = v.translation.height < -90 || v.predictedEndTranslation.height < -200
                        if shouldUnlock {
                            XOSHaptics.medium()
                            withAnimation(.spring(response: 0.26, dampingFraction: 0.88)) {
                                unlockDragY = 0
                            }
                            attemptUnlock()
                        } else {
                            withAnimation(.spring(response: 0.34, dampingFraction: 0.82)) {
                                unlockDragY = 0
                            }
                        }
                    }
            )

            // Barre inférieure vivante et bornée dans sa zone (ne dépasse jamais la limite)
            VStack {
                Spacer()
                ZStack {
                    RoundedRectangle(cornerRadius: 4, style: .continuous)
                        .fill(Color.white.opacity(barIsActive ? 0.92 : 0.34))
                        .frame(width: barIsActive ? 144 : 112, height: 5)
                        .shadow(color: s.accentColor.opacity(barIsActive ? 0.55 : 0.0), radius: 8)
                        .offset(y: max(-22, unlockDragY * 0.28))
                }
                .frame(maxWidth: .infinity)
                .frame(height: 34, alignment: .bottom)
                .padding(.bottom, 10)
            }
            .allowsHitTesting(false)
            .animation(.spring(response: 0.28, dampingFraction: 0.84), value: barIsActive)
            .animation(.interactiveSpring(response: 0.18, dampingFraction: 0.86), value: unlockDragY)
            .onAppear {
                wakeLockBar()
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
                XOSHaptics.medium()
                withAnimation(.spring(response: 0.28, dampingFraction: 0.78)) {
                    s.torchOn.toggle()
                }
            } label: {
                Image(systemName: s.torchOn ? "flashlight.on.fill" : "flashlight.off.fill")
                    .font(.system(size: 21, weight: .medium))
                    .foregroundStyle(s.torchOn ? .white : .white.opacity(0.92))
                    .frame(width: 54, height: 54)
                    .background(
                        s.torchOn
                            ? AnyShapeStyle(s.accentColor)
                            : AnyShapeStyle(Color.black.opacity(0.38)),
                        in: Circle()
                    )
                    .overlay(
                        Circle().stroke(
                            s.torchOn ? Color.white.opacity(0.45) : Color.white.opacity(0.22),
                            lineWidth: 1
                        )
                    )
                    .shadow(color: .black.opacity(0.25), radius: 8, y: 3)
            }
            .buttonStyle(.plain)
        case .camera:
            Button {
                XOSHaptics.medium()
                showCameraOverlay = true
            } label: {
                Image(systemName: "camera.fill")
                    .font(.system(size: 20, weight: .medium))
                    .foregroundStyle(.white.opacity(0.92))
                    .frame(width: 54, height: 54)
                    .background(Color.black.opacity(0.38), in: Circle())
                    .overlay(Circle().stroke(Color.white.opacity(0.22), lineWidth: 1))
                    .shadow(color: .black.opacity(0.25), radius: 8, y: 3)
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

                    XOSTextField(id: "lock_password", placeholder: s.t("Saisis ton mot de passe", "Enter password"), text: $passwordInput, isSecure: true)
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
                            finishUnlock()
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
                        finishUnlock()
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

    private func wakeLockBar() {
        barIsActive = true
        barIdleWork?.cancel()
        let work = DispatchWorkItem {
            barIsActive = false
        }
        barIdleWork = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.8, execute: work)
    }

    private func attemptUnlock() {
        if s.lockType == .none {
            finishUnlock()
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

    private func finishUnlock() {
        lockIconUnlocked = true
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.12) {
            s.unlock()
            lockIconUnlocked = false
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
                finishUnlock()
            }
        }
    }

    private var localeID: String {
        s.language == .fr ? "fr_FR" : "en_US"
    }

    private func timeText(_ d: Date) -> String {
        XOSFormatters.string(d, format: "HH:mm", localeID: localeID)
    }

    private func fullDateText(_ d: Date) -> String {
        let fmt = s.language == .fr ? "EEEE d MMMM" : "EEEE, MMMM d"
        let raw = XOSFormatters.string(d, format: fmt, localeID: localeID)
        return raw.prefix(1).uppercased() + raw.dropFirst()
    }
}
