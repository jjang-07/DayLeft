import AppKit

/// Owns the menu bar icon and its menu, and redraws them once a minute.
final class StatusItemController: NSObject, NSMenuDelegate {
    private let preferences: Preferences
    private let openSettings: () -> Void
    private var item: NSStatusItem?
    /// Makes the item slightly narrower than its contents ask for when there is text.
    /// macOS adds 8 points outside each side of a fixed-width item, so this leaves 9 visible points on both.
    private static let widthTrim = 4.0
    private var timer: Timer?

    init(preferences: Preferences, openSettings: @escaping () -> Void) {
        self.preferences = preferences
        self.openSettings = openSettings
        super.init()
        preferences.onChange = { [weak self] in self?.refresh() }

        // The timer can be wrong after sleep or after the clock or time zone changes.
        NSWorkspace.shared.notificationCenter.addObserver(
            self, selector: #selector(refresh), name: NSWorkspace.didWakeNotification, object: nil)
        for name in [Notification.Name.NSSystemClockDidChange, .NSSystemTimeZoneDidChange] {
            NotificationCenter.default.addObserver(self, selector: #selector(refresh), name: name, object: nil)
        }
        refresh()
    }

    @objc func refresh() {
        let now = Date()
        scheduleNextRefresh(after: now)

        let active = Schedule.active(in: preferences.ranges, at: now, calendar: .current)
        guard active != nil || preferences.showOutsideRanges else {
            if let item { NSStatusBar.system.removeStatusItem(item) }
            item = nil
            return
        }

        let item = visibleItem()
        let button = item.button
        let text = active.map { preferences.textMode.text(for: $0, at: now) } ?? ""
        button?.image = ProgressIcon.image(
            preferences.style, fraction: active?.fractionLeft(at: now) ?? 0, hasText: !text.isEmpty)
        button?.title = text
        button?.imagePosition = text.isEmpty ? .imageOnly : .imageLeading
        // cellSize is the full width on one line. fittingSize would measure inside the old width,
        // so going from "16h" to "15h 59m" would wrap the text instead of widening the item.
        item.length = text.isEmpty ? NSStatusItem.variableLength : (button?.cell?.cellSize.width ?? 0) - Self.widthTrim
        button?.appearsDisabled = active == nil
        let summary = active.map { "\($0.name): \(TextMode.timeLeft.text(for: $0, at: now)) left" } ?? "No active time range"
        button?.toolTip = summary
        button?.setAccessibilityLabel("DayLeft, \(summary)")
    }

    private func visibleItem() -> NSStatusItem {
        if let item { return item }
        let new = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        new.button?.font = .monospacedDigitSystemFont(ofSize: NSFont.systemFontSize, weight: .regular)
        new.button?.cell?.wraps = false
        let menu = NSMenu()
        menu.delegate = self
        new.menu = menu
        item = new
        return new
    }

    private func scheduleNextRefresh(after now: Date) {
        timer?.invalidate()
        let nextMinute = (now.timeIntervalSinceReferenceDate / 60).rounded(.down) * 60 + 60
        let timer = Timer(
            fireAt: Date(timeIntervalSinceReferenceDate: nextMinute), interval: 0,
            target: self, selector: #selector(refresh), userInfo: nil, repeats: false)
        // .common keeps it running while the menu is open.
        RunLoop.main.add(timer, forMode: .common)
        self.timer = timer
    }

    // MARK: Menu

    func menuNeedsUpdate(_ menu: NSMenu) {
        menu.removeAllItems()
        let now = Date()
        if let active = Schedule.active(in: preferences.ranges, at: now, calendar: .current) {
            menu.addItem(.sectionHeader(title: active.name))
            addInfo("\(time(active.start)) – \(time(active.end))", to: menu)
            addInfo("\(TextMode.timeLeft.text(for: active, at: now)) left (\(TextMode.percentLeft.text(for: active, at: now)))", to: menu)
        } else {
            addInfo("No active time range", to: menu)
        }
        if let next = Schedule.next(in: preferences.ranges, after: now, calendar: .current) {
            let day = Calendar.current.isDate(next.start, inSameDayAs: now) ? "" : next.start.formatted(.dateTime.weekday(.abbreviated)) + " "
            addInfo("Next: \(next.name), \(day)\(time(next.start))", to: menu)
        }
        menu.addItem(.separator())
        let settings = menu.addItem(withTitle: "Settings…", action: #selector(showSettings), keyEquivalent: ",")
        settings.target = self
        menu.addItem(withTitle: "Quit DayLeft", action: #selector(NSApplication.terminate), keyEquivalent: "q")
    }

    private func addInfo(_ title: String, to menu: NSMenu) {
        menu.addItem(withTitle: title, action: nil, keyEquivalent: "").isEnabled = false
    }

    private func time(_ date: Date) -> String {
        date.formatted(date: .omitted, time: .shortened)
    }

    @objc private func showSettings() { openSettings() }
}
