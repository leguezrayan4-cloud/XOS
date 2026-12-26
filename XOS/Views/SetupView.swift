import SwiftUI

/// Étape 1 de XOS : Menu de démarrage
/// 0. Bienvenue (fixe, style Android Pixel) + glisser vers le haut (style iOS)
/// 1. Langue (Français / English)
/// 2. Apparence (Sombre / Clair + Couleur d'accent)
/// 3. Sécurité (Code 4 chiffres / 6 chiffres / Mot de passe / Configurer plus tard)
struct SetupView: View {
    @EnvironmentObject var s: XOSState

    @State private var step: Int = 0
    @State private var chosenLock: XOSLockType = .pin4
    @State private var isEnteringSecret: Bool = false
    @State private var firstSecret: String? = nil
    @State private var passwordInput: String = ""
    @State private var errorText: String? = nil
    @State private var welcomeDragY: CGFloat = 0
    @State private var welcomePulse: Bool = false
    @State private var pendingLockType: XOSLockType = .none
    @State private var pendingSecret: String? = nil

    var body: some View {
        VStack(spacing: 0) {
            if step > 0 {
                // Barre de progression discrète
                HStack {
                    Button {
                        withAnimation(.spring(response: 0.38, dampingFraction: 0.85)) {
                            if step == 3 && isEnteringSecret {
                                isEnteringSecret = false
                                firstSecret = nil
                                passwordInput = ""
                                errorText = nil
                            } else {
                                step -= 1
                            }
                        }
                    } label: {
                        Image(systemName: "chevron.left")
                            .font(.system(size: 17, weight: .medium))
                            .frame(width: 40, height: 40)
                    }
                    .buttonStyle(.plain)

                    Spacer()

                    HStack(spacing: 6) {
                        ForEach(1...4, id: \.self) { i in
                            Capsule()
                                .fill(i <= step ? s.accentColor : Color.primary.opacity(0.16))
                                .frame(width: i == step ? 22 : 6, height: 6)
                        }
                    }

                    Spacer()
                    Color.clear.frame(width: 40, height: 40)
                }
                .padding(.horizontal, 16)
                .padding(.top, 12)
            }

            switch step {
            case 0: welcomeStep
            case 1: languageStep
            case 2: appearanceStep
            case 3: securityStep
            default: tutorialStep
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    // MARK: - 0. Bienvenue (animation type déverrouillage vers le Setup)
    private var welcomeStep: some View {
        let progress = min(1.0, max(0.0, Double(-welcomeDragY) / 140.0))

        return VStack {
            Spacer()

            VStack(spacing: 12) {
                Text("XOS")
                    .font(.system(size: 13, weight: .bold))
                    .tracking(4)
                    .foregroundStyle(s.accentColor)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 6)
                    .background(
                        XOSAsymmetricShape(corner: 12, sharp: 3)
                            .fill(s.accentColor.opacity(0.14))
                            .overlay(XOSAsymmetricShape(corner: 12, sharp: 3).stroke(s.accentColor.opacity(0.55), lineWidth: 1))
                    )

                Text(s.t("Bienvenue", "Welcome"))
                    .font(.system(size: 48, weight: .light, design: .rounded))
                    .tracking(-1)
                    .foregroundStyle(
                        LinearGradient(
                            colors: [.primary, s.accentColor],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
            }
            .offset(y: welcomeDragY * 0.45)
            .scaleEffect(1.0 - progress * 0.06)
            .opacity(1.0 - progress * 0.45)

            Spacer()

            VStack(spacing: 12) {
                Image(systemName: "chevron.up")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(s.accentColor)
                    .offset(y: welcomePulse ? -6 : 0)

                Text(s.t("Glisse la barre vers le haut", "Swipe the bar up"))
                    .font(.subheadline.weight(.medium))
                    .opacity(0.75)

                // Barre interactive en bas façon déverrouillage
                RoundedRectangle(cornerRadius: 4, style: .continuous)
                    .fill(s.accentColor)
                    .frame(width: 136, height: 5)
                    .shadow(color: s.accentColor.opacity(0.65), radius: 10)
                    .offset(y: max(-28, welcomeDragY * 0.35))
                    .padding(.top, 4)
            }
            .padding(.bottom, 26)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .contentShape(Rectangle())
        .onAppear {
            withAnimation(.easeInOut(duration: 1.1).repeatForever(autoreverses: true)) {
                welcomePulse = true
            }
        }
        .gesture(
            DragGesture(minimumDistance: 10)
                .onChanged { v in
                    if v.translation.height < 0 {
                        welcomeDragY = max(-180, v.translation.height)
                    } else {
                        welcomeDragY = 0
                    }
                }
                .onEnded { v in
                    if v.translation.height < -70 || v.predictedEndTranslation.height < -170 {
                        XOSHaptics.medium()
                        withAnimation(XOSMotion.shared.unlock) {
                            welcomeDragY = 0
                            step = 1
                        }
                    } else {
                        withAnimation(XOSMotion.shared.micro) {
                            welcomeDragY = 0
                        }
                    }
                }
        )
    }

    // MARK: - 1. Langue
    private var languageStep: some View {
        VStack(spacing: 24) {
            Spacer()

            Image(systemName: "globe")
                .font(.system(size: 42, weight: .light))
                .foregroundStyle(s.accentColor)

            Text(s.t("Langue", "Language"))
                .font(.system(size: 32, weight: .light))

            VStack(spacing: 12) {
                ForEach(XOSLanguage.allCases) { lang in
                    Button {
                        withAnimation(.easeInOut(duration: 0.2)) {
                            s.language = lang
                        }
                    } label: {
                        HStack {
                            Text(lang.displayName)
                                .font(.headline.weight(.medium))
                            Spacer()
                            if s.language == lang {
                                Image(systemName: "checkmark.circle.fill")
                                    .font(.title3)
                                    .foregroundStyle(s.accentColor)
                            }
                        }
                        .padding(.horizontal, 20)
                        .frame(height: 58)
                        .background(
                            (s.language == lang ? s.accentColor.opacity(0.14) : Color.primary.opacity(0.06)),
                            in: RoundedRectangle(cornerRadius: 20, style: .continuous)
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 20, style: .continuous)
                                .stroke(s.language == lang ? s.accentColor : Color.primary.opacity(0.08), lineWidth: 1.5)
                        )
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 24)

            Spacer()

            primaryButton(s.t("Continuer", "Continue")) {
                withAnimation(.spring(response: 0.42, dampingFraction: 0.86)) {
                    step = 2
                }
            }
        }
    }

    // MARK: - 2. Apparence
    private var appearanceStep: some View {
        VStack(spacing: 26) {
            Spacer()

            Text(s.t("Apparence", "Appearance"))
                .font(.system(size: 32, weight: .light))

            // Sombre / Clair
            HStack(spacing: 14) {
                themeModeCard(title: s.t("Sombre", "Dark"), icon: "moon.fill", selected: s.isDark) {
                    s.isDark = true
                }
                themeModeCard(title: s.t("Clair", "Light"), icon: "sun.max.fill", selected: !s.isDark) {
                    s.isDark = false
                }
            }
            .padding(.horizontal, 24)

            // Couleur d'accent
            VStack(spacing: 12) {
                Text(s.t("Couleur d’accent", "Accent color"))
                    .font(.subheadline)
                    .opacity(0.6)

                HStack(spacing: 16) {
                    ForEach(xAccents) { item in
                        Button {
                            withAnimation(.easeInOut(duration: 0.2)) {
                                s.accentIndex = item.id
                            }
                        } label: {
                            Circle()
                                .fill(item.color)
                                .frame(width: 44, height: 44)
                                .overlay(
                                    Circle()
                                        .stroke(Color.primary, lineWidth: s.accentIndex == item.id ? 2.5 : 0)
                                        .padding(-4)
                                )
                        }
                        .buttonStyle(.plain)
                    }
                }
            }

            Spacer()

            primaryButton(s.t("Continuer", "Continue")) {
                withAnimation(.spring(response: 0.42, dampingFraction: 0.86)) {
                    step = 3
                }
            }
        }
    }

    // MARK: - 3. Sécurité (type de code + saisie)
    @ViewBuilder
    private var securityStep: some View {
        if !isEnteringSecret {
            VStack(spacing: 22) {
                Spacer()

                Image(systemName: "lock.shield")
                    .font(.system(size: 42, weight: .light))
                    .foregroundStyle(s.accentColor)

                Text(s.t("Verrouillage", "Passcode"))
                    .font(.system(size: 32, weight: .light))

                VStack(spacing: 12) {
                    lockOptionRow(.pin4, title: s.t("Code à 4 chiffres", "4-digit passcode"), icon: "4.circle")
                    lockOptionRow(.pin6, title: s.t("Code à 6 chiffres", "6-digit passcode"), icon: "6.circle")
                    lockOptionRow(.password, title: s.t("Mot de passe", "Password"), icon: "keyboard")
                }
                .padding(.horizontal, 24)

                Spacer()

                VStack(spacing: 12) {
                    Button {
                        firstSecret = nil
                        passwordInput = ""
                        errorText = nil
                        withAnimation(.spring(response: 0.4, dampingFraction: 0.86)) {
                            isEnteringSecret = true
                        }
                    } label: {
                        Text(s.t("Continuer", "Continue"))
                            .font(.headline)
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity)
                            .frame(height: 54)
                            .background(s.accentColor, in: Capsule())
                    }
                    .buttonStyle(.plain)

                    Button {
                        withAnimation(.spring(response: 0.42, dampingFraction: 0.86)) {
                            pendingLockType = .none
                            pendingSecret = nil
                            withAnimation(XOSMotion.shared.unlock) { step = 4 }
                        }
                    } label: {
                        Text(s.t("Configurer plus tard", "Set up later"))
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(s.accentColor)
                            .frame(height: 40)
                    }
                    .buttonStyle(.plain)
                }
                .padding(.horizontal, 24)
                .padding(.bottom, 28)
            }
        } else if chosenLock == .password {
            passwordEntryView
        } else {
            let length = chosenLock == .pin6 ? 6 : 4
            VStack {
                Spacer()
                PinPadView(
                    length: length,
                    title: firstSecret == nil
                        ? s.t("Choisis ton code", "Choose a passcode")
                        : s.t("Confirme ton code", "Confirm passcode"),
                    errorText: errorText,
                    accent: s.accentColor
                ) { entered in
                    handleSecretSubmission(entered)
                }
                .id(firstSecret == nil ? "enter-\(length)" : "confirm-\(length)")
                Spacer()
            }
            .padding(.bottom, 30)
        }
    }

    private var passwordEntryView: some View {
        VStack(spacing: 20) {
            Spacer()

            Text(firstSecret == nil
                 ? s.t("Choisis un mot de passe", "Choose a password")
                 : s.t("Confirme le mot de passe", "Confirm password"))
                .font(.system(size: 24, weight: .light))

            XOSTextField(id: "setup_password", placeholder: s.t("Lettres et chiffres", "Letters and numbers"), text: $passwordInput, isSecure: true)
                .padding(16)
                .background(Color.primary.opacity(0.07), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).stroke(s.accentColor.opacity(0.5)))
                .padding(.horizontal, 24)

            if let err = errorText {
                Text(err)
                    .font(.caption)
                    .foregroundStyle(.red)
            }

            Spacer()

            primaryButton(firstSecret == nil ? s.t("Suivant", "Next") : s.t("Terminer", "Finish")) {
                let value = passwordInput.trimmingCharacters(in: .whitespaces)
                guard value.count >= 4 else {
                    errorText = s.t("Minimum 4 caractères", "At least 4 characters")
                    return
                }
                let ok = handleSecretSubmission(value)
                if ok { passwordInput = "" }
            }
        }
    }

    private func handleSecretSubmission(_ value: String) -> Bool {
        if let first = firstSecret {
            if value == first {
                errorText = nil
                withAnimation(.spring(response: 0.42, dampingFraction: 0.86)) {
                    pendingLockType = chosenLock
                    pendingSecret = first
                    withAnimation(XOSMotion.shared.unlock) { step = 4 }
                }
                return true
            } else {
                firstSecret = nil
                errorText = s.t("Les codes ne correspondent pas", "Passcodes do not match")
                return false
            }
        } else {
            firstSecret = value
            errorText = nil
            return true
        }
    }

    private func lockOptionRow(_ type: XOSLockType, title: String, icon: String) -> some View {
        Button {
            chosenLock = type
        } label: {
            HStack(spacing: 14) {
                Image(systemName: icon)
                    .font(.title3)
                    .foregroundStyle(s.accentColor)
                    .frame(width: 28)
                Text(title)
                    .font(.body.weight(.medium))
                Spacer()
                if chosenLock == type {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundStyle(s.accentColor)
                }
            }
            .padding(.horizontal, 18)
            .frame(height: 58)
            .background(
                (chosenLock == type ? s.accentColor.opacity(0.14) : Color.primary.opacity(0.06)),
                in: RoundedRectangle(cornerRadius: 20, style: .continuous)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .stroke(chosenLock == type ? s.accentColor : Color.primary.opacity(0.08), lineWidth: 1.5)
            )
        }
        .buttonStyle(.plain)
    }

    private func themeModeCard(title: String, icon: String, selected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 12) {
                Image(systemName: icon)
                    .font(.system(size: 28, weight: .light))
                    .foregroundStyle(selected ? s.accentColor : .primary.opacity(0.7))
                Text(title)
                    .font(.subheadline.weight(.medium))
            }
            .frame(maxWidth: .infinity)
            .frame(height: 112)
            .background(
                (selected ? s.accentColor.opacity(0.14) : Color.primary.opacity(0.06)),
                in: RoundedRectangle(cornerRadius: 24, style: .continuous)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .stroke(selected ? s.accentColor : Color.primary.opacity(0.08), lineWidth: 1.5)
            )
        }
        .buttonStyle(.plain)
    }


    // MARK: - 4. Mini-tutoriel des gestes de base XOS
    private var tutorialStep: some View {
        VStack(spacing: 20) {
            Spacer()

            VStack(spacing: 8) {
                Text("XOS BASES")
                    .font(.system(size: 11, weight: .bold))
                    .tracking(2.2)
                    .foregroundStyle(s.accentColor)
                Text(s.t("Prends XOS en main", "Learn XOS gestures"))
                    .font(.system(size: 28, weight: .semibold, design: .rounded))
                    .multilineTextAlignment(.center)
            }

            VStack(spacing: 12) {
                tutorialCard(
                    icon: "arrow.up.to.line",
                    title: s.t("Glisser vers le haut", "Swipe up"),
                    detail: s.t("Déverrouille l’écran ou ouvre X-Panorama pour voir tes apps ouvertes.", "Unlock your screen or open X-Panorama to switch between open apps.")
                )
                tutorialCard(
                    icon: "magnifyingglass",
                    title: s.t("Glisser vers la droite", "Swipe right"),
                    detail: s.t("Ouvre la recherche globale XOS à gauche de l’écran d’accueil.", "Open global XOS Search on the left of your Home screen.")
                )
                tutorialCard(
                    icon: "slider.horizontal.3",
                    title: s.t("Glisser depuis le haut", "Swipe from the top"),
                    detail: s.t("Gauche pour les Notifications, droite pour le Centre de contrôle.", "Left side for Notifications, right side for Control Center.")
                )
            }
            .padding(.horizontal, 22)

            Spacer()

            primaryButton(s.t("Commencer à utiliser XOS", "Start using XOS")) {
                XOSHaptics.success()
                s.hasSeenCornerUnlockHint = true
                s.finishSetup(lockType: pendingLockType, secret: pendingSecret)
            }
        }
    }

    private func tutorialCard(icon: String, title: String, detail: String) -> some View {
        HStack(spacing: 14) {
            ZStack {
                XOSAsymmetricShape(corner: 12, sharp: 3)
                    .fill(s.accentColor.opacity(0.18))
                    .frame(width: 44, height: 44)
                Image(systemName: icon)
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundStyle(s.accentColor)
            }
            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(s.isDark ? Color.white : Color.black)
                Text(detail)
                    .font(.caption)
                    .foregroundStyle(Color.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
        .padding(14)
        .xosCard(isDark: s.isDark, accent: s.accentColor, corner: 20, sharp: 5, glowIntensity: 0.72)
    }

    private func primaryButton(_ title: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.headline)
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .frame(height: 54)
                .background(s.accentColor, in: Capsule())
        }
        .buttonStyle(.plain)
        .padding(.horizontal, 24)
        .padding(.bottom, 34)
    }
}

struct PinPadView: View {
    let length: Int
    let title: String
    let errorText: String?
    let accent: Color
    var onComplete: (String) -> Bool

    @State private var buffer = ""
    @State private var shake: CGFloat = 0

    private let rows: [[String]] = [["1", "2", "3"], ["4", "5", "6"], ["7", "8", "9"], ["", "0", "del"]]

    var body: some View {
        VStack(spacing: 24) {
            Text(title)
                .font(.system(size: 22, weight: .light))

            HStack(spacing: 14) {
                ForEach(0..<length, id: \.self) { i in
                    Circle()
                        .strokeBorder(Color.primary.opacity(0.4), lineWidth: 1.5)
                        .background(Circle().fill(i < buffer.count ? accent : Color.clear))
                        .frame(width: 14, height: 14)
                }
            }
            .offset(x: shake)

            if let errorText {
                Text(errorText)
                    .font(.caption)
                    .foregroundStyle(.red)
            } else {
                Text(" ").font(.caption)
            }

            VStack(spacing: 14) {
                ForEach(rows, id: \.self) { row in
                    HStack(spacing: 18) {
                        ForEach(row, id: \.self) { key in
                            keyView(key)
                        }
                    }
                }
            }
        }
    }

    @ViewBuilder
    private func keyView(_ k: String) -> some View {
        if k.isEmpty {
            Color.clear.frame(width: 76, height: 76)
        } else if k == "del" {
            Button {
                if !buffer.isEmpty { buffer.removeLast() }
            } label: {
                Image(systemName: "delete.left")
                    .font(.system(size: 22))
                    .frame(width: 76, height: 76)
            }
            .buttonStyle(.plain)
        } else {
            Button { press(k) } label: {
                Text(k)
                    .font(.system(size: 30, weight: .light))
                    .frame(width: 76, height: 76)
                    .background(Color.primary.opacity(0.08), in: Circle())
            }
            .buttonStyle(.plain)
        }
    }

    private func press(_ k: String) {
        guard buffer.count < length else { return }
        buffer += k
        guard buffer.count == length else { return }
        let code = buffer
        buffer = ""
        if !onComplete(code) {
            withAnimation(.interpolatingSpring(stiffness: 700, damping: 8)) { shake = 12 }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.16) {
                withAnimation { shake = 0 }
            }
        }
    }
}
