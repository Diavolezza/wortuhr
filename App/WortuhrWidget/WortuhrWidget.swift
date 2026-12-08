import AppIntents
import SwiftUI
import WidgetKit

@main
struct WortuhrWidgets: WidgetBundle {
    var body: some Widget {
        WortuhrWidget()
    }
}

// MARK: - Configuration ("Edit Widget")

/// Each widget shows the app's settings; language and colours can differ per widget.
struct ClockWidgetIntent: WidgetConfigurationIntent {
    static let title: LocalizedStringResource = "Word clock"
    static let description = IntentDescription("Shows the time in words.")

    @Parameter(title: "Language", default: .app)
    var language: WidgetLanguage

    @Parameter(title: "Faceplate", default: .app)
    var front: WidgetFront

    @Parameter(title: "Lit colour", default: .app)
    var lit: WidgetLit
}

enum WidgetLanguage: String, AppEnum {
    case app, de, deCH, deSouth, en, us, es, fr, it

    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Language"
    // Languages in their own language, as in the app's language list
    static let caseDisplayRepresentations: [WidgetLanguage: DisplayRepresentation] = [
        .app: "Same as the app",
        .de: "🇩🇪 Deutsch – Hochdeutsch",
        .deCH: "🇨🇭 Deutsch – Schwiizerdütsch",
        .deSouth: "🇩🇪 Deutsch – Süddeutsch",
        .en: "🇬🇧 English – UK",
        .us: "🇺🇸 English – US",
        .es: "🇪🇸 Español",
        .fr: "🇫🇷 Français",
        .it: "🇮🇹 Italiano",
    ]

    var value: Language? { Language(rawValue: rawValue) }
}

/// Fixed faceplates in the order and colours of ClockStyle.frontPresets; "auto" follows the system:
/// in light mode a white faceplate with charcoal letters, in dark mode the app's colours.
enum WidgetFront: String, AppEnum {
    case app, auto, black, graphite, midnight, forest, brick, chalk

    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Faceplate"
    static let caseDisplayRepresentations: [WidgetFront: DisplayRepresentation] = [
        .app: "Same as the app", .auto: "Automatic (light/dark)", .black: "Deep black", .graphite: "Graphite",
        .midnight: "Midnight blue", .forest: "Forest green", .brick: "Brick red", .chalk: "Chalk white",
    ]

    var hex: String? {
        let fixed: [WidgetFront] = [.black, .graphite, .midnight, .forest, .brick, .chalk]
        guard let i = fixed.firstIndex(of: self) else { return nil }
        return ClockStyle.frontPresets[i]
    }
}

/// Order and colours as ClockStyle.litPresets.
enum WidgetLit: String, AppEnum {
    case app, warm, cool, amber, ice, mint, charcoal

    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Lit colour"
    static let caseDisplayRepresentations: [WidgetLit: DisplayRepresentation] = [
        .app: "Same as the app", .warm: "Warm white", .cool: "Cool white", .amber: "Amber",
        .ice: "Ice blue", .mint: "Mint", .charcoal: "Charcoal",
    ]

    var hex: String? {
        guard let i = Self.allCases.firstIndex(of: self), i > 0 else { return nil }
        return ClockStyle.litPresets[i - 1]
    }
}

// MARK: - Timeline

struct ClockEntry: TimelineEntry {
    let date: Date
    let style: ClockStyle
    /// Faceplate "Automatic (light/dark)": the view picks the colours from the system appearance.
    var followsAppearance = false
}

struct Provider: AppIntentTimelineProvider {
    private func style(_ config: ClockWidgetIntent?) -> ClockStyle {
        var s = ClockStyle.load()
        if let config {
            if let v = config.language.value { s.language = v }
            if let v = config.front.hex { s.front = v }
            if let v = config.lit.hex { s.lit = v }
        }
        return s
    }

    private func follows(_ config: ClockWidgetIntent?) -> Bool { config?.front == .auto }

