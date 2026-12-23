import Foundation

/// One block of time, like "Work, 9:00 to 17:00, Monday to Friday".
nonisolated struct TimeRange: Codable, Identifiable, Hashable, Sendable {
    var id = UUID()
    var name: String
    /// Minutes after midnight, 0..<1440.
    var start: Int
    /// Minutes after midnight. If this is not later than `start`, the range ends the next day.
    var end: Int
    /// The days the range starts on, numbered like Calendar: 1 is Sunday, 7 is Saturday.
    var weekdays: Set<Int>

    var endsNextDay: Bool { end <= start }
}

/// A range placed on a real date, so it has an exact start and end.
nonisolated struct Occurrence: Equatable, Sendable {
    let name: String
    let start: Date
    let end: Date

    func fractionLeft(at now: Date) -> Double {
        min(1, max(0, end.timeIntervalSince(now) / end.timeIntervalSince(start)))
    }
}

nonisolated enum Schedule {
    /// The range to show right now. If ranges overlap, the one that started most recently wins.
    static func active(in ranges: [TimeRange], at now: Date, calendar: Calendar) -> Occurrence? {
        // Yesterday matters too: a range from yesterday can run past midnight.
        occurrences(of: ranges, dayOffsets: -1...0, from: now, calendar: calendar)
            .filter { $0.start <= now && now < $0.end }
            .max { ($0.start, $1.end) < ($1.start, $0.end) }
    }

    /// The next range to start after now, looking up to a week ahead.
    static func next(in ranges: [TimeRange], after now: Date, calendar: Calendar) -> Occurrence? {
        occurrences(of: ranges, dayOffsets: 0...7, from: now, calendar: calendar)
            .filter { $0.start > now }
            .min { $0.start < $1.start }
    }

    private static func occurrences(
        of ranges: [TimeRange], dayOffsets: ClosedRange<Int>, from now: Date, calendar: Calendar
    ) -> [Occurrence] {
        dayOffsets.flatMap { offset -> [Occurrence] in
            guard let day = calendar.date(byAdding: .day, value: offset, to: calendar.startOfDay(for: now)),
                  let nextDay = calendar.date(byAdding: .day, value: 1, to: day) else { return [] }
            let weekday = calendar.component(.weekday, from: day)
            return ranges.filter { $0.weekdays.contains(weekday) }.compactMap { range in
                guard let start = date(range.start, on: day, calendar),
                      let end = date(range.end, on: range.endsNextDay ? nextDay : day, calendar),
                      start < end else { return nil }
                return Occurrence(name: range.name, start: start, end: end)
            }
        }
    }

    /// Asks the calendar for the clock time instead of adding seconds to midnight,
    /// because days with a daylight saving change are 23 or 25 hours long.
    private static func date(_ minutes: Int, on day: Date, _ calendar: Calendar) -> Date? {
        if minutes == 0 { return calendar.startOfDay(for: day) }
        return calendar.date(bySettingHour: minutes / 60, minute: minutes % 60, second: 0, of: day)
    }
}
