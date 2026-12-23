import SwiftUI

struct ClockView: View {
    @EnvironmentObject var s: XOSState
    @State private var selectedTab: ClockTab = .world
    @State private var showAddCity = false
    @State private var showAlarmSheet = false
    @State private var editingAlarm: XOSAlarm? = nil

    enum ClockTab: String, CaseIterable, Identifiable {
        case world, alarms, stopwatch, timer
        var id: String { rawValue }
    }

    var body: some View {
        ZStack {
            backgroundGradient
                .ignoresSafeArea()

            VStack(spacing: 0) {
                topBar

                Group {
                    switch selectedTab {
                    case .world:
                        WorldClockTabView(onAdd: { showAddCity = true })
                    case .alarms:
                        AlarmsTabView(
                            onAdd: {
                                editingAlarm = nil
                                showAlarmSheet = true
                            },
                            onEdit: { alarm in
                                editingAlarm = alarm
                                showAlarmSheet = true
                            }
                        )
                    case .stopwatch:
                        StopwatchTabView()
                    case .timer:
                        TimerTabView()
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)

                bottomTabBar
                    .padding(.horizontal, 18)
                    .padding(.bottom, 18)
                    .padding(.top, 8)
            }
        }
        .sheet(isPresented: $showAddCity) {
            AddWorldClockSheet()
                .environmentObject(s)
                .preferredColorScheme(s.isDark ? .dark : .light)
                .environment(\.colorScheme, s.isDark ? .dark : .light)
        }
        .sheet(isPresented: $showAlarmSheet) {
            AlarmEditorSheet(existing: editingAlarm)
                .environmentObject(s)
                .preferredColorScheme(s.isDark ? .dark : .light)
                .environment(\.colorScheme, s.isDark ? .dark : .light)
        }
    }

    private var backgroundGradient: some View {
        LinearGradient(
            colors: s.isDark
                ? [Color(hex: "07080c"), Color(hex: "0d1220"), Color(hex: "07080c")]
                : [Color(hex: "f4f6fb"), Color(hex: "e8eef8"), Color(hex: "f4f6fb")],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }

    private var topBar: some View {
        HStack {
            Button {
                withAnimation(.spring(response: 0.36, dampingFraction: 0.86)) {
                    s.goHome()
                }
            } label: {
                Label(s.t("Accueil", "Home"), systemImage: "chevron.left")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(s.accentColor)
            }
            .buttonStyle(.plain)

            Spacer()

            Text(s.t("Horloge", "Clock"))
                .font(.headline.weight(.semibold))

            Spacer()

            if selectedTab == .world {
                Button {
                    showAddCity = true
                } label: {
                    Image(systemName: "plus")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(s.accentColor)
                        .frame(width: 34, height: 34)
                        .background(.ultraThinMaterial, in: Circle())
                        .overlay(Circle().stroke(glassStroke, lineWidth: 1))
                }
                .buttonStyle(.plain)
            } else if selectedTab == .alarms {
                Button {
                    editingAlarm = nil
                    showAlarmSheet = true
                } label: {
                    Image(systemName: "plus")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(s.accentColor)
                        .frame(width: 34, height: 34)
                        .background(.ultraThinMaterial, in: Circle())
                        .overlay(Circle().stroke(glassStroke, lineWidth: 1))
                }
                .buttonStyle(.plain)
            } else {
                Color.clear.frame(width: 34, height: 34)
            }
        }
        .padding(.horizontal, 20)
        .padding(.top, 14)
        .padding(.bottom, 10)
    }

    private var bottomTabBar: some View {
        HStack(spacing: 6) {
            tabButton(.world, icon: "globe", title: s.t("Monde", "World"))
            tabButton(.alarms, icon: "alarm.fill", title: s.t("Alarmes", "Alarms"))
            tabButton(.stopwatch, icon: "stopwatch.fill", title: s.t("Chrono", "Stopwatch"))
            tabButton(.timer, icon: "timer", title: s.t("Minuteur", "Timer"))
        }
        .padding(6)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .stroke(glassStroke, lineWidth: 1)
        )
    }

    private func tabButton(_ tab: ClockTab, icon: String, title: String) -> some View {
        let active = selectedTab == tab
        return Button {
            withAnimation(.spring(response: 0.3, dampingFraction: 0.85)) {
                selectedTab = tab
            }
        } label: {
            VStack(spacing: 4) {
                Image(systemName: icon)
                    .font(.system(size: 15, weight: .semibold))
                Text(title)
                    .font(.system(size: 10, weight: .medium))
                    .lineLimit(1)
            }
            .foregroundStyle(active ? Color.white : (s.isDark ? Color.white.opacity(0.65) : Color.black.opacity(0.6)))
            .frame(maxWidth: .infinity)
            .padding(.vertical, 8)
            .background(
                Group {
                    if active {
                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                            .fill(s.accentColor)
                    } else {
                        Color.clear
                    }
                }
            )
        }
        .buttonStyle(.plain)
    }

    private var glassStroke: Color {
        s.isDark ? Color.white.opacity(0.12) : Color.black.opacity(0.08)
    }
}

// MARK: - Helper glass card modifier
private struct ClockGlassCard<Content: View>: View {
    @EnvironmentObject var s: XOSState
    let content: Content

