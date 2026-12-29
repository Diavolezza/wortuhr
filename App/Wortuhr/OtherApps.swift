import Foundation

/// The developer's other apps, unobtrusively at the end of the settings. Same list and look as in Puzzleknecht.
struct OtherApp: Identifiable {
    let id: String
    let name: String
    /// Image set in Assets.xcassets
    let icon: String
    /// App Store ID (the number after "id"); without an ID and without `page` the app is not shown
    let appStoreID: String?
    let subtitles: [UILanguage: String]
    /// Project page of an app that is not in the App Store
    var page: String?
    /// iPhone apps are not listed on the Mac
    var onMac = true

    var url: URL? { (appStoreID.map { "https://apps.apple.com/app/id\($0)" } ?? page).flatMap(URL.init(string:)) }

    func subtitle(_ ui: UILanguage) -> String { subtitles[ui] ?? subtitles[.enGB] ?? "" }

    static let all: [OtherApp] = [
        OtherApp(id: "creepsmash", name: "CreepSmash", icon: "AppCreepSmash", appStoreID: "6825708987", subtitles: [
            .de: "Tower Defense für 1 bis 4 Spieler", .deCH: "Tower Defense für 1 bis 4 Spieler",
            .enGB: "Tower defence for 1 to 4 players", .enUS: "Tower defense for 1 to 4 players",
            .fr: "Tower defense pour 1 à 4 joueurs", .it: "Tower defense per 1–4 giocatori",
            .es: "Tower defense para 1 a 4 jugadores",
        ]),
        OtherApp(id: "puzzleknecht", name: "Puzzleknecht", icon: "AppPuzzleknecht", appStoreID: "6840569304", subtitles: [
            .de: "Wo gehört das Puzzleteil hin?", .deCH: "Wo gehört das Puzzleteil hin?",
            .enGB: "Where does this jigsaw piece go?", .enUS: "Where does this jigsaw piece go?",
            .fr: "Où va cette pièce de puzzle ?", .it: "Dove va questo pezzo del puzzle?",
            .es: "¿Dónde va esta pieza del puzle?",
        ], onMac: false),
        OtherApp(id: "appmeister", name: "Appmeister", icon: "AppAppmeister", appStoreID: nil, subtitles: [
            .de: "Updates für alle Apps auf dem Mac", .deCH: "Updates für alle Apps auf dem Mac",
            .enGB: "Updates for all the apps on your Mac", .enUS: "Updates for all the apps on your Mac",
            .fr: "Les mises à jour de toutes les apps du Mac", .it: "Gli aggiornamenti di tutte le app del Mac",
            .es: "Las actualizaciones de todas las apps del Mac",
        ], page: "https://github.com/Diavolezza/Appmeister"),
    ]

    static var available: [OtherApp] {
        #if os(macOS)
        all.filter { $0.url != nil && $0.onMac }
        #else
        all.filter { $0.url != nil }
        #endif
    }
}
