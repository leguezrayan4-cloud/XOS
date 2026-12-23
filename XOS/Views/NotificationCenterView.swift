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
                .ultraThinMaterial,
                in: RoundedRectangle(cornerRadius: expanded ? 24 : 999, style: .continuous)
            )
            .overlay(
                RoundedRectangle(cornerRadius: expanded ? 24 : 999, style: .continuous)
                    .stroke(s.isDark ? Color.white.opacity(0.18) : Color.black.opacity(0.1), lineWidth: 1)
            )
            .shadow(color: .black.opacity(expanded ? 0.3 : 0.22), radius: expanded ? 20 : 12, x: 0, y: expanded ? 10 : 5)
            .offset(y: min(0, dragOffset))
            .gesture(
                DragGesture(minimumDistance: 8)
                    .onChanged { v in
                        dragOffset = v.translation.height
                    }
                    .onEnded { v in
                        if v.translation.height < -24 {
                            onDismiss()
                        } else {
                            withAnimation(.spring(response: 0.32, dampingFraction: 0.8)) {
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
        .padding(.top, 8)
        .onAppear {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.16) {
                withAnimation(.spring(response: 0.44, dampingFraction: 0.78)) {
                    expanded = true
                }
            }
        }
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
                let isExpanded = expandedApps.contains(group.appID)
                let app = xBaseApps.first(where: { $0.id == group.appID })
                let appLabel = app.map { s.appName($0) } ?? s.t("Système", "System")

                if group.items.count == 1 || !isExpanded {
                    ZStack(alignment: .top) {
                        if group.items.count > 1 {
                            RoundedRectangle(cornerRadius: 22, style: .continuous)
                                .fill(.ultraThinMaterial)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 22, style: .continuous)
                                        .stroke(cardStroke, lineWidth: 1)
                                )
                                .frame(height: 68)
                                .padding(.horizontal, 10)
                                .offset(y: 12)
                                .opacity(0.65)
                        }

                        if group.items.count > 2 {
                            RoundedRectangle(cornerRadius: 22, style: .continuous)
                                .fill(.ultraThinMaterial)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 22, style: .continuous)
                                        .stroke(cardStroke, lineWidth: 1)
                                )
                                .frame(height: 64)
                                .padding(.horizontal, 20)
                                .offset(y: 22)
                                .opacity(0.4)
                        }

                        if let topItem = group.items.first {
                            notificationCard(
                                topItem,
                                appLabel: appLabel,
                                stackCount: group.items.count > 1 ? group.items.count : nil,
                                onTap: {
                                    if group.items.count > 1 {
                                        withAnimation(.spring(response: 0.36, dampingFraction: 0.84)) {
                                            expandedApps.insert(group.appID)
                                        }
                                    } else {
                                        handleOpen(topItem)
                                    }
                                },
                                onClear: {
                                    withAnimation(.spring(response: 0.32, dampingFraction: 0.86)) {
                                        if group.items.count > 1 {
                                            s.clearNotifications(for: group.appID)
                                        } else {
                                            s.removeNotification(topItem.id)
                                        }
                                    }
                                }
                            )
                        }
                    }
                    .padding(.bottom, group.items.count > 2 ? 18 : (group.items.count > 1 ? 10 : 0))
                } else {
                    VStack(spacing: 8) {
                        HStack {
                            Text(appLabel)
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(.secondary)
                            Spacer()
                            Button {
                                withAnimation(.spring(response: 0.32, dampingFraction: 0.85)) {
                                    expandedApps.remove(group.appID)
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
                                    s.clearNotifications(for: group.appID)
                                    expandedApps.remove(group.appID)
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

                        ForEach(group.items) { item in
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
            }
        }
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
                Text(item.title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.primary)
                    .lineLimit(1)
                Text(item.message)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
            }

            Spacer(minLength: 4)

            Button(action: onClear) {
                Image(systemName: "xmark")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundStyle(.secondary)
                    .frame(width: 24, height: 24)
                    .background(Color.primary.opacity(0.08), in: Circle())
            }
            .buttonStyle(.plain)
        }
        .padding(14)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .stroke(cardStroke, lineWidth: 1)
        )
        .contentShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
        .onTapGesture(perform: onTap)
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

// MARK: - Centre de notifications plein écran
struct NotificationCenterView: View {
    @EnvironmentObject var s: XOSState

    var body: some View {
        ZStack {
            Rectangle()
                .fill(.ultraThinMaterial)
                .overlay(Color.black.opacity(s.isDark ? 0.35 : 0.12))
                .ignoresSafeArea()
                .onTapGesture {
                    withAnimation(.spring(response: 0.36, dampingFraction: 0.88)) {
                        s.showNC = false
                    }
                }

            VStack(spacing: 14) {
                // Poignée
                Capsule()
                    .fill(Color.primary.opacity(0.28))
                    .frame(width: 42, height: 5)
                    .padding(.top, 10)

                // En-tête
                HStack(alignment: .center) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(s.t("Notifications", "Notifications"))
                            .font(.title2.weight(.semibold))
                        if !s.notifications.isEmpty {
                            Text("\(s.notifications.count) \(s.t("enregistrée(s)", "total"))")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }

                    Spacer()

                    if !s.notifications.isEmpty {
                        Button {
                            withAnimation(.spring(response: 0.34, dampingFraction: 0.86)) {
                                s.clearAllNotifications()
                            }
                        } label: {
                            Text(s.t("Tout effacer", "Clear all"))
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(.primary)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 7)
                                .background(.ultraThinMaterial, in: Capsule())
                                .overlay(
                                    Capsule().stroke(s.isDark ? Color.white.opacity(0.16) : Color.black.opacity(0.1), lineWidth: 1)
                                )
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 20)
                .padding(.top, 4)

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
                        .padding(.bottom, 28)
                    }
                }
            }
        }
        .gesture(
            DragGesture(minimumDistance: 20)
                .onEnded { v in
                    if v.translation.height < -60 && abs(v.translation.height) > abs(v.translation.width) {
                        withAnimation(.spring(response: 0.36, dampingFraction: 0.88)) {
                            s.showNC = false
                        }
                    }
                }
        )
    }
}
