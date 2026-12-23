import Foundation

/// The daily hours in which the weekly target advances.
/// `endMinute <= startMinute` means the hours run past midnight.
public struct ActiveHours: Codable, Equatable, Sendable {
    public var startMinute: Int
    public var endMinute: Int

    public init(startMinute: Int, endMinute: Int) {
        self.startMinute = startMinute
        self.endMinute = endMinute
    }

    public static let standard = ActiveHours(startMinute: 10 * 60, endMinute: 22 * 60)
    public static let wholeDay = ActiveHours(startMinute: 0, endMinute: 0)

    private static let minutesPerDay = 24 * 60

    /// The active time between two dates. A span belongs to the day on which it starts,
    /// also when it runs past midnight.
    func spans(from start: Date, to end: Date, skipsWeekends: Bool = false,
               calendar: Calendar) -> [DateInterval] {
        let lastMinute = endMinute > startMinute ? endMinute : endMinute + Self.minutesPerDay
        // Start one day early: hours that run past midnight can reach into the first day.
        let firstDay = calendar.date(byAdding: .day, value: -1, to: calendar.startOfDay(for: start))
        let days = sequence(first: firstDay ?? start) { calendar.date(byAdding: .day, value: 1, to: $0) }

        return days.prefix { $0 < end }.compactMap { day in
            guard !(skipsWeekends && calendar.isDateInWeekend(day)),
                  let opens = Self.date(on: day, minute: startMinute, calendar),
                  let closes = Self.date(on: day, minute: lastMinute, calendar) else { return nil }
            let from = max(opens, start), to = min(closes, end)
            return from < to ? DateInterval(start: from, end: to) : nil
        }
    }

    /// Local clock time, so the hours stay put when daylight saving time changes.
    private static func date(on day: Date, minute: Int, _ calendar: Calendar) -> Date? {
        let (days, minute) = minute.quotientAndRemainder(dividingBy: minutesPerDay)
        return calendar.date(byAdding: .day, value: days, to: day).flatMap {
            calendar.date(bySettingHour: minute / 60, minute: minute % 60, second: 0, of: $0)
        }
    }
}
