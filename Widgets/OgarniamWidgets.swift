import ActivityKit
import SwiftUI
import WidgetKit

@main
struct OgarniamWidgets: WidgetBundle {
    var body: some Widget {
        TimerLiveActivity()
    }
}

struct TimerLiveActivity: Widget {
    private let accent = Color(red: 0.61, green: 0.51, blue: 1.0)

    var body: some WidgetConfiguration {
        ActivityConfiguration(for: TimerAttributes.self) { context in
            // Ekran blokady
            VStack(spacing: 12) {
                HStack(spacing: 12) {
                    Image(systemName: context.attributes.symbol)
                        .font(.title2.weight(.semibold))
                        .foregroundStyle(accent)
                    Text(context.attributes.title)
                        .font(.headline)
                    Spacer()
                    if context.isStale {
                        Text("Gotowe").font(.title3.bold())
                    } else {
                        Text(timerInterval: context.state.start...context.state.end, countsDown: true)
                            .font(.title2.bold().monospacedDigit())
                            .multilineTextAlignment(.trailing)
                            .frame(maxWidth: 96, alignment: .trailing)
                    }
                }
                ProgressView(timerInterval: context.state.start...context.state.end, countsDown: false) {
                    EmptyView()
                } currentValueLabel: {
                    EmptyView()
                }
                .tint(accent)
            }
            .foregroundStyle(.white)
            .padding(18)
            .activityBackgroundTint(Color(red: 0.07, green: 0.06, blue: 0.11))
            .activitySystemActionForegroundColor(.white)
        } dynamicIsland: { context in
            DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    Image(systemName: context.attributes.symbol)
                        .font(.title2.weight(.semibold))
                        .foregroundStyle(accent)
                        .padding(.leading, 6)
                }
                DynamicIslandExpandedRegion(.center) {
                    Text(context.attributes.title).font(.headline)
                }
                DynamicIslandExpandedRegion(.trailing) {
                    Text(timerInterval: context.state.start...context.state.end, countsDown: true)
                        .font(.title3.bold().monospacedDigit())
                        .multilineTextAlignment(.trailing)
                        .frame(maxWidth: 76, alignment: .trailing)
                }
                DynamicIslandExpandedRegion(.bottom) {
                    ProgressView(timerInterval: context.state.start...context.state.end, countsDown: false) {
                        EmptyView()
                    } currentValueLabel: {
                        EmptyView()
                    }
                    .tint(accent)
                    .padding(.horizontal, 6)
                }
            } compactLeading: {
                Image(systemName: context.attributes.symbol).foregroundStyle(accent)
            } compactTrailing: {
                Text(timerInterval: context.state.start...context.state.end, countsDown: true)
                    .monospacedDigit()
                    .multilineTextAlignment(.trailing)
                    .frame(maxWidth: 48)
                    .foregroundStyle(accent)
            } minimal: {
                Image(systemName: context.attributes.symbol).foregroundStyle(accent)
            }
            .keylineTint(accent)
        }
    }
}
