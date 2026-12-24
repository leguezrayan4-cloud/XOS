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
                        ForEach(1...3, id: \.self) { i in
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
            default: securityStep
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    // MARK: - 0. Bienvenue (Pixel fixe + glisser haut iOS)
    private var welcomeStep: some View {
        VStack {
            Spacer()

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

            Spacer()

            VStack(spacing: 8) {
                Image(systemName: "chevron.up")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(s.accentColor)
                Text(s.t("Glisse vers le haut pour commencer", "Swipe up to start"))
                    .font(.subheadline)
                    .opacity(0.6)
            }
            .padding(.bottom, 42)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .contentShape(Rectangle())
        .gesture(
            DragGesture(minimumDistance: 20)
                .onEnded { v in
                    if v.translation.height < -60 && abs(v.translation.height) > abs(v.translation.width) {
                        withAnimation(.spring(response: 0.44, dampingFraction: 0.86)) {
                            step = 1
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

            VStack(spacing: 10) {
                Text(s.t("Dock (4 apps max)", "Dock (max 4 apps)"))
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
                    .textCase(.uppercase)

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 10) {
                        ForEach(xBaseApps, id: \.id) { (app: XOSAppItem) in
                            let selected = s.dockAppIDs.contains(app.id)
                            Button {
                                var copy = s.dockAppIDs
                                if let i = copy.firstIndex(of: app.id) {
                                    if copy.count > 1 { copy.remove(at: i) }
                                } else if copy.count < 4 {
                                    copy.append(app.id)
                                }
                                s.setDockAppIDs(copy)
                            } label: {
                                VStack(spacing: 4) {
                                    XOSAppIconTile(
                                        app: app,
                                        label: s.appName(app),
                                        size: 42,
                                        shape: s.iconShape,
                                        style: s.iconStyle,
                                        accent: s.accentColor,
                                        showLabel: false,
                                        badgeCount: 0
                                    )
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                                            .stroke(selected ? s.accentColor : .clear, lineWidth: 2)
                                    )
                                    Text(s.appName(app))
                                        .font(.caption2)
                                        .lineLimit(1)
                                        .foregroundStyle(selected ? s.accentColor : .secondary)
                                }
                                .frame(width: 56)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.horizontal, 4)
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
                            s.finishSetup(lockType: .none, secret: nil)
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

            SecureField(s.t("Lettres et chiffres", "Letters and numbers"), text: $passwordInput)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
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
                    s.finishSetup(lockType: chosenLock, secret: first)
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
