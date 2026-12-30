import ActivityKit
import Foundation
import UIKit

/// Wlacza i odswieza "Dzien na ekranie blokady"
enum DayActivity {
    private static let store = UserDefaults.standard

    static func show(_ state: DayAttributes.ContentState, day: String) {
        guard ActivityAuthorizationInfo().areActivitiesEnabled else { return }
        let midnight = Calendar.current.startOfDay(for: Date().addingTimeInterval(86_400))
        let content = ActivityContent(state: state, staleDate: midnight)
        let active = UIApplication.shared.applicationState == .active
        Task {
            // iOS gasi aktywnosc po okolo 8 godzinach, dlatego otwarcie aplikacji zaczyna ja od nowa
            let started = store.double(forKey: "dayActivity")
            let fresh = Date().timeIntervalSince1970 - started < 3 * 3600
            if let current = Activity<DayAttributes>.activities.first(where: { $0.activityState == .active && $0.attributes.day == day }), fresh || !active {
                await current.update(content)
                return
            }
            guard active else { return }
            await stop()
            if (try? Activity.request(attributes: DayAttributes(day: day), content: content, pushType: nil)) != nil {
                store.set(Date().timeIntervalSince1970, forKey: "dayActivity")
            }
        }
    }

    static func end() {
        Task { await stop() }
    }

    private static func stop() async {
        for activity in Activity<DayAttributes>.activities {
            await activity.end(nil, dismissalPolicy: .immediate)
        }
    }
}
