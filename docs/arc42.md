# Architecture of Wortuhr

[Deutsch](arc42.de.md)

Short version based on the [arc42 template](https://docs.arc42.org/home/). The numbers match the sections of the template. Sections without content of their own are left out. Features, installation and the measurements for the widgets are described in the [README](../README.md).

## 1 Goals

Wortuhr shows the time in words on a grid of 11 × 10 letters. It is available as a screen saver for the Mac and as an app with widgets for iPhone, iPad and Mac.

| Rank | Quality goal | Meaning |
|---|---|---|
| 1 | Correct time phrases | In all eight language variants, the right words light up in reading order at every minute. |
| 2 | Reliable display | The clock does not freeze, not even behind the login window or in a widget. |
| 3 | Same look | With the same settings, screen saver, app and widgets show the same clock. |
| 4 | Energy efficiency | The clock is redrawn and widgets are reloaded only when needed. |
| 5 | Data economy | No server, no account, no data collection. |

## 2 Constraints

- Swift without third-party libraries. The screen saver runs on macOS 13 or later, the app on iOS 17 and macOS 14 or later.
- macOS loads the screen saver as a bundle into its own process `legacyScreenSaver`. macOS controls when this process starts and ends.
- WidgetKit shows entries that were computed in advance. A widget is reloaded only about 40 to 70 times a day. macOS rejects timelines above about 10 MB.
- On the Mac, the app runs in the sandbox and is distributed through the App Store. The screen saver is signed with a Developer ID, notarised by Apple and distributed through GitHub and Homebrew.

## 3 Context

```mermaid
flowchart TB
    user([User])
    subgraph wortuhr["Wortuhr"]
        saver[["Screen saver"]]
        app[["App"]]
        widget[["Widgets"]]
    end
    macos[macOS<br/>legacyScreenSaver]
    kit[WidgetKit]
    clip[Clipboard]

    user -- "changes settings" --> saver
    user -- "changes settings" --> app
    user -- "chooses language and colours" --> widget
    macos -- "start, end, screen size" --> saver
    app -- "settings, reload" --> widget
    kit -- "request for entries" --> widget
    saver <-- "settings as text" --> clip
    app <-- "settings as text" --> clip
```

Time and time zone come from the operating system. Wortuhr itself makes no requests to the internet. The system opens links to the help page and to other apps in the browser or in the App Store.

## 4 Solution strategy

- **One shared core for the time phrases.** `ClockFace` computes the lit words from the time and the language. Screen saver, app and widgets use the same source code.
- **Grids and word positions as data.** Each grid is a table, each language has its own function for the order of the words.
- **Complete check instead of samples.** A script checks every minute of the day in every language variant.
- **Drawing that suits the platform.** The screen saver draws with Core Animation, app and widgets with SwiftUI.
- **The minute bar in the widget runs without new entries.** The system keeps counting a timer text, a font of its own shows it as a bar.

## 5 Building blocks

```mermaid
flowchart TB
    subgraph saver["Screen saver (Sources/)"]
        view["WortuhrView"]
        config["ConfigController"]
        settings["Settings"]
    end
    subgraph app["App (App/Wortuhr/)"]
        content["WortuhrApp, SettingsView"]
        store["StyleStore"]
    end
    subgraph widget["Widgets (App/WortuhrWidget/)"]
        provider["Provider"]
    end
    subgraph common["App and widgets (App/Common/)"]
        clock["WordClockView, LiveBar"]
        look["ClockStyle"]
    end
    subgraph shared["Shared core (Shared/)"]
        face["ClockFace"]
        exchange["SettingsExchange"]
        texts["Texts"]
    end

    view --> settings
    view --> config
    config --> settings
    config --> texts
    view --> face
    settings --> exchange
    content --> store
    content --> clock
    content --> texts
    store --> look
    provider --> clock
    provider --> look
    clock --> face
    look --> exchange
```

| Building block | Task |
|---|---|
| `ClockFace` | Contains letter grids and time logic per language, returns the words and the minutes since the last five-minute step |
| `SettingsExchange` | Converts the settings into a line of text and checks pasted values |
| `Texts` | Texts of the settings in all languages |
| `WortuhrView` | Draws the clock in the screen saver and reacts to start, end and input |
| `ConfigController` | Options dialog of the screen saver |
| `Settings` | Settings of the screen saver, stored with `ScreenSaverDefaults` |
| `WordClockView` | Draws the clock in the app and the widgets |
| `LiveBar` | Minute bar of the widgets as a timer text in the font `WortuhrBar` |
| `ClockStyle` | Settings of the app, stored in the App Group |
| `StyleStore` | Saves changes in the app and then reloads the widgets |
| `Provider` | Computes the entries of the widgets |

There is also the browser prototype in `prototype/`. It contains grids and time logic a second time in JavaScript (`faces.js`).

## 6 Runtime

### Screen saver

```mermaid
sequenceDiagram
    participant M as macOS
    participant V as WortuhrView
    participant F as ClockFace

    M->>V: startAnimation, didstart
    V->>V: start own timer
    loop four times per second
        V->>V: check display and input
        opt new minute
            V->>F: phrase(hour, minute, language)
            F-->>V: words, minutes for the bar
            V->>V: fade letters
        end
    end
    M->>V: willstop
    V->>V: fade out, exit process
```

On input, the clock is hidden so that the login window sits on plain black. After 30 seconds without input it appears again.

### Widget

```mermaid
sequenceDiagram
    participant A as App
    participant K as WidgetKit
    participant P as Provider
    participant C as ClockStyle

    A->>K: reloadAllTimelines
    K->>P: timeline(configuration)
    P->>C: load settings of the app
    P->>P: apply language and colours of the widget
    P-->>K: one entry per five minutes
    K->>K: store entries as images
    Note over K: The system keeps counting the minute bar.
    K->>P: ask again after the last entry
```

The app reloads the widgets when a setting changes, when the app becomes active and when the Mac wakes up. In the last two cases this happens at most once a minute.

### Transfer of the settings

1. “Copy” puts the settings on the clipboard as text, for example `Wortuhr {"dim":10,"font":"Avenir Next",…}`.
2. “Paste” looks for this text, also within a longer message.
3. Numbers outside the allowed range are limited. For other invalid or missing values, the current setting is kept.

## 7 Deployment

| Part | Way to the user | Storage of the settings |
|---|---|---|
| Screen saver `Wortuhr.saver` | ZIP file on GitHub or cask in the [homebrew-tap](https://github.com/Diavolezza/homebrew-tap) repository | `ScreenSaverDefaults` for `de.wanner-it.wortuhr` |
| App with widgets | App Store | App Group `group.de.wanner-it.wordclock` |
| Prototype | [GitHub Pages](https://diavolezza.github.io/wortuhr/) | none |

- **Screen saver:** a version tag starts `release.yml` in GitHub Actions. The workflow checks the time phrases, builds for Apple Silicon and Intel, signs, has the result notarised, publishes the release and updates the cask.
- **App:** `App/release.sh` builds on the developer's Mac and uploads the result to App Store Connect. XcodeGen creates the Xcode project from `App/project.yml`.
- **Check:** on every push to `main` and on every pull request, `ci.yml` builds the screen saver and the app with widgets for macOS and the iOS Simulator, unsigned.

Screen saver and app have separate version numbers.

## 8 Crosscutting concepts

- **Languages:** the language of the clock also determines the language of the settings. The first start uses the system language, otherwise British English. Southern German uses the grid of standard German, the other variants each have their own.
- **Settings:** the keys are the same in the screen saver, in the app and in the exchange text. Unknown keys are ignored so that old texts can still be read.
- **Check of the time phrases:** `prototype/check.mjs` checks 23,040 time phrases (8 variants, 1,440 minutes, with and without an intro such as “IT IS”). Every word must be in the grid, the order must be right and neighbouring words must not touch. The script then compares the output of JavaScript and Swift. GitHub Actions runs it on every push to `main` and on every pull request.
- **Burn-in protection:** as an option, the clock drifts slowly within the free area.
- **Diagnostics:** `diag.sh` collects the system log and crash reports of the screen saver. `App/widget-check.sh` lists which timelines macOS accepted or rejected.

## 9 Decisions

| Decision | Reason | Consequence |
|---|---|---|
| Own timer instead of `animateOneFrame` | Behind the login window, macOS stops calling the animation and the clock would freeze. | The view starts and stops the timer itself. |
| End the process with `exit(0)` after `willstop` | Since macOS 14, `legacyScreenSaver` no longer exits, so old instances would keep running. | The screen saver ends a process that macOS has started. |
| Core Animation in the screen saver, SwiftUI in app and widgets | Widgets require SwiftUI. The screen saver came first and runs on macOS 13 or later. | The drawing code exists twice, changes to the look are needed in both places. |
| Minutes as a bar in one letter cell | The cell is not part of a lit word in any time phrase. | Every grid needs a free cell, the script checks this. |
| One entry per five minutes, minute bar as a timer text | With one entry per minute, the timeline of the large Mac widget became too large or had to be reloaded too often. | 61 small font files for different bar widths, created by `make_bar_font.py` |
| 14 entries for the large Mac widget, otherwise up to 24 | 20 entries reached 10.97 to 11.24 MB and were rejected. | The large widget is reloaded about every 70 minutes. |
| Transfer settings through the clipboard | App and screen saver store their settings in separate places. Syncing through a server would contradict data economy. | Users transfer changes by hand. |
| Keep the browser prototype | New grids and colours can be tried out without an installation. | The time logic exists twice, the comparison in GitHub Actions reveals differences. |

## 11 Risks and technical debt

| Risk or debt | How it is handled |
|---|---|
| Apple changes the behaviour of `legacyScreenSaver` in a new macOS version. | Known quirks are listed in the README and in the source code, `diag.sh` helps with the search. |
| Since macOS 26, “Options…” opens only once per session of System Settings. | This is a bug in macOS. The README describes the workaround. |
| The limit of about 10 MB for timelines was measured and may change. | Distance to the limit (at most about 7.9 MB), check with `widget-check.sh` |
| The minute bar in the widget requires the system to output the timer text in the format “0:00”. | Check by hand after new versions of iOS and macOS |
| Drawing and settings are programmed separately for screen saver and app. | `App/build.sh --snapshots` creates images for a comparison by hand. |
| The user interface has no automated tests. | Grids and time phrases are checked automatically, the user interface by hand. |
| One person maintains Wortuhr. | This description and open source code |

## 12 Glossary

| Term | Meaning |
|---|---|
| Grid | 10 rows and 11 columns of letters, different for each language |
| Time phrase | The words that are lit at a given time |
| Minute cell | Cell in the last column that contains the minute bar |
| Minute bar | Shows 0 to 4 minutes since the last five-minute step, one quarter per minute |
| Timeline | List of entries computed in advance that a widget shows one after the other |
| StandBy | Display of clock and widgets on an iPhone lying on its side while charging |
| App Group | Storage shared by app and widgets |
