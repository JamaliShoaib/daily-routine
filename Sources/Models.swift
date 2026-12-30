import Foundation

enum ExerciseUnit: String, Codable, CaseIterable, Identifiable {
    case reps, seconds, minutes
    var id: String { rawValue }
    var short: String {
        switch self {
        case .reps: return "reps"
        case .seconds: return "sec"
        case .minutes: return "min"
        }
    }
}

struct Exercise: Codable, Identifiable, Hashable {
    var id = UUID()
    var name: String
    var sets: Int
    var amount: Int
    var unit: ExerciseUnit
    var note: String = ""

    var summary: String {
        sets == 1 ? "\(amount) \(unit.short)" : "\(sets) × \(amount) \(unit.short)"
    }
}

struct DayPlan: Codable, Hashable {
    var title: String
    var exercises: [Exercise]
    var isRest: Bool { exercises.isEmpty }
}

struct Habit: Codable, Identifiable, Hashable {
    var id = UUID()
    var name: String
}

enum Area: String, Codable, CaseIterable, Identifiable {
    case prayer, exercise, water, sleep, habits
    var id: String { rawValue }
    var name: String { rawValue == "prayer" ? "Prayers" : rawValue.capitalized }
    var symbol: String {
        switch self {
        case .prayer: return "moon.stars.fill"
        case .exercise: return "figure.strengthtraining.traditional"
        case .water: return "drop.fill"
        case .sleep: return "bed.double.fill"
        case .habits: return "checklist"
        }
    }
}

struct DayLog: Codable {
    var prayers: Set<Prayer> = []
    var sets: [UUID: Int] = [:]
    var water = 0
    var sleep: Double?
    var habits: Set<UUID> = []
    /// Saved with the day, so later changes to the plan or goals do not rewrite history.
    var score = 0.0
    var done: Set<Area> = []
}

struct AppSettings: Codable {
    var city = "Dubai"
    var hanafiAsr = false
    var prayerOffsets: [String: Int] = [:]
    var waterGoal = 8
    var sleepGoal = 7.5
    var restSeconds = 60
    var streakPercent = 80
    var remindPrayer = false
    var remindExercise = false
    var exerciseMinute = 18 * 60
    var remindWater = false
    var remindBed = false
    var bedMinute = 22 * 60 + 30
}

struct AppData: Codable {
    var settings = AppSettings()
    /// Seven entries, Monday first.
    var plan = AppData.starterPlan
    var habits = [Habit(name: "Read for 10 minutes"), Habit(name: "No phone before bed")]
    var days: [String: DayLog] = [:]
    /// Optional, so data saved before the weight log existed still opens.
    var weights: [WeightEntry]?

    static let starterPlan: [DayPlan] = [
        DayPlan(title: "Legs", exercises: [
            Exercise(name: "Squats", sets: 3, amount: 12, unit: .reps),
            Exercise(name: "Lunges", sets: 3, amount: 8, unit: .reps, note: "Each side"),
            Exercise(name: "Glute bridges", sets: 3, amount: 12, unit: .reps)
        ]),
        DayPlan(title: "Brisk walk", exercises: [
            Exercise(name: "Brisk walk", sets: 1, amount: 25, unit: .minutes)
        ]),
        DayPlan(title: "Upper body", exercises: [
            Exercise(name: "Push-ups", sets: 3, amount: 8, unit: .reps, note: "On your knees or hands raised if needed"),
            Exercise(name: "Chair dips", sets: 3, amount: 8, unit: .reps, note: "Use a chair that cannot slide"),
            Exercise(name: "Plank", sets: 3, amount: 20, unit: .seconds)
        ]),
        DayPlan(title: "Stretching", exercises: [
            Exercise(name: "Stretching and mobility", sets: 1, amount: 15, unit: .minutes)
        ]),
        DayPlan(title: "Full body", exercises: [
            Exercise(name: "Squats", sets: 3, amount: 12, unit: .reps),
            Exercise(name: "Push-ups", sets: 3, amount: 8, unit: .reps),
            Exercise(name: "Mountain climbers", sets: 3, amount: 20, unit: .seconds)
        ]),
        DayPlan(title: "Long walk", exercises: [
            Exercise(name: "Long walk or light jog", sets: 1, amount: 30, unit: .minutes)
        ]),
        DayPlan(title: "Rest", exercises: [])
    ]
}

enum Day {
    static let names = ["Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday", "Sunday"]

    /// Gregorian whatever calendar the phone displays, so saved keys stay stable.
    static var calendar: Calendar {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = .current
        return c
    }

    static func key(_ date: Date) -> String {
        let c = calendar.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", c.year ?? 0, c.month ?? 0, c.day ?? 0)
    }

    static func add(_ days: Int, to date: Date) -> Date {
        calendar.date(byAdding: .day, value: days, to: date) ?? date
    }

    /// 0 is Monday.
    static func weekday(_ date: Date) -> Int {
        (calendar.component(.weekday, from: date) + 5) % 7
    }

    static func clock(_ minute: Int) -> Date {
        calendar.date(bySettingHour: minute / 60, minute: minute % 60, second: 0, of: Date()) ?? Date()
    }

    static func minute(_ date: Date) -> Int {
        let c = calendar.dateComponents([.hour, .minute], from: date)
        return (c.hour ?? 0) * 60 + (c.minute ?? 0)
    }
}
