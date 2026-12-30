import SwiftUI

struct ProgressScreen: View {
    @EnvironmentObject private var store: Store

    var body: some View {
        NavigationStack {
            List {
                Section {
                    HStack {
                        figure(store.streak(), "Current streak")
                        Divider()
                        figure(store.bestStreak(), "Best streak")
                    }
                    .padding(.vertical, 6)
                } footer: {
                    Text("A day counts when you finish at least \(store.data.settings.streakPercent)% of it.")
                }
                Section("Last 5 weeks") { grid }
                Section {
                    NavigationLink { WeightView() } label: {
                        HStack {
                            Label("Weight log", systemImage: "scalemass")
                            Spacer()
                            Text(store.weights.last.map { "\($0.kg.formatted()) kg" } ?? "Add")
                                .foregroundStyle(.secondary)
                        }
                    }
                }
                Section("Streak by area") {
                    ForEach(Area.allCases) { area in
                        HStack {
                            Label(area.name, systemImage: area.symbol)
                            Spacer()
                            Text(days(store.streak(area))).monospacedDigit().foregroundStyle(.secondary)
                        }
                    }
                }
            }
            .navigationTitle("Progress")
        }
    }

    private func days(_ n: Int) -> String { n == 1 ? "1 day" : "\(n) days" }

    private func figure(_ n: Int, _ label: String) -> some View {
        VStack(spacing: 2) {
            Text("\(n)").font(.system(size: 46, weight: .bold, design: .rounded)).monospacedDigit()
            Text(label).font(.subheadline).foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .combine)
    }

    /// Full weeks, Monday first, ending with the current week.
    private var grid: some View {
        let today = Date()
        let start = Day.add(-28 - Day.weekday(today), to: today)
        let columns = Array(repeating: GridItem(.flexible(), spacing: 6), count: 7)
        return LazyVGrid(columns: columns, spacing: 6) {
            ForEach(0..<7, id: \.self) { i in
                Text(String(Day.names[i].prefix(1))).font(.caption).foregroundStyle(.secondary)
            }
            ForEach(0..<35, id: \.self) { i in
                cell(Day.add(i, to: start), today: today)
            }
        }
        .padding(.vertical, 6)
    }

    private func cell(_ date: Date, today: Date) -> some View {
        let future = Day.key(date) > Day.key(today)
        let score = store.log(date).score
        let number = Day.calendar.component(.day, from: date)
        return Text("\(number)")
            .font(.footnote).monospacedDigit()
            .frame(maxWidth: .infinity, minHeight: 38)
            .foregroundStyle(score > 0.6 ? Color.white : Color.primary)
            .background(Theme.accent.opacity(future ? 0 : 0.10 + 0.90 * score), in: RoundedRectangle(cornerRadius: 8))
            .opacity(future ? 0.35 : 1)
            .accessibilityLabel(future ? "\(number)" : "\(number), \(Int((score * 100).rounded())) percent")
    }
}
