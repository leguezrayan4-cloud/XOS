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

                            if app.id == "system" {
                                Button(s.t("Verrouiller", "Lock")) { s.lock() }
                                    .buttonStyle(.borderedProminent)
                                    .tint(s.accentColor)
                                    .padding(.top, 8)
                            }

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
                    if !s.showPano && !s.showCC {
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

                    // Centre de contrôle (glisser depuis le haut)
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
                            if !s.showCC && v.startLocation.y < 90 && dy > 65 && abs(dy) > abs(dx) {
                                withAnimation(.spring(response: 0.38, dampingFraction: 0.88)) {
                                    s.showCC = true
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

            // Bannière de notification XOS (hook léger — système complet à l'étape 11)
            if let banner = s.activeBanner {
                VStack {
                    HStack(spacing: 12) {
                        ZStack {
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .fill(s.accentColor.opacity(0.22))
                                .frame(width: 40, height: 40)
                            Image(systemName: banner.symbol)
                                .font(.system(size: 18, weight: .semibold))
                                .foregroundStyle(s.accentColor)
                        }
                        VStack(alignment: .leading, spacing: 2) {
                            Text(banner.title)
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(.primary)
                            Text(banner.message)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                        Button {
                            s.dismissXOSNotification()
                        } label: {
                            Image(systemName: "xmark")
                                .font(.caption.weight(.bold))
                                .foregroundStyle(.secondary)
                                .padding(6)
                        }
                        .buttonStyle(.plain)
                    }
                    .padding(14)
                    .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 22, style: .continuous)
                            .stroke(s.isDark ? Color.white.opacity(0.16) : Color.black.opacity(0.08), lineWidth: 1)
                    )
                    .shadow(color: .black.opacity(0.28), radius: 18, x: 0, y: 8)
                    .padding(.horizontal, 16)
                    .padding(.top, 10)
                    .gesture(
                        DragGesture(minimumDistance: 10)
                            .onEnded { v in
                                if v.translation.height < -20 {
                                    s.dismissXOSNotification()
                                }
                            }
                    )
                    .onTapGesture {
                        s.dismissXOSNotification()
                    }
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
        .animation(.spring(response: 0.42, dampingFraction: 0.82), value: s.activeBanner?.id)
        .animation(.easeInOut(duration: 0.28), value: s.isDark)
    }

    private var bgColor: Color {
        s.isDark ? Color(hex: "07080c") : Color(hex: "f4f5f8")
    }
}
