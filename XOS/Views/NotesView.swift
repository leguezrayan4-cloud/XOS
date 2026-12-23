import SwiftUI

private let xNotePalette: [Color] = [
    .clear,
    Color(hex: "38bdf8"),
    Color(hex: "818cf8"),
    Color(hex: "34d399"),
    Color(hex: "f59e0b"),
    Color(hex: "fb7185")
]

/// Étape 8 de XOS : Application Notes (Style 1 : verre fumé asymétrique)
/// - Recherche, filtre Toutes / Épinglées, dossiers personnalisables
/// - Épingler en haut, couleur par note, bascule Liste / Grille
struct NotesView: View {
    @EnvironmentObject var s: XOSState

    @State private var query = ""
    @State private var onlyPinned = false
    @State private var selectedFolder: String? = nil
    @State private var editingID: UUID? = nil
    @State private var showNewFolder = false
    @State private var newFolderName = ""

    private var filteredNotes: [XOSNoteItem] {
        var list = s.notes
        if onlyPinned { list = list.filter { $0.isPinned } }
        if let folder = selectedFolder { list = list.filter { $0.folder == folder } }
        let q = query.trimmingCharacters(in: .whitespaces)
        if !q.isEmpty {
            list = list.filter {
                $0.title.localizedCaseInsensitiveContains(q) ||
                $0.body.localizedCaseInsensitiveContains(q) ||
                $0.folder.localizedCaseInsensitiveContains(q)
            }
        }
        return list.sorted {
            if $0.isPinned != $1.isPinned { return $0.isPinned && !$1.isPinned }
            return $0.updatedAt > $1.updatedAt
        }
    }

    var body: some View {
        ZStack {
            if let id = editingID, let idx = s.notes.firstIndex(where: { $0.id == id }) {
                NoteEditorView(note: $s.notes[idx], onClose: {
                    s.notes[idx].updatedAt = Date()
                    s.persistNotes()
                    editingID = nil
                }, onDelete: {
                    editingID = nil
                    s.deleteNote(id)
                })
                .transition(.move(edge: .trailing).combined(with: .opacity))
            } else {
                listScreen
                    .transition(.opacity)
            }
        }
        .animation(.spring(response: 0.34, dampingFraction: 0.86), value: editingID)
        .alert(s.t("Nouveau dossier", "New folder"), isPresented: $showNewFolder) {
            TextField(s.t("Nom du dossier", "Folder name"), text: $newFolderName)
            Button(s.t("Annuler", "Cancel"), role: .cancel) { newFolderName = "" }
            Button(s.t("Créer", "Create")) {
                s.addNoteFolder(newFolderName)
                newFolderName = ""
            }
        }
    }

    private var listScreen: some View {
        VStack(spacing: 0) {
            // En-tête
            HStack(spacing: 10) {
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

                Text(s.t("Notes", "Notes"))
                    .font(.headline.weight(.semibold))

                Spacer()

                Button {
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.85)) {
                        s.setNotesGridMode(!s.notesGridMode)
                    }
                } label: {
                    Image(systemName: s.notesGridMode ? "list.bullet" : "square.grid.2x2")
                        .font(.system(size: 15, weight: .semibold))
                        .frame(width: 34, height: 34)
                }
                .buttonStyle(XOSSmokedButtonStyle(isDark: s.isDark, accent: s.accentColor, corner: 12, sharp: 4))
            }
            .padding(.horizontal, 18)
            .padding(.top, 14)
            .padding(.bottom, 12)

            // Barre de recherche (Style 1)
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

