import SwiftUI
import UniformTypeIdentifiers

struct BackupFile: Transferable {
    let data: Data
    static var transferRepresentation: some TransferRepresentation {
        DataRepresentation(exportedContentType: .json) { $0.data }
            .suggestedFileName("daily-routine-backup.json")
    }
}

struct SettingsView: View {
    @EnvironmentObject private var store: Store
    @State private var newHabit = ""
    @State private var importing = false
    @State private var pending: AppData?
    @State private var denied = false

    private var confirmRestore: Binding<Bool> {
        Binding(get: { pending != nil }, set: { if !$0 { pending = nil } })
    }

    var body: some View {
        NavigationStack {
            Form {
                habits
                goals
                prayer
                reminders
                backup
            }
            .navigationTitle("Settings")
            .onDisappear { apply() }
            .fileImporter(isPresented: $importing, allowedContentTypes: [.json]) { read($0) }
            .alert("Replace everything with this backup?", isPresented: confirmRestore, presenting: pending) { saved in
                Button("Replace", role: .destructive) {
                    store.data = saved
                    apply()
                }
                Button("Cancel", role: .cancel) {}
            } message: { saved in
                Text("The backup holds \(saved.days.count) days. What is in the app now will be lost.")
            }
            .alert("Notifications are off", isPresented: $denied) {
                Button("OK", role: .cancel) {}
            } message: {
                Text("Allow them in the iPhone's Settings, under Notifications, Daily routine.")
            }
        }
    }

    private func apply() {
        store.rateToday()
        Reminders.refresh(store)
    }

    // MARK: Sections

    private var habits: some View {
        Section {
            ForEach($store.data.habits) { $habit in
                TextField("Habit", text: $habit.name)
            }
            .onDelete { store.data.habits.remove(atOffsets: $0) }
            HStack {
                TextField("New habit", text: $newHabit).onSubmit(addHabit)
                Button("Add", action: addHabit).disabled(cleanHabit.isEmpty)
            }
        } header: {
            Text("Habits")
        } footer: {
            Text("Swipe left on a habit to delete it.")
        }
    }

    private var cleanHabit: String { newHabit.trimmingCharacters(in: .whitespacesAndNewlines) }

    private func addHabit() {
        guard !cleanHabit.isEmpty else { return }
        store.data.habits.append(Habit(name: cleanHabit))
        newHabit = ""
    }

    private var goals: some View {
        Section("Goals") {
            Stepper("Water: \(store.data.settings.waterGoal) glasses", value: $store.data.settings.waterGoal, in: 1...16)
            Stepper("Sleep: \(store.data.settings.sleepGoal.formatted()) hours",
                    value: $store.data.settings.sleepGoal, in: 7...10, step: 0.5)
            Stepper("Rest between sets: \(store.data.settings.restSeconds) sec",
                    value: $store.data.settings.restSeconds, in: 15...240, step: 15)
            Stepper("Day counts at \(store.data.settings.streakPercent)%",
                    value: $store.data.settings.streakPercent, in: 50...100, step: 10)
        }
    }

    private var prayer: some View {
        Section {
            Picker("City", selection: $store.data.settings.city) {
                ForEach(City.all) { Text($0.name).tag($0.name) }
            }
            Picker("Asr", selection: $store.data.settings.hanafiAsr) {
                Text("Standard").tag(false)
                Text("Hanafi").tag(true)
            }
            DisclosureGroup("Adjust minutes") {
                ForEach(Prayer.allCases) { prayer in
                    Stepper("\(prayer.name): \(offset(prayer).wrappedValue) min", value: offset(prayer), in: -30...30)
                }
            }
        } header: {
            Text("Prayer times")
        } footer: {
            Text("Times are calculated on your phone and can differ from your mosque by a few minutes. Use Adjust minutes to match it.")
        }
    }

    private func offset(_ prayer: Prayer) -> Binding<Int> {
        Binding(get: { store.data.settings.prayerOffsets[prayer.rawValue] ?? 0 },
                set: { store.data.settings.prayerOffsets[prayer.rawValue] = $0 })
    }

    private var reminders: some View {
        Section {
            Toggle("Prayers", isOn: reminder(\.remindPrayer))
            Toggle("Exercise", isOn: reminder(\.remindExercise))
            if store.data.settings.remindExercise {
                DatePicker("Exercise at", selection: clock(\.exerciseMinute), displayedComponents: .hourAndMinute)
            }
            Toggle("Water", isOn: reminder(\.remindWater))
            Toggle("Bedtime", isOn: reminder(\.remindBed))
            if store.data.settings.remindBed {
                DatePicker("Bedtime at", selection: clock(\.bedMinute), displayedComponents: .hourAndMinute)
            }
        } header: {
            Text("Reminders")
        } footer: {
            Text("Prayer reminders are set for the next \(Reminders.prayerDays) days each time you open the app.")
        }
    }

    private func reminder(_ path: WritableKeyPath<AppSettings, Bool>) -> Binding<Bool> {
        Binding(get: { store.data.settings[keyPath: path] }, set: { on in
            guard on else {
                store.data.settings[keyPath: path] = false
                Reminders.refresh(store)
                return
            }
            Task { @MainActor in
                if await Reminders.ask() {
                    store.data.settings[keyPath: path] = true
                    Reminders.refresh(store)
                } else {
                    denied = true
                }
            }
        })
    }

    private func clock(_ path: WritableKeyPath<AppSettings, Int>) -> Binding<Date> {
        Binding(get: { Day.clock(store.data.settings[keyPath: path]) }, set: {
            store.data.settings[keyPath: path] = Day.minute($0)
            Reminders.refresh(store)
        })
    }

    private var backup: some View {
        Section {
            ShareLink("Save a backup",
                      item: BackupFile(data: (try? JSONEncoder().encode(store.data)) ?? Data()),
                      preview: SharePreview("Daily routine backup"))
            Button("Restore a backup") { importing = true }
        } header: {
            Text("Your data")
        } footer: {
            Text("Everything stays on this phone. Deleting the app deletes it, so save a backup now and then.")
        }
    }

    private func read(_ result: Result<URL, Error>) {
        guard case .success(let url) = result else { return }
        let scoped = url.startAccessingSecurityScopedResource()
        defer { if scoped { url.stopAccessingSecurityScopedResource() } }
        if let raw = try? Data(contentsOf: url), let saved = Store.decode(raw) {
            pending = saved
        } else {
            store.problem = "That file is not a Daily routine backup."
        }
    }
}
