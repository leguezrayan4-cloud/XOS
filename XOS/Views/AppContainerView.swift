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
            .padding(.bottom, 58)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(
                LinearGradient(
                    colors: [Color(hex: s.theme.bgTop), Color(hex: s.theme.bgBottom)],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .ignoresSafeArea()
            )
            .transition(.scale(scale: 0.94).combined(with: .opacity))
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
                                    .background(m.me ? s.accentColor : Color.white.opacity(0.09),
                                                in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                                    .foregroundStyle(m.me ? s.accentOnColor : Color.white)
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

            HStack(spacing: 10) {
                TextField("X-AI…", text: $input)
                    .padding(13)
                    .background(Color.white.opacity(0.08), in: Capsule())
                Button(action: send) {
                    Image(systemName: "arrow.up")
                        .font(.system(size: 16, weight: .bold))
                        .frame(width: 46, height: 46)
                        .background(s.accentColor, in: Circle())
                        .foregroundStyle(s.accentOnColor)
                }
                .buttonStyle(.plain)
            }
        }
    }

    private func send() {
        let v = input.trimmingCharacters(in: .whitespaces)
        guard !v.isEmpty else { return }
        s.chat.append(ChatMsg(me: true, text: v))
        input = ""
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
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
                Button {
                    s.saveNotes()
                    editingID = nil
                } label: {
                    Label("Notes", systemImage: "chevron.left")
                        .foregroundStyle(s.accentColor)
                }
                TextField("Titre", text: $s.notes[idx].title)
                    .font(.title2.weight(.semibold))
                TextEditor(text: $s.notes[idx].body)
                    .scrollContentBackground(.hidden)
                    .padding(12)
                    .background(Color.white.opacity(0.07), in: RoundedRectangle(cornerRadius: 20, style: .continuous))
            }
        } else {
            ScrollView {
                VStack(spacing: 12) {
                    Button {
                        let n = NoteItem(title: "", body: "")
                        s.notes.insert(n, at: 0)
                        s.saveNotes()
                        editingID = n.id
                    } label: {
                        Label("Nouvelle note", systemImage: "plus")
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(s.accentOnColor)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                            .background(s.accentColor, in: Capsule())
                    }
                    .buttonStyle(.plain)

                    ForEach(s.notes) { n in
                        Button { editingID = n.id } label: {
                            VStack(alignment: .leading, spacing: 4) {
                                Text(n.title.isEmpty ? "Sans titre" : n.title).font(.headline)
                                if !n.body.isEmpty {
                                    Text(String(n.body.prefix(80))).font(.footnote).opacity(0.6)
                                }
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(16)
                            .background(Color.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 22, style: .continuous))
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
            VStack(alignment: .leading, spacing: 14) {
                section("Thème dynamique") {
                    HStack(spacing: 14) {
                        ForEach(xThemes) { t in
                            Button { s.setAccent(t.id) } label: {
                                Circle()
                                    .fill(LinearGradient(colors: [Color(hex: t.accent1), Color(hex: t.accent2)], startPoint: .topLeading, endPoint: .bottomTrailing))
                                    .frame(width: 40, height: 40)
                                    .overlay(Circle().stroke(Color.white, lineWidth: s.accent == t.id ? 2.5 : 0))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }

                section("Icônes") {
                    Toggle("Teinte Material You", isOn: Binding(
                        get: { s.dynamicIcons },
                        set: { _ in s.toggleDynamicIcons() }
                    ))
                    .tint(s.accentColor)
                }

                section("Système") {
                    Button("Réinitialiser XOS", role: .destructive) { s.resetAll() }
                }
            }
        }
    }

    @ViewBuilder
    private func section<Content: View>(_ title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title.uppercased())
                .font(.caption2.weight(.semibold))
                .tracking(1)
                .opacity(0.55)
            content()
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 24, style: .continuous))
    }
}

struct SystemView: View {
    @EnvironmentObject var s: XOSState

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            VStack(alignment: .leading, spacing: 4) {
                Text("XOS").font(.title.weight(.light)).tracking(4)
                Text("Phase 1 · \(s.recent.count) app(s) active(s)")
                    .font(.footnote)
                    .opacity(0.6)
            }
            .padding(18)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 24, style: .continuous))

            Button { s.lock() } label: {
                Label("Verrouiller", systemImage: "lock.fill")
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                    .background(Color.white.opacity(0.1), in: Capsule())
            }
            .buttonStyle(.plain)

            Button { s.recent = []; s.goHome() } label: {
                Label("Vider le multitâche", systemImage: "trash")
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                    .background(Color.white.opacity(0.1), in: Capsule())
            }
            .buttonStyle(.plain)

            Spacer()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// Panneau de réglages rapides fusionné : tuiles pilules Material You (Android) + flou verre (iOS).
struct ControlCenterView: View {
    @EnvironmentObject var s: XOSState

    var body: some View {
        VStack(spacing: 14) {
            // Gros curseur de luminosité en pilule épaisse (Android 15)
            HStack(spacing: 12) {
                Image(systemName: "sun.max.fill")
                    .foregroundStyle(s.accentColor)
                Slider(value: $s.brightness, in: 0.3...1)
                    .tint(s.accentColor)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
            .background(Color.white.opacity(0.12), in: Capsule())

            // Grille de tuiles pilules 2x3 (Material You)
            LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
                ccTile(icon: "wifi", title: "Wi-Fi", active: s.wifiOn) { s.wifiOn.toggle() }
                ccTile(icon: "antenna.radiowaves.left.and.right", title: s.airplaneOn ? "Avion" : (s.fiveGOn ? "5G" : "4G"), active: !s.airplaneOn && s.fiveGOn) {
                    s.airplaneOn = false
                    s.fiveGOn.toggle()
                }
                ccTile(icon: "dot.radiowaves.left.and.right", title: "Bluetooth", active: s.btOn) { s.btOn.toggle() }
                ccTile(icon: "airplane", title: "Mode avion", active: s.airplaneOn) { s.airplaneOn.toggle() }
                ccTile(icon: s.torchOn ? "flashlight.on.fill" : "flashlight.off.fill", title: "Lampe", active: s.torchOn) { s.torchOn.toggle() }
                ccTile(icon: "moon.fill", title: "Focus", active: s.focusOn) { s.focusOn.toggle() }
            }

            // Barre inférieure style Android Quick Settings (apps actives + réglages + verrouiller)
            HStack(spacing: 12) {
                Button {
                    s.showCC = false
                    s.openPano()
                } label: {
                    HStack(spacing: 6) {
                        Circle().fill(s.accentColor).frame(width: 8, height: 8)
                        Text("\(s.recent.count) active(s)")
                            .font(.caption.weight(.medium))
                    }
                    .padding(.horizontal, 14)
                    .frame(height: 40)
                    .background(Color.white.opacity(0.1), in: Capsule())
                }
                .buttonStyle(.plain)

                Spacer()

                Button {
                    s.showCC = false
                    s.openApp("settings")
                } label: {
                    Image(systemName: "gearshape.fill")
                        .frame(width: 40, height: 40)
                        .background(Color.white.opacity(0.1), in: Circle())
                }
                .buttonStyle(.plain)

                Button { s.lock() } label: {
                    Image(systemName: "lock.fill")
                        .foregroundStyle(s.accentOnColor)
                        .frame(width: 40, height: 40)
                        .background(s.accentColor, in: Circle())
                }
                .buttonStyle(.plain)
            }
            .padding(.top, 4)
        }
        .padding(.top, 64)
        .padding(.horizontal, 18)
        .padding(.bottom, 22)
        .frame(maxWidth: .infinity)
        .background(.ultraThinMaterial, in: UnevenRoundedRectangle(bottomLeadingRadius: 36, bottomTrailingRadius: 36))
        .overlay(
            UnevenRoundedRectangle(bottomLeadingRadius: 36, bottomTrailingRadius: 36)
                .stroke(Color.white.opacity(0.16), lineWidth: 1)
        )
        .frame(maxHeight: .infinity, alignment: .top)
        .ignoresSafeArea()
    }

    private func ccTile(icon: String, title: String, active: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 10) {
                Image(systemName: icon)
                    .font(.system(size: 16, weight: .semibold))
                Text(title)
                    .font(.system(size: 13, weight: .semibold))
                    .lineLimit(1)
                Spacer()
            }
            .padding(.horizontal, 14)
            .frame(height: 54)
            .foregroundStyle(active ? s.accentOnColor : .white.opacity(0.88))
            .background(active ? AnyShapeStyle(s.accentColor) : AnyShapeStyle(Color.white.opacity(0.1)), in: RoundedRectangle(cornerRadius: 24, style: .continuous))
        }
        .buttonStyle(.plain)
    }
}
