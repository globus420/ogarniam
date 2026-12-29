import ActivityKit
import Foundation

/// Wspolny opis minutnika dla aplikacji i dla Dynamic Island
struct TimerAttributes: ActivityAttributes {
    struct ContentState: Codable, Hashable {
        var start: Date
        var end: Date
    }

    var title: String
    var symbol: String
}