    init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    var body: some View {
        content
            .padding(16)
            .background(
                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .fill(.ultraThinMaterial)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .stroke(s.isDark ? Color.white.opacity(0.12) : Color.black.opacity(0.08), lineWidth: 1)
            )
    }
}

// MARK: - 1. Horloge mondiale
private struct WorldClockTabView: View {
    @EnvironmentObject var s: XOSState
    let onAdd: () -> Void

    var body: some View {
        TimelineView(.periodic(from: .now, by: 1.0)) { context in
            ScrollView(showsIndicators: false) {
                VStack(spacing: 12) {
                    if s.worldClocks.isEmpty {
                        ClockGlassCard {
                            VStack(spacing: 12) {
                                Image(systemName: "globe")
                                    .font(.system(size: 32, weight: .light))
                                    .foregroundStyle(s.accentColor)
                                Text(s.t("Aucune ville ajoutée", "No cities added"))
                                    .font(.subheadline)
                                    .foregroundStyle(.secondary)
                                Button(s.t("Ajouter une ville", "Add city"), action: onAdd)
                                    .buttonStyle(.borderedProminent)
                                    .tint(s.accentColor)
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 20)
                        }
                    } else {
                        ForEach(s.worldClocks) { clock in
                            let tz = TimeZone(identifier: clock.timeZoneID) ?? .current
                            let info = timeInfo(for: context.date, in: tz)

                            ClockGlassCard {
                                HStack(spacing: 14) {
                                    VStack(alignment: .leading, spacing: 6) {
                                        HStack(spacing: 6) {
                                            Image(systemName: info.isDay ? "sun.max.fill" : "moon.stars.fill")
                                                .font(.caption)
                                                .foregroundStyle(info.isDay ? Color.orange : Color.indigo)
                                            Text(clock.city)
                                                .font(.title3.weight(.semibold))
                                        }
                                        Text(info.offsetLabel)
                                            .font(.caption)
                                            .foregroundStyle(.secondary)
                                    }

                                    Spacer()

                                    Text(info.timeString)
                                        .font(.system(size: 30, weight: .light, design: .rounded))
                                        .monospacedDigit()

                                    if s.worldClocks.count > 1 {
                                        Button {
                                            withAnimation(.spring(response: 0.3, dampingFraction: 0.85)) {
                                                s.removeWorldClock(clock.id)
                                            }
                                        } label: {
                                            Image(systemName: "xmark.circle.fill")
                                                .font(.system(size: 18))
                                                .foregroundStyle(.secondary.opacity(0.65))
                                        }
                                        .buttonStyle(.plain)
                                    }
                                }
                            }
                        }
                    }
                }
                .padding(.horizontal, 18)
                .padding(.top, 8)
                .padding(.bottom, 20)
            }
        }
    }

    private func timeInfo(for date: Date, in tz: TimeZone) -> (timeString: String, offsetLabel: String, isDay: Bool) {
        let tf = DateFormatter()
        tf.timeZone = tz
        tf.dateFormat = "HH:mm:ss"

        let hf = DateFormatter()
        hf.timeZone = tz
        hf.dateFormat = "H"
        let hour = Int(hf.string(from: date)) ?? 12
        let isDay = hour >= 7 && hour < 19

        let localSec = TimeZone.current.secondsFromGMT(for: date)
        let targetSec = tz.secondsFromGMT(for: date)
        let diffHours = Double(targetSec - localSec) / 3600.0

        let offset: String
        if abs(diffHours) < 0.01 {
            offset = s.t("Heure locale", "Local time")
        } else {
            let sign = diffHours > 0 ? "+" : ""
            if diffHours.truncatingRemainder(dividingBy: 1) == 0 {
                offset = "\(sign)\(Int(diffHours))h"
            } else {
                offset = String(format: "%@%.1fh", sign, diffHours)
            }
        }
        return (tf.string(from: date), offset, isDay)
    }
}

private struct AddWorldClockSheet: View {
    @EnvironmentObject var s: XOSState
    @Environment(\.dismiss) private var dismiss
    @State private var query = ""

