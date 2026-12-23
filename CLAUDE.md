# DayLeft

A personal menu bar app for macOS 26+ that shows how much of my day is left as a pie, ring or bar. It can also show text: percent left, time left or time elapsed. Written in Swift 6 and built without Xcode, using only the Command Line Tools.

In Settings I can:
- Add named time ranges, each with a start, an end and chosen weekdays. A range can end past midnight.
- Hide the icon outside those ranges.
- Open the app at login.

If the icon is hidden, opening the app again shows Settings.

## Commands
- Build: `scripts/build.sh` (makes `build/DayLeft.app`)
- Test: `scripts/test.sh`
- Install: `scripts/install.sh` (builds, quits the running copy, replaces `/Applications/DayLeft.app` and opens it)

The build signs with `$CODESIGN_IDENTITY` if it's set, then an Apple Development certificate if there is one, and otherwise "ad hoc" (signed without a certificate).

## Folders
| Folder | What it is |
|---|---|
| `Core` | Time calculations and text. No UI code. |
| `App` | The menu bar icon and Settings (AppKit and SwiftUI). |
| `Tests` | Tests for `Core` (Swift Testing). |
| `scripts` | Build, test and install scripts. |
| `Resources` | The app icon. |
| `docs` | Pictures for the README. |
| `build` | Build output. Not in git. |

## Rules
- Keep time logic in `Core`, and add a test when you change it.
- Use `Calendar` to turn a clock time into a date. Never add seconds to midnight: when daylight saving changes, a day is 23 or 25 hours long.
- Run `scripts/test.sh` and `scripts/build.sh` before saying a change works.
