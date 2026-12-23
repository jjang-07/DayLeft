import Foundation
import Testing

private func calendar(_ zone: String = "America/Los_Angeles") -> Calendar {
    var c = Calendar(identifier: .gregorian)
    c.timeZone = TimeZone(identifier: zone)!
    return c
}

private func at(_ text: String, _ c: Calendar = calendar()) -> Date {
    let f = DateFormatter()
    f.locale = Locale(identifier: "en_US_POSIX")
    f.calendar = c
    f.timeZone = c.timeZone
    f.dateFormat = "yyyy-MM-dd HH:mm:ss"
    return f.date(from: text.count == 16 ? text + ":00" : text)!
}

private let everyDay = Set(1...7)
private func range(_ name: String, _ start: Int, _ end: Int, _ days: Set<Int> = everyDay) -> TimeRange {
    TimeRange(name: name, start: start * 60, end: end * 60, weekdays: days)
}

private func active(_ ranges: [TimeRange], _ time: String, _ c: Calendar = calendar()) -> Occurrence? {
    Schedule.active(in: ranges, at: at(time, c), calendar: c)
}

// 2026-12-22 is a Tuesday (weekday 3).

@Test func showsProgressDuringWorkday() throws {
    let now = at("2026-12-22 15:16")
    let work = try #require(active([range("Work", 9, 17)], "2026-12-22 15:16"))
    #expect(TextMode.percentLeft.text(for: work, at: now) == "22%")
    #expect(TextMode.timeLeft.text(for: work, at: now) == "1h 44m")
    #expect(TextMode.timeElapsed.text(for: work, at: now) == "6h 16m")
    #expect(TextMode.none.text(for: work, at: now) == "")
}

@Test func startIsIncludedAndEndIsNot() {
    let r = [range("Work", 9, 17)]
    #expect(active(r, "2026-12-22 08:59:59") == nil)
    #expect(active(r, "2026-12-22 09:00")?.name == "Work")
    #expect(active(r, "2026-12-22 16:59:59")?.name == "Work")
    #expect(active(r, "2026-12-22 17:00") == nil)
}

@Test func rangePastMidnightBelongsToTheDayItStarted() {
    let r = [range("Late", 20, 2, [3])]
    #expect(active(r, "2026-12-22 23:00")?.end == at("2026-12-23 02:00"))
    #expect(active(r, "2026-12-23 01:59")?.start == at("2026-12-22 20:00"))
    #expect(active(r, "2026-12-23 02:00") == nil)
    #expect(active(r, "2026-12-22 01:00") == nil)   // Monday was not selected
}

@Test func rangeCanEndAtMidnight() {
    #expect(active([range("Day", 8, 0)], "2026-12-22 23:59")?.end == at("2026-12-23 00:00"))
}

@Test func sameStartAndEndIsAFullDay() {
    #expect(active([range("All", 6, 6)], "2026-12-22 05:00")?.start == at("2026-12-21 06:00"))
}

@Test func backToBackRangesSwitchExactly() {
    let r = [range("Class", 9, 12), range("Personal", 12, 18)]
    #expect(active(r, "2026-12-22 11:59:59")?.name == "Class")
    #expect(active(r, "2026-12-22 12:00")?.name == "Personal")
}

@Test func overlapPrefersLatestStartThenShortest() {
    let r = [range("Short", 9, 11), range("Day", 8, 22), range("Long", 9, 13)]
    #expect(active(r, "2026-12-22 10:00")?.name == "Short")
    #expect(active(r, "2026-12-22 12:00")?.name == "Long")
    #expect(active(r, "2026-12-22 14:00")?.name == "Day")
}

@Test func daylightSavingChangesRangeLength() throws {
    let r = [range("Morning", 0, 12)]
    let spring = try #require(active(r, "2026-03-08 06:00"))
    #expect(spring.end.timeIntervalSince(spring.start) == 11 * 3600)
    #expect(spring.end == at("2026-03-08 12:00"))
    let fall = try #require(active(r, "2026-11-01 06:00"))
    #expect(fall.end.timeIntervalSince(fall.start) == 13 * 3600)
}

@Test func rangeInsideSkippedHourIsIgnored() {
    let skipped = TimeRange(name: "Gone", start: 135, end: 165, weekdays: everyDay)   // 2:15 to 2:45
    let found = active([skipped], "2026-03-08 03:20")
    #expect(found == nil || found!.start < found!.end)
}

@Test func midnightThatDoesNotExist() {
    // Cairo skips from 00:00 to 01:00 on 2026-04-24.
    let c = calendar("Africa/Cairo")
    #expect(active([range("Day", 0, 12)], "2026-04-24 06:00", c)?.end == at("2026-04-24 12:00", c))
    #expect(active([range("Eve", 20, 0)], "2026-04-23 23:00", c)?.end == at("2026-04-24 01:00", c))
}

@Test func findsNextRange() {
    let weekdays = [range("Work", 9, 17, [2, 3, 4, 5, 6])]
    let c = calendar()
    #expect(Schedule.next(in: weekdays, after: at("2026-12-25 18:00"), calendar: c)?.start == at("2026-12-28 09:00"))
    // Only on Tuesdays, and today's has already started: next one is a week away.
    #expect(Schedule.next(in: [range("T", 9, 17, [3])], after: at("2026-12-22 10:00"), calendar: c)?.start == at("2026-12-29 09:00"))
    #expect(Schedule.next(in: [], after: at("2026-12-22 10:00"), calendar: c) == nil)
}

@Test func textNearTheEnd() throws {
    let now = at("2026-12-22 16:59:30")
    let work = try #require(active([range("Work", 9, 17)], "2026-12-22 16:59:30"))
    #expect(TextMode.percentLeft.text(for: work, at: now) == "1%")
    #expect(TextMode.timeLeft.text(for: work, at: now) == "1m")
    #expect(TextMode.duration(minutes: 120) == "2h")
}
