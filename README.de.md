# Wortuhr – Wortuhr für Mac, iPhone und iPad

[English](README.md) · **Deutsch**

[![CI](https://github.com/Diavolezza/wortuhr/actions/workflows/ci.yml/badge.svg)](https://github.com/Diavolezza/wortuhr/actions/workflows/ci.yml)
· **[Im Browser ausprobieren](https://diavolezza.github.io/wortuhr/)**
· **[Download](https://github.com/Diavolezza/wortuhr/releases/latest)**

Wortuhr im 11×10-Raster. Die Minuten zwischen den Fünf-Minuten-Schritten zeigt ein kleiner Balken in einem Feld
der letzten Spalte: Er füllt sich von unten um ein Viertel je Minute, ist nach vier Minuten voll und leert sich mit den nächsten Wörtern.
Ausgeschaltet zeigt das Feld seinen Buchstaben.
Zeitansage in acht Varianten:

| Sprache | Beispiel (3:15 · 3:45) |
|---|---|
| Hochdeutsch | viertel nach drei · viertel vor vier |
| Schweizerdeutsch | viertel ab drü · viertel vor vieri (3:25 füf vor halbi vieri) |
| Süddeutsch | viertel vier · dreiviertel vier |
| Englisch (britisch) | a quarter past three · a quarter to four |
| Englisch (amerikanisch) | a quarter after three · a quarter to four |
| Französisch | trois heures et quart · quatre heures moins le quart (12 Uhr: midi, 0 Uhr: minuit) |
| Italienisch | le tre e un quarto · le quattro meno un quarto (1 Uhr: è l’una) |
| Spanisch | las tres y cuarto · las cuatro menos cuarto (1 Uhr: es la una) |

Farben, Schrift, Größe, der Minutenbalken, Einbrennschutz und „Nur auf dem Hauptbildschirm“ im
Optionen-Dialog einstellbar; der Dialog erscheint in der gewählten Sprache. Beim ersten Start richtet sich die Uhr nach der Sprache des Macs.
„Kopieren“ und „Einfügen“ im Dialog übertragen alle Einstellungen als eine Textzeile.

![Wortuhr im Zeitraffer von 3:00 bis 3:15](docs/wortuhr.gif)

Getestet unter macOS 27 auf Apple Silicon; gebaut wird für Apple Silicon und Intel (ab macOS 13).

## App und Widgets für iPhone, iPad und Mac

Dieselbe Uhr als App, **„Wortuhr – Word Clock“**: im Vollbild mit allen Optionen des Bildschirmschoners,
„Bildschirm nicht abschalten“ und langsamem Wandern gegen Einbrennen, aufrecht auch, wenn das iPhone auf dem
Kopf steht. Widgets in drei Größen für den Home-Bildschirm, StandBy und den Mac-Schreibtisch; jedes Widget kann
eine eigene Sprache und eigene Farben haben. „Kopieren“ und „Einfügen“ übertragen das Aussehen zwischen App und
Bildschirmschoner. Kostenlos, ohne Werbung, ohne Datenerfassung. Ab iOS 17 / macOS 14.

[Wortuhr – Word Clock im App Store](https://apps.apple.com/de/app/wortuhr-word-clock/id6826591590) (iPhone, iPad und Mac,
erhältlich in Europa).

## Herunterladen und installieren

`Wortuhr-….zip` aus dem [neuesten Release](https://github.com/Diavolezza/wortuhr/releases/latest)
laden, entpacken und `Wortuhr.saver` doppelklicken. macOS fragt, ob er nur für dich oder für alle
Benutzer installiert werden soll. Dann in Systemeinstellungen → Bildschirmschoner „Wortuhr“ wählen.

Oder mit [Homebrew](https://brew.sh):

    brew tap diavolezza/tap
    brew install --cask wortuhr

Der Bildschirmschoner ist mit einer Developer ID signiert und von Apple notarisiert.

## Aus dem Quelltext bauen und installieren

    ./build.sh --system

Braucht Xcode (oder die Command Line Tools). Das Skript baut für Apple Silicon und Intel,
erzeugt das Vorschaubild, signiert ad hoc und installiert nach `/Library/Screen Savers`
(fragt nach dem Administrator-Passwort). Danach in den Systemeinstellungen die Kachel
„Wortuhr“ einmal anklicken.

`./build.sh` ohne Option installiert nach `~/Library/Screen Savers`.
Seit macOS 26 zeigen die Systemeinstellungen für neu installierte Bildschirmschoner den Standard-Strudel statt des
Vorschaubilds (ein Fehler in macOS, FB21094920).

Mit `--arm-only` wird nur für Apple Silicon gebaut – schneller, reicht für den eigenen Mac
(z. B. `./build.sh --system --arm-only`). Zum Weitergeben ohne die Option bauen.

`--docs` erzeugt zusätzlich die Bilder der README in `docs/` mit dem Bildschirmschoner selbst.

`--notarize` signiert mit deinem Developer-ID-Zertifikat, lässt den Bildschirmschoner von Apple
notarisieren und heftet die Freigabe an (Schlüsselbund-Profil `wortuhr-notary`, siehe Kommentar
oben in `build.sh`). Der Release-Workflow macht das bei Versions-Tags automatisch.

## Wenn etwas nicht geht

    ./diag.sh

schreibt Systemprotokoll (letzte 20 Minuten) und Absturzberichte nach `diag.log`.

    bash App/widget-check.sh

schreibt für die Widgets, aus welcher App sie kommen und welche Zeitleisten macOS angenommen oder
abgelehnt hat (mit Größe und Zahl der Einträge, letzte 12 Stunden), nach `App/widget-check.log`.

## Eigenheiten von macOS 26+, die der Code abfängt

- Der Bildschirmschoner läuft hinter dem Anmeldefenster weiter → bei Eingabe ausblenden.
- Das Anmeldefenster verschwindet nach 30 s ohne Eingabe wieder → dann Uhr wieder einblenden.
- Die Vorschau in den Systemeinstellungen meldet `isPreview = false` → Eingabeerkennung nur beim echten
  Bildschirmschoner: nach `didstart` oder wenn der Bildschirm gesperrt ist (`CGSSessionScreenIsLocked`).
  Die Größe taugt nicht als Merkmal – die Vorschau ist intern ebenfalls bildschirmgroß.
- `didstart` ist unzuverlässig: kommt manchmal gar nicht, manchmal bevor macOS eine zweite Ansicht anlegt
  → Zustand gilt prozessweit, zusätzlich Prüfung auf gesperrten Bildschirm.
- Hinter dem Anmeldefenster bleiben `animateOneFrame` bzw. die Animation aus → eigener Takt (`DispatchSourceTimer`), `stopAnimation` hält die Uhr nicht an.
- `legacyScreenSaver` beendet sich nicht → `exit(0)` nach `willstop`.
- NSColorPanel ist im Bildschirmschoner-Prozess unzuverlässig → Farben als Auswahllisten.

## Energiebedarf der Widgets

Gemessen auf dem Mac mit einem Diagnoseprotokoll in Debug-Builds:

- Ein Widget bekommt einen Eintrag pro Fünf-Minuten-Schritt, denn die Wörter ändern sich nur alle fünf
  Minuten. Den Minutenbalken dazwischen füllt das System selbst: Er ist ein Timer-Text, der ab dem letzten
  Fünf-Minuten-Schritt hochzählt („0:00“ … „4:59“), in einer eigenen Schrift (`WortuhrBar`, erzeugt von
  `App/tools/make_bar_font.py`), die nur die Minutenziffer zeigt – als Balken mit 0–4 Vierteln.
- macOS speichert jeden Eintrag als Bild und lehnt Zeitleisten über etwa 10 MB ab („too large timeline
  archive“); das Widget zeigt dann stundenlang seinen letzten Eintrag. Ein Eintrag des großen Mac-Widgets
  braucht mit dem live laufenden Minutenbalken je nach Uhrzeit bis zu etwa 560 KB. Außerdem lädt das System
  ein Widget nur etwa 40–70 Mal am Tag neu.
- Deshalb: 24 Einträge (zwei Stunden) für das kleine und mittlere Widget und auf iPhone/iPad, 14 Einträge
  (70 Minuten, höchstens etwa 7,9 MB) für das große Mac-Widget – höchstens etwa 20 Mal Neuladen am Tag.
  Vorher gab es einen Eintrag pro Minute; mit 28 Einträgen kam das große Widget auf bis zu 11,4 MB und wurde
  abgelehnt, mit 20 reichte das Tagesbudget nicht. Mit dem live laufenden Minutenbalken kamen 20 Einträge
  (100 Minuten) auf 10,97–11,24 MB und wurden ebenfalls abgelehnt.
- Die App lädt die Widgets nur neu, wenn es nötig ist – wenn die App aktiv wird (auch nach einem Klick auf
  ein Widget) und wenn der Mac aufwacht – und höchstens einmal pro Minute. Ein Neuladen jede Minute gibt es nicht.
- Nachts holt das System selbst bei kurzen dunklen Aufwachphasen etwa alle zwei Stunden eine neue Zeitleiste.
- Schriftmaße zwischenzuspeichern wurde ausprobiert und brachte keine messbare Ersparnis; deshalb verworfen.

## Bekanntes Problem: „Optionen …“ öffnet nur einmal

In den Systemeinstellungen öffnet „Optionen …“ den Dialog pro Sitzung nur einmal. Wird die
Kachel erneut angeklickt, fragt macOS den Dialog zwar bei der Wortuhr ab, blendet ihn aber
nicht ein. Abhilfe: Systemeinstellungen ganz beenden und neu öffnen.

Der Fehler liegt bei macOS 26 und betrifft auch andere Bildschirmschoner von Drittanbietern
(siehe [cowsaver#1](https://github.com/matthewsundling/cowsaver/issues/1)); Apples eigene
Bildschirmschoner laufen anders und sind nicht betroffen. Versuche, das Blatt von der Wortuhr
aus zu erzwingen, haben nicht funktioniert oder es verschlimmert.

## Prototyp

`prototype/index.html` im Browser öffnen – oder die [Live-Demo](https://diavolezza.github.io/wortuhr/):
dieselbe Uhr zum Ausprobieren von Zeitansage, Farben, Schrift und Größe, mit Zeitraffer.
Die Einstellungen lassen sich als JSON kopieren.

Raster und Zeitlogik stehen in `prototype/faces.js` und identisch in `Shared/ClockFace.swift`.
Nach jeder Änderung daran:

    node prototype/check.mjs

prüft alle Zeitansagen (jedes Wort im Raster, Lesereihenfolge, keine Überlappung,
gleichzeitig leuchtende Wörter nicht aneinandergeklebt) und
vergleicht Prototyp und Swift Zeile für Zeile.

## Aufbau

- `Shared/ClockFace.swift` – Buchstabenraster und Zeitlogik je Sprache
- `Sources/Settings.swift` – Einstellungen, Voreinstellungen, Speichern (ScreenSaverDefaults)
- `Sources/WortuhrView.swift` – Darstellung mit Core Animation (ein Glyphen-Layer pro Buchstabe)
- `Sources/ConfigController.swift` – Optionen-Dialog
- `Shared/Texts.swift` – Texte des Optionen-Dialogs in allen Sprachen
- `Shared/SettingsExchange.swift` – Einstellungen als eine Textzeile (Kopieren / Einfügen)
- `App/` – App und Widgets für iPhone, iPad und Mac (SwiftUI, XcodeGen; `App/build.sh`, Store-Texte in `App/AppStore.md`)
- `Sources/Log.swift` – Diagnose-Ausgaben (`./diag.sh` sammelt sie)
- `Tools/main.swift` – erzeugt das Vorschaubild für die Systemeinstellungen (11:55)
- `Tools/Docs/main.swift` – erzeugt die Bilder der README (`./build.sh --docs`)
- `Tools/Phrases/main.swift` – gibt alle Zeitansagen aus Swift aus (für `prototype/check.mjs`)
- `.github/workflows/` – CI (Bauen + Prüfen), Live-Demo auf GitHub Pages, Release bei Versions-Tags (`v1.2` …)

## Architektur

Die [Architekturbeschreibung nach arc42](docs/arc42.de.md) enthält Ziele, Bausteine, Abläufe, Entscheidungen und Risiken in einer Kurzfassung mit Diagrammen.

## Vom selben Entwickler

- **Appmeister**: Updates für alle Apps auf dem Mac
  ([GitHub](https://github.com/Diavolezza/Appmeister))
- **CreepSmash**: Tower Defense für 1 bis 4 Spieler, für iPhone, iPad und Mac
  ([App Store](https://apps.apple.com/de/app/id6825708987), [GitHub](https://github.com/Diavolezza/CreepSmashIOS))
- **Puzzleknecht**: zeigt, wo ein Puzzleteil hingehört, für das iPhone
  ([App Store](https://apps.apple.com/de/app/id6840569304), [GitHub](https://github.com/Diavolezza/Puzzleknecht))

## Lizenz

MIT – siehe [LICENSE](LICENSE).
