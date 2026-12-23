import ServiceManagement
import SwiftUI

struct SettingsView: View {
    @Bindable var preferences: Preferences

    var body: some View {
        Form {
            Section("Menu bar") {
                Picker("Style", selection: $preferences.style) {
                    ForEach(IconStyle.allCases, id: \.self) { Text($0.label) }
                }
                .pickerStyle(.segmented)
                Picker("Text", selection: $preferences.textMode) {
                    ForEach(TextMode.allCases, id: \.self) { Text($0.label) }
                }
                Toggle(isOn: $preferences.showOutsideRanges) {
                    Text("Show outside time ranges")
                    if !preferences.showOutsideRanges {
                        Text("While the icon is hidden, open DayLeft again to get back to Settings.")
                    }
                }
            }

            Section {
                ForEach($preferences.ranges) { $range in
                    RangeRow(range: $range) { preferences.ranges.removeAll { $0.id == range.id } }
                }
                Button("Add Time Range", systemImage: "plus") {
                    preferences.ranges.append(
                        TimeRange(name: "New range", start: 9 * 60, end: 17 * 60, weekdays: Set(2...6)))
                }
            } header: {
                Text("Time ranges")
            } footer: {
                Text("For different hours on different days, add one range per schedule. If ranges overlap, the one that started last is shown.")
                    .foregroundStyle(.secondary)
            }

            Section { LoginToggle() }
        }
        .formStyle(.grouped)
        .frame(minWidth: 460, minHeight: 400)
    }
}

private struct RangeRow: View {
    @Binding var range: TimeRange
    let delete: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                TextField("Name", text: $range.name)
                    .labelsHidden()
                    .textFieldStyle(.roundedBorder)
                DatePicker("Start", selection: clock($range.start), displayedComponents: .hourAndMinute)
                    .labelsHidden()
                Text("to")
                DatePicker("End", selection: clock($range.end), displayedComponents: .hourAndMinute)
                    .labelsHidden()
                Button("Delete \(range.name)", systemImage: "trash", role: .destructive, action: delete)
                    .labelStyle(.iconOnly)
                    .buttonStyle(.borderless)
            }
            HStack(spacing: 6) {
                ForEach(orderedWeekdays, id: \.self) { day in
                    Toggle(isOn: includes(day)) {
                        Text(Calendar.current.veryShortStandaloneWeekdaySymbols[day - 1])
                    }
                    .toggleStyle(DayToggleStyle())
                    .accessibilityLabel(Calendar.current.standaloneWeekdaySymbols[day - 1])
                }
                Spacer()
                if let note {
                    Text(note).font(.callout).foregroundStyle(.secondary)
                }
            }
        }
        .padding(.vertical, 4)
    }

    private var note: String? {
        if range.weekdays.isEmpty { return "Pick at least one day" }
        return range.endsNextDay && range.end != 0 ? "Ends the next day" : nil
    }

    /// Starts the week on the day the user's Mac does.
    private var orderedWeekdays: [Int] {
        (0..<7).map { (Calendar.current.firstWeekday - 1 + $0) % 7 + 1 }
    }

    private func includes(_ day: Int) -> Binding<Bool> {
        Binding {
            range.weekdays.contains(day)
        } set: { on in
            if on { range.weekdays.insert(day) } else { range.weekdays.remove(day) }
        }
    }

    /// DatePicker needs a Date, so this converts minutes to a time on a fixed day and back.
    private func clock(_ minutes: Binding<Int>) -> Binding<Date> {
        let calendar = Calendar.current
        return Binding {
            calendar.date(from: DateComponents(
                year: 2001, month: 1, day: 1, hour: minutes.wrappedValue / 60, minute: minutes.wrappedValue % 60)) ?? .now
        } set: { date in
            let parts = calendar.dateComponents([.hour, .minute], from: date)
            minutes.wrappedValue = (parts.hour ?? 0) * 60 + (parts.minute ?? 0)
        }
    }
}

/// A round day button. The built-in one barely shows which days are on when the window is inactive.
private struct DayToggleStyle: ToggleStyle {
    func makeBody(configuration: Configuration) -> some View {
        Button { configuration.isOn.toggle() } label: {
            configuration.label
                .font(.callout.weight(.medium))
                .foregroundStyle(configuration.isOn ? Color(nsColor: .windowBackgroundColor) : .secondary)
                .frame(width: 26, height: 26)
                .background(Color.primary.opacity(configuration.isOn ? 0.85 : 0.08), in: .circle)
                .contentShape(.circle)
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(configuration.isOn ? .isSelected : [])
    }
}

/// macOS stores this setting itself, so the toggle asks macOS for the state instead of saving a copy.
private struct LoginToggle: View {
    @State private var status = SMAppService.mainApp.status
    @State private var error: String?

    var body: some View {
        Toggle(isOn: Binding { status == .enabled || status == .requiresApproval } set: { set($0) }) {
            Text("Open at login")
            if status == .requiresApproval {
                Text("Allow DayLeft in System Settings › General › Login Items.")
            } else if let error {
                Text(error)
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            status = SMAppService.mainApp.status
        }
    }

    private func set(_ on: Bool) {
        error = nil
        do {
            if on { try SMAppService.mainApp.register() } else { try SMAppService.mainApp.unregister() }
        } catch {
            self.error = error.localizedDescription
        }
        status = SMAppService.mainApp.status
    }
}
