# Wortuhr – word clock for Mac, iPhone and iPad

**English** · [Deutsch](README.de.md)

[![CI](https://github.com/Diavolezza/wortuhr/actions/workflows/ci.yml/badge.svg)](https://github.com/Diavolezza/wortuhr/actions/workflows/ci.yml)
· **[Try it in the browser](https://diavolezza.github.io/wortuhr/)**
· **[Download](https://github.com/Diavolezza/wortuhr/releases/latest)**

A word clock on an 11×10 letter grid. The minutes between the five-minute steps are shown by a small bar in
one cell of the last column: it fills up from below by one quarter per minute, is full at four minutes and empties again with the next
words. Switched off, the cell shows its letter.
The time is spelled out in eight variants:

| Language | Example (3:15 · 3:45) |
|---|---|
| German (standard) | viertel nach drei · viertel vor vier |
| Swiss German | viertel ab drü · viertel vor vieri (3:25 füf vor halbi vieri) |
| German (southern) | viertel vier · dreiviertel vier |
| English (British) | a quarter past three · a quarter to four |
| English (American) | a quarter after three · a quarter to four |
| French | trois heures et quart · quatre heures moins le quart (12:00 midi, 0:00 minuit) |
| Italian | le tre e un quarto · le quattro meno un quarto (1:00 è l’una) |
| Spanish | las tres y cuarto · las cuatro menos cuarto (1:00 es la una) |

Colours, typeface, size, the minute bar, burn-in protection and “main display only” can be set
in the options dialog; the dialog appears in the selected language. On first start the clock uses the Mac’s
language. “Copy” and “Paste” in the dialog transfer all settings as one line of text.

![Wortuhr running from 3:00 to 3:15 in German](docs/wortuhr.gif)

Tested on macOS 27 on Apple Silicon; built for Apple Silicon and Intel (macOS 13 or later).

## App and widgets for iPhone, iPad and Mac

The same clock as an app, **“Wortuhr – Word Clock”**: full screen with all the options of the screen saver,
“keep the screen on” and slow drift against burn-in, upright also when the iPhone stands upside down.
Widgets in three sizes for the Home Screen, StandBy and the Mac desktop; each widget can have its own
language and colours. “Copy” and “Paste” transfer the look between the app and the screen saver.
Free, no ads, no data collection. iOS 17 / macOS 14 or later.

[Wortuhr – Word Clock in the App Store](https://apps.apple.com/app/wortuhr-word-clock/id6826591590) (iPhone, iPad and Mac,
available in Europe).

## Download and install

Download `Wortuhr-….zip` from the [latest release](https://github.com/Diavolezza/wortuhr/releases/latest),
unzip it and double-click `Wortuhr.saver`. macOS asks whether to install it for you or for all users.
Then select “Wortuhr” in System Settings → Screen Saver.

Or with [Homebrew](https://brew.sh):

    brew tap diavolezza/tap
    brew install --cask wortuhr

The screen saver is signed with a Developer ID and notarised by Apple.

## Build and install from source

    ./build.sh --system

Requires Xcode (or the Command Line Tools). The script builds for Apple Silicon and Intel,
creates the thumbnail, signs ad hoc and installs to `/Library/Screen Savers`
(asks for the administrator password). Then click the “Wortuhr” tile once in System Settings.

`./build.sh` without options installs to `~/Library/Screen Savers`.
Since macOS 26, System Settings shows the default swirl instead of the thumbnail for newly installed
screen savers (a bug in macOS, FB21094920).

`--arm-only` builds for Apple Silicon only – faster, and enough for your own Mac
(e.g. `./build.sh --system --arm-only`). Build without it to share the saver.

`--docs` also renders the README images in `docs/` with the screen saver itself.

`--notarize` signs with your Developer ID certificate, has the saver notarised by Apple and staples
the ticket (keychain profile `wortuhr-notary`, see the comment at the top of `build.sh`).
The release workflow does this automatically for version tags.

## When something goes wrong

    ./diag.sh

writes the system log (last 20 minutes) and crash reports to `diag.log`.

    bash App/widget-check.sh

writes for the widgets which app provides them and which timelines macOS accepted or rejected
(with size and number of entries, last 12 hours) to `App/widget-check.log`.

## macOS 26+ quirks the code works around

- The screen saver keeps running behind the login window → fade out on input.
- The login window disappears again after 30 s without input → then fade the clock back in.
- The preview in System Settings reports `isPreview = false` → input detection only for the real
  screen saver: after `didstart` or when the screen is locked (`CGSSessionScreenIsLocked`).
  The size is not an indicator either – the preview is screen-sized internally as well.
- `didstart` is unreliable: sometimes it never arrives, sometimes it arrives before macOS creates
  a second view → the state is process-wide, plus a check for a locked screen.
- Behind the login window `animateOneFrame` (or the animation) stops → own timer
  (`DispatchSourceTimer`); `stopAnimation` does not stop the clock.
- `legacyScreenSaver` does not exit → `exit(0)` after `willstop`.
- NSColorPanel is unreliable in the screen saver process → colours as pop-up lists.

## Energy use of the widgets

Measured on a Mac with a diagnostic log in debug builds:

- A widget gets one entry per five-minute step, as the words change only every five minutes. The system
  fills the minute bar in between by itself: it is a timer text that counts up from the last five-minute
  step ("0:00" … "4:59") in a font of its own (`WortuhrBar`, made by `App/tools/make_bar_font.py`) that
  shows only the minute digit – as a bar of 0–4 quarters.
- macOS stores every entry as an image and rejects timelines above about 10 MB ("too large timeline
  archive"); the widget then keeps showing its last entry for hours. With the live minute bar an entry of
  the large Mac widget takes up to about 560 KB, depending on the time shown. And the system reloads a widget
  only about 40–70 times a day.
- So: 24 entries (two hours) for the small and medium widget and on iPhone/iPad, 14 entries (70 minutes,
  at most about 7.9 MB) for the large Mac widget – at most about 20 reloads a day. Before, there was one
  entry per minute; with 28 entries the large widget reached up to 11.4 MB and was rejected, with 20 the
  daily budget was not enough. With the live minute bar, 20 entries (100 minutes) reached 10.97–11.24 MB
  and were rejected as well.
- The app reloads the widgets only when it is needed – when the app becomes active (also after a click
  on a widget) and when the Mac wakes up – and at most once a minute. There is no reload every minute.
- At night the system itself fetches a new timeline about every two hours during short dark wake-ups.
- Caching font metrics was tried and brought no measurable saving, so it was dropped.

## Known issue: “Options…” opens only once

In System Settings, “Options…” opens the dialog only once per session. After the tile is
clicked again, macOS still requests the dialog from Wortuhr but never shows it.
Workaround: quit System Settings completely and open it again.

This is a macOS 26 bug that also affects other third-party screen savers
(see [cowsaver#1](https://github.com/matthewsundling/cowsaver/issues/1)); Apple’s own
screen savers work differently and are not affected. Attempts to force the sheet from
within Wortuhr did not work or made things worse.

## Prototype

Open `prototype/index.html` in a browser – or the [live demo](https://diavolezza.github.io/wortuhr/):
the same clock for trying out languages, colours, typeface and size, with a fast-forward mode.
The settings can be copied as JSON.

Grids and time logic live in `prototype/faces.js` and, identically, in `Shared/ClockFace.swift`.
After every change to them run

    node prototype/check.mjs

It checks every time phrase (each word is in the grid, reading order, no overlap, words lit
at the same time don’t touch) and compares prototype and Swift line by line.

## Structure

- `Shared/ClockFace.swift` – letter grids and time logic per language
- `Sources/Settings.swift` – settings, defaults, persistence (ScreenSaverDefaults)
- `Sources/WortuhrView.swift` – rendering with Core Animation (one glyph layer per letter)
- `Sources/ConfigController.swift` – options dialog
- `Shared/Texts.swift` – texts of the options dialog in all languages
- `Shared/SettingsExchange.swift` – settings as one line of text (Copy / Paste)
- `App/` – app and widgets for iPhone, iPad and Mac (SwiftUI, XcodeGen; `App/build.sh`, store texts in `App/AppStore.md`)
- `Sources/Log.swift` – diagnostic messages (collected by `./diag.sh`)
- `Tools/main.swift` – creates the thumbnail for System Settings (11:55)
- `Tools/Docs/main.swift` – renders the README images (`./build.sh --docs`)
- `Tools/Phrases/main.swift` – prints all time phrases from Swift (for `prototype/check.mjs`)
- `.github/workflows/` – CI (build + check), live demo on GitHub Pages, release on version tags (`v1.2` …)

## Architecture

The [architecture description based on arc42](docs/arc42.md) covers goals, building blocks, runtime behaviour, decisions and risks in a short version with diagrams.

## Also by the same developer

- **Appmeister**: updates for all the apps on your Mac
  ([GitHub](https://github.com/Diavolezza/Appmeister))
- **CreepSmash**: tower defense for 1 to 4 players, for iPhone, iPad and Mac
  ([App Store](https://apps.apple.com/app/id6825708987), [GitHub](https://github.com/Diavolezza/CreepSmashIOS))
- **Puzzleknecht**: shows where a jigsaw piece belongs, for iPhone
  ([App Store](https://apps.apple.com/app/id6840569304), [GitHub](https://github.com/Diavolezza/Puzzleknecht))

## Licence

MIT – see [LICENSE](LICENSE).
