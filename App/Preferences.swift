import Foundation
import Observation

/// Everything the user can change, saved to UserDefaults as soon as it changes.
@Observable
final class Preferences {
    var style: IconStyle { didSet { defaults.set(style.rawValue, forKey: "style"); onChange() } }
    var textMode: TextMode { didSet { defaults.set(textMode.rawValue, forKey: "textMode"); onChange() } }
    var showOutsideRanges: Bool { didSet { defaults.set(showOutsideRanges, forKey: "showOutsideRanges"); onChange() } }
    var ranges: [TimeRange] {
        didSet {
            defaults.set(try? JSONEncoder().encode(ranges), forKey: "ranges")
            onChange()
        }
    }

    @ObservationIgnored var onChange: () -> Void = {}
    @ObservationIgnored private let defaults = UserDefaults.standard

    init() {
        style = defaults.string(forKey: "style").flatMap(IconStyle.init) ?? .pie
        textMode = defaults.string(forKey: "textMode").flatMap(TextMode.init) ?? .timeLeft
        showOutsideRanges = defaults.object(forKey: "showOutsideRanges") as? Bool ?? true
        ranges = defaults.data(forKey: "ranges").flatMap { try? JSONDecoder().decode([TimeRange].self, from: $0) }
            ?? [TimeRange(name: "Day", start: 8 * 60, end: 0, weekdays: Set(1...7))]
    }
}
