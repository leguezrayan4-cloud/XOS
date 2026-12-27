import SwiftUI

/// Étape 11 de XOS : Système complet de notifications
/// - Pilule dynamique qui se déploie en carte glassmorphism à ressort doux
/// - Piles dépliables groupées par application
/// - Centre de notifications (glisser depuis le haut gauche/centre)
/// - Partagé avec l'écran de verrouillage et les badges de l'écran d'accueil

// MARK: - Bannière dynamique (pilule -> carte glassmorphism)
struct XOSDynamicBannerView: View {
    @EnvironmentObject var s: XOSState
    let banner: XOSBanner
    let onTap: () -> Void
    let onDismiss: () -> Void

    @State private var expanded = false
    @State private var dragOffset: CGFloat = 0

    var body: some View {
        HStack {
            Spacer(minLength: 0)
            HStack(spacing: expanded ? 12 : 8) {
                ZStack {
                    RoundedRectangle(cornerRadius: expanded ? 12 : 10, style: .continuous)
                        .fill(s.accentColor.opacity(0.24))
                        .frame(width: expanded ? 40 : 28, height: expanded ? 40 : 28)
                    Image(systemName: banner.symbol)
                        .font(.system(size: expanded ? 18 : 13, weight: .semibold))
                        .foregroundStyle(s.accentColor)
                }

                VStack(alignment: .leading, spacing: 2) {
                    Text(banner.title)
                        .font(expanded ? .subheadline.weight(.semibold) : .caption.weight(.semibold))
                        .foregroundStyle(.primary)
                        .lineLimit(1)

                    if expanded {
                        Text(banner.message)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .lineLimit(2)
                            .transition(.opacity.combined(with: .move(edge: .top)))
                    }
                }

                if expanded {
                    Spacer(minLength: 4)
                    Button {
                        onDismiss()
                    } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 11, weight: .bold))
                            .foregroundStyle(.secondary)
                            .frame(width: 24, height: 24)
                            .background(Color.primary.opacity(0.08), in: Circle())
                    }
                    .buttonStyle(.plain)
                    .transition(.scale(scale: 0.6).combined(with: .opacity))
                }
            }
            .padding(.horizontal, expanded ? 14 : 12)
            .padding(.vertical, expanded ? 12 : 7)
            .frame(maxWidth: expanded ? 390 : 210)
            .background(
                XOSAsymmetricShape(corner: expanded ? 24 : 18, sharp: expanded ? 6 : 5)
                    .fill(
                        LinearGradient(
                            colors: s.isDark
                                ? [Color(hex: "1b1e26"), Color(hex: "0d0f14")]
                                : [Color.white, Color(hex: "edf1f6")],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
            )
            .overlay(
                XOSAsymmetricShape(corner: expanded ? 24 : 18, sharp: expanded ? 6 : 5)
                    .stroke(
                        LinearGradient(
                            colors: [s.isDark ? Color.white.opacity(0.32) : Color.black.opacity(0.12), s.accentColor.opacity(0.8)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: 1.25
                    )
            )
            .shadow(color: .black.opacity(expanded ? 0.3 : 0.22), radius: expanded ? 20 : 12, x: 0, y: expanded ? 10 : 5)
            .offset(y: min(0, dragOffset))
            .gesture(
                DragGesture(minimumDistance: 8)
                    .onChanged { v in
                        dragOffset = v.translation.height
                    }
                    .onEnded { v in
                        if v.translation.height < -24 || v.predictedEndTranslation.height < -90 {
                            withAnimation(XOSMotion.shared.panelDismiss) {
                                dragOffset = -200
                            }
                            DispatchQueue.main.asyncAfter(deadline: .now() + 0.12) {
                                onDismiss()
                            }
                        } else {
                            withAnimation(XOSMotion.shared.panelSnap) {
                                dragOffset = 0
                            }
                        }
                    }
            )
            .onTapGesture {
                onTap()
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 14)
        .padding(.top, safeTopInset + 8)
        .onAppear {
            expanded = false
            dragOffset = 0
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.16) {
                withAnimation(.spring(response: 0.44, dampingFraction: 0.78)) {
                    expanded = true
                }
            }
        }
        .onDisappear {
            expanded = false
            dragOffset = 0
        }
    }

    private var safeTopInset: CGFloat {
        let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
        let window = scenes.flatMap(\.windows).first(where: \.isKeyWindow) ?? scenes.flatMap(\.windows).first
        return max(window?.safeAreaInsets.top ?? 0, 12)
    }
}

// MARK: - Piles de notifications groupées par application
struct XOSNotificationStackList: View {
    @EnvironmentObject var s: XOSState
    let isLockScreen: Bool
    var onOpenApp: ((String) -> Void)? = nil

    @State private var expandedApps: Set<String> = []

    var body: some View {
        let groups = s.groupedNotifications()
        VStack(spacing: 12) {
            ForEach(groups, id: \.appID) { group in
                groupView(appID: group.appID, items: group.items)
            }
        }
    }

    @ViewBuilder
    private func groupView(appID: String, items: [XOSNotification]) -> some View {
        let isExpanded = expandedApps.contains(appID)
        let app = s.allAvailableApps.first(where: { $0.id == appID })
        let appLabel = app.map { s.appName($0) } ?? s.t("Système", "System")

        if items.count <= 1 || !isExpanded {
            collapsedStack(appID: appID, items: items, appLabel: appLabel)
        } else {
            expandedStack(appID: appID, items: items, appLabel: appLabel)
        }
    }

    private func backLayer(height: CGFloat, inset: CGFloat, offsetY: CGFloat, opacity: Double) -> some View {
        XOSAsymmetricShape(corner: 22, sharp: 5)
            .fill(s.isDark ? Color(hex: "14171f") : Color.white.opacity(0.92))
            .overlay(
                XOSAsymmetricShape(corner: 22, sharp: 5)
                    .stroke(s.accentColor.opacity(0.28), lineWidth: 1)
            )
            .frame(height: height)
            .padding(.horizontal, inset)
            .offset(y: offsetY)
            .opacity(opacity)
    }

    private func collapsedStack(appID: String, items: [XOSNotification], appLabel: String) -> some View {
        let bottomPad: CGFloat = items.count > 2 ? 12 : (items.count > 1 ? 7 : 0)
        return ZStack(alignment: .top) {
            if items.count > 1 {
                backLayer(height: 68, inset: 8, offsetY: 7, opacity: 0.72)
            }
            if items.count > 2 {
                backLayer(height: 64, inset: 16, offsetY: 14, opacity: 0.46)
            }
            if let topItem = items.first {
                notificationCard(
                    topItem,
                    appLabel: appLabel,
                    stackCount: items.count > 1 ? items.count : nil,
                    onTap: {
                        if isLockScreen && s.notifHideContentLocked {
                            s.requestUnlock()
                        } else if items.count > 1 {
                            withAnimation(.spring(response: 0.36, dampingFraction: 0.84)) {
                                _ = expandedApps.insert(appID)
                            }
                        } else {
                            handleOpen(topItem)
                        }
                    },
                    onClear: {
                        withAnimation(.spring(response: 0.32, dampingFraction: 0.86)) {
                            if items.count > 1 {
                                s.clearNotifications(for: appID)
                            } else {
                                s.removeNotification(topItem.id)
                            }
                        }
                    }
                )
            }
        }
        .padding(.bottom, bottomPad)
    }

    private func expandedStack(appID: String, items: [XOSNotification], appLabel: String) -> some View {
        VStack(spacing: 8) {
            HStack {
                Text(appLabel)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
                Spacer()
                Button {
                    withAnimation(.spring(response: 0.32, dampingFraction: 0.85)) {
                        _ = expandedApps.remove(appID)
                    }
                } label: {
                    Label(s.t("Réduire", "Collapse"), systemImage: "chevron.up")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.primary)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(.ultraThinMaterial, in: Capsule())
                }
                .buttonStyle(.plain)

                Button {
                    withAnimation(.spring(response: 0.32, dampingFraction: 0.85)) {
                        s.clearNotifications(for: appID)
                        _ = expandedApps.remove(appID)
                    }
                } label: {
                    Image(systemName: "xmark")
                        .font(.caption2.weight(.bold))
                        .foregroundStyle(.secondary)
                        .frame(width: 24, height: 24)
                        .background(.ultraThinMaterial, in: Circle())
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 4)

            ForEach(items) { item in
                notificationCard(
                    item,
                    appLabel: appLabel,
                    stackCount: nil,
                    onTap: { handleOpen(item) },
                    onClear: {
                        withAnimation(.spring(response: 0.3, dampingFraction: 0.86)) {
                            s.removeNotification(item.id)
                        }
                    }
                )
            }
        }
        .transition(.opacity.combined(with: .scale(scale: 0.96)))
    }

    private func notificationCard(
        _ item: XOSNotification,
        appLabel: String,
        stackCount: Int?,
        onTap: @escaping () -> Void,
        onClear: @escaping () -> Void
    ) -> some View {
        HStack(spacing: 12) {
            ZStack {
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(s.accentColor.opacity(0.22))
                    .frame(width: 40, height: 40)
                Image(systemName: item.symbol)
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(s.accentColor)
            }

            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 6) {
                    Text(appLabel)
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(.secondary)
                        .textCase(.uppercase)
                    Text("·")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                    Text(relativeTime(item.createdAt))
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                    if let stackCount {
                        Text("\(stackCount)")
                            .font(.system(size: 10, weight: .bold))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 1)
                            .background(s.accentColor, in: Capsule())
                    }
                }
                if isLockScreen && s.notifHideContentLocked {
                    Text(appLabel)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.primary)
                        .lineLimit(1)
                    HStack(spacing: 4) {
                        Image(systemName: "lock.fill")
                            .font(.system(size: 10))
                            .foregroundStyle(s.accentColor)
                        Text(s.t(
                            stackCount != nil ? "\(stackCount!) nouvelles notifications · Contenu masqué" : "1 nouvelle notification · Contenu masqué",
                            stackCount != nil ? "\(stackCount!) new notifications · Content hidden" : "1 new notification · Content hidden"
                        ))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                    }
                } else {
                    Text(item.title)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.primary)
                        .lineLimit(1)
                    Text(item.message)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                }
            }

            Spacer(minLength: 0)
        }
        .padding(14)
        .xosCard(isDark: s.isDark, accent: s.accentColor, corner: 22, sharp: 5, glowIntensity: 0.7)
        .contentShape(XOSAsymmetricShape(corner: 22, sharp: 5))
        .onTapGesture(perform: onTap)
        .modifier(XOSSwipeLeftToClearModifier(accent: .red, onClear: onClear))
    }

    private func handleOpen(_ item: XOSNotification) {
        s.removeNotification(item.id)
        if !isLockScreen {
            s.showNC = false
            onOpenApp?(item.appID)
        }
    }

    private func relativeTime(_ date: Date) -> String {
        let diff = Int(Date().timeIntervalSince(date))
        if diff < 60 { return s.t("À l'instant", "Now") }
        let mins = diff / 60
        if mins < 60 { return "\(mins) min" }
        let hrs = mins / 60
        if hrs < 24 { return "\(hrs) h" }
        let days = hrs / 24
        return "\(days) j"
    }

    private var cardStroke: Color {
        s.isDark ? Color.white.opacity(0.14) : Color.black.opacity(0.08)
    }
}