    func placeholder(in context: Context) -> ClockEntry {
        ClockEntry(date: Self.step(.now), style: style(nil))
    }

    func snapshot(for configuration: ClockWidgetIntent, in context: Context) async -> ClockEntry {
        Diag.log("snapshot family=\(context.family) preview=\(context.isPreview)")
        return ClockEntry(date: Self.step(.now), style: style(configuration), followsAppearance: follows(configuration))
    }

    /// Start of the five-minute step that contains the date (the words change only every five minutes).
    static func step(_ date: Date) -> Date {
        let t = date.timeIntervalSinceReferenceDate
        return Date(timeIntervalSinceReferenceDate: (t / 300).rounded(.down) * 300)
    }

    /// One entry per five-minute step, then WidgetKit asks again; the minute bar fills by itself in
    /// between (LiveBar). macOS stores every entry of a timeline as an image and rejects timelines above
    /// about 10 MB ("too large timeline archive"); the widget then keeps showing its last entry.
    /// Measured: the archive grows with the number of entries and the area of the widget; 10.26 MB were
    /// accepted, 10.97 MB rejected. With the live minute bar an entry of the large Mac widget takes up to
    /// about 562 KB (before: about 410 KB), so 20 entries reached 10.97–11.24 MB and were rejected.
    /// Reloads are limited to roughly 40–70 a day.
    /// So: 24 entries (two hours) for the small and medium widget and on iPhone/iPad, 14 for the large
    /// Mac widget (70 minutes, at most about 7.9 MB) – at most about 20 reloads a day.
    static func entryCount(for size: CGSize) -> Int {
        #if os(macOS)
        let side = min(size.width, size.height)
        guard side > 0 else { return 14 }
        return max(10, min(24, Int(14 * (344 / side) * (344 / side))))
        #else
        return 24
        #endif
    }

    func timeline(for configuration: ClockWidgetIntent, in context: Context) async -> Timeline<ClockEntry> {
        let s = style(configuration)
        let start = Self.step(.now)
        let auto = follows(configuration)
        let entries = (0..<Self.entryCount(for: context.displaySize)).map {
            ClockEntry(date: start.addingTimeInterval(Double($0) * 300), style: s, followsAppearance: auto)
        }
        Diag.log("timeline family=\(context.family) preview=\(context.isPreview) lang=\(s.language.rawValue) "
                 + "front=\(s.front) entries=\(entries.count) \(Diag.stamp(entries[0].date))–\(Diag.stamp(entries[entries.count - 1].date))")
        return Timeline(entries: entries, policy: .atEnd)
    }
}

// MARK: - View

struct WortuhrWidgetView: View {
    let entry: ClockEntry
    @Environment(\.widgetRenderingMode) private var renderingMode
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        let style = entry.style.forAppearance(light: entry.followsAppearance && colorScheme == .light)
            .forWidget(mono: renderingMode != .fullColor)
        // Diagnostics: only the entry of the current step and every half hour (each entry is
        // rendered several times – per rendering mode and appearance)
        let _ = (abs(entry.date.timeIntervalSinceNow) < 300 || Calendar.current.component(.minute, from: entry.date) % 30 == 0)
            ? Diag.log("render entry=\(Diag.stamp(entry.date)) mode=\(renderingMode)") : ()
        WordClockView(style: style, date: entry.date, plate: false, liveBar: entry.date)
            // The placeholder shows the real letters right away instead of grey blocks
            .unredacted()
            .containerBackground(for: .widget) { style.frontColor }
    }
}

struct WortuhrWidget: Widget {
    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: "Wortuhr", intent: ClockWidgetIntent.self, provider: Provider()) { entry in
            WortuhrWidgetView(entry: entry)
        }
        .configurationDisplayName("Wortuhr")
        .description("Shows the time in words.")
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge])
        .contentMarginsDisabled()
    }
}
