import ActivityKit
import Foundation
import UIKit

/// Wlacza i odswieza "Dzien na ekranie blokady"
enum DayActivity {
    private static let store = UserDefaults.standard

    static func show(_ state: DayAttributes.ContentState, day: String, done: @escaping ([String: Any]) -> Void) {
        DayLive.remember(state)
        let answer: ([String: Any]) -> Void = { result in DispatchQueue.main.async { done(result) } }
        guard ActivityAuthorizationInfo().areActivitiesEnabled else { return answer(["ok": false, "off": true]) }
        let midnight = Calendar.current.startOfDay(for: Date().addingTimeInterval(86_400))
        let content = ActivityContent(state: state, staleDate: midnight)
        let active = UIApplication.shared.applicationState == .active
        Task {
            // iOS gasi aktywnosc po okolo 8 godzinach, dlatego otwarcie aplikacji zaczyna ja od nowa
            let started = store.double(forKey: "dayActivity")
            let fresh = Date().timeIntervalSince1970 - started < 3 * 3600
            if let current = Activity<DayAttributes>.activities.first(where: { $0.activityState == .active && $0.attributes.day == day }), fresh || !active {
                await current.update(content)
                return answer(["ok": true])
            }
            guard active else { return answer(["ok": false, "err": "background"]) }
            await stop()
            do {
                _ = try Activity.request(attributes: DayAttributes(day: day), content: content, pushType: nil)
                store.set(Date().timeIntervalSince1970, forKey: "dayActivity")
                answer(["ok": true])
            } catch {
                answer(["ok": false, "err": String(describing: error)])
            }
        }
    }

    static func end() {
        DayLive.remember(nil)
        Task { await stop() }
    }

    private static func stop() async {
        for activity in Activity<DayAttributes>.activities {
            await activity.end(nil, dismissalPolicy: .immediate)
        }
    }
}
