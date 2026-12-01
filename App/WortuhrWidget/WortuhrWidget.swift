import AppIntents
import SwiftUI
import WidgetKit

@main
struct WortuhrWidgets: WidgetBundle {
    var body: some Widget {
        WortuhrWidget()
        TestWidget1()  // TEST ONLY
        TestWidget2()  // TEST ONLY
        TestWidget3()  // TEST ONLY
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
        ClockEntry(date: .now, style: style(nil))
    }

    func snapshot(for configuration: ClockWidgetIntent, in context: Context) async -> ClockEntry {
        Diag.log("snapshot family=\(context.family) preview=\(context.isPreview)")
        return ClockEntry(date: .now, style: style(configuration), followsAppearance: follows(configuration))
    }

    /// One entry per minute, then WidgetKit asks again. macOS stores every entry of a timeline as
    /// an image and rejects timelines above about 10 MB ("too large timeline archive"); the widget
    /// then keeps showing its last entry. Measured: large Mac widget about 170–340 KB per entry
    /// depending on the settings, the archive grows with the area of the widget.
    /// So: 60 entries (an hour, 24 reloads a day) for the small and medium widget, fewer for larger
    /// ones – 28 for the large Mac widget (at most about 9.6 MB, a reload every 28 minutes).
    static func entryCount(for size: CGSize) -> Int {
        #if os(macOS)
        let side = min(size.width, size.height)
        guard side > 0 else { return 60 }
        return max(10, min(60, Int(28 * (344 / side) * (344 / side))))
        #else
        return 60
        #endif
    }

    func timeline(for configuration: ClockWidgetIntent, in context: Context) async -> Timeline<ClockEntry> {
        let s = style(configuration)
        let start = Calendar.current.dateInterval(of: .minute, for: .now)?.start ?? .now
        let auto = follows(configuration)
        let entries = (0..<Self.entryCount(for: context.displaySize)).map {
            ClockEntry(date: start.addingTimeInterval(Double($0) * 60), style: s, followsAppearance: auto)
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
        // Diagnostics: only the entry of the current minute and every tenth minute (each entry is
        // rendered several times – per rendering mode and appearance)
        let _ = (abs(entry.date.timeIntervalSinceNow) < 60 || Calendar.current.component(.minute, from: entry.date) % 10 == 0)
            ? Diag.log("render entry=\(Diag.stamp(entry.date)) mode=\(renderingMode)") : ()
        WordClockView(style: style, date: entry.date, plate: false)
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
