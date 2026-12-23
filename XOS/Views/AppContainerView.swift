import SwiftUI

struct AppContainerView: View {
    @EnvironmentObject var s: XOSState

    var body: some View {
        if let id = s.openAppID {
            Group {
                switch id {
                case "ai": AIView()
                case "notes": NotesView()
                case "settings": SettingsView()
                default: SystemView()
                }
            }
            .padding(.top, 60)
            .padding(.horizontal, 18)
            .padding(.bottom, 40)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(
                LinearGradient(colors: [Color(hex: "0d1020"), Color(hex: "070911")],
                               startPoint: .top, endPoint: .bottom)
                    .ignoresSafeArea()
            )
            .transition(.scale(scale: 0.92).combined(with: .opacity))
        }
    }
}

struct AIView: View {
    @EnvironmentObject var s: XOSState
    @State private var input = ""

    var body: some View {
        VStack(spacing: 12) {
            ScrollViewReader { proxy in
                ScrollView {
                    VStack(alignment: .leading, spacing: 10) {
                        ForEach(s.chat) { m in
                            HStack {
                                if m.me { Spacer() }
                                Text(m.text)
                                    .padding(.horizontal, 14)
                                    .padding(.vertical, 10)
                                    .background(m.me ? s.accentColor : Color.white.opacity(0.08),
                                                in: RoundedRectangle(cornerRadius: 20))
                                    .foregroundStyle(m.me ? Color.black : Color.white)
                                if !m.me { Spacer() }
                            }
                            .id(m.id)
                        }
                    }
                }
                .onChange(of: s.chat.count) { _ in
                    if let last = s.chat.last { proxy.scrollTo(last.id, anchor: .bottom) }
                }
            }

            HStack {
                TextField("Écris à X-AI…", text: $input)
                    .padding(12)
                    .background(Color.white.opacity(0.07), in: RoundedRectangle(cornerRadius: 16))
                Button(action: send) {
                    Image(systemName: "arrow.up")
                        .font(.system(size: 18, weight: .bold))
                        .frame(width: 46, height: 46)
                        .background(s.accentColor, in: RoundedRectangle(cornerRadius: 16))
                        .foregroundStyle(.black)
                }
            }
        }
    }

    private func send() {
        let v = input.trimmingCharacters(in: .whitespaces)
        guard !v.isEmpty else { return }
        s.chat.append(ChatMsg(me: true, text: v))
        input = ""
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.65) {
            s.chat.append(ChatMsg(me: false, text: aiReply(v)))
        }
    }
}

struct NotesView: View {
    @EnvironmentObject var s: XOSState
    @State private var editingID: UUID? = nil

    var body: some View {
        if let id = editingID, let idx = s.notes.firstIndex(where: { $0.id == id }) {
            VStack(alignment: .leading, spacing: 12) {
                Button("← Notes") { editingID = nil }
                    .foregroundStyle(s.accentColor)
                TextField("Titre", text: $s.notes[idx].title)
                    .font(.title2.weight(.semibold))
                TextEditor(text: $s.notes[idx].body)
                    .scrollContentBackground(.hidden)
                    .padding(10)
                    .background(Color.white.opacity(0.07), in: RoundedRectangle(cornerRadius: 16))
            }
        } else {
            ScrollView {
                VStack(spacing: 12) {
                    Button {
                        let n = NoteItem(title: "", body: "")
                        s.notes.insert(n, at: 0)
                        editingID = n.id
                    } label: {
                        Label("Nouvelle note", systemImage: "plus")
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .buttonStyle(.bordered)

                    ForEach(s.notes) { n in
                        Button { editingID = n.id } label: {
                            VStack(alignment: .leading, spacing: 4) {
                                Text(n.title.isEmpty ? "Sans titre" : n.title).font(.headline)
                                Text(String(n.body.prefix(60))).font(.footnote).opacity(0.6)
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(14)
                            .background(Color.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 18))
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }
}

struct SettingsView: View {
    @EnvironmentObject var s: XOSState

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                section("Couleur d’accent") {
                    HStack(spacing: 14) {
                        ForEach(xAccents.indices, id: \.self) { i in
                            Circle()
                                .fill(Color(hex: xAccents[i].0))
                                .frame(width: 40, height: 40)
                                .overlay(Circle().stroke(Color.white, lineWidth: s.accent == i ? 2 : 0))
                                .onTapGesture { s.setAccent(i) }
                        }
                    }
                }
                section("Compte") {
                    Text("Prénom : \(s.name)").opacity(0.7)
                    Button("Réinitialiser XOS", role: .destructive) { s.resetAll() }
                }
            }
        }
    }

    @ViewBuilder
    private func section<Content: View>(_ title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title.uppercased()).font(.caption).opacity(0.6)
            content()
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.white.opacity(0.05), in: RoundedRectangle(cornerRadius: 20))
    }
}

struct SystemView: View {
    @EnvironmentObject var s: XOSState

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("XOS").font(.title2.weight(.semibold))
            Text("Base v0.3 · Prototype iOS").opacity(0.7)
            Text("\(s.recent.count) app(s) en mémoire").opacity(0.7)
            Button { s.lock() } label: { Label("Verrouiller", systemImage: "lock") }
                .buttonStyle(.bordered)
            Button { s.recent = []; s.goHome() } label: { Label("Vider le multitâche", systemImage: "trash") }
                .buttonStyle(.bordered)
            Spacer()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct ControlCenterView: View {
    @EnvironmentObject var s: XOSState

    var body: some View {
        VStack(spacing: 14) {
            Text("CONTRÔLE").font(.caption).tracking(2).opacity(0.6)
            HStack {
                Image(systemName: "sun.max")
                Slider(value: $s.brightness, in: 0.3...1)
            }
            Button { s.lock() } label: {
                Label("Verrouiller", systemImage: "lock.fill")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.bordered)
            Text("glisse vers le haut pour fermer").font(.caption2).opacity(0.45)
        }
        .padding(.top, 60)
        .padding(.horizontal, 18)
        .padding(.bottom, 22)
        .frame(maxWidth: .infinity)
        .background(.ultraThinMaterial, in: UnevenRoundedRectangle(bottomLeadingRadius: 34, bottomTrailingRadius: 34))
        .frame(maxHeight: .infinity, alignment: .top)
        .ignoresSafeArea()
    }
}