// MARK: - Glisser vers la gauche pour effacer (remplace le bouton ×)
private struct XOSSwipeLeftToClearModifier: ViewModifier {
    let accent: Color
    let onClear: () -> Void

    @State private var offsetX: CGFloat = 0

    func body(content: Content) -> some View {
        ZStack(alignment: .trailing) {
            if offsetX < -8 {
                HStack {
                    Spacer()
                    Image(systemName: "trash.fill")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.white)
                        .padding(.trailing, 20)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(accent.opacity(min(0.9, Double(-offsetX / 110.0))), in: XOSAsymmetricShape(corner: 22, sharp: 5))
            }

            content
                .offset(x: offsetX)
                .simultaneousGesture(
                    DragGesture(minimumDistance: 14)
                        .onChanged { v in
                            let dx = v.translation.width
                            let dy = v.translation.height
                            guard dx < 0 && abs(dx) > abs(dy) * 1.25 else { return }
                            offsetX = dx
                        }
                        .onEnded { v in
                            let dx = v.translation.width
                            let pred = v.predictedEndTranslation.width
                            if dx < -95 || (dx < -40 && pred < -180) {
                                UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                                withAnimation(.spring(response: 0.26, dampingFraction: 0.86)) {
                                    offsetX = -420
                                }
                                DispatchQueue.main.asyncAfter(deadline: .now() + 0.16) {
                                    offsetX = 0
                                    onClear()
                                }
                            } else {
                                withAnimation(.spring(response: 0.3, dampingFraction: 0.82)) {
                                    offsetX = 0
                                }
                            }
                        }
                )
        }
    }
}