    private let catalog: [(city: String, tz: String)] = [
        ("Casablanca", "Africa/Casablanca"),
        ("Paris", "Europe/Paris"),
        ("Londres", "Europe/London"),
        ("Madrid", "Europe/Madrid"),
        ("Berlin", "Europe/Berlin"),
        ("Rome", "Europe/Rome"),
        ("Zurich", "Europe/Zurich"),
        ("Le Caire", "Africa/Cairo"),
        ("Dubaï", "Asia/Dubai"),
        ("New York", "America/New_York"),
        ("Montréal", "America/Toronto"),
        ("Chicago", "America/Chicago"),
        ("Los Angeles", "America/Los_Angeles"),
        ("São Paulo", "America/Sao_Paulo"),
        ("Tokyo", "Asia/Tokyo"),
        ("Séoul", "Asia/Seoul"),
        ("Singapour", "Asia/Singapore"),
        ("Sydney", "Australia/Sydney")
    ]

    private var filtered: [(city: String, tz: String)] {
        if query.trimmingCharacters(in: .whitespaces).isEmpty { return catalog }
        return catalog.filter { $0.city.localizedCaseInsensitiveContains(query) }
    }

    var body: some View {
        NavigationStack {
            List(filtered, id: \.tz) { item in
                let alreadyAdded = s.worldClocks.contains { $0.timeZoneID == item.tz }
                Button {
                    s.addWorldClock(city: item.city, timeZoneID: item.tz)
                    dismiss()
                } label: {
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(item.city)
                                .font(.body.weight(.medium))
                                .foregroundStyle(.primary)
                            Text(item.tz.replacingOccurrences(of: "_", with: " "))
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                        if alreadyAdded {
                            Image(systemName: "checkmark.circle.fill")
                                .foregroundStyle(s.accentColor)
                        }
                    }
                }
                .disabled(alreadyAdded)
            }
            .searchable(text: $query, prompt: s.t("Rechercher une ville", "Search city"))
            .navigationTitle(s.t("Ajouter une ville", "Add city"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(s.t("Fermer", "Close")) { dismiss() }
                }
            }
        }
    }
}

// MARK: - 2. Alarmes
private struct AlarmsTabView: View {
    @EnvironmentObject var s: XOSState
    let onAdd: () -> Void
    let onEdit: (XOSAlarm) -> Void

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 12) {
                if s.alarms.isEmpty {
                    ClockGlassCard {
                        VStack(spacing: 12) {
                            Image(systemName: "alarm")
                                .font(.system(size: 32, weight: .light))
                                .foregroundStyle(s.accentColor)
                            Text(s.t("Aucune alarme", "No alarms"))
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                            Button(s.t("Créer une alarme", "Create alarm"), action: onAdd)
                                .buttonStyle(.borderedProminent)
                                .tint(s.accentColor)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 20)
                    }
                } else {
                    ForEach(s.alarms) { alarm in
                        ClockGlassCard {
                            HStack(spacing: 14) {
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(String(format: "%02d:%02d", alarm.hour, alarm.minute))
                                        .font(.system(size: 34, weight: .light, design: .rounded))
                                        .monospacedDigit()
                                        .foregroundStyle(alarm.isEnabled ? .primary : .secondary)

                                    HStack(spacing: 6) {
                                        Text(alarm.label.isEmpty ? s.t("Alarme", "Alarm") : alarm.label)
                                            .font(.caption.weight(.medium))
                                            .foregroundStyle(.secondary)
                                        Text("·")
                                            .foregroundStyle(.secondary)
                                        Text(repeatSummary(alarm.repeatDays))
                                            .font(.caption)
                                            .foregroundStyle(s.accentColor)
                                    }
                                }
                                .contentShape(Rectangle())
                                .onTapGesture { onEdit(alarm) }

                                Spacer()

                                VStack(alignment: .trailing, spacing: 10) {
                                    Toggle("", isOn: Binding(
                                        get: { alarm.isEnabled },
                                        set: { _ in s.toggleAlarm(alarm.id) }
                                    ))
                                    .labelsHidden()
                                    .tint(s.accentColor)

                                    Button {
                                        withAnimation(.spring(response: 0.3, dampingFraction: 0.85)) {
                                            s.deleteAlarm(alarm.id)
                                        }
                                    } label: {
                                        Image(systemName: "trash")
                                            .font(.caption)
                                            .foregroundStyle(.secondary)
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }
                    }
                }
            }
            .padding(.horizontal, 18)
            .padding(.top, 8)
            .padding(.bottom, 20)
        }
    }

    private func repeatSummary(_ days: [Int]) -> String {
        if days.isEmpty { return s.t("Une fois", "Once") }
        let sorted = Set(days).sorted()
        if sorted.count == 7 { return s.t("Tous les jours", "Every day") }
        let namesFr = [1: "Lun", 2: "Mar", 3: "Mer", 4: "Jeu", 5: "Ven", 6: "Sam", 7: "Dim"]
        let namesEn = [1: "Mon", 2: "Tue", 3: "Wed", 4: "Thu", 5: "Fri", 6: "Sat", 7: "Sun"]
        let map = s.language == .fr ? namesFr : namesEn
        return sorted.compactMap { map[$0] }.joined(separator: ", ")
    }
}

