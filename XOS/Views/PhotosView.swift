import SwiftUI

enum XOSPhotoFilterTab: String, CaseIterable, Identifiable {
    case all, favorites, selfies
    var id: String { rawValue }
}

/// Application Photos complète de XOS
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

                    // Changer le nombre de colonnes (personnalisation XOS)
                    Button {
                        columnsCount = columnsCount == 4 ? 2 : (columnsCount + 1)
                    } label: {
                        Image(systemName: "square.grid.\(columnsCount)x2")
                            .font(.system(size: 16))
                            .frame(width: 34, height: 34)
                            .background(Color.primary.opacity(0.08), in: Circle())
                    }
                    .buttonStyle(.plain)
                }
                .padding(.horizontal, 18)
                .padding(.top, 14)
                .padding(.bottom, 12)

                // Recherche
                HStack(spacing: 8) {
                    Image(systemName: "magnifyingglass")
                        .font(.subheadline)
                        .opacity(0.5)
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
                .frame(height: 40)
                .background(Color.primary.opacity(0.08), in: Capsule())
                .padding(.horizontal, 18)
                .padding(.bottom, 12)

                // Onglets filtres
                HStack(spacing: 8) {
                    filterChip(.all, title: s.t("Toutes", "All"))
                    filterChip(.favorites, title: s.t("Favoris", "Favorites"))
                    filterChip(.selfies, title: "Selfies")
                    Spacer()
                    Button {
                        s.openApp("camera")
                    } label: {
                        Image(systemName: "camera.fill")
                            .font(.subheadline)
                            .foregroundStyle(.white)
                            .frame(width: 34, height: 34)
                            .background(s.accentColor, in: Circle())
                    }
                    .buttonStyle(.plain)
                }
                .padding(.horizontal, 18)
                .padding(.bottom, 14)

                // Grille
                if filteredPhotos.isEmpty {
                    Spacer()
                    VStack(spacing: 12) {
                        Image(systemName: "photo.on.rectangle.angled")
                            .font(.system(size: 42, weight: .ultraLight))
                            .opacity(0.45)
                        Text(s.t("Aucune photo", "No photos"))
                            .font(.subheadline)
                            .opacity(0.55)
                        Button {
                            s.openApp("camera")
                        } label: {
                            Text(s.t("Prendre une photo", "Take a photo"))
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(.white)
                                .padding(.horizontal, 20)
                                .padding(.vertical, 10)
                                .background(s.accentColor, in: Capsule())
                        }
                        .buttonStyle(.plain)
                    }
                    Spacer()
                } else {
                    let cols = Array(repeating: GridItem(.flexible(), spacing: 6), count: columnsCount)
                    ScrollView {
                        LazyVGrid(columns: cols, spacing: 6) {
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
                                                .background(Color.black.opacity(0.45), in: Circle())
                                                .padding(6)
                                        }
                                    }
                                    .clipShape(RoundedRectangle(cornerRadius: s.iconShape == .square ? 0 : 12, style: .continuous))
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
    }

    private func filterChip(_ f: XOSPhotoFilterTab, title: String) -> some View {
        let selected = tab == f
        return Button {
            tab = f
        } label: {
            Text(title)
                .font(.caption.weight(.semibold))
                .foregroundStyle(selected ? .white : .primary)
                .padding(.horizontal, 14)
                .frame(height: 32)
                .background(selected ? s.accentColor : Color.primary.opacity(0.08), in: Capsule())
        }
        .buttonStyle(.plain)
    }
}

private struct PhotoDetailOverlay: View {
    @EnvironmentObject var s: XOSState
    let item: XOSPhotoItem
    let onClose: () -> Void

    @State private var captionText = ""
    @State private var showInfo = false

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
                            .background(Color.white.opacity(0.14), in: Circle())
                    }
                    .buttonStyle(.plain)

                    Spacer()

                    Button {
                        showInfo.toggle()
                    } label: {
                        Image(systemName: "info.circle")
                            .font(.system(size: 18))
                            .foregroundStyle(.white)
                            .frame(width: 40, height: 40)
                            .background(Color.white.opacity(0.14), in: Circle())
                    }
                    .buttonStyle(.plain)
                }
                .padding(.horizontal, 18)
                .padding(.top, 14)

                Spacer()

                if let img = s.loadPhotoImage(item.filename) {
                    Image(uiImage: img)
                        .resizable()
                        .scaledToFit()
                        .frame(maxWidth: .infinity)
                }

                Spacer()

                if showInfo {
                    VStack(alignment: .leading, spacing: 6) {
                        Text(dateText(item.createdAt))
                            .font(.caption)
                            .foregroundStyle(.white.opacity(0.8))
                        Text("\(item.isFrontCamera ? s.t("Caméra avant", "Front camera") : s.t("Caméra arrière", "Rear camera")) · \(item.filterName)\(item.flashUsed ? " · Flash" : "")")
                            .font(.caption2)
                            .foregroundStyle(.white.opacity(0.6))
                        TextField(s.t("Ajouter une légende…", "Add a caption…"), text: $captionText)
                            .font(.subheadline)
                            .foregroundStyle(.white)
                            .padding(10)
                            .background(Color.white.opacity(0.12), in: RoundedRectangle(cornerRadius: 12))
                            .onSubmit {
                                s.updatePhotoCaption(item.id, caption: captionText)
                            }
                    }
                    .padding(14)
                    .background(Color.white.opacity(0.1), in: RoundedRectangle(cornerRadius: 18))
                    .padding(.horizontal, 18)
                    .padding(.bottom, 12)
                }

                HStack(spacing: 28) {
                    Button {
                        s.togglePhotoFavorite(item.id)
                    } label: {
                        Image(systemName: item.isFavorite ? "heart.fill" : "heart")
                            .font(.title3)
                            .foregroundStyle(item.isFavorite ? .pink : .white)
                            .frame(width: 48, height: 48)
                            .background(Color.white.opacity(0.14), in: Circle())
                    }
                    .buttonStyle(.plain)

                    Button {
                        s.updatePhotoCaption(item.id, caption: captionText)
                        s.deletePhoto(item.id)
                        onClose()
                    } label: {
                        Image(systemName: "trash")
                            .font(.title3)
                            .foregroundStyle(.red)
                            .frame(width: 48, height: 48)
                            .background(Color.white.opacity(0.14), in: Circle())
                    }
                    .buttonStyle(.plain)
                }
                .padding(.bottom, 34)
            }
        }
        .onAppear {
            captionText = item.caption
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
