import AppIntents
import SwiftUI
import WidgetKit

struct PetEntry: TimelineEntry {
    let date: Date
    let state: WaterState?
}

struct PetProvider: TimelineProvider {
    private static let sample = WaterState(day: WaterState.today(), water: 1250, goal: 2000, cups: [200, 250, 500], streak: 4, name: "Kropek", skin: 0)

    func placeholder(in context: Context) -> PetEntry { PetEntry(date: Date(), state: PetProvider.sample) }

    func getSnapshot(in context: Context, completion: @escaping (PetEntry) -> Void) {
        completion(PetEntry(date: Date(), state: WaterState.load()?.on(Date()) ?? (context.isPreview ? PetProvider.sample : nil)))
    }

    /// Humor na kolejne godziny liczymy z gory, wiec widzet nie musi budzic telefonu
    func getTimeline(in context: Context, completion: @escaping (Timeline<PetEntry>) -> Void) {
        let now = Date()
        guard let state = WaterState.load() else {
            return completion(Timeline(entries: [PetEntry(date: now, state: nil)], policy: .after(now.addingTimeInterval(6 * 3600))))
        }
        var dates = [now]
        let hour = Calendar.current.dateInterval(of: .hour, for: now)?.start ?? now
        for step in 1...14 { dates.append(hour.addingTimeInterval(Double(step) * 3600)) }
        let midnight = Calendar.current.startOfDay(for: now.addingTimeInterval(86_400))
        if let last = dates.last, midnight < last { dates.append(midnight) }
        completion(Timeline(entries: dates.sorted().map { PetEntry(date: $0, state: state.on($0)) }, policy: .atEnd))
    }
}

private extension View {
    @ViewBuilder
    func petBackground(_ colors: [Color]) -> some View {
        let paint = LinearGradient(colors: colors, startPoint: .top, endPoint: .bottom)
        if #available(iOS 17.0, *) {
            containerBackground(for: .widget) { paint }
        } else {
            padding(14).background(paint)
        }
    }
}

struct PetWidgetView: View {
    @Environment(\.widgetFamily) private var family
    @Environment(\.colorScheme) private var scheme
    let entry: PetEntry

    private var back: [Color] {
        scheme == .dark ? [Color(red: 0.07, green: 0.09, blue: 0.16), Color(red: 0.03, green: 0.04, blue: 0.08)]
                        : [Color(red: 0.95, green: 0.98, blue: 1.0), Color(red: 0.86, green: 0.93, blue: 1.0)]
    }

    var body: some View {
        if let state = entry.state {
            content(state)
        } else {
            VStack(spacing: 6) {
                PetView(mood: .asleep, level: 0.2).frame(height: 62)
                Text("Otwórz Ogarniam").font(.caption.weight(.semibold)).multilineTextAlignment(.center)
            }
            .petBackground(back)
        }
    }

    @ViewBuilder
    private func content(_ s: WaterState) -> some View {
        let mood = s.mood(at: entry.date)
        switch family {
        case .accessoryCircular:
            Gauge(value: s.part) { Image(systemName: "drop.fill") } currentValueLabel: { Text(WaterState.liters(s.water)).font(.system(size: 13, weight: .bold)) }
                .gaugeStyle(.accessoryCircular)
                .petBackground([.clear])
        case .accessoryInline:
            Label("\(WaterState.liters(s.water)) z \(WaterState.liters(s.goal)) l wody", systemImage: "drop.fill")
        case .accessoryRectangular:
            VStack(alignment: .leading, spacing: 3) {
                Label("\(WaterState.liters(s.water)) z \(WaterState.liters(s.goal)) l", systemImage: "drop.fill").font(.headline)
                Text(s.line(at: entry.date)).font(.caption).lineLimit(1)
                ProgressView(value: s.part)
            }
            .petBackground([.clear])
        case .systemMedium:
            HStack(spacing: 14) {
                PetView(mood: mood, level: s.part, skin: s.skin).frame(maxWidth: 118)
                VStack(alignment: .leading, spacing: 7) {
                    VStack(alignment: .leading, spacing: 1) {
                        Text(s.name).font(.headline).lineLimit(1)
                        Text(s.line(at: entry.date)).font(.caption).foregroundStyle(.secondary).lineLimit(1).minimumScaleFactor(0.8)
                    }
                    amount(s, .title2)
                    ProgressView(value: s.part).tint(PetView.colors(s.skin).deep)
                    HStack(spacing: 7) { ForEach(Array(s.cups.prefix(3).enumerated()), id: \.offset) { drink($0.element, s, wide: true) } }
                }
            }
            .petBackground(back)
        default:
            VStack(spacing: 5) {
                PetView(mood: mood, level: s.part, skin: s.skin)
                HStack(spacing: 6) {
                    amount(s, .subheadline)
                    Spacer(minLength: 0)
                    drink(s.cups.count > 1 ? s.cups[1] : 250, s, wide: false)
                }
            }
            .petBackground(back)
        }
    }

    private func amount(_ s: WaterState, _ font: Font) -> some View {
        (Text(WaterState.liters(s.water)).font(font.weight(.bold)) + Text(" / \(WaterState.liters(s.goal)) l").font(.caption).foregroundColor(.secondary))
            .lineLimit(1).minimumScaleFactor(0.7)
    }

    @ViewBuilder
    private func drink(_ ml: Int, _ s: WaterState, wide: Bool) -> some View {
        if #available(iOS 17.0, *) {
            Button(intent: DrinkIntent(ml: ml)) {
                Text("+\(ml)").font(.caption.bold()).monospacedDigit().lineLimit(1).minimumScaleFactor(0.7)
                    .foregroundStyle(.white)
                    .padding(.vertical, 7).padding(.horizontal, wide ? 4 : 9)
                    .frame(maxWidth: wide ? .infinity : nil)
                    .background(PetView.colors(s.skin).deep, in: Capsule())
            }
            .buttonStyle(.plain)
        }
    }
}

struct PetWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "KropekWidget", provider: PetProvider()) { entry in
            PetWidgetView(entry: entry).widgetURL(URL(string: "ogarniam://pokaz?n=woda"))
        }
        .configurationDisplayName("Kropek")
        .description("Rośnie, gdy pijesz wodę. Dodasz ją jednym dotknięciem.")
        .supportedFamilies([.systemSmall, .systemMedium, .accessoryCircular, .accessoryRectangular, .accessoryInline])
    }
}