private struct AlarmEditorSheet: View {
    @EnvironmentObject var s: XOSState
    @Environment(\.dismiss) private var dismiss
    let existing: XOSAlarm?

    @State private var selectedDate: Date = Date()
    @State private var label: String = ""
    @State private var repeatDays: Set<Int> = []

    private var dayLabels: [(Int, String)] {
        s.language == .fr
            ? [(1, "L"), (2, "M"), (3, "M"), (4, "J"), (5, "V"), (6, "S"), (7, "D")]
            : [(1, "M"), (2, "T"), (3, "W"), (4, "T"), (5, "F"), (6, "S"), (7, "S")]
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    DatePicker("", selection: $selectedDate, displayedComponents: .hourAndMinute)
                        .datePickerStyle(.wheel)
                        .labelsHidden()
                        .frame(maxWidth: .infinity)
                }

                Section(s.t("Détails", "Details")) {
                    TextField(s.t("Nom (ex. Réveil)", "Label (e.g. Wake up)"), text: $label)
                }

                Section(s.t("Répétition", "Repeat")) {
                    HStack(spacing: 8) {
                        ForEach(dayLabels, id: \.0) { day, letter in
                            let on = repeatDays.contains(day)
                            Button {
                                if on { repeatDays.remove(day) } else { repeatDays.insert(day) }
                            } label: {
                                Text(letter)
                                    .font(.caption.weight(.bold))
                                    .foregroundStyle(on ? Color.white : .primary)
                                    .frame(maxWidth: .infinity)
                                    .frame(height: 36)
                                    .background(on ? s.accentColor : Color.secondary.opacity(0.18), in: Circle())
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.vertical, 4)
                }
            }
            .navigationTitle(existing == nil ? s.t("Nouvelle alarme", "New alarm") : s.t("Modifier l'alarme", "Edit alarm"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(s.t("Annuler", "Cancel")) { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(s.t("Enregistrer", "Save")) {
                        let comps = Calendar.current.dateComponents([.hour, .minute], from: selectedDate)
                        let h = comps.hour ?? 7
                        let m = comps.minute ?? 0
                        if let existing {
                            let updated = XOSAlarm(
                                id: existing.id,
                                hour: h,
                                minute: m,
                                label: label,
                                isEnabled: true,
                                repeatDays: Array(repeatDays).sorted()
                            )
                            s.updateAlarm(updated)
                        } else {
                            let created = XOSAlarm(
                                hour: h,
                                minute: m,
                                label: label,
                                isEnabled: true,
                                repeatDays: Array(repeatDays).sorted()
                            )
                            s.addAlarm(created)
                        }
                        dismiss()
                    }
                }
            }
            .onAppear {
                if let existing {
                    var comps = Calendar.current.dateComponents([.year, .month, .day], from: Date())
                    comps.hour = existing.hour
                    comps.minute = existing.minute
                    selectedDate = Calendar.current.date(from: comps) ?? Date()
                    label = existing.label
                    repeatDays = Set(existing.repeatDays)
                }
            }
        }
    }
}

