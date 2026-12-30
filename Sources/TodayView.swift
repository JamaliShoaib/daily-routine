import SwiftUI

struct TodayView: View {
    @EnvironmentObject private var store: Store
    @Environment(\.scenePhase) private var phase
    /// 0 is today, -1 yesterday. Older days can be corrected up to a week back.
    @State private var offset = 0
    @State private var showWorkout = false

    var body: some View {
        // Redraws each minute, so the next prayer and the date stay right while the app is open.
        TimelineView(.everyMinute) { context in
            content(now: context.date)
        }
        .onChange(of: phase) { _, new in
            if new == .background { offset = 0 }
        }
    }

    private func content(now: Date) -> some View {
        let date = Day.add(offset, to: now)
        let log = store.log(date)
        return NavigationStack {
            List {
                Section {
                    header(now: now, date: date, log: log)
                        .listRowInsets(EdgeInsets())
                        .listRowBackground(Color.clear)
                }
                prayers(now: now, date: date, log: log)
                exercise(date: date, log: log)
                water(date: date, log: log)
                sleep(date: date, log: log)
                habits(date: date, log: log)
            }
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button { offset -= 1 } label: { Image(systemName: "chevron.left") }
                        .disabled(offset <= -7)
                        .accessibilityLabel("Previous day")
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button { offset += 1 } label: { Image(systemName: "chevron.right") }
                        .disabled(offset >= 0)
                        .accessibilityLabel("Next day")
                }
            }
            .sensoryFeedback(.success, trigger: log.done.count)
            .fullScreenCover(isPresented: $showWorkout) {
                WorkoutView(date: date).environmentObject(store)
            }
        }
    }

    private var title: String {
        switch offset {
        case 0: return "Today"
        case -1: return "Yesterday"
        default: return "\(-offset) days ago"
        }
    }

    // MARK: Header

    private func header(now: Date, date: Date, log: DayLog) -> some View {
        HStack(spacing: 18) {
            ZStack {
                Circle().stroke(.white.opacity(0.22), lineWidth: 11)
                Circle()
                    .trim(from: 0, to: log.score)
                    .stroke(.white, style: StrokeStyle(lineWidth: 11, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                    .animation(.easeOut, value: log.score)
                Text("\(Int((log.score * 100).rounded()))%").font(.title2.bold()).monospacedDigit()
            }
            .frame(width: 98, height: 98)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("\(Int((log.score * 100).rounded())) percent of the day done")

            VStack(alignment: .leading, spacing: 5) {
                Text(date.formatted(.dateTime.weekday(.wide).day().month(.wide))).font(.headline)
                if offset == 0, let next = store.nextPrayer(after: now) {
                    Text("\(next.0.name) at \(store.clockText(next.1))").font(.title3.bold())
                    Text(wait(from: now, to: next.1)).font(.subheadline)
                }
                Label(streakText, systemImage: "flame.fill").font(.subheadline.bold())
            }
            Spacer(minLength: 0)
        }
        .foregroundStyle(.white)
        .padding(18)
        .background(LinearGradient(colors: Theme.sky(now), startPoint: .top, endPoint: .bottom))
        .clipShape(RoundedRectangle(cornerRadius: 20))
    }

    private var streakText: String {
        let n = store.streak()
        return n == 0 ? "No streak yet" : "\(n)-day streak"
    }

    private func wait(from now: Date, to time: Date) -> String {
        let minutes = max(1, Int((time.timeIntervalSince(now) / 60).rounded(.up)))
        if minutes < 60 { return "in \(minutes) min" }
        return "in \(minutes / 60) h \(minutes % 60) min"
    }

    // MARK: Sections

    private func prayers(now: Date, date: Date, log: DayLog) -> some View {
        let times = store.prayerTimes(date)
        return Section("Prayers, \(store.city.name)") {
            ForEach(Prayer.allCases) { prayer in
                TickRow(title: prayer.name,
                        detail: times[prayer].map { store.clockText($0) } ?? "",
                        on: log.prayers.contains(prayer)) {
                    store.change(date) { $0.prayers.formSymmetricDifference([prayer]) }
                }
            }
        }
    }

    private func exercise(date: Date, log: DayLog) -> some View {
        let plan = store.plan(date)
        let share = store.workout(log, plan)
        return Section("Exercise") {
            if plan.isRest {
                Label("Rest day. Nothing to tick.", systemImage: "leaf")
            } else {
                Button { showWorkout = true } label: {
                    HStack {
                        VStack(alignment: .leading, spacing: 6) {
                            Text(plan.title).font(.body.weight(.semibold))
                            ProgressView(value: share)
                            Text(plan.exercises.map { $0.name }.joined(separator: ", "))
                                .font(.subheadline).foregroundStyle(.secondary)
                        }
                        Text(share >= 0.999 ? "Done" : share > 0 ? "Continue" : "Start")
                            .font(.body.bold())
                            .foregroundStyle(Theme.accent)
                            .padding(.leading, 10)
                    }
                }
                .foregroundStyle(.primary)
            }
        }
    }

    private func water(date: Date, log: DayLog) -> some View {
        let goal = store.data.settings.waterGoal
        return Section("Water") {
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 6) {
                    ForEach(0..<max(goal, 1), id: \.self) { i in
                        Image(systemName: i < log.water ? "drop.fill" : "drop")
                            .foregroundStyle(i < log.water ? Color.blue : Color.secondary)
                    }
                }
                .font(goal > 10 ? .caption : .title3)
                .accessibilityHidden(true)
                HStack {
                    Text("\(log.water) of \(goal) glasses").monospacedDigit()
                    Spacer()
                    Button { store.change(date) { $0.water = max(0, $0.water - 1) } } label: {
                        Image(systemName: "minus").frame(width: 30, height: 28)
                    }
                    .disabled(log.water == 0)
                    .accessibilityLabel("Remove a glass")
                    Button { store.change(date) { $0.water = min(40, $0.water + 1) } } label: {
                        Image(systemName: "plus").frame(width: 30, height: 28)
                    }
                    .accessibilityLabel("Add a glass")
                }
                .buttonStyle(.bordered)
            }
            .padding(.vertical, 4)
        }
    }

    private func sleep(date: Date, log: DayLog) -> some View {
        let goal = store.data.settings.sleepGoal
        return Section("Sleep last night") {
            if let hours = log.sleep {
                Stepper(value: Binding(get: { hours }, set: { new in store.change(date) { $0.sleep = new } }),
                        in: 0...16, step: 0.5) {
                    Text("\(hours.formatted()) of \(goal.formatted()) hours").monospacedDigit()
                }
                Button("Clear") { store.change(date) { $0.sleep = nil } }
            } else {
                Button("Log sleep") { store.change(date) { $0.sleep = goal } }
            }
        }
    }

    private func habits(date: Date, log: DayLog) -> some View {
        Section("Habits") {
            if store.data.habits.isEmpty {
                Text("Add habits in Settings.").foregroundStyle(.secondary)
            }
            ForEach(store.data.habits) { habit in
                TickRow(title: habit.name, detail: "", on: log.habits.contains(habit.id)) {
                    store.change(date) { $0.habits.formSymmetricDifference([habit.id]) }
                }
            }
        }
    }
}

struct TickRow: View {
    let title: String
    let detail: String
    let on: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 12) {
                Image(systemName: on ? "checkmark.circle.fill" : "circle")
                    .font(.title2)
                    .foregroundStyle(on ? Theme.accent : Color.secondary)
                Text(title)
                Spacer()
                Text(detail).foregroundStyle(.secondary).monospacedDigit()
            }
            .contentShape(Rectangle())
        }
        .foregroundStyle(.primary)
        .accessibilityAddTraits(on ? .isSelected : [])
    }
}
