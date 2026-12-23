import SwiftUI

struct RootView: View {
    @EnvironmentObject var s: XOSState

    var body: some View {
        ZStack {
            bgColor.ignoresSafeArea()

            if !s.setupDone {
                SetupView()
                    .transition(.opacity)
            } else if !s.isUnlocked {
                LockView()
                    .transition(.opacity)
            } else {
                ZStack {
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

                    // Overlay X-Panorama 3D
                    if s.showPano {
                        PanoramaView()
                            .transition(.opacity.combined(with: .scale(scale: 0.96)))
                            .zIndex(20)
                    }

                    // Déclencheur signature "Coin X" en bas à droite
                    if !s.showCC && !s.showNC {
                        VStack {
                            Spacer()
                            HStack {
                                Spacer()
                                XCornerTrigger()
                                    .padding(.trailing, 14)
                                    .padding(.bottom, 14)
                            }
                        }
                        .zIndex(30)
                        .transition(.scale(scale: 0.7).combined(with: .opacity))
                    }

                    // Centre de notifications (glisser depuis le haut gauche/centre)
                    if s.showNC {
                        NotificationCenterView()
                            .transition(.move(edge: .top).combined(with: .opacity))
                            .zIndex(38)
                    }

                    // Centre de contrôle (glisser depuis le haut droit)
                    if s.showCC {
                        ControlCenterView()
                            .transition(.move(edge: .top).combined(with: .opacity))
                            .zIndex(40)
                    }
                }
                .simultaneousGesture(
                    DragGesture(minimumDistance: 20)
                        .onEnded { v in
                            let dy = v.translation.height
                            let dx = v.translation.width
                            let screenW = UIScreen.main.bounds.width
                            if !s.showCC && !s.showNC && v.startLocation.y < 90 && dy > 65 && abs(dy) > abs(dx) {
                                withAnimation(.spring(response: 0.38, dampingFraction: 0.88)) {
                                    if v.startLocation.x > screenW * 0.55 {
                                        s.showCC = true
                                    } else {
                                        s.showNC = true
                                    }
                                }
                            }
                        }
                )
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
        .preferredColorScheme(s.isDark ? .dark : .light)
        .environment(\.colorScheme, s.isDark ? .dark : .light)
    }

    private var bgColor: Color {
        s.isDark ? Color(hex: "07080c") : Color(hex: "f4f5f8")
    }
}