// MARK: - 3. Chronomètre
private struct StopwatchTabView: View {
    @EnvironmentObject var s: XOSState

    var body: some View {
        TimelineView(.periodic(from: .now, by: s.stopwatchRunning ? 0.03 : 0.5)) { context in
            let elapsed = s.currentStopwatchElapsed(now: context.date)
            VStack(spacing: 16) {
                ClockGlassCard {
                    VStack(spacing: 22) {
                        Text(formatStopwatch(elapsed))
                            .font(.system(size: 52, weight: .light, design: .rounded))
                            .monospacedDigit()
                            .padding(.top, 12)

                        HStack(spacing: 14) {
                            Button {
                                if s.stopwatchRunning {
                                    s.recordStopwatchLap()
                                } else {
                                    s.resetStopwatch()
                                }
                            } label: {
                                Text(s.stopwatchRunning ? s.t("Tour", "Lap") : s.t("Réinitialiser", "Reset"))
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(.primary)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 14)
                                    .background(Color.secondary.opacity(0.2), in: Capsule())
                            }
                            .buttonStyle(.plain)
                            .disabled(!s.stopwatchRunning && elapsed == 0)

                            Button {
                                s.startPauseStopwatch()
                            } label: {
                                Text(s.stopwatchRunning ? s.t("Pause", "Pause") : s.t("Démarrer", "Start"))
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(.white)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 14)
                                    .background(s.stopwatchRunning ? Color.orange : s.accentColor, in: Capsule())
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .frame(maxWidth: .infinity)
                }
                .padding(.horizontal, 18)
                .padding(.top, 8)

                if !s.stopwatchLaps.isEmpty {
                    let deltas = lapDeltas(s.stopwatchLaps)
                    let minDelta = deltas.count >= 2 ? deltas.min() : nil
                    let maxDelta = deltas.count >= 2 ? deltas.max() : nil

                    ScrollView(showsIndicators: false) {
                        VStack(spacing: 8) {
                            ForEach(Array(s.stopwatchLaps.enumerated()), id: \.offset) { idx, total in
                                let lapNumber = s.stopwatchLaps.count - idx
                                let delta = deltas[idx]
                                let tint: Color = (delta == minDelta) ? .green : (delta == maxDelta ? .red : .primary)

                                ClockGlassCard {
                                    HStack {
                                        Text("\(s.t("Tour", "Lap")) \(lapNumber)")
                                            .font(.subheadline.weight(.medium))
                                            .foregroundStyle(tint)
                                        Spacer()
                                        Text("+\(formatStopwatch(delta))")
                                            .font(.caption.monospacedDigit())
                                            .foregroundStyle(.secondary)
                                        Text(formatStopwatch(total))
                                            .font(.subheadline.weight(.semibold).monospacedDigit())
                                            .foregroundStyle(tint)
                                            .frame(width: 96, alignment: .trailing)
                                    }
                                }
                            }
                        }
                        .padding(.horizontal, 18)
                        .padding(.bottom, 16)
                    }
                } else {
                    Spacer()
                }
            }
        }
    }

    private func lapDeltas(_ lapsDesc: [TimeInterval]) -> [TimeInterval] {
        var result: [TimeInterval] = []
        for i in 0..<lapsDesc.count {
            let prev = i + 1 < lapsDesc.count ? lapsDesc[i + 1] : 0
            result.append(max(0, lapsDesc[i] - prev))
        }
        return result
    }

    private func formatStopwatch(_ t: TimeInterval) -> String {
        let totalCs = Int((t * 100).rounded(.down))
        let cs = totalCs % 100
        let totalSec = totalCs / 100
        let sec = totalSec % 60
        let min = totalSec / 60
        return String(format: "%02d:%02d.%02d", min, sec, cs)
    }
}

// MARK: - 4. Minuteur
private struct TimerTabView: View {
    @EnvironmentObject var s: XOSState
    @State private var pickHours: Int = 0
    @State private var pickMinutes: Int = 5
    @State private var pickSeconds: Int = 0

