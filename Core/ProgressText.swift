import Foundation

nonisolated enum TextMode: String, CaseIterable, Sendable {
    case none, percentLeft, timeLeft, timeElapsed

    var label: String {
        switch self {
        case .none: "None"
        case .percentLeft: "Percent left"
        case .timeLeft: "Time left"
        case .timeElapsed: "Time elapsed"
        }
    }

    func text(for range: Occurrence, at now: Date) -> String {
        switch self {
        case .none: ""
        case .percentLeft:
            // Never says 0% while there is still time left.
            "\(max(1, Int((range.fractionLeft(at: now) * 100).rounded())))%"
        // Left rounds up and elapsed rounds down, so the two always add up to the full range.
        case .timeLeft: Self.duration(minutes: Int((range.end.timeIntervalSince(now) / 60).rounded(.up)))
        case .timeElapsed: Self.duration(minutes: Int(now.timeIntervalSince(range.start) / 60))
        }
    }

    static func duration(minutes: Int) -> String {
        let (hours, rest) = minutes.quotientAndRemainder(dividingBy: 60)
        if hours == 0 { return "\(rest)m" }
        return rest == 0 ? "\(hours)h" : "\(hours)h \(rest)m"
    }
}
