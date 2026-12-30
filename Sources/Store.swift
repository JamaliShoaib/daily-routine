import Foundation
import SwiftUI

@MainActor
final class Store: ObservableObject {
    @Published var data: AppData { didSet { save() } }
    @Published var problem: String?

    private let file: URL

    init() {
        let folder = URL.applicationSupportDirectory
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let url = folder.appending(path: "routine.json")
        file = url
        var loaded = AppData()
        var note: String?
        if let raw = try? Data(contentsOf: url) {
            if let saved = Store.decode(raw) {
                loaded = saved
            } else {
                // Keep the unreadable file instead of overwriting it.
                let aside = folder.appending(path: "routine-unreadable-\(Int(Date().timeIntervalSince1970)).json")
                try? FileManager.default.moveItem(at: url, to: aside)
                note = "Your saved data could not be read, so the app started fresh. Restore a backup from Settings."
            }
        }
        data = loaded
        problem = note
    }

    static func decode(_ raw: Data) -> AppData? {
        guard let d = try? JSONDecoder().decode(AppData.self, from: raw), d.plan.count == 7 else { return nil }
        return d
    }

    private func save() {
        do {
            try JSONEncoder().encode(data).write(to: file, options: .atomic)
        } catch {
            problem = "Your last change could not be saved. Check the free space on your phone."
        }
    }

    // MARK: Days

    func log(_ date: Date) -> DayLog { data.days[Day.key(date)] ?? DayLog() }
    func plan(_ date: Date) -> DayPlan { data.plan[Day.weekday(date)] }

    func change(_ date: Date, _ edit: (inout DayLog) -> Void) {
        var day = log(date)
        edit(&day)
        rate(&day, date)
        data.days[Day.key(date)] = day
    }

    /// Call after the plan, goals or habits change. Only today is rated again.
    func rateToday() {
        let now = Date()
        if data.days[Day.key(now)] != nil { change(now) { _ in } }
    }

    func workout(_ day: DayLog, _ plan: DayPlan) -> Double {
        let total = plan.exercises.reduce(0) { $0 + $1.sets }
        guard total > 0 else { return 1 }
        let made = plan.exercises.reduce(0) { $0 + min($1.sets, day.sets[$1.id] ?? 0) }
        return Double(made) / Double(total)
    }

    private func rate(_ day: inout DayLog, _ date: Date) {
        let s = data.settings
        let today = plan(date)
        var parts: [Area: Double] = [
            .prayer: Double(day.prayers.count) / Double(Prayer.allCases.count),
            .water: min(1, Double(day.water) / Double(max(1, s.waterGoal))),
            .sleep: min(1, (day.sleep ?? 0) / max(1, s.sleepGoal))
        ]
        if !today.isRest { parts[.exercise] = workout(day, today) }
        if !data.habits.isEmpty {
            let made = data.habits.filter { day.habits.contains($0.id) }.count
            parts[.habits] = Double(made) / Double(data.habits.count)
        }
        day.score = parts.values.reduce(0, +) / Double(parts.count)
        day.done = Set(parts.filter { $0.value >= 0.999 }.map { $0.key })
        if today.isRest { day.done.insert(.exercise) }
    }

    // MARK: Streaks

    func counts(_ date: Date, _ area: Area?) -> Bool {
        guard let day = data.days[Day.key(date)] else { return false }
        if let area { return day.done.contains(area) }
        return day.score * 100 >= Double(data.settings.streakPercent) - 0.001
    }

    /// An unfinished today does not break a streak; a missed yesterday does.
    func streak(_ area: Area? = nil) -> Int {
        var date = Date()
        if !counts(date, area) { date = Day.add(-1, to: date) }
        var n = 0
        while counts(date, area) {
            n += 1
            date = Day.add(-1, to: date)
        }
        return n
    }

    func bestStreak() -> Int {
        guard let first = data.days.keys.min() else { return 0 }
        var best = 0, run = 0
        var date = Date()
        while Day.key(date) >= first {
            run = counts(date, nil) ? run + 1 : 0
            best = max(best, run)
            date = Day.add(-1, to: date)
        }
        return best
    }

    // MARK: Prayers

    var city: City { City.named(data.settings.city) }

    func prayerTimes(_ date: Date) -> [Prayer: Date] {
        let c = Day.calendar.dateComponents([.year, .month, .day], from: date)
        let raw = PrayerTimes.times(year: c.year ?? 2027, month: c.month ?? 1, day: c.day ?? 1,
                                    city: city, hanafi: data.settings.hanafiAsr)
        var result: [Prayer: Date] = [:]
        for (prayer, time) in raw {
            let shift = data.settings.prayerOffsets[prayer.rawValue] ?? 0
            result[prayer] = time.addingTimeInterval(Double(shift) * 60)
        }
        return result
    }

    func nextPrayer(after now: Date) -> (Prayer, Date)? {
        for offset in 0...1 {
            let times = prayerTimes(Day.add(offset, to: now))
            for prayer in Prayer.allCases {
                if let time = times[prayer], time > now { return (prayer, time) }
            }
        }
        return nil
    }

    func clockText(_ time: Date) -> String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.timeZone = city.timeZone
        f.dateFormat = "h:mm a"
        return f.string(from: time)
    }
}
