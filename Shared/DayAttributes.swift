import ActivityKit
import AppIntents
import Foundation

/// Dzien na ekranie blokady: woda, zadania i nastepna rzecz
struct DayAttributes: ActivityAttributes {
    struct ContentState: Codable, Hashable {
        var water: Int
        var goal: Int
        var done: Int
        var all: Int
        var next: String
        var portion: Int
    }

    var day: String
}

enum DayLive {
    private static let key = "dayLive"

    /// Ostatni stan, zeby przycisk na widzecie albo w powiadomieniu mogl wlaczyc ekran blokady od nowa
    static func remember(_ state: DayAttributes.ContentState?) {
        if let state = state, let data = try? JSONEncoder().encode(state) { UserDefaults.standard.set(data, forKey: key) } else { UserDefaults.standard.removeObject(forKey: key) }
    }

    static func add(_ ml: Int) async {
        let today = WaterState.today()
        var shown = false
        for activity in Activity<DayAttributes>.activities where activity.activityState == .active && activity.attributes.day == today {
            var state = activity.content.state
            state.water += ml
            await activity.update(ActivityContent(state: state, staleDate: activity.content.staleDate))
            shown = true
        }
        guard !shown, let data = UserDefaults.standard.data(forKey: key), var state = try? JSONDecoder().decode(DayAttributes.ContentState.self, from: data),
              let water = WaterState.load()?.on(Date()) else { return }
        for old in Activity<DayAttributes>.activities { await old.end(nil, dismissalPolicy: .immediate) }
        state.water = water.water
        let midnight = Calendar.current.startOfDay(for: Date().addingTimeInterval(86_400))
        if (try? Activity.request(attributes: DayAttributes(day: today), content: ActivityContent(state: state, staleDate: midnight), pushType: nil)) != nil {
            UserDefaults.standard.set(Date().timeIntervalSince1970, forKey: "dayActivity")
        }
    }
}

/// Przycisk na ekranie blokady. System wykonuje go w aplikacji, bez otwierania jej na ekranie.
@available(iOS 17.0, *)
struct DrinkIntent: LiveActivityIntent {
    static var title: LocalizedStringResource = "Dodaj wodę"
    static var isDiscoverable: Bool = false

    @Parameter(title: "Mililitry")
    var ml: Int

    init() {
        ml = 250
    }

    init(ml: Int) {
        self.ml = ml
    }

    func perform() async throws -> some IntentResult {
        PhoneQueue.water(ml)
        await DayLive.add(ml)
        return .result()
    }
}
