<div align="center">
  <img src="docs/icon.png" width="128" alt="DayLeft logo: a white ring, partly empty, on an orange square">
  <h1>DayLeft</h1>
  <p>A free Mac menu bar app that shows how much of your day is left.</p>
</div>

I wanted something like [Day Progress](https://sindresorhus.com/day-progress) by Sindre Sorhus, which is $4, so I built my own. DayLeft is for anyone who doesn't want to pay for a menu bar timer, or who wants one they can read and change. Day Progress has more features, including more styles and Shortcuts support, so buy it if you want those. DayLeft is a separate project with its own code and icon.

## What it looks like

The icon starts full and empties as time passes. This is a 9:00 to 17:00 day:

<img src="docs/styles.png" width="660" alt="The pie, ring and bar icons at 9:00, 11:00, 13:00, 15:16 and 17:00, going from full to empty">

You can put text next to it. At 15:16 on that same day:

| Text setting | Menu bar shows |
|---|---|
| Percent left | `22%` |
| Time left | `1h 44m` |
| Time elapsed | `6h 16m` |

<img src="docs/settings.png" width="500" alt="The Settings window, with a Classes range on weekdays and an Evening range that ends the next day">

- Set several time ranges, each with its own hours and weekdays.
- End a range past midnight, like 6 PM to 1 AM.
- Hide the icon outside your ranges. Open DayLeft again to get back to Settings.
- Open it at login.

DayLeft has no networking code. Your settings stay on your Mac.

## Install

You need a Mac with Apple silicon and macOS 26 or later. You don't need Xcode, only Apple's free Command Line Tools:

```bash
xcode-select --install
```

Then download, build and install DayLeft:

```bash
git clone https://github.com/jjang-07/DayLeft.git
cd DayLeft
scripts/install.sh
```

This puts DayLeft in your Applications folder and opens it.

## How it works

Once a minute, DayLeft asks one question: which time range are we in right now?

```mermaid
flowchart TD
    A["A new minute starts, a setting changes,<br/>or the Mac wakes up"] --> B["Put your ranges on real dates,<br/>for yesterday and today"]
    B --> C{"Is now inside a range?"}
    C -- Yes --> D["Work out how much is left"]
    D --> E["Draw the icon and text"]
    C -- No --> F{"Show outside<br/>time ranges?"}
    F -- Yes --> G["Draw an empty, dimmed icon"]
    F -- No --> H["Hide the icon"]
    E --> I["Wait for the next minute"]
    G --> I
    H --> I
    I --> A
```

It checks yesterday because a range can run past midnight. At 12:30 AM on Wednesday, you could still be in Tuesday's evening range:

```mermaid
flowchart TD
    A["Tuesday 6 PM<br/>Evening starts"] --> B["Midnight"] --> C["Wednesday 12:30 AM<br/>still Tuesday's Evening"] --> D["Wednesday 1 AM<br/>Evening ends"]
```

If two ranges overlap, the one that started last is shown.

### Daylight saving time

Not every day is 24 hours long. When the clocks change, a day is 23 or 25 hours, so adding 12 hours to midnight doesn't always give you noon. DayLeft asks the Mac's calendar for the real time of "12:00 PM on this day". The tests cover both clock changes.

### How the code fits together

```mermaid
flowchart LR
    Settings["SettingsView<br/>the Settings window"] <--> Prefs["Preferences<br/>saves your choices"]
    Prefs --> Status["StatusItemController<br/>the icon, menu and timer"]
    Schedule["Schedule<br/>which range is active?"] --> Status
    Text["ProgressText<br/>22% or 1h 44m"] --> Status
    Icon["ProgressIcon<br/>draws the pie, ring or bar"] --> Status
```

| Folder | What's in it |
|---|---|
| `Core` | The time calculations and text. No interface code, so it's easy to test. |
| `App` | The menu bar icon and the Settings window (AppKit and SwiftUI). |
| `Tests` | Tests for `Core`. |
| `scripts` | Build, test, install and icon scripts. |

## Work on it

```bash
scripts/test.sh    # run the tests
scripts/build.sh   # make build/DayLeft.app
```

## License

[MIT](LICENSE). You can use, change and share the code as long as you keep the copyright notice.
