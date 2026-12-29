import ActivityKit
import Foundation

/// Minutnik Lock in i 5 minut oddechu na ekranie blokady oraz w Dynamic Island
enum TimerActivity {
    static func start(title: String, symbol: String, from: Date, to: Date) {
        guard to > Date(), to > from, ActivityAuthorizationInfo().areActivitiesEnabled else { return }
        Task {
            await endAll()
            let state = TimerAttributes.ContentState(start: from, end: to)
            _ = try? Activity.request(
                attributes: TimerAttributes(title: title, symbol: symbol),
                content: ActivityContent(state: state, staleDate: to),
                pushType: nil
            )
        }
    }

    static func end() {
        Task { await endAll() }
    }

    private static func endAll() async {
        for activity in Activity<TimerAttributes>.activities {
            await activity.end(nil, dismissalPolicy: .immediate)
        }
    }
}
