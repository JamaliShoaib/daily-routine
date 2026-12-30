import Foundation

enum Prayer: String, CaseIterable, Codable, Identifiable {
    case fajr, dhuhr, asr, maghrib, isha
    var id: String { rawValue }
    var name: String { rawValue.capitalized }
}

struct City: Identifiable, Hashable {
    let name: String
    let latitude: Double
    let longitude: Double
    let zone: String
    /// Sun angle below the horizon for Fajr and Isha.
    let twilight: Double
    /// Minutes added to the calculated Dhuhr, Asr and Maghrib by the local method.
    let dhuhrAdd: Double
    let asrAdd: Double
    let maghribAdd: Double

    var id: String { name }
    var timeZone: TimeZone { TimeZone(identifier: zone) ?? .current }

    private static func uae(_ name: String, _ lat: Double, _ lon: Double) -> City {
        City(name: name, latitude: lat, longitude: lon, zone: "Asia/Dubai",
             twilight: 18.2, dhuhrAdd: 3, asrAdd: 1, maghribAdd: 3)
    }

    private static func pakistan(_ name: String, _ lat: Double, _ lon: Double) -> City {
        City(name: name, latitude: lat, longitude: lon, zone: "Asia/Karachi",
             twilight: 18, dhuhrAdd: 1, asrAdd: 0, maghribAdd: 0)
    }

    static let all: [City] = [
        uae("Dubai", 25.2048, 55.2708),
        uae("Sharjah", 25.3463, 55.4209),
        uae("Abu Dhabi", 24.4539, 54.3773),
        pakistan("Karachi", 24.8607, 67.0011),
        pakistan("Hyderabad, Sindh", 25.3960, 68.3578),
        pakistan("Lahore", 31.5204, 74.3587),
        pakistan("Islamabad", 33.6844, 73.0479)
    ]

    static func named(_ name: String) -> City {
        all.first { $0.name == name } ?? all[0]
    }
}

enum PrayerTimes {
    /// Calculated times for one calendar date. `hanafi` selects the later Asr.
    static func times(year: Int, month: Int, day: Int, city: City, hanafi: Bool) -> [Prayer: Date] {
        let jd = julian(year, month, day) - city.longitude / 360
        let lat = city.latitude

        func noon(_ t: Double) -> Double {
            wrap(12 - sun(jd + t).equation, 24)
        }
        func hourAngle(_ angle: Double, _ t: Double) -> Double {
            let decl = sun(jd + t).declination
            let top = -sine(angle) - sine(decl) * sine(lat)
            let bottom = cosine(decl) * cosine(lat)
            return acos(max(-1, min(1, top / bottom))) * 180 / .pi / 15
        }

        let fajr = noon(5.0 / 24) - hourAngle(city.twilight, 5.0 / 24)
        let dhuhr = noon(0.5)
        let asrDecl = sun(jd + 13.0 / 24).declination
        let shadow = (hanafi ? 2.0 : 1.0) + tan(abs(lat - asrDecl) * .pi / 180)
        let asrAngle = -atan(1 / shadow) * 180 / .pi
        let asr = noon(13.0 / 24) + hourAngle(asrAngle, 13.0 / 24)
        let maghrib = noon(0.75) + hourAngle(0.833, 0.75)
        let isha = noon(0.75) + hourAngle(city.twilight, 0.75)

        var utc = Calendar(identifier: .gregorian)
        utc.timeZone = TimeZone(secondsFromGMT: 0)!
        let midnight = utc.date(from: DateComponents(year: year, month: month, day: day))!

        func date(_ hours: Double, _ addMinutes: Double) -> Date {
            let minutes = ((hours - city.longitude / 15) * 60 + addMinutes).rounded()
            return midnight.addingTimeInterval(minutes * 60)
        }
        return [
            .fajr: date(fajr, 0),
            .dhuhr: date(dhuhr, city.dhuhrAdd),
            .asr: date(asr, city.asrAdd),
            .maghrib: date(maghrib, city.maghribAdd),
            .isha: date(isha, 0)
        ]
    }

    private static func sine(_ d: Double) -> Double { sin(d * .pi / 180) }
    private static func cosine(_ d: Double) -> Double { cos(d * .pi / 180) }

    private static func wrap(_ value: Double, _ size: Double) -> Double {
        let r = value.truncatingRemainder(dividingBy: size)
        return r < 0 ? r + size : r
    }

    private static func sun(_ jd: Double) -> (declination: Double, equation: Double) {
        let d = jd - 2451545.0
        let g = wrap(357.529 + 0.98560028 * d, 360)
        let q = wrap(280.459 + 0.98564736 * d, 360)
        let l = wrap(q + 1.915 * sine(g) + 0.020 * sine(2 * g), 360)
        let e = 23.439 - 0.00000036 * d
        let ra = atan2(cosine(e) * sine(l), cosine(l)) * 180 / .pi / 15
        let decl = asin(sine(e) * sine(l)) * 180 / .pi
        return (decl, q / 15 - wrap(ra, 24))
    }

    private static func julian(_ year: Int, _ month: Int, _ day: Int) -> Double {
        var y = Double(year)
        var m = Double(month)
        if month <= 2 { y -= 1; m += 12 }
        let a = floor(y / 100)
        let b = 2 - a + floor(a / 4)
        return floor(365.25 * (y + 4716)) + floor(30.6001 * (m + 1)) + Double(day) + b - 1524.5
    }
}
