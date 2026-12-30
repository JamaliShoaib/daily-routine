import SwiftUI
import UIKit

struct WorkoutView: View {
    @EnvironmentObject private var store: Store
    @Environment(\.dismiss) private var dismiss
    let date: Date
    @State private var timerEnd: Date?
    @State private var timerName = ""
    @State private var finished = 0

    var body: some View {
        let plan = store.plan(date)
        let log = store.log(date)
        NavigationStack {
            List {
                ForEach(plan.exercises) { exercise in
                    Section {
                        row(exercise, done: min(exercise.sets, log.sets[exercise.id] ?? 0))
                    }
                }
                Section {
                    Text("Stop if you feel sharp pain, chest pain or dizziness.")
                        .font(.footnote).foregroundStyle(.secondary)
                }
            }
            .navigationTitle(plan.title)
            .safeAreaInset(edge: .bottom) { timerBar }
            .toolbar {
                ToolbarItem(placement: .confirmationAction) { Button("Close") { dismiss() } }
            }
            .sensoryFeedback(.success, trigger: finished)
        }
        .onAppear { UIApplication.shared.isIdleTimerDisabled = true }
        .onDisappear { UIApplication.shared.isIdleTimerDisabled = false }
        .task(id: timerEnd) {
            guard let end = timerEnd else { return }
            let left = end.timeIntervalSinceNow
            if left > 0 { try? await Task.sleep(for: .seconds(left)) }
            if !Task.isCancelled {
                finished += 1
                timerEnd = nil
            }
        }
    }

    private func row(_ exercise: Exercise, done: Int) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline) {
                Text(exercise.name).font(.title3.bold())
                Spacer()
                Text(exercise.summary).foregroundStyle(.secondary)
            }
            if !exercise.note.isEmpty {
                Text(exercise.note).font(.subheadline).foregroundStyle(.secondary)
            }
            GuideView(name: exercise.name)
            if exercise.unit != .reps {
                Button("Start \(exercise.amount) \(exercise.unit.short) timer", systemImage: "timer") {
                    let seconds = exercise.unit == .minutes ? exercise.amount * 60 : exercise.amount
                    start(exercise.name, seconds)
                }
                .buttonStyle(.bordered)
            }
            HStack {
                Button(done >= exercise.sets ? "All sets done" : "Finish set \(done + 1) of \(exercise.sets)") {
                    store.change(date) { $0.sets[exercise.id] = done + 1 }
                    if done + 1 < exercise.sets { start("Rest", store.data.settings.restSeconds) }
                }
                .buttonStyle(.borderedProminent)
                .disabled(done >= exercise.sets)
                if done > 0 {
                    Button("Undo") { store.change(date) { $0.sets[exercise.id] = done - 1 } }
                        .buttonStyle(.bordered)
                }
            }
        }
        .padding(.vertical, 4)
    }

    private func start(_ name: String, _ seconds: Int) {
        guard seconds > 0 else { return }
        timerName = name
        timerEnd = Date().addingTimeInterval(Double(seconds))
    }

    @ViewBuilder private var timerBar: some View {
        if let end = timerEnd {
            HStack {
                Text(timerName).font(.headline)
                Spacer()
                Text(timerInterval: Date()...max(end, Date()), countsDown: true)
                    .font(.title.bold()).monospacedDigit()
                    .multilineTextAlignment(.trailing)
                Button("Skip") { timerEnd = nil }.buttonStyle(.bordered)
            }
            .padding()
            .background(.regularMaterial)
        }
    }
}

struct PlanView: View {
    @EnvironmentObject private var store: Store

    var body: some View {
        NavigationStack {
            List {
                ForEach(0..<7, id: \.self) { index in
                    NavigationLink {
                        PlanEditor(index: index)
                    } label: {
                        VStack(alignment: .leading, spacing: 3) {
                            Text(Day.names[index]).font(.subheadline).foregroundStyle(.secondary)
                            Text(store.data.plan[index].title).font(.headline)
                            Text(text(store.data.plan[index])).font(.subheadline).foregroundStyle(.secondary)
                        }
                        .padding(.vertical, 3)
                    }
                }
            }
            .navigationTitle("Weekly plan")
        }
    }

    private func text(_ plan: DayPlan) -> String {
        if plan.isRest { return "No exercises" }
        return plan.exercises.map { "\($0.name) \($0.summary)" }.joined(separator: ", ")
    }
}

struct PlanEditor: View {
    @EnvironmentObject private var store: Store
    let index: Int

    var body: some View {
        Form {
            Section("Name of the day") {
                TextField("Name", text: $store.data.plan[index].title)
            }
            ForEach($store.data.plan[index].exercises) { $exercise in
                Section {
                    TextField("Exercise", text: $exercise.name).font(.headline)
                    Stepper("Sets: \(exercise.sets)", value: $exercise.sets, in: 1...10)
                    Stepper("\(exercise.unit.rawValue.capitalized): \(exercise.amount)", value: $exercise.amount, in: 1...300)
                    Picker("Count in", selection: $exercise.unit) {
                        ForEach(ExerciseUnit.allCases) { Text($0.rawValue.capitalized).tag($0) }
                    }
                    TextField("Note", text: $exercise.note)
                    GuideView(name: exercise.name)
                    Button("Remove exercise", role: .destructive) {
                        let id = exercise.id
                        store.data.plan[index].exercises.removeAll { $0.id == id }
                    }
                }
            }
            Section {
                Button("Add exercise", systemImage: "plus") {
                    store.data.plan[index].exercises.append(
                        Exercise(name: "New exercise", sets: 3, amount: 10, unit: .reps))
                }
            } footer: {
                Text("A day with no exercises is a rest day.")
            }
        }
        .navigationTitle(Day.names[index])
        .onDisappear {
            store.rateToday()
            Reminders.refresh(store)
        }
    }
}