// MARK: - Centre de notifications plein écran
struct NotificationCenterView: View {
    @EnvironmentObject var s: XOSState
    @State private var pullDownOffset: CGFloat = 0
    @State private var didLockFromPull: Bool = false

    var body: some View {
        GeometryReader { geo in
            let screenH = max(1, geo.size.height)
            let progress = min(1.0, max(0.0, Double(pullDownOffset / screenH)))
            let elementsAlpha = min(1.0, max(0.0, (progress - 0.18) / 0.62))

            ZStack {
                // Fond du Centre de notifications (bien net au repos)
                Rectangle()
                    .fill(.ultraThinMaterial)
                    .overlay(Color.black.opacity(s.isDark ? 0.52 : 0.30))
                    .ignoresSafeArea()
                    .onTapGesture {
                        withAnimation(.spring(response: 0.36, dampingFraction: 0.88)) {
                            s.showNC = false
                        }
                    }

                VStack(spacing: 12) {
                    TimelineView(.everyMinute) { ctx in
                        VStack(spacing: 2) {
                            Text(ncDateText(ctx.date))
                                .font(.system(size: 20, weight: .semibold, design: .rounded))
                                .foregroundStyle(.white.opacity(0.92))
                                .shadow(color: .black.opacity(0.24), radius: 5, y: 2)
                            Text(ncTimeText(ctx.date))
                                .font(.system(size: 84, weight: .bold, design: .rounded))
                                .monospacedDigit()
                                .tracking(-2)
                                .foregroundStyle(.white)
                                .shadow(color: .black.opacity(0.24), radius: 10, y: 3)
                        }
                        .padding(.top, 58)
                    }

                    HStack(alignment: .center) {
                        Text(s.t("Centre de notifications", "Notification Center"))
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.primary.opacity(0.86))

                        Spacer()

                        if !s.notifications.isEmpty {
                            Button {
                                XOSHaptics.medium()
                                withAnimation(.spring(response: 0.34, dampingFraction: 0.86)) {
                                    s.clearAllNotifications()
                                }
                            } label: {
                                HStack(spacing: 4) {
                                    Image(systemName: "xmark")
                                        .font(.system(size: 10, weight: .bold))
                                    Text(s.t("Effacer", "Clear"))
                                        .font(.caption.weight(.semibold))
                                }
                                .foregroundStyle(.primary)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 6)
                                .background(.ultraThinMaterial, in: Capsule())
                                .overlay(
                                    Capsule().stroke(s.isDark ? Color.white.opacity(0.18) : Color.black.opacity(0.1), lineWidth: 1)
                                )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 10)

                    if s.notifications.isEmpty {
                        Spacer()
                        VStack(spacing: 10) {
                            Image(systemName: "bell.slash")
                                .font(.system(size: 38, weight: .ultraLight))
                                .foregroundStyle(.secondary)
                            Text(s.t("Aucune notification", "No notifications"))
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                    } else {
                        ScrollView(showsIndicators: false) {
                            XOSNotificationStackList(
                                isLockScreen: false,
                                onOpenApp: { appID in
                                    s.openApp(appID)
                                }
                            )
                            .padding(.horizontal, 18)
                            .padding(.top, 4)
                            .padding(.bottom, 18)
                        }
                    }

                    Capsule()
                        .fill(Color.primary.opacity(0.32))
                        .frame(width: 134, height: 5)
                        .padding(.bottom, 10)
                }

                // Rideau continu de l'écran verrouillé qui descend 1-pour-1 avec le doigt
                // Si tu remontes avant presque tout en bas (< 78 %), il repart exactement avec la même fluidité
                if pullDownOffset > 1 {
                    ZStack {
                        XOSWallpaperBackground(isLockScreen: true)
                            .ignoresSafeArea()

                        VStack(spacing: 0) {
                            TimelineView(.everyMinute) { ctx in
                                VStack(spacing: 6) {
                                    Image(systemName: "lock.open.fill")
                                        .font(.system(size: 17, weight: .semibold))
                                        .foregroundStyle(.white.opacity(elementsAlpha))
                                        .scaleEffect(0.7 + elementsAlpha * 0.3)

                                    Text(ncDateText(ctx.date))
                                        .font(.system(size: 20, weight: .semibold, design: .rounded))
                                        .foregroundStyle(.white.opacity(0.92))
                                        .shadow(color: .black.opacity(0.24), radius: 5, y: 2)

                                    Text(ncTimeText(ctx.date))
                                        .font(.system(size: 86, weight: .bold, design: .rounded))
                                        .monospacedDigit()
                                        .tracking(-2)
                                        .foregroundStyle(.white)
                                        .shadow(color: .black.opacity(0.26), radius: 10, y: 3)
                                }
                                .padding(.top, 72)
                            }

                            Spacer()

                            HStack {
                                Circle()
                                    .fill(.ultraThinMaterial)
                                    .frame(width: 50, height: 50)
                                    .overlay(
                                        Image(systemName: "flashlight.off.fill")
                                            .font(.system(size: 19, weight: .medium))
                                            .foregroundStyle(.white)
                                    )
                                Spacer()
                                Circle()
                                    .fill(.ultraThinMaterial)
                                    .frame(width: 50, height: 50)
                                    .overlay(
                                        Image(systemName: "camera.fill")
                                            .font(.system(size: 19, weight: .medium))
                                            .foregroundStyle(.white)
                                    )
                            }
                            .padding(.horizontal, 42)
                            .padding(.bottom, 24)
                            .opacity(elementsAlpha)
                            .scaleEffect(0.82 + elementsAlpha * 0.18)

                            Capsule()
                                .fill(Color.white.opacity(0.72 * elementsAlpha))
                                .frame(width: 134, height: 5)
                                .padding(.bottom, 12)
                        }
                    }
                    .frame(width: geo.size.width, height: geo.size.height)
                    .offset(y: -screenH + min(screenH, pullDownOffset))
                    .shadow(color: .black.opacity(0.35), radius: 18, y: 8)
                    .allowsHitTesting(false)
                }
            }
            .simultaneousGesture(
                DragGesture(minimumDistance: 14)
                    .onChanged { v in
                        guard !didLockFromPull else { return }
                        let dy = v.translation.height
                        let dx = v.translation.width
                        guard dy > 0 && abs(dy) > abs(dx) * 1.15 else { return }
                        pullDownOffset = max(0, dy)
                    }
                    .onEnded { v in
                        guard !didLockFromPull else { return }
                        let dy = v.translation.height
                        // Décision selon la position ET la vitesse du geste (comme iOS)
                        let projected = max(dy, v.predictedEndTranslation.height)
                        // Verrouillage doux uniquement presque tout en bas (~78 %)
                        if projected >= screenH * 0.78 {
                            didLockFromPull = true
                            XOSHaptics.medium()
                            withAnimation(.interactiveSpring(response: 0.30, dampingFraction: 0.90)) {
                                pullDownOffset = screenH
                            }
                            DispatchQueue.main.asyncAfter(deadline: .now() + 0.18) {
                                s.softLock()
                                pullDownOffset = 0
                                didLockFromPull = false
                            }
                        } else {
                            // Annulation fluide : le rideau remonte exactement là d'où il vient
                            withAnimation(XOSMotion.shared.panelSnap) {
                                pullDownOffset = 0
                            }
                        }
                    }
            )
        }
        .ignoresSafeArea()
        .onChange(of: s.ncPullDY) { newValue in
            if !didLockFromPull { pullDownOffset = newValue }
        }
    }

    private func ncTimeText(_ d: Date) -> String {
        XOSFormatters.string(d, format: "HH:mm", localeID: s.language == .fr ? "fr_FR" : "en_US")
    }

    private func ncDateText(_ d: Date) -> String {
        let fmt = s.language == .fr ? "EEEE d MMMM" : "EEEE, MMMM d"
        let raw = XOSFormatters.string(d, format: fmt, localeID: s.language == .fr ? "fr_FR" : "en_US")
        return raw.prefix(1).uppercased() + raw.dropFirst()
    }
}
