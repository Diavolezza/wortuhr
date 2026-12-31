# Architektur der Wortuhr

[English](arc42.md)

Kurzfassung nach der [arc42-Vorlage](https://docs.arc42.org/home/). Die Nummern entsprechen den Abschnitten der Vorlage. Abschnitte ohne eigenen Inhalt fehlen. Funktionen, Installation und Messwerte zu den Widgets beschreibt die [README](../README.de.md).

## 1 Ziele

Die Wortuhr zeigt die Uhrzeit in Worten auf einem Raster aus 11 × 10 Buchstaben. Es gibt sie als Bildschirmschoner für den Mac sowie als App mit Widgets für iPhone, iPad und Mac.

| Rang | Qualitätsziel | Bedeutung |
|---|---|---|
| 1 | Richtige Zeitansage | In allen acht Sprachvarianten leuchten zu jeder Minute die richtigen Wörter in Leserichtung. |
| 2 | Verlässliche Anzeige | Die Uhr bleibt nicht stehen, auch nicht hinter dem Anmeldefenster und im Widget. |
| 3 | Gleiches Aussehen | Bildschirmschoner, App und Widgets zeigen mit denselben Einstellungen dieselbe Uhr. |
| 4 | Energieeffizienz | Neu gezeichnet und neu geladen wird nur bei Bedarf. |
| 5 | Datensparsamkeit | Kein Server, kein Konto, keine Datenerfassung. |

## 2 Randbedingungen

- Swift ohne fremde Bibliotheken. Der Bildschirmschoner läuft ab macOS 13, die App ab iOS 17 und macOS 14.
- macOS lädt den Bildschirmschoner als Bundle in den eigenen Prozess `legacyScreenSaver`. Wann dieser Prozess startet und endet, bestimmt macOS.
- WidgetKit zeigt vorab berechnete Einträge. Ein Widget wird nur etwa 40 bis 70 Mal am Tag neu geladen, Zeitleisten über etwa 10 MB lehnt macOS ab.
- Die App läuft auf dem Mac in der Sandbox und wird über den App Store verteilt. Der Bildschirmschoner wird mit Developer ID signiert, von Apple beglaubigt und über GitHub und Homebrew verteilt.

## 3 Kontext

```mermaid
flowchart TB
    user([Benutzer])
    subgraph wortuhr["Wortuhr"]
        saver[["Bildschirmschoner"]]
        app[["App"]]
        widget[["Widgets"]]
    end
    macos[macOS<br/>legacyScreenSaver]
    kit[WidgetKit]
    clip[Zwischenablage]

    user -- "stellt ein" --> saver
    user -- "stellt ein" --> app
    user -- "wählt Sprache und Farben" --> widget
    macos -- "Start, Ende, Bildschirmgröße" --> saver
    app -- "Einstellungen, Neuladen" --> widget
    kit -- "Anfrage nach Einträgen" --> widget
    saver <-- "Einstellungen als Text" --> clip
    app <-- "Einstellungen als Text" --> clip
```

Uhrzeit und Zeitzone kommen vom Betriebssystem. Die Wortuhr stellt selbst keine Anfragen ins Internet. Links auf die Hilfe und auf andere Apps öffnet das System im Browser oder im App Store.

## 4 Lösungsstrategie

- **Ein gemeinsamer Kern für die Zeitansage.** `ClockFace` berechnet aus Uhrzeit und Sprache die leuchtenden Wörter. Bildschirmschoner, App und Widgets verwenden denselben Quelltext.
- **Raster und Wortpositionen als Daten.** Jedes Raster ist eine Tabelle, jede Sprache hat eine eigene Funktion für die Wortfolge.
- **Vollständige Prüfung statt Stichproben.** Ein Skript prüft jede Minute des Tages in jeder Sprachvariante.
- **Darstellung passend zur Plattform.** Der Bildschirmschoner zeichnet mit Core Animation, App und Widgets mit SwiftUI.
- **Der Minutenbalken im Widget läuft ohne neue Einträge.** Das System zählt einen Timer-Text weiter, eine eigene Schrift zeigt ihn als Balken.

## 5 Bausteine

```mermaid
flowchart TB
    subgraph saver["Bildschirmschoner (Sources/)"]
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
    subgraph common["App und Widgets (App/Common/)"]
        clock["WordClockView, LiveBar"]
        look["ClockStyle"]
    end
    subgraph shared["Gemeinsamer Kern (Shared/)"]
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

| Baustein | Aufgabe |
|---|---|
| `ClockFace` | Enthält Buchstabenraster und Zeitlogik je Sprache, liefert Wörter und Minuten seit dem letzten Fünf-Minuten-Schritt |
| `SettingsExchange` | Wandelt die Einstellungen in eine Textzeile um und prüft eingefügte Werte |
| `Texts` | Texte der Einstellungen in allen Sprachen |
| `WortuhrView` | Zeichnet die Uhr im Bildschirmschoner und reagiert auf Start, Ende und Eingaben |
| `ConfigController` | Optionen-Dialog des Bildschirmschoners |
| `Settings` | Einstellungen des Bildschirmschoners, gespeichert mit `ScreenSaverDefaults` |
| `WordClockView` | Zeichnet die Uhr in App und Widgets |
| `LiveBar` | Minutenbalken der Widgets als Timer-Text in der Schrift `WortuhrBar` |
| `ClockStyle` | Einstellungen der App, gespeichert in der App Group |
| `StyleStore` | Speichert Änderungen in der App und lädt danach die Widgets neu |
| `Provider` | Berechnet die Einträge der Widgets |

Dazu kommt der Prototyp für den Browser in `prototype/`. Er enthält Raster und Zeitlogik ein zweites Mal in JavaScript (`faces.js`).

## 6 Abläufe

### Bildschirmschoner

```mermaid
sequenceDiagram
    participant M as macOS
    participant V as WortuhrView
    participant F as ClockFace

    M->>V: startAnimation, didstart
    V->>V: eigenen Takt starten
    loop viermal je Sekunde
        V->>V: Bildschirm und Eingaben prüfen
        opt neue Minute
            V->>F: phrase(Stunde, Minute, Sprache)
            F-->>V: Wörter, Minuten für den Balken
            V->>V: Buchstaben überblenden
        end
    end
    M->>V: willstop
    V->>V: ausblenden, Prozess beenden
```

Bei einer Eingabe wird die Uhr ausgeblendet, damit das Anmeldefenster auf schwarzem Grund steht. Nach 30 Sekunden ohne Eingabe erscheint sie wieder.

### Widget

```mermaid
sequenceDiagram
    participant A as App
    participant K as WidgetKit
    participant P as Provider
    participant C as ClockStyle

    A->>K: reloadAllTimelines
    K->>P: timeline(Konfiguration)
    P->>C: Einstellungen der App laden
    P->>P: Sprache und Farben des Widgets anwenden
    P-->>K: ein Eintrag je fünf Minuten
    K->>K: Einträge als Bilder speichern
    Note over K: Den Minutenbalken zählt das System weiter.
    K->>P: nach dem letzten Eintrag neu anfragen
```

Die App lädt die Widgets neu, wenn sich eine Einstellung ändert, wenn sie aktiv wird und wenn der Mac aufwacht. In den beiden letzten Fällen geschieht das höchstens einmal je Minute.

### Übertragung der Einstellungen

1. „Kopieren“ legt die Einstellungen als Text in die Zwischenablage, zum Beispiel `Wortuhr {"dim":10,"font":"Avenir Next",…}`.
2. „Einfügen“ sucht diesen Text, auch in einer längeren Nachricht.
3. Zahlen außerhalb des erlaubten Bereichs werden begrenzt. Bei anderen ungültigen oder fehlenden Werten bleibt die bisherige Einstellung.

## 7 Verteilung

| Teil | Weg zum Benutzer | Ablage der Einstellungen |
|---|---|---|
| Bildschirmschoner `Wortuhr.saver` | ZIP-Datei auf GitHub oder Cask im Repository [homebrew-tap](https://github.com/Diavolezza/homebrew-tap) | `ScreenSaverDefaults` für `de.wanner-it.wortuhr` |
| App mit Widgets | App Store | App Group `group.de.wanner-it.wordclock` |
| Prototyp | [GitHub Pages](https://diavolezza.github.io/wortuhr/) | keine |

- **Bildschirmschoner:** Ein Versions-Tag startet `release.yml` in GitHub Actions. Der Workflow prüft die Zeitansagen, baut für Apple Silicon und Intel, signiert, lässt beglaubigen, veröffentlicht das Release und aktualisiert den Cask.
- **App:** `App/release.sh` baut auf dem Mac des Entwicklers und lädt das Ergebnis zu App Store Connect hoch. Das Xcode-Projekt wird mit XcodeGen aus `App/project.yml` erzeugt.
- **Kontrolle:** `ci.yml` baut bei jedem Push auf `main` und bei jedem Pull Request den Bildschirmschoner sowie die App mit Widgets für macOS und den iOS-Simulator, ohne Signatur.

Bildschirmschoner und App haben getrennte Versionsnummern.

## 8 Übergreifende Konzepte

- **Sprachen:** Die Sprache der Uhr bestimmt auch die Sprache der Einstellungen. Beim ersten Start gilt die Systemsprache, sonst britisches Englisch. Süddeutsch verwendet das hochdeutsche Raster, die übrigen Varianten haben jeweils ein eigenes.
- **Einstellungen:** Die Schlüssel sind im Bildschirmschoner, in der App und im Austauschtext gleich. Unbekannte Schlüssel werden übergangen, damit alte Texte lesbar bleiben.
- **Prüfung der Zeitansagen:** `prototype/check.mjs` prüft 23.040 Zeitansagen (8 Varianten, 1.440 Minuten, mit und ohne Einleitung wie „ES IST“). Jedes Wort muss im Raster stehen, die Reihenfolge muss stimmen und benachbarte Wörter dürfen nicht zusammenkleben. Danach wird die Ausgabe von JavaScript und Swift verglichen. GitHub Actions führt das bei jedem Push auf `main` und bei jedem Pull Request aus.
- **Einbrennschutz:** Auf Wunsch wandert die Uhr langsam innerhalb der freien Fläche.
- **Diagnose:** `diag.sh` sammelt Systemprotokoll und Absturzberichte des Bildschirmschoners. `App/widget-check.sh` listet auf, welche Zeitleisten macOS angenommen oder abgelehnt hat.

## 9 Entscheidungen

| Entscheidung | Grund | Folge |
|---|---|---|
| Eigener Takt statt `animateOneFrame` | Hinter dem Anmeldefenster ruft macOS die Animation nicht mehr auf, die Uhr bliebe stehen. | Die Ansicht startet und beendet den Takt selbst. |
| Prozess nach `willstop` mit `exit(0)` beenden | Seit macOS 14 beendet sich `legacyScreenSaver` nicht mehr, alte Instanzen liefen weiter. | Der Bildschirmschoner beendet einen Prozess, den macOS gestartet hat. |
| Core Animation im Bildschirmschoner, SwiftUI in App und Widgets | Widgets verlangen SwiftUI. Der Bildschirmschoner war zuerst da und läuft schon ab macOS 13. | Die Darstellung gibt es zweimal, Änderungen am Aussehen sind an beiden Stellen nötig. |
| Minuten als Balken in einem Buchstabenfeld | Das Feld gehört in keiner Zeitansage zu einem leuchtenden Wort. | Jedes Raster braucht ein freies Feld, das Prüfskript kontrolliert es. |
| Ein Eintrag je fünf Minuten, Minutenbalken als Timer-Text | Mit einem Eintrag je Minute wurde die Zeitleiste des großen Mac-Widgets zu groß oder musste zu oft neu geladen werden. | 61 kleine Schriftdateien für verschiedene Balkenbreiten, erzeugt von `make_bar_font.py` |
| 14 Einträge für das große Mac-Widget, sonst bis zu 24 | 20 Einträge kamen auf 10,97 bis 11,24 MB und wurden abgelehnt. | Das große Widget wird etwa alle 70 Minuten neu geladen. |
| Einstellungen über die Zwischenablage übertragen | App und Bildschirmschoner speichern an getrennten Orten. Ein Abgleich über einen Server widerspräche der Datensparsamkeit. | Der Benutzer überträgt Änderungen von Hand. |
| Prototyp im Browser behalten | Neue Raster und Farben lassen sich ohne Installation ausprobieren. | Die Zeitlogik gibt es zweimal, der Vergleich in GitHub Actions deckt Abweichungen auf. |

## 11 Risiken und technische Schulden

| Risiko oder Schuld | Umgang damit |
|---|---|
| Apple ändert das Verhalten von `legacyScreenSaver` in einer neuen macOS-Version. | Bekannte Eigenheiten stehen in der README und im Quelltext, `diag.sh` hilft bei der Suche. |
| „Optionen …“ öffnet seit macOS 26 nur einmal je Sitzung der Systemeinstellungen. | Fehler in macOS. Die README beschreibt die Abhilfe. |
| Die Grenze von etwa 10 MB für Zeitleisten ist gemessen und kann sich ändern. | Abstand zur Grenze (höchstens etwa 7,9 MB), Kontrolle mit `widget-check.sh` |
| Der Minutenbalken im Widget setzt voraus, dass das System den Timer-Text im Format „0:00“ ausgibt. | Nach neuen Versionen von iOS und macOS von Hand prüfen |
| Darstellung und Einstellungen sind für Bildschirmschoner und App getrennt programmiert. | `App/build.sh --snapshots` erzeugt Bilder für den Vergleich von Hand. |
| Die Oberfläche hat keine automatischen Tests. | Automatisch geprüft werden Raster und Zeitansagen, die Oberfläche von Hand. |
| Eine Person betreut die Wortuhr. | Diese Beschreibung und offener Quelltext |

## 12 Glossar

| Begriff | Bedeutung |
|---|---|
| Raster | Feld aus 10 Zeilen und 11 Spalten mit Buchstaben, je Sprache verschieden |
| Zeitansage | Die Wörter, die zu einer Uhrzeit leuchten |
| Minutenfeld | Feld in der letzten Spalte, in dem der Minutenbalken steht |
| Minutenbalken | Zeigt 0 bis 4 Minuten seit dem letzten Fünf-Minuten-Schritt, ein Viertel je Minute |
| Zeitleiste | Liste vorab berechneter Einträge, die ein Widget nacheinander zeigt |
| StandBy | Anzeige von Uhr und Widgets auf einem quer liegenden iPhone beim Laden |
| App Group | Gemeinsamer Speicherbereich von App und Widgets |
