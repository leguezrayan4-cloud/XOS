import SwiftUI
import PhotosUI

enum XOSPhotoFilterTab: String, CaseIterable, Identifiable {
    case all, favorites, selfies
    var id: String { rawValue }
}

/// Application Photos complète de XOS (Style 1 : verre fumé asymétrique)
/// - Recherche par légende / filtre
/// - Filtres : Toutes / Favoris / Selfies
/// - Grille personnalisable (2, 3 ou 4 colonnes)
/// - Visionneuse plein écran avec favori, légende, infos et suppression
struct PhotosView: View {
    @EnvironmentObject var s: XOSState

    @State private var query = ""
    @State private var tab: XOSPhotoFilterTab = .all
    @State private var columnsCount = 3
    @State private var selectedPhotoID: UUID? = nil
    @State private var pickedImportItem: PhotosPickerItem? = nil
    @State private var showClearFavsConfirm = false

    private var filteredPhotos: [XOSPhotoItem] {
        var list = s.photos
        if tab == .favorites {
            list = list.filter { $0.isFavorite }
        } else if tab == .selfies {
            list = list.filter { $0.isFrontCamera }
        }
        let q = query.trimmingCharacters(in: .whitespaces)
        if !q.isEmpty {
            list = list.filter {
                $0.caption.localizedCaseInsensitiveContains(q) ||
                $0.filterName.localizedCaseInsensitiveContains(q)
            }
        }
        return list
    }

