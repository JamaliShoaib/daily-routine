import Foundation

// Published Dubai timetable values; the calculation must stay within 2 minutes.
let known: [(Int, Int, Int, [String])] = [
    (2026, 2, 1, ["05:42", "12:35", "15:42", "18:07", "19:23"]),
    (2026, 7, 1, ["04:02", "12:26", "15:46", "19:16", "20:43"]),
    (2026, 11, 2, ["05:08", "12:05", "15:15", "17:41", "18:56"])
]
let city = City.named("Dubai")
var calendar = Calendar(identifier: .gregorian)
calendar.timeZone = city.timeZone
var failed = false
for (y, m, d, expected) in known {
    let times = PrayerTimes.times(year: y, month: m, day: d, city: city, hanafi: false)
    for (prayer, text) in zip(Prayer.allCases, expected) {
        let c = calendar.dateComponents([.hour, .minute], from: times[prayer]!)
        let got = c.hour! * 60 + c.minute!
        let want = Int(text.prefix(2))! * 60 + Int(text.suffix(2))!
        if abs(got - want) > 2 {
            print("\(y)-\(m)-\(d) \(prayer.name): got \(got / 60):\(got % 60), expected \(text)")
            failed = true
        }
    }
}
print(failed ? "Prayer time check failed" : "Prayer times match")
exit(failed ? 1 : 0)
