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
    static func add(_ ml: Int) async {
        for activity in Activity<DayAttributes>.activities {
            var state = activity.content.state
            state.water += ml
            await activity.update(ActivityContent(state: state, staleDate: activity.content.staleDate))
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