    private let presets: [(String, Int)] = [
        ("1 min", 60),
        ("5 min", 300),
        ("10 min", 600),
        ("15 min", 900),
        ("30 min", 1800)
    ]

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 16) {
                ClockGlassCard {
                    VStack(spacing: 20) {
                        ZStack {
                            Circle()
                                .stroke(Color.secondary.opacity(0.2), lineWidth: 10)
                            Circle()
                                .trim(from: 0, to: progress)
                                .stroke(
                                    s.accentColor,
                                    style: StrokeStyle(lineWidth: 10, lineCap: .round)
                                )
                                .rotationEffect(.degrees(-90))
                                .animation(.linear(duration: 0.3), value: progress)

                            VStack(spacing: 4) {
                                Text(formatTimer(s.timerRemainingSeconds))
                                    .font(.system(size: 40, weight: .light, design: .rounded))
                                    .monospacedDigit()
                                Text(s.timerRunning ? s.t("En cours", "Running") : s.t("Prêt", "Ready"))
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }
                        .frame(width: 210, height: 210)
                        .padding(.top, 8)

                        HStack(spacing: 14) {
                            Button {
                                s.resetTimer()
                            } label: {
                                Text(s.t("Réinitialiser", "Reset"))
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(.primary)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 14)
                                    .background(Color.secondary.opacity(0.2), in: Capsule())
                            }
                            .buttonStyle(.plain)

                            Button {
                                s.startPauseTimer()
                            } label: {
                                Text(s.timerRunning ? s.t("Pause", "Pause") : s.t("Démarrer", "Start"))
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(.white)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 14)
                                    .background(s.timerRunning ? Color.orange : s.accentColor, in: Capsule())
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .frame(maxWidth: .infinity)
                }

                // Préréglages rapides
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(presets, id: \.1) { title, secs in
                            Button {
                                s.setTimerDuration(seconds: secs)
                                pickHours = secs / 3600
                                pickMinutes = (secs % 3600) / 60
                                pickSeconds = secs % 60
                            } label: {
                                Text(title)
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(s.timerTotalSeconds == secs ? Color.white : .primary)
                                    .padding(.horizontal, 14)
                                    .padding(.vertical, 9)
                                    .background(
                                        s.timerTotalSeconds == secs
                                            ? AnyShapeStyle(s.accentColor)
                                            : AnyShapeStyle(.ultraThinMaterial),
                                        in: Capsule()
                                    )
                                    .overlay(
                                        Capsule().stroke(s.isDark ? Color.white.opacity(0.12) : Color.black.opacity(0.08), lineWidth: 1)
                                    )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.horizontal, 2)
                }

                // Sélecteur personnalisé H / M / S
                if !s.timerRunning {
                    ClockGlassCard {
                        VStack(spacing: 10) {
                            Text(s.t("Durée personnalisée", "Custom duration"))
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(.secondary)
                                .frame(maxWidth: .infinity, alignment: .leading)

                            HStack(spacing: 0) {
                                Picker("H", selection: $pickHours) {
                                    ForEach(0..<24, id: \.self) { Text("\($0) h").tag($0) }
                                }
                                .pickerStyle(.wheel)
                                Picker("M", selection: $pickMinutes) {
                                    ForEach(0..<60, id: \.self) { Text("\($0) min").tag($0) }
                                }
                                .pickerStyle(.wheel)
                                Picker("S", selection: $pickSeconds) {
                                    ForEach(0..<60, id: \.self) { Text("\($0) s").tag($0) }
                                }
                                .pickerStyle(.wheel)
                            }
                            .frame(height: 110)
                            .onChange(of: pickHours) { _ in applyCustom() }
                            .onChange(of: pickMinutes) { _ in applyCustom() }
                            .onChange(of: pickSeconds) { _ in applyCustom() }
                        }
                    }
                }
            }
            .padding(.horizontal, 18)
            .padding(.top, 8)
            .padding(.bottom, 20)
        }
    }

    private var progress: CGFloat {
        guard s.timerTotalSeconds > 0 else { return 0 }
        return CGFloat(s.timerRemainingSeconds) / CGFloat(s.timerTotalSeconds)
    }

    private func applyCustom() {
        let total = pickHours * 3600 + pickMinutes * 60 + pickSeconds
        if total > 0 {
            s.setTimerDuration(seconds: total)
        }
    }

    private func formatTimer(_ secs: Int) -> String {
        let h = secs / 3600
        let m = (secs % 3600) / 60
        let sec = secs % 60
        if h > 0 {
            return String(format: "%d:%02d:%02d", h, m, sec)
        }
        return String(format: "%02d:%02d", m, sec)
    }
}
