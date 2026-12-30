import Charts
import SwiftUI

struct WeightEntry: Codable, Identifiable, Hashable {
    var id = UUID()
    var date: Date
    var kg: Double
}

extension Store {
    /// Oldest first.
    var weights: [WeightEntry] { (data.weights ?? []).sorted { $0.date < $1.date } }

    /// One entry per day: saving again on the same day replaces it.
    func saveWeight(_ kg: Double, on date: Date) {
        var list = (data.weights ?? []).filter { Day.key($0.date) != Day.key(date) }
        list.append(WeightEntry(date: date, kg: kg))
        data.weights = list
    }

    func removeWeight(_ id: UUID) {
        data.weights?.removeAll { $0.id == id }
    }
}

struct WeightView: View {
    @EnvironmentObject private var store: Store
    @State private var text = ""
    @State private var date = Date()
    @FocusState private var typing: Bool

    /// Accepts a comma or a point, and any script's digits. Nil when it is not a sensible weight.
    static func parse(_ text: String) -> Double? {
        let plain = text.map { ch -> String in
            if let digit = ch.wholeNumberValue { return String(digit) }
            return ch == "," || ch == "٫" ? "." : String(ch)
        }.joined().trimmingCharacters(in: .whitespaces)
        guard let kg = Double(plain), (20...400).contains(kg) else { return nil }
        return (kg * 10).rounded() / 10
    }

    var body: some View {
        let list = store.weights
        return List {
            Section("New entry") {
                HStack {
                    TextField("Weight", text: $text).keyboardType(.decimalPad).focused($typing)
                    Text("kg").foregroundStyle(.secondary)
                }
                DatePicker("Date", selection: $date, in: ...Date(), displayedComponents: .date)
                Button("Save weight") {
                    guard let kg = Self.parse(text) else { return }
                    store.saveWeight(kg, on: date)
                    text = ""
                    date = Date()
                    typing = false
                }
                .disabled(Self.parse(text) == nil)
            }
            if list.count > 1 {
                Section("Trend") { chart(list) }
            }
            Section {
                ForEach(list.reversed()) { entry in
                    HStack {
                        Text(entry.date.formatted(date: .abbreviated, time: .omitted))
                        Spacer()
                        Text("\(entry.kg.formatted()) kg").monospacedDigit()
                    }
                    .swipeActions {
                        Button("Delete", role: .destructive) { store.removeWeight(entry.id) }
                    }
                }
            } header: {
                Text("Entries")
            } footer: {
                Text(list.isEmpty ? "Once a week is enough, at the same time of day."
                     : "Weight moves up and down from day to day. Look at the trend over several weeks.")
            }
        }
        .navigationTitle("Weight")
    }

    private func chart(_ list: [WeightEntry]) -> some View {
        let values = list.map { $0.kg }
        let low = (values.min() ?? 0) - 1
        let high = (values.max() ?? 0) + 1
        return Chart(list) { entry in
            LineMark(x: .value("Date", entry.date), y: .value("Weight", entry.kg))
            PointMark(x: .value("Date", entry.date), y: .value("Weight", entry.kg))
        }
        .chartYScale(domain: low...high)
        .foregroundStyle(Theme.accent)
        .frame(height: 200)
        .padding(.vertical, 6)
    }
}
