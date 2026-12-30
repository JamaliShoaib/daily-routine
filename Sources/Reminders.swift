import Foundation
import UserNotifications

final class ReminderDelegate: NSObject, UNUserNotificationCenterDelegate {
    static let shared = ReminderDelegate()

    func userNotificationCenter(_ center: UNUserNotificationCenter,
                                willPresent notification: UNNotification,
                                withCompletionHandler done: @escaping (UNNotificationPresentationOptions) -> Void) {
        done([.banner, .sound])
    }
}

enum Reminders {
    /// How many days of prayer reminders are queued. iOS keeps at most 64 pending per app.
    static let prayerDays = 9

    static func ask() async -> Bool {
        (try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound])) ?? false
    }

    @MainActor
    static func refresh(_ store: Store) {
        let center = UNUserNotificationCenter.current()
        center.removeAllPendingNotificationRequests()
        let s = store.data.settings

        if s.remindPrayer {
            for offset in 0..<prayerDays {
                let day = Day.add(offset, to: Date())
                for (prayer, time) in store.prayerTimes(day) where time > Date() {
                    let parts = Day.calendar.dateComponents([.year, .month, .day, .hour, .minute], from: time)
                    add("prayer-\(offset)-\(prayer.rawValue)", prayer.name,
                        "It is time for \(prayer.name), \(store.clockText(time)).", parts, repeats: false)
                }
            }
        }
        if s.remindExercise {
            for (index, plan) in store.data.plan.enumerated() where !plan.isRest {
                var parts = clock(s.exerciseMinute)
                parts.weekday = (index + 1) % 7 + 1
                add("exercise-\(index)", "Exercise: \(plan.title)", "Today's workout is ready.", parts, repeats: true)
            }
        }
        if s.remindWater {
            for hour in [10, 13, 16, 19] {
                add("water-\(hour)", "Water", "Time for a glass of water.", clock(hour * 60), repeats: true)
            }
        }
        if s.remindBed {
            add("bed", "Bedtime", "Time to wind down for \(s.sleepGoal.formatted()) hours of sleep.",
                clock(s.bedMinute), repeats: true)
        }
    }

    private static func clock(_ minute: Int) -> DateComponents {
        DateComponents(hour: minute / 60, minute: minute % 60)
    }

    private static func add(_ id: String, _ title: String, _ body: String, _ parts: DateComponents, repeats: Bool) {
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        content.sound = .default
        let trigger = UNCalendarNotificationTrigger(dateMatching: parts, repeats: repeats)
        UNUserNotificationCenter.current().add(UNNotificationRequest(identifier: id, content: content, trigger: trigger))
    }
}