            // Filtres : Toutes / Épinglées / Dossiers / + Dossier
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    chip(title: s.t("Toutes", "All"), active: !onlyPinned && selectedFolder == nil) {
                        onlyPinned = false
                        selectedFolder = nil
                    }
                    chip(title: s.t("Épinglées", "Pinned"), active: onlyPinned) {
                        onlyPinned.toggle()
                        if onlyPinned { selectedFolder = nil }
                    }
                    ForEach(s.noteFolders, id: \.self) { folder in
                        chip(title: folder, active: selectedFolder == folder) {
                            onlyPinned = false
                            selectedFolder = selectedFolder == folder ? nil : folder
                        }
                    }
                    Button {
                        showNewFolder = true
                    } label: {
                        Image(systemName: "folder.badge.plus")
                            .font(.caption.weight(.semibold))
                            .frame(width: 36, height: 32)
                    }
                    .buttonStyle(XOSSmokedButtonStyle(isDark: s.isDark, accent: s.accentColor, corner: 12, sharp: 4))
                }
                .padding(.horizontal, 18)
            }
            .padding(.bottom, 14)

            // Liste ou Grille
            if filteredNotes.isEmpty {
                Spacer()
                VStack(spacing: 12) {
                    Image(systemName: "note.text")
                        .font(.system(size: 40, weight: .ultraLight))
                        .foregroundStyle(s.accentColor)
                    Text(s.t("Aucune note", "No notes"))
                        .font(.subheadline)
                        .opacity(0.65)
                }
                .padding(30)
                .xosCard(isDark: s.isDark, accent: s.accentColor, corner: 28, sharp: 6, glowIntensity: 0.7)
                Spacer()
            } else {
                ScrollView {
                    if s.notesGridMode {
                        let cols = [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)]
                        LazyVGrid(columns: cols, spacing: 12) {
                            ForEach(filteredNotes) { item in
                                NoteCard(item: item, isGrid: true, isDark: s.isDark, accent: s.accentColor) {
                                    editingID = item.id
                                } onPin: {
                                    s.toggleNotePin(item.id)
                                }
                            }
                        }
                        .padding(.horizontal, 18)
                        .padding(.bottom, 86)
                    } else {
                        LazyVStack(spacing: 10) {
                            ForEach(filteredNotes) { item in
                                NoteCard(item: item, isGrid: false, isDark: s.isDark, accent: s.accentColor) {
                                    editingID = item.id
                                } onPin: {
                                    s.toggleNotePin(item.id)
                                }
                            }
                        }
                        .padding(.horizontal, 18)
                        .padding(.bottom, 86)
                    }
                }
                .scrollIndicators(.hidden)
            }

            // Bouton nouvelle note en bas (Style 1)
            HStack {
                Spacer()
                Button {
                    let note = XOSNoteItem(folder: selectedFolder ?? s.noteFolders.first ?? "Général")
                    s.notes.insert(note, at: 0)
                    s.persistNotes()
                    editingID = note.id
                } label: {
                    HStack(spacing: 8) {
                        Image(systemName: "plus")
                            .font(.subheadline.weight(.bold))
                        Text(s.t("Nouvelle note", "New note"))
                            .font(.subheadline.weight(.semibold))
                    }
                    .padding(.horizontal, 22)
                    .frame(height: 46)
                }
                .buttonStyle(XOSSmokedButtonStyle(isDark: s.isDark, accent: s.accentColor, isPrimary: true, corner: 18, sharp: 5))
                Spacer()
            }
            .padding(.bottom, 26)
        }
    }

    private func chip(title: String, active: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.caption.weight(.semibold))
                .padding(.horizontal, 14)
                .frame(height: 32)
        }
        .buttonStyle(XOSSmokedButtonStyle(isDark: s.isDark, accent: s.accentColor, isPrimary: active, corner: 12, sharp: 4))
    }
}

private struct NoteCard: View {
    let item: XOSNoteItem
    let isGrid: Bool
    let isDark: Bool
    let accent: Color
    let onTap: () -> Void
    let onPin: () -> Void

    private var cardAccent: Color {
        guard item.colorIndex > 0 && item.colorIndex < xNotePalette.count else {
            return accent
        }
        return xNotePalette[item.colorIndex]
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .top, spacing: 8) {
                Text(item.title.isEmpty ? "Sans titre" : item.title)
                    .font(.subheadline.weight(.semibold))
                    .lineLimit(isGrid ? 2 : 1)
                Spacer()
                Button(action: onPin) {
                    Image(systemName: item.isPinned ? "pin.fill" : "pin")
                        .font(.caption)
                        .foregroundStyle(item.isPinned ? cardAccent : .primary.opacity(0.4))
                }
                .buttonStyle(.plain)
            }

            if !item.body.isEmpty {
                Text(item.body)
                    .font(.caption)
                    .opacity(0.75)
                    .lineLimit(isGrid ? 5 : 2)
            }

