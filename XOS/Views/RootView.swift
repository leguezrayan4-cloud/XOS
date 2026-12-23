import SwiftUI

struct RootView: View {
    @EnvironmentObject var s: XOSState
    @State private var topDragKind: TopDragKind? = nil
    @State private var topDragProgress: CGFloat = 0

    private enum TopDragKind { case nc, cc }

    var body: some View {
        ZStack {
            if !s.setupDone || !s.isUnlocked || s.openAppID == nil {
                XOSWallpaperBackground(isLockScreen: !s.isUnlocked)
            } else {
                bgColor.ignoresSafeArea()
            }

            if !s.setupDone {
                SetupView()
                    .transition(.opacity)
            } else if !s.isUnlocked {
                LockView()
                    .transition(.opacity)
            } else {
                ZStack {
                    Group {
                    if s.openAppID == "settings" {
                        SettingsView()
                            .transition(.move(edge: .trailing).combined(with: .opacity))
                    } else if s.openAppID == "camera" {
                        CameraView(onClose: { s.goHome() }, onOpenPhotos: { s.openApp("photos") })
                            .transition(.scale(scale: 0.96).combined(with: .opacity))
                    } else if s.openAppID == "photos" {
                        PhotosView()
                            .transition(.move(edge: .trailing).combined(with: .opacity))
                    } else if s.openAppID == "notes" {
                        NotesView()
                            .transition(.move(edge: .trailing).combined(with: .opacity))
                    } else if s.openAppID == "system" {
                        SystemView()
                            .transition(.move(edge: .trailing).combined(with: .opacity))
                    } else if s.openAppID == "clock" {
                        ClockView()
                            .transition(.move(edge: .trailing).combined(with: .opacity))
                    } else if s.openAppID == "calculator" {
                        CalculatorView()
                            .transition(.move(edge: .trailing).combined(with: .opacity))
                    } else if s.openAppID == "xai" {
                        XAIView()
                            .transition(.move(edge: .trailing).combined(with: .opacity))
                    } else if s.openAppID == "weather" {
                        WeatherView()
                            .transition(.move(edge: .trailing).combined(with: .opacity))
                    } else if s.openAppID == "browser" {
                        BrowserView()
                            .transition(.move(edge: .trailing).combined(with: .opacity))
                    } else if s.openAppID == "xstore" {
                        XStoreView()
                            .transition(.move(edge: .trailing).combined(with: .opacity))
                    } else if let appID = s.openAppID, let app = xBaseApps.first(where: { $0.id == appID }) {
                        // Vue temporaire d'application en attendant les étapes suivantes
                        VStack(spacing: 18) {
                            HStack {
                                Button {
                                    withAnimation(.spring(response: 0.36, dampingFraction: 0.86)) {
                                        s.goHome()
                                    }
                                } label: {
                                    Label(s.t("Accueil", "Home"), systemImage: "chevron.left")
                                        .font(.subheadline.weight(.medium))
                                        .foregroundStyle(s.accentColor)
                                }
                                .buttonStyle(.plain)
                                Spacer()
                            }
                            .padding(.horizontal, 20)
                            .padding(.top, 16)

                            Spacer()

                            Image(systemName: app.symbol)
                                .font(.system(size: 52, weight: .light))
                                .foregroundStyle(s.accentColor)
                            Text(s.appName(app))
                                .font(.system(size: 28, weight: .light))

                            Spacer()
                        }
                        .transition(.scale(scale: 0.94).combined(with: .opacity))
                    } else {
                        HomeView()
                            .transition(.opacity)
                    }
                    }
                    .scaleEffect(s.showPano && s.openAppID != nil ? 0.94 : 1)
                    .blur(radius: s.showPano && s.openAppID != nil ? 1.2 : 0)

                    // Overlay X-Panorama 3D
                    if s.showPano {
                        PanoramaView()
                            .transition(.opacity.combined(with: .scale(scale: 0.96)))
                            .zIndex(20)
                    }

                    // Centre de notifications (suivi continu du doigt + validation au relâchement)
                    if s.showNC || (topDragKind == .nc && topDragProgress > 0.01) {
                        let p: CGFloat = topDragKind == .nc ? topDragProgress : (s.showNC ? 1.0 : 0.0)
                        NotificationCenterView()
                            .scaleEffect(0.92 + 0.08 * p, anchor: .top)
                            .offset(y: (1.0 - p) * -44)
                            .opacity(Double(p))
                            .allowsHitTesting(s.showNC || topDragKind == .nc)
                            .transition(.opacity.combined(with: .scale(scale: 0.94, anchor: .top)))
                            .zIndex(38)
                    }

                    // Centre de contrôle (suivi continu du doigt + validation au relâchement)
                    if s.showCC || (topDragKind == .cc && topDragProgress > 0.01) {
                        let p: CGFloat = topDragKind == .cc ? topDragProgress : (s.showCC ? 1.0 : 0.0)
                        ControlCenterView()
                            .scaleEffect(0.92 + 0.08 * p, anchor: .topTrailing)
                            .offset(y: (1.0 - p) * -44)
                            .opacity(Double(p))
                            .allowsHitTesting(s.showCC || topDragKind == .cc)
                            .transition(.opacity.combined(with: .scale(scale: 0.94, anchor: .topTrailing)))
                            .zIndex(40)
                    }
                }
                .scaleEffect(1.0 - (s.showCC || s.showNC ? 0.04 : Double(topDragProgress) * 0.04))
                .simultaneousGesture(
                    DragGesture(minimumDistance: 10)
                        .onChanged { v in
                            let dy = v.translation.height
                            let dx = v.translation.width
                            let closingPanel = s.showCC || s.showNC

                            if closingPanel {
                                guard dy < 0, abs(dy) > abs(dx) * 0.7 else { return }
                                if topDragKind == nil {
                                    topDragKind = s.showCC ? .cc : .nc
                                }
                                topDragProgress = min(1.0, max(0.0, 1.0 + dy / 220.0))
                            } else {
                                guard v.startLocation.y < 110 else { return }
                                guard dy > 0, abs(dy) > abs(dx) * 0.7 else {
                                    if topDragKind == nil { topDragProgress = 0 }
                                    return
                                }
                                if topDragKind == nil {
                                    let screenW = UIScreen.main.bounds.width
                                    topDragKind = v.startLocation.x > screenW * 0.55 ? .cc : .nc
                                }
                                topDragProgress = min(1.0, max(0.0, dy / 220.0))
                            }
                        }
                        .onEnded { v in
                            guard let kind = topDragKind else { return }
                            let closingPanel = s.showCC || s.showNC
                            let dy = v.translation.height
                            let predicted = v.predictedEndTranslation.height
                            withAnimation(.spring(response: 0.36, dampingFraction: 0.86)) {
                                if closingPanel {
                                    let shouldClose = topDragProgress < 0.66 || predicted < -150
                                    if shouldClose {
                                        if kind == .cc { s.showCC = false } else { s.showNC = false }
                                    }
                                } else {
                                    let shouldOpen = topDragProgress > 0.34 || (dy > 35 && predicted > 210)
                                    if shouldOpen {
                                        if kind == .cc { s.showCC = true } else { s.showNC = true }
                                    }
                                }
                                topDragKind = nil
                                topDragProgress = 0
                            }
                        }
                )
            }

            // Coin X persistant : reste présent sur le verrouillage, les apps,
            // X-Panorama et les panneaux système.
            if s.setupDone {
                VStack {
                    Spacer()
                    HStack {
                        Spacer()
                        XCornerTrigger(isInteractive: true)
                            .padding(.trailing, 10)
                            .padding(.bottom, 8)
                    }
                }
                .zIndex(55)
            }

            // Lampe torche simulée (bord lumineux)
            if s.torchOn {
                RoundedRectangle(cornerRadius: 42)
                    .stroke(Color.white.opacity(0.65), lineWidth: 16)
                    .blur(radius: 18)
                    .allowsHitTesting(false)
                    .ignoresSafeArea()
            }

            // Bannière dynamique XOS (pilule -> carte glassmorphism)
            if let banner = s.activeBanner {
                VStack {
                    XOSDynamicBannerView(
                        banner: banner,
                        onTap: {
                            if let nid = banner.notificationID {
                                s.removeNotification(nid)
                            }
                            s.dismissXOSNotification()
                            if s.isUnlocked {
                                s.openApp(banner.appID)
                            }
                        },
                        onDismiss: {
                            s.dismissXOSNotification()
                        }
                    )
                    Spacer()
                }
                .transition(.move(edge: .top).combined(with: .opacity))
                .zIndex(60)
            }

            // Luminosité réelle gérée par le Centre de contrôle
            Color.black
                .opacity((1.0 - s.brightness) * 0.85)
                .allowsHitTesting(false)
                .ignoresSafeArea()
        }
        .animation(.spring(response: 0.42, dampingFraction: 0.86), value: s.setupDone)
        .animation(.spring(response: 0.42, dampingFraction: 0.86), value: s.isUnlocked)
        .animation(.spring(response: 0.38, dampingFraction: 0.86), value: s.openAppID)
        .animation(.spring(response: 0.42, dampingFraction: 0.84), value: s.showPano)
        .animation(.spring(response: 0.38, dampingFraction: 0.88), value: s.showCC)
        .animation(.spring(response: 0.38, dampingFraction: 0.88), value: s.showNC)
        .animation(.spring(response: 0.42, dampingFraction: 0.82), value: s.activeBanner?.id)
        .animation(.easeInOut(duration: 0.28), value: s.isDark)
        .persistentSystemOverlays(.hidden)
        .preferredColorScheme(s.isDark ? .dark : .light)
        .environment(\.colorScheme, s.isDark ? .dark : .light)
    }

    private var bgColor: Color {
        s.isDark ? Color(hex: "07080c") : Color(hex: "f4f5f8")
    }
}
