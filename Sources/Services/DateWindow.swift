import Foundation

struct DateWindow {
    let keys: [String]   // ESPN schedule keys, e.g. ["20261116", "20261117", "20261118"]
    let dayKey: String   // Beijing calendar day, e.g. "2026-11-17"
    let dayStart: Date

    static let beijingTimeZone = TimeZone(identifier: "Asia/Shanghai")!

    static var beijingCalendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = beijingTimeZone
        return calendar
    }

    static func compute(now: Date = Date()) -> DateWindow {
        let start = beijingCalendar.startOfDay(for: now)
        return makeWindow(dayStart: start)
    }

    /// Build a window around an explicit day. Accepts yyyyMMdd or yyyy-MM-dd.
    static func compute(dateString: String) -> DateWindow? {
        let digits = dateString.filter { $0.isNumber }
        guard digits.count == 8,
              let year = Int(digits.prefix(4)),
              let month = Int(digits.dropFirst(4).prefix(2)),
              let day = Int(digits.suffix(2)) else {
            return nil
        }
        var components = DateComponents()
        components.calendar = beijingCalendar
        components.timeZone = beijingTimeZone
        components.year = year
        components.month = month
        components.day = day
        guard let start = beijingCalendar.date(from: components) else { return nil }
        return makeWindow(dayStart: start)
    }

    static func belongs(_ date: Date, to dayKey: String) -> Bool {
        let components = beijingCalendar.dateComponents([.year, .month, .day], from: date)
        guard let year = components.year, let month = components.month, let day = components.day else {
            return false
        }
        return String(format: "%04d-%02d-%02d", year, month, day) == dayKey
    }

    static func filter(_ games: [Game], dayKey: String) -> [Game] {
        games.filter { belongs($0.startDate, to: dayKey) }
    }

    static func sortedForDisplay(_ games: [Game]) -> [Game] {
        games.sorted { lhs, rhs in
            if lhs.state.sortOrder != rhs.state.sortOrder {
                return lhs.state.sortOrder < rhs.state.sortOrder
            }
            if lhs.state == .post {
                return lhs.startDate > rhs.startDate
            }
            return lhs.startDate < rhs.startDate
        }
    }

    private static func makeWindow(dayStart: Date) -> DateWindow {
        let keyFormatter = DateFormatter()
        keyFormatter.calendar = beijingCalendar
        keyFormatter.timeZone = beijingTimeZone
        keyFormatter.dateFormat = "yyyyMMdd"

        let dayFormatter = DateFormatter()
        dayFormatter.calendar = beijingCalendar
        dayFormatter.timeZone = beijingTimeZone
        dayFormatter.dateFormat = "yyyy-MM-dd"

        let keys = [-1, 0, 1].compactMap { offset -> String? in
            guard let date = beijingCalendar.date(byAdding: .day, value: offset, to: dayStart) else {
                return nil
            }
            return keyFormatter.string(from: date)
        }

        return DateWindow(
            keys: keys,
            dayKey: dayFormatter.string(from: dayStart),
            dayStart: dayStart
        )
    }
}
