import Foundation
import WidgetKit

/// Wspolny schowek aplikacji i widzetu. SideStore zmienia nazwe grupy przy podpisywaniu,
/// wiec prawdziwa nazwe czytamy z profilu, potem z Info.plist, a na koncu bierzemy wlasna.
enum SharedStore {
    private static let base = "group.pl.ogarniam.app"

    static let defaults: UserDefaults? = {
        for name in names() where FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: name) != nil {
            return UserDefaults(suiteName: name)
        }
        return nil
    }()

    private static func names() -> [String] {
        let mine = { (list: [String]) in list.filter { $0.hasPrefix(base) } }
        return mine(fromProfile()) + mine(Bundle.main.object(forInfoDictionaryKey: "ALTAppGroups") as? [String] ?? []) + [base]
    }

    private static func fromProfile() -> [String] {
        guard let file = Bundle.main.url(forResource: "embedded", withExtension: "mobileprovision"), let data = try? Data(contentsOf: file),
              let from = data.range(of: Data("<plist".utf8)), let to = data.range(of: Data("</plist>".utf8), in: from.lowerBound..<data.endIndex),
              let plist = try? PropertyListSerialization.propertyList(from: data[from.lowerBound..<to.upperBound], format: nil) as? [String: Any],
              let rights = plist["Entitlements"] as? [String: Any]
        else { return [] }
        return rights["com.apple.security.application-groups"] as? [String] ?? []
    }
}

enum PetMood: String {
    case asleep, dry, thirsty, fine, happy, full
}

/// Ile wody wypite dzisiaj. Z tego korzysta widzet, ekran blokady i przypiete powiadomienie.
struct WaterState: Codable, Equatable {
    var day: String
    var water: Int
    var goal: Int
    var cups: [Int]
    var streak: Int
    var name: String
    var skin: Int

    private static let key = "waterState"
    private static var stores: [UserDefaults] { [SharedStore.defaults, UserDefaults.standard].compactMap { $0 } }

    static func today(_ date: Date = Date()) -> String {
        let p = Calendar.current.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", p.year ?? 0, p.month ?? 0, p.day ?? 0)
    }

    static func load() -> WaterState? {
        for store in stores {
            if let data = store.data(forKey: key), let state = try? JSONDecoder().decode(WaterState.self, from: data) { return state }
        }
        return nil
    }

    /// Nowy dzien zaczyna sie od zera, nawet gdy nikt nie otworzyl aplikacji
    func on(_ date: Date) -> WaterState {
        var copy = self
        let now = WaterState.today(date)
        if copy.day != now { copy.day = now; copy.water = 0 }
        return copy
    }

    /// Widzet odswiezamy tylko po prawdziwej zmianie, bo kazde odswiezenie kosztuje baterie
    @discardableResult
    func save() -> Bool {
        guard self != WaterState.load(), let data = try? JSONEncoder().encode(self) else { return false }
        for store in WaterState.stores { store.set(data, forKey: WaterState.key) }
        WidgetCenter.shared.reloadAllTimelines()
        return true
    }

    static func add(_ ml: Int) {
        guard var state = load()?.on(Date()) else { return }
        state.water = max(0, state.water + ml)
        state.save()
    }

    var part: Double { goal > 0 ? min(1, max(0, Double(water) / Double(goal))) : 0 }

    static func liters(_ ml: Int) -> String {
        (Double(ml) / 1000).formatted(.number.precision(.fractionLength(0...2)).locale(Locale(identifier: "pl_PL")))
    }

    /// Humor zalezy od tego, ile dobrze jest miec wypite o danej godzinie (od 8 do 21)
    func mood(at date: Date) -> PetMood {
        if water >= goal, goal > 0 { return .full }
        let p = Calendar.current.dateComponents([.hour, .minute], from: date)
        let hour = Double(p.hour ?? 12) + Double(p.minute ?? 0) / 60
        if hour < 7 || hour >= 23 { return .asleep }
        let expected = Double(goal) * min(1, max(0, (hour - 8) / 13))
        if expected < 100 { return .fine }
        let ratio = Double(water) / expected
        return ratio >= 0.9 ? .happy : ratio >= 0.55 ? .fine : ratio >= 0.25 ? .thirsty : .dry
    }

    func line(at date: Date) -> String {
        switch mood(at: date) {
        case .asleep: return "Śpi i rośnie"
        case .dry: return "Usycha z pragnienia"
        case .thirsty: return "Napiłby się"
        case .fine: return "Ma się dobrze"
        case .happy: return "Rośnie jak na drożdżach"
        case .full: return "Rozkwitł, cel zrobiony"
        }
    }
}