            if isGrid { Spacer(minLength: 4) }

            Text(item.folder)
                .font(.caption2.weight(.semibold))
                .foregroundStyle(cardAccent)
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .frame(minHeight: isGrid ? 148 : 0, alignment: .topLeading)
        .xosCard(isDark: isDark, accent: cardAccent, corner: 24, sharp: 5, glowIntensity: item.colorIndex > 0 ? 1.05 : 0.7)
        .contentShape(Rectangle())
        .onTapGesture(perform: onTap)
    }
}

private struct NoteEditorView: View {
    @EnvironmentObject var s: XOSState
    @Binding var note: XOSNoteItem
    let onClose: () -> Void
    let onDelete: () -> Void

    private var editorAccent: Color {
        guard note.colorIndex > 0 && note.colorIndex < xNotePalette.count else {
            return s.accentColor
        }
        return xNotePalette[note.colorIndex]
    }

    var body: some View {
        VStack(spacing: 12) {
            // Barre supérieure
            HStack {
                Button(action: onClose) {
                    HStack(spacing: 6) {
                        Image(systemName: "chevron.left")
                            .font(.system(size: 15, weight: .semibold))
                        Text(s.t("Notes", "Notes"))
                            .font(.subheadline.weight(.medium))
                    }
                    .foregroundStyle(s.accentColor)
                }
                .buttonStyle(.plain)

                Spacer()

                Button {
                    note.isPinned.toggle()
                    s.persistNotes()
                } label: {
                    Image(systemName: note.isPinned ? "pin.fill" : "pin")
                        .font(.subheadline)
                        .foregroundStyle(note.isPinned ? editorAccent : .primary)
                        .frame(width: 34, height: 34)
                }
                .buttonStyle(XOSSmokedButtonStyle(isDark: s.isDark, accent: editorAccent, corner: 12, sharp: 4))

                Button(action: onDelete) {
                    Image(systemName: "trash")
                        .font(.subheadline)
                        .foregroundStyle(.red)
                        .frame(width: 34, height: 34)
                }
                .buttonStyle(XOSSmokedButtonStyle(isDark: s.isDark, accent: .red, corner: 12, sharp: 4))
            }
            .padding(.horizontal, 18)
            .padding(.top, 14)

            // Dossier + Couleur
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(s.noteFolders, id: \.self) { folder in
                        Button {
                            note.folder = folder
                            s.persistNotes()
                        } label: {
                            Text(folder)
                                .font(.caption.weight(.semibold))
                                .padding(.horizontal, 12)
                                .frame(height: 30)
                        }
                        .buttonStyle(XOSSmokedButtonStyle(isDark: s.isDark, accent: editorAccent, isPrimary: note.folder == folder, corner: 10, sharp: 3))
                    }
                }
                .padding(.horizontal, 18)
            }

            HStack(spacing: 12) {
                ForEach(0..<xNotePalette.count, id: \.self) { idx in
                    Button {
                        note.colorIndex = idx
                        s.persistNotes()
                    } label: {
                        Circle()
                            .fill(idx == 0 ? Color.primary.opacity(0.14) : xNotePalette[idx])
                            .frame(width: 26, height: 26)
                            .overlay(
                                Circle()
                                    .stroke(Color.primary, lineWidth: note.colorIndex == idx ? 2 : 0)
                                    .padding(-3)
                            )
                    }
                    .buttonStyle(.plain)
                }
                Spacer()
            }
            .padding(.horizontal, 18)

            // Champs
            TextField(s.t("Titre", "Title"), text: $note.title)
                .font(.title2.weight(.semibold))
                .padding(.horizontal, 20)
                .padding(.top, 6)
                .onChange(of: note.title) { _ in s.persistNotes() }

            TextEditor(text: $note.body)
                .scrollContentBackground(.hidden)
                .font(.body)
                .padding(14)
                .xosCard(isDark: s.isDark, accent: editorAccent, corner: 26, sharp: 6, glowIntensity: 0.7)
                .padding(.horizontal, 16)
                .padding(.bottom, 18)
                .onChange(of: note.body) { _ in s.persistNotes() }
        }
    }
}
