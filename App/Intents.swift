import AppIntents
import Foundation

/// Czynnosci w aplikacji Skroty. Dzialaja w tle, a wpisy czekaja w kolejce na otwarcie aplikacji.
struct AddWaterIntent: AppIntent {
    static var title: LocalizedStringResource = "Dodaj wodę"
    static var description = IntentDescription("Dopisuje wypitą wodę do dzisiejszego dnia.")

    @Parameter(title: "Mililitry", default: 250)
    var ml: Int

    static var parameterSummary: some ParameterSummary {
        Summary("Dodaj \(\.$ml) ml wody")
    }

    func perform() async throws -> some IntentResult & ProvidesDialog {
        guard (10...3000).contains(ml) else { return .result(dialog: "Podaj od 10 do 3000 ml.") }
        PhoneQueue.water(ml)
        await DayLive.add(ml)
        return .result(dialog: "Dodano \(ml) ml.")
    }
}

struct LogFoodIntent: AppIntent {
    static var title: LocalizedStringResource = "Zapisz kalorie"
    static var description = IntentDescription("Zapisuje sumę kalorii z dzisiaj, na przykład z Fitatu przez Apple Zdrowie. Nowa wartość zastępuje poprzednią.")

    @Parameter(title: "Kalorie")
    var kcal: Double

    @Parameter(title: "Białko (g)")
    var protein: Double?

    @Parameter(title: "Węglowodany (g)")
    var carbs: Double?

    @Parameter(title: "Tłuszcz (g)")
    var fat: Double?

    static var parameterSummary: some ParameterSummary {
        Summary("Zapisz \(\.$kcal) kcal z dzisiaj") {
            \.$protein
            \.$carbs
            \.$fat
        }
    }

    func perform() async throws -> some IntentResult & ProvidesDialog {
        PhoneQueue.food(kcal: kcal, protein: protein, carbs: carbs, fat: fat)
        return .result(dialog: "Zapisano \(Int(kcal)) kcal.")
    }
}

struct LogBurnedIntent: AppIntent {
    static var title: LocalizedStringResource = "Zapisz spalone kalorie"
    static var description = IntentDescription("Zapisuje spalone dzisiaj kalorie, na przykład sumę aktywnej energii z Apple Zdrowie. Nowa wartość zastępuje poprzednią.")

    @Parameter(title: "Spalone kalorie")
    var kcal: Double

    static var parameterSummary: some ParameterSummary {
        Summary("Zapisz \(\.$kcal) spalonych kcal")
    }

    func perform() async throws -> some IntentResult & ProvidesDialog {
        PhoneQueue.burned(kcal)
        return .result(dialog: "Zapisano \(Int(kcal)) spalonych kcal.")
    }
}

struct AddTaskIntent: AppIntent {
    static var title: LocalizedStringResource = "Dodaj zadanie"
    static var description = IntentDescription("Dodaje zadanie na dzisiaj.")

    @Parameter(title: "Treść")
    var text: String

    static var parameterSummary: some ParameterSummary {
        Summary("Dodaj zadanie \(\.$text)")
    }

    func perform() async throws -> some IntentResult & ProvidesDialog {
        PhoneQueue.add(["k": "t", "n": String(text.prefix(80))])
        return .result(dialog: "Dodano: \(text)")
    }
}

struct FinishTaskIntent: AppIntent {
    static var title: LocalizedStringResource = "Odhacz zadanie"
    static var description = IntentDescription("Oznacza zadanie z dzisiejszej listy jako zrobione, na przykład po powrocie z siłowni.")

    @Parameter(title: "Nazwa zadania")
    var text: String

    static var parameterSummary: some ParameterSummary {
        Summary("Odhacz \(\.$text)")
    }

    func perform() async throws -> some IntentResult & ProvidesDialog {
        PhoneQueue.add(["k": "n", "n": String(text.prefix(80))])
        return .result(dialog: "Odhaczę: \(text)")
    }
}

struct OgarniamShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(intent: AddWaterIntent(), phrases: ["Dodaj wodę w \(.applicationName)"])
        AppShortcut(intent: LogFoodIntent(), phrases: ["Zapisz kalorie w \(.applicationName)"])
        AppShortcut(intent: LogBurnedIntent(), phrases: ["Zapisz spalone kalorie w \(.applicationName)"])
        AppShortcut(intent: AddTaskIntent(), phrases: ["Dodaj zadanie w \(.applicationName)"])
        AppShortcut(intent: FinishTaskIntent(), phrases: ["Odhacz zadanie w \(.applicationName)"])
    }
}

extension PhoneQueue {
    static func burned(_ kcal: Double?) {
        guard let kcal = kcal, kcal >= 0, kcal < 20_000 else { return }
        add(["k": "s", "kcal": kcal])
    }

    static func food(kcal: Double?, protein: Double?, carbs: Double?, fat: Double?) {
        guard let kcal = kcal, kcal >= 0, kcal < 20_000 else { return }
        var item: [String: Any] = ["k": "f", "kcal": kcal]
        for (name, value) in [("b", protein), ("c", carbs), ("f", fat)] {
            if let value = value, value >= 0, value < 5000 { item[name] = value }
        }
        add(item)
    }

    /// Adresy ogarniam://kcal?k=1840&b=120&w=200&t=60, ogarniam://woda?ml=300, ogarniam://zadanie?n=...
    static func open(_ url: URL) {
        guard url.scheme == "ogarniam", let parts = URLComponents(url: url, resolvingAgainstBaseURL: false) else { return }
        let text = { (name: String) in parts.queryItems?.first { $0.name == name }?.value }
        let number = { (name: String) -> Double? in
            guard let raw = text(name)?.replacingOccurrences(of: ",", with: ".") else { return nil }
            return Double(raw.filter { $0.isASCII && ($0.isNumber || $0 == ".") })
        }
        switch url.host {
        case "kcal": food(kcal: number("k"), protein: number("b"), carbs: number("w"), fat: number("t"))
        case "spalone": burned(number("k"))
        case "woda": if let ml = number("ml"), ml < 5000 { water(Int(ml)) }
        case "pokaz": if let n = text("n"), ["woda", "dates", "dzis"].contains(n) { add(["k": "go", "n": n]) }
        case "zadanie": if let n = text("n"), !n.isEmpty { add(["k": "t", "n": String(n.prefix(80))]) }
        default: break
        }
    }
}