    var body: some View {
        ZStack {
            VStack(spacing: 0) {
                // En-tête
                HStack(spacing: 12) {
                    Button {
                        withAnimation(.spring(response: 0.36, dampingFraction: 0.86)) {
                            s.goHome()
                        }
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: "chevron.left")
                                .font(.system(size: 15, weight: .semibold))
                            Text(s.t("Accueil", "Home"))
                                .font(.subheadline.weight(.medium))
                        }
                        .foregroundStyle(s.accentColor)
                    }
                    .buttonStyle(.plain)

                    Spacer()

                    Text(s.t("Photos", "Photos"))
                        .font(.headline.weight(.semibold))

                    Spacer()

                    Button {
                        columnsCount = columnsCount == 4 ? 2 : (columnsCount + 1)
                    } label: {
                        Image(systemName: "square.grid.\(columnsCount)x2")
                            .font(.system(size: 15))
                            .frame(width: 34, height: 34)
                    }
                    .buttonStyle(XOSSmokedButtonStyle(isDark: s.isDark, accent: s.accentColor, corner: 12, sharp: 4))
                }
                .padding(.horizontal, 18)
                .padding(.top, 14)
                .padding(.bottom, 12)

                // Recherche (Style 1)
                HStack(spacing: 8) {
                    Image(systemName: "magnifyingglass")
                        .font(.subheadline)
                        .opacity(0.55)
                    TextField(s.t("Rechercher…", "Search…"), text: $query)
                        .font(.subheadline)
                    if !query.isEmpty {
                        Button { query = "" } label: {
                            Image(systemName: "xmark.circle.fill")
                                .opacity(0.45)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 14)
                .frame(height: 42)
                .xosCard(isDark: s.isDark, accent: s.accentColor, corner: 16, sharp: 4, glowIntensity: 0.6)
                .padding(.horizontal, 18)
                .padding(.bottom, 12)

                // Onglets filtres
                HStack(spacing: 8) {
                    filterChip(.all, title: s.t("Toutes", "All"))
                    filterChip(.favorites, title: s.t("Favoris", "Favorites"))
                    filterChip(.selfies, title: "Selfies")
                    Spacer()
                    if tab == .favorites && s.photos.contains(where: { $0.isFavorite }) {
                        Button {
                            showClearFavsConfirm = true
                        } label: {
                            Image(systemName: "heart.slash")
                                .font(.subheadline)
                                .foregroundStyle(.pink)
                                .frame(width: 34, height: 34)
                        }
                        .buttonStyle(XOSSmokedButtonStyle(isDark: s.isDark, accent: .pink, corner: 12, sharp: 4))
                    }
                    PhotosPicker(selection: $pickedImportItem, matching: .images) {
                        Image(systemName: "plus")
                            .font(.subheadline.weight(.bold))
                            .frame(width: 34, height: 34)
                            .foregroundStyle(s.accentColor)
                            .background(s.accentColor.opacity(0.16), in: XOSAsymmetricShape(corner: 12, sharp: 4))
                    }
                    .onChange(of: pickedImportItem) { newItem in
                        guard let newItem else { return }
                        Task {
                            if let data = try? await newItem.loadTransferable(type: Data.self),
                               let uiImg = UIImage(data: data) {
                                await MainActor.run {
                                    _ = s.saveImportedPhoto(uiImg)
                                    pickedImportItem = nil
                                }
                            }
                        }
                    }
                    Button {
                        s.openApp("camera")
                    } label: {
                        Image(systemName: "camera.fill")
                            .font(.subheadline)
                            .frame(width: 36, height: 34)
                    }
                    .buttonStyle(XOSSmokedButtonStyle(isDark: s.isDark, accent: s.accentColor, isPrimary: true, corner: 12, sharp: 4))
                }
                .padding(.horizontal, 18)
                .padding(.bottom, 14)

                // Grille
                if filteredPhotos.isEmpty {
                    Spacer()
                    VStack(spacing: 14) {
                        Image(systemName: "photo.on.rectangle.angled")
                            .font(.system(size: 42, weight: .ultraLight))
                            .foregroundStyle(s.accentColor)
                        Text(s.t("Aucune photo", "No photos"))
                            .font(.subheadline)
                            .opacity(0.65)
                        Button {
                            s.openApp("camera")
                        } label: {
                            Text(s.t("Prendre une photo", "Take a photo"))
                                .font(.subheadline.weight(.semibold))
                                .padding(.horizontal, 22)
                                .frame(height: 42)
                        }
                        .buttonStyle(XOSSmokedButtonStyle(isDark: s.isDark, accent: s.accentColor, isPrimary: true, corner: 16, sharp: 4))
                    }
                    .padding(28)
                    .xosCard(isDark: s.isDark, accent: s.accentColor, corner: 28, sharp: 6, glowIntensity: 0.75)
                    Spacer()
                } else {
                    let cols = Array(repeating: GridItem(.flexible(), spacing: 8), count: columnsCount)
                    ScrollView {
                        LazyVGrid(columns: cols, spacing: 8) {
                            ForEach(filteredPhotos) { item in
                                Button {
                                    selectedPhotoID = item.id
                                } label: {
                                    ZStack(alignment: .bottomTrailing) {
                                        if let img = s.loadPhotoImage(item.filename) {
                                            Image(uiImage: img)
                                                .resizable()
                                                .scaledToFill()
                                                .frame(minWidth: 0, maxWidth: .infinity)
                                                .aspectRatio(1, contentMode: .fill)
                                                .clipped()
                                        } else {
                                            Color.primary.opacity(0.08)
                                                .aspectRatio(1, contentMode: .fill)
                                        }

                                        if item.isFavorite {
                                            Image(systemName: "heart.fill")
                                                .font(.caption2)
                                                .foregroundStyle(.white)
                                                .padding(6)
                                                .background(Color.black.opacity(0.55), in: XOSAsymmetricShape(corner: 10, sharp: 2))
                                                .padding(6)
                                        }
                                    }
                                    .clipShape(XOSAsymmetricShape(corner: s.iconShape == .square ? 6 : 16, sharp: 3))
                                    .overlay(
                                        XOSAsymmetricShape(corner: s.iconShape == .square ? 6 : 16, sharp: 3)
                                            .stroke(s.accentColor.opacity(0.25), lineWidth: 0.8)
                                    )
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .padding(.horizontal, 14)
                        .padding(.bottom, 32)
                    }
                    .scrollIndicators(.hidden)
                }
            }

            if let id = selectedPhotoID, let item = s.photos.first(where: { $0.id == id }) {
                PhotoDetailOverlay(item: item) {
                    selectedPhotoID = nil
                }
                .transition(.opacity.combined(with: .scale(scale: 0.96)))
                .zIndex(50)
            }
        }
        .animation(.spring(response: 0.34, dampingFraction: 0.86), value: selectedPhotoID)
        .confirmationDialog(
            s.t("Vider tous les favoris ?", "Clear all favorites?"),
            isPresented: $showClearFavsConfirm,
            titleVisibility: .visible
        ) {
            Button(s.t("Vider les favoris", "Clear favorites"), role: .destructive) {
                s.clearFavoritePhotos()
            }
            Button(s.t("Annuler", "Cancel"), role: .cancel) {}
        }
    }

    private func filterChip(_ f: XOSPhotoFilterTab, title: String) -> some View {
        let selected = tab == f
        return Button {
            tab = f
        } label: {
            Text(title)
                .font(.caption.weight(.semibold))
                .padding(.horizontal, 14)
                .frame(height: 32)
        }
        .buttonStyle(XOSSmokedButtonStyle(isDark: s.isDark, accent: s.accentColor, isPrimary: selected, corner: 12, sharp: 4))
    }
}

private struct PhotoDetailOverlay: View {
    @EnvironmentObject var s: XOSState
    let item: XOSPhotoItem
    let onClose: () -> Void

    @State private var captionText = ""
    @State private var showInfo = false
    @State private var zoom: CGFloat = 1.0
    @State private var baseZoom: CGFloat = 1.0
    @State private var showDeleteConfirm = false
    @State private var showWallpaperChoice = false

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            VStack(spacing: 0) {
                HStack {
                    Button(action: onClose) {
                        Image(systemName: "xmark")
                            .font(.system(size: 16, weight: .bold))
                            .foregroundStyle(.white)
                            .frame(width: 40, height: 40)
                    }
                    .buttonStyle(XOSSmokedButtonStyle(isDark: true, accent: s.accentColor, corner: 14, sharp: 4))

                    Spacer()

                    Button {
                        showInfo.toggle()
                    } label: {
                        Image(systemName: "info.circle")
                            .font(.system(size: 18))
                            .foregroundStyle(.white)
                            .frame(width: 40, height: 40)
                    }
                    .buttonStyle(XOSSmokedButtonStyle(isDark: true, accent: s.accentColor, corner: 14, sharp: 4))
                }
                .padding(.horizontal, 18)
                .padding(.top, 14)

                Spacer()

                if let img = s.loadPhotoImage(item.filename) {
                    Image(uiImage: img)
                        .resizable()
                        .scaledToFit()
                        .frame(maxWidth: .infinity)
                        .scaleEffect(zoom)
                        .gesture(
                            MagnificationGesture()
                                .onChanged { val in
                                    zoom = max(1.0, min(4.0, baseZoom * val))
                                }
                                .onEnded { _ in
                                    baseZoom = zoom
                                }
                        )
                        .onTapGesture(count: 2) {
                            withAnimation(.spring(response: 0.3, dampingFraction: 0.85)) {
                                zoom = zoom > 1.2 ? 1.0 : 2.0
                                baseZoom = zoom
                            }
                        }
                }

                Spacer()

                if showInfo {
                    VStack(alignment: .leading, spacing: 8) {
                        Text(dateText(item.createdAt))
                            .font(.caption.weight(.medium))
                            .foregroundStyle(.white.opacity(0.85))
                        Text("\(item.isFrontCamera ? s.t("Caméra avant", "Front camera") : s.t("Caméra arrière", "Rear camera")) · \(item.filterName)\(item.flashUsed ? " · Flash" : "")")
                            .font(.caption2)
                            .foregroundStyle(.white.opacity(0.65))
                        TextField(s.t("Ajouter une légende…", "Add a caption…"), text: $captionText)
                            .font(.subheadline)
                            .foregroundStyle(.white)
                            .padding(10)
                            .background(Color.white.opacity(0.1), in: XOSAsymmetricShape(corner: 12, sharp: 3))
                            .onSubmit {
                                s.updatePhotoCaption(item.id, caption: captionText)
                            }
                    }
                    .padding(16)
                    .xosCard(isDark: true, accent: s.accentColor, corner: 24, sharp: 5, glowIntensity: 0.85)
                    .padding(.horizontal, 18)
                    .padding(.bottom, 12)
                }

                HStack(spacing: 22) {
                    Button {
                        showWallpaperChoice = true
                    } label: {
                        Image(systemName: "photo.on.rectangle")
                            .font(.title3)
                            .foregroundStyle(s.accentColor)
                            .frame(width: 48, height: 48)
                    }
                    .buttonStyle(XOSSmokedButtonStyle(isDark: true, accent: s.accentColor, corner: 16, sharp: 4))

                    Button {
                        s.togglePhotoFavorite(item.id)
                    } label: {
                        Image(systemName: item.isFavorite ? "heart.fill" : "heart")
                            .font(.title3)
                            .foregroundStyle(item.isFavorite ? .pink : .white)
                            .frame(width: 48, height: 48)
                    }
                    .buttonStyle(XOSSmokedButtonStyle(isDark: true, accent: item.isFavorite ? .pink : s.accentColor, corner: 16, sharp: 4))

                    Button {
                        showDeleteConfirm = true
                    } label: {
                        Image(systemName: "trash")
                            .font(.title3)
                            .foregroundStyle(.red)
                            .frame(width: 48, height: 48)
                    }
                    .buttonStyle(XOSSmokedButtonStyle(isDark: true, accent: .red, corner: 16, sharp: 4))
                }
                .padding(.bottom, 34)
            }
        }
        .onAppear {
            captionText = item.caption
        }
        .confirmationDialog(
            s.t("Définir comme fond d’écran", "Set as wallpaper"),
            isPresented: $showWallpaperChoice,
            titleVisibility: .visible
        ) {
            Button(s.t("Écran verrouillé", "Lock screen")) {
                s.setWallpaper(mode: .photo, photoID: item.id, target: .lock)
                s.showXOSNotification(title: s.t("Fond d’écran mis à jour", "Wallpaper updated"), message: s.t("Appliquée à l’écran verrouillé.", "Applied to Lock screen."), symbol: "photo.fill", appID: "photos")
            }
            Button(s.t("Écran d’accueil", "Home screen")) {
                s.setWallpaper(mode: .photo, photoID: item.id, target: .home)
                s.showXOSNotification(title: s.t("Fond d’écran mis à jour", "Wallpaper updated"), message: s.t("Appliquée à l’écran d’accueil.", "Applied to Home screen."), symbol: "photo.fill", appID: "photos")
            }
            Button(s.t("Les deux", "Both")) {
                s.setWallpaper(mode: .photo, photoID: item.id, target: .both)
                s.showXOSNotification(title: s.t("Fond d’écran mis à jour", "Wallpaper updated"), message: s.t("Appliquée aux deux écrans.", "Applied to both screens."), symbol: "photo.fill", appID: "photos")
            }
            Button(s.t("Annuler", "Cancel"), role: .cancel) {}
        }
        .confirmationDialog(
            s.t("Supprimer cette photo ?", "Delete this photo?"),
            isPresented: $showDeleteConfirm,
            titleVisibility: .visible
        ) {
            Button(s.t("Supprimer", "Delete"), role: .destructive) {
                s.updatePhotoCaption(item.id, caption: captionText)
                s.deletePhoto(item.id)
                onClose()
            }
            Button(s.t("Annuler", "Cancel"), role: .cancel) {}
        }
    }

    private func dateText(_ d: Date) -> String {
        let f = DateFormatter()
        f.locale = Locale(identifier: s.language == .fr ? "fr_FR" : "en_US")
        f.dateStyle = .medium
        f.timeStyle = .short
        return f.string(from: d)
    }
}
