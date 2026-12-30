import ActivityKit
import SwiftUI
import WidgetKit

@main
struct OgarniamWidgets: WidgetBundle {
    var body: some Widget {
        PetWidget()
        TimerLiveActivity()
        DayLiveActivity()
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

/// Woda, zadania i nastepna rzecz na ekranie blokady oraz w Dynamic Island
struct DayLiveActivity: Widget {
    private let violet = Color(red: 0.61, green: 0.51, blue: 1.0)
    private let blue = Color(red: 0.38, green: 0.72, blue: 1.0)

    private func liters(_ ml: Int) -> String {
        (Double(ml) / 1000).formatted(.number.precision(.fractionLength(0...2)).locale(Locale(identifier: "pl_PL")))
    }

    private func part(_ value: Int, _ total: Int) -> Double {
        total > 0 ? min(1, Double(value) / Double(total)) : 0
    }

    private func pet(_ s: DayAttributes.ContentState) -> PetMood {
        WaterState(day: "", water: s.water, goal: s.goal, cups: [], streak: 0, name: "", skin: 0).mood(at: Date())
    }

    @ViewBuilder
    private func drink(_ state: DayAttributes.ContentState) -> some View {
        if #available(iOS 17.0, *) {
            Button(intent: DrinkIntent(ml: state.portion)) {
                Label("+\(state.portion)", systemImage: "drop.fill").font(.subheadline.bold())
            }
            .buttonStyle(.borderedProminent)
            .buttonBorderShape(.capsule)
            .tint(Color(red: 0.42, green: 0.27, blue: 0.94))
        }
    }

    private func meter(_ icon: String, _ title: String, _ text: String, _ value: Double, _ color: Color) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 6) {
                Image(systemName: icon).foregroundStyle(color)
                Text(title).foregroundStyle(.white.opacity(0.7))
                Spacer(minLength: 4)
                Text(text).fontWeight(.bold).monospacedDigit()
            }
            .font(.footnote)
            .lineLimit(1)
            .minimumScaleFactor(0.8)
            ProgressView(value: value).tint(color)
        }
    }

    var body: some WidgetConfiguration {
        ActivityConfiguration(for: DayAttributes.self) { context in
            let s = context.state
            VStack(spacing: 13) {
                HStack(spacing: 10) {
                    PetView(mood: context.isStale ? .asleep : pet(s), level: part(s.water, s.goal)).frame(width: 46, height: 46)
                    VStack(alignment: .leading, spacing: 1) {
                        Text(context.isStale ? "Nowy dzień" : (s.done == s.all ? "Lista zrobiona" : "Teraz")).font(.caption).foregroundStyle(.white.opacity(0.65))
                        Text(context.isStale ? "Otwórz aplikację, aby zacząć" : s.next).font(.headline).lineLimit(1)
                    }
                    Spacer(minLength: 6)
                    drink(s)
                }
                HStack(spacing: 18) {
                    meter("drop.fill", "Woda", "\(liters(s.water)) / \(liters(s.goal)) l", part(s.water, s.goal), blue)
                    meter("checklist", "Zadania", "\(s.done) / \(s.all)", part(s.done, s.all), violet)
                }
            }
            .foregroundStyle(.white)
            .padding(16)
            .activityBackgroundTint(Color(red: 0.07, green: 0.06, blue: 0.11))
            .activitySystemActionForegroundColor(.white)
        } dynamicIsland: { context in
            let s = context.state
            return DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    Label("\(liters(s.water)) l", systemImage: "drop.fill").font(.headline).foregroundStyle(blue).padding(.leading, 6)
                }
                DynamicIslandExpandedRegion(.trailing) {
                    Label("\(s.done)/\(s.all)", systemImage: "checkmark.circle.fill").font(.headline).foregroundStyle(violet).padding(.trailing, 6)
                }
                DynamicIslandExpandedRegion(.bottom) {
                    HStack {
                        Text(s.next).font(.subheadline.weight(.semibold)).lineLimit(1)
                        Spacer(minLength: 6)
                        drink(s)
                    }
                    .padding(.horizontal, 6)
                }
            } compactLeading: {
                Label("\(liters(s.water))", systemImage: "drop.fill").font(.caption.bold()).foregroundStyle(blue)
            } compactTrailing: {
                Text("\(s.done)/\(s.all)").font(.caption.bold().monospacedDigit()).foregroundStyle(violet)
            } minimal: {
                Image(systemName: "drop.fill").foregroundStyle(blue)
            }
            .keylineTint(violet)
        }
    }
}
