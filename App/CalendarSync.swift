import EventKit
import Foundation
import UIKit

struct CalItem: Decodable {
    let id: String
    let n: String
    let d: String
    let m: Int
    let note: String?
}

/// Urodziny i inne daty, ktore wracaja co rok
struct DateItem: Decodable {
    let id: String
    let n: String
    /// MM-DD
    let d: String
    /// Rok, gdy to jednorazowa data
    let y: Int?
    let note: String?
    /// Ile dni wczesniej przypomniec. Pusto, gdy przypomina sama aplikacja.
    let rem: [Int]
}

/// Kalendarz iPhone'a: odczyt wydarzen i urodzin oraz zapis do osobnego kalendarza "Ogarniam".
/// Nic nie opuszcza telefonu, a cudze wydarzenia nigdy nie sa zmieniane.
enum CalendarSync {
    private static let store = EKEventStore()
    private static let queue = DispatchQueue(label: "ogarniam.kalendarz", qos: .utility)
    private static var observer: NSObjectProtocol?
    private static var pending: DispatchWorkItem?

    static var allowed: Bool {
        let status = EKEventStore.authorizationStatus(for: .event)
        if #available(iOS 17.0, *) { return status == .fullAccess }
        return status == .authorized
    }

    static func open(ask: Bool, done: @escaping ([String: Any]) -> Void) {
        let finish: (Bool) -> Void = { ok in
            guard ok else { return DispatchQueue.main.async { done(["ok": false]) } }
            queue.async {
                let data = read()
                DispatchQueue.main.async {
                    watch()
                    done(data)
                }
            }
        }
        if allowed || !ask { return finish(allowed) }
        if #available(iOS 17.0, *) {
            store.requestFullAccessToEvents { ok, _ in finish(ok) }
        } else {
            store.requestAccess(to: .event) { ok, _ in finish(ok) }
        }
    }

    /// Zmiany z Kalendarza trafiaja do aplikacji od razu
    private static func watch() {
        guard observer == nil else { return }
        observer = NotificationCenter.default.addObserver(forName: .EKEventStoreChanged, object: store, queue: .main) { _ in
            pending?.cancel()
            let work = DispatchWorkItem { Bridge.shared.calendarChanged() }
            pending = work
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.5, execute: work)
        }
    }

    private static func key(_ date: Date) -> String {
        let p = Calendar.current.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", p.year ?? 0, p.month ?? 0, p.day ?? 0)
    }

    private static func hex(_ color: CGColor?) -> String {
        guard let color = color else { return "" }
        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        UIColor(cgColor: color).getRed(&r, green: &g, blue: &b, alpha: &a)
        let part = { (v: CGFloat) in Int((min(1, max(0, v)) * 255).rounded()) }
        return String(format: "#%02x%02x%02x", part(r), part(g), part(b))
    }

    private static func read() -> [String: Any] {
        let all = store.calendars(for: .event)
        let births = all.filter { $0.type == .birthday }
        let mine = ownCalendar()?.calendarIdentifier
        let rest = all.filter { $0.type != .birthday && $0.calendarIdentifier != mine }
        let day = Calendar.current.startOfDay(for: Date())
        let from = Calendar.current.date(byAdding: .day, value: -31, to: day) ?? day
        let to = Calendar.current.date(byAdding: .day, value: 92, to: day) ?? day
        let year = Calendar.current.date(byAdding: .day, value: 366, to: day) ?? day

        var bd: [[String: Any]] = []
        if !births.isEmpty {
            for event in store.events(matching: store.predicateForEvents(withStart: day, end: year, calendars: births)).prefix(400) {
                bd.append(["n": event.title ?? "", "d": key(event.startDate)])
            }
        }
        var ev: [[String: Any]] = []
        if !rest.isEmpty {
            for event in store.events(matching: store.predicateForEvents(withStart: from, end: to, calendars: rest)).prefix(600) {
                ev.append([
                    "i": event.eventIdentifier ?? "", "n": event.title ?? "Wydarzenie", "l": event.location ?? "",
                    "a": event.startDate.timeIntervalSince1970 * 1000, "b": event.endDate.timeIntervalSince1970 * 1000,
                    "all": event.isAllDay, "s": event.calendar.type == .subscription,
                    "c": event.calendar.calendarIdentifier, "k": hex(event.calendar.cgColor)
                ])
            }
        }
        let list = rest.map { ["id": $0.calendarIdentifier, "n": $0.title, "c": hex($0.cgColor)] }
        return ["ok": true, "bd": bd, "ev": ev, "cals": list]
    }

    // MARK: Wlasny kalendarz

    private static func ownCalendar() -> EKCalendar? {
        guard let id = UserDefaults.standard.string(forKey: "ownCalendar") else { return nil }
        return store.calendar(withIdentifier: id)
    }

    private static func makeCalendar() -> EKCalendar? {
        let sources = [store.defaultCalendarForNewEvents?.source, store.sources.first { $0.sourceType == .calDAV && $0.title == "iCloud" },
                       store.sources.first { $0.sourceType == .local }].compactMap { $0 }
        for source in sources {
            let calendar = EKCalendar(for: .event, eventStore: store)
            calendar.title = "Ogarniam"
            calendar.cgColor = UIColor(red: 0.42, green: 0.27, blue: 0.94, alpha: 1).cgColor
            calendar.source = source
            if (try? store.saveCalendar(calendar, commit: true)) != nil {
                UserDefaults.standard.set(calendar.calendarIdentifier, forKey: "ownCalendar")
                return calendar
            }
        }
        return nil
    }

    /// Tylko wpisy z naszym adresem, zeby nie ruszyc niczego, co ktos dopisal recznie
    private static func ownEvents(_ calendar: EKCalendar, _ kind: String) -> [EKEvent] {
        let day = Calendar.current.startOfDay(for: Date())
        let end = Calendar.current.date(byAdding: .day, value: 400, to: day) ?? day
        return store.events(matching: store.predicateForEvents(withStart: day, end: end, calendars: [calendar]))
            .filter { $0.url?.scheme == "ogarniam" && $0.url?.host == kind }
    }

    static func write(_ list: [CalItem]) {
        queue.async {
            guard allowed, let calendar = ownCalendar() ?? makeCalendar() else { return }
            var wanted: [String: CalItem] = [:]
            for item in list { wanted[address(item).absoluteString] = item }
            for event in ownEvents(calendar, "wpis") {
                let id = event.url?.absoluteString ?? ""
                if let item = wanted[id], event.title == item.n { wanted[id] = nil } else { try? store.remove(event, span: .thisEvent, commit: false) }
            }
            for item in wanted.values {
                let parts = item.d.split(separator: "-").compactMap { Int($0) }
                guard parts.count == 3, let day = Calendar.current.date(from: DateComponents(year: parts[0], month: parts[1], day: parts[2])) else { continue }
                let event = EKEvent(eventStore: store)
                event.calendar = calendar
                event.title = item.n
                event.notes = item.note
                event.url = address(item)
                if item.m >= 0, let start = Calendar.current.date(byAdding: .minute, value: item.m, to: day) {
                    event.startDate = start
                    event.endDate = start.addingTimeInterval(1800)
                } else {
                    event.isAllDay = true
                    event.startDate = day
                    event.endDate = day
                }
                try? store.save(event, span: .thisEvent, commit: false)
            }
            try? store.commit()
        }
    }

    /// Zapisuje daty jako wydarzenia calodniowe powtarzane co rok. Pyta o zgode tylko wtedy, gdy ktos wlasnie zapisal date.
    static func dates(_ list: [DateItem], ask: Bool, done: @escaping ([String: Any]) -> Void) {
        let finish: (Bool) -> Void = { ok in
            guard ok else { return DispatchQueue.main.async { done(["ok": false]) } }
            queue.async {
                let count = writeDates(list)
                DispatchQueue.main.async { done(count.map { ["ok": true, "n": $0] } ?? ["ok": false, "err": "save"]) }
            }
        }
        if allowed || !ask { return finish(allowed) }
        if #available(iOS 17.0, *) {
            store.requestFullAccessToEvents { ok, _ in finish(ok) }
        } else {
            store.requestAccess(to: .event) { ok, _ in finish(ok) }
        }
    }

    private static func writeDates(_ list: [DateItem]) -> Int? {
        if list.isEmpty, ownCalendar() == nil { return 0 }
        guard let calendar = ownCalendar() ?? makeCalendar() else { return nil }
        var wanted: [String: DateItem] = [:]
        for item in list { wanted[address(item).absoluteString] = item }
        var seen = Set<String>()
        var kept = 0
        for event in ownEvents(calendar, "data") where seen.insert(event.calendarItemIdentifier).inserted {
            let id = event.url?.absoluteString ?? ""
            if let item = wanted[id], event.title == item.n, event.notes ?? "" == item.note ?? "", event.hasRecurrenceRules == (item.y == nil) {
                wanted[id] = nil
                kept += 1
            } else {
                try? store.remove(event, span: .futureEvents, commit: false)
            }
        }
        let year = Calendar.current.component(.year, from: Date())
        for item in wanted.values {
            let parts = item.d.split(separator: "-").compactMap { Int($0) }
            guard parts.count == 2, (1...12).contains(parts[0]), (1...31).contains(parts[1]) else { continue }
            // 29 lutego kalendarz pokazywalby tylko co cztery lata
            let day = parts == [2, 29] && item.y == nil ? 28 : parts[1]
            guard let start = Calendar.current.date(from: DateComponents(year: item.y ?? year, month: parts[0], day: day)) else { continue }
            let event = EKEvent(eventStore: store)
            event.calendar = calendar
            event.title = item.n
            event.notes = item.note
            event.url = address(item)
            event.isAllDay = true
            event.startDate = start
            event.endDate = start
            event.availability = .free
            if item.y == nil { event.addRecurrenceRule(EKRecurrenceRule(recurrenceWith: .yearly, interval: 1, end: nil)) }
            // Dzien zaczyna sie o polnocy, a przypomnienie ma przyjsc o 9:00
            for days in item.rem.prefix(4) { event.addAlarm(EKAlarm(relativeOffset: Double(9 * 3600 - days * 86_400))) }
            if (try? store.save(event, span: .futureEvents, commit: false)) != nil { kept += 1 }
        }
        do { try store.commit() } catch { return nil }
        return kept
    }

    private static func address(_ item: DateItem) -> URL {
        var parts = URLComponents()
        parts.scheme = "ogarniam"
        parts.host = "data"
        parts.queryItems = [URLQueryItem(name: "i", value: item.id), URLQueryItem(name: "d", value: item.d),
                            URLQueryItem(name: "y", value: item.y.map(String.init) ?? ""),
                            URLQueryItem(name: "r", value: item.rem.map(String.init).joined(separator: "."))]
        return parts.url ?? URL(string: "ogarniam://data")!
    }

    private static func address(_ item: CalItem) -> URL {
        var parts = URLComponents()
        parts.scheme = "ogarniam"
        parts.host = "wpis"
        parts.queryItems = [URLQueryItem(name: "i", value: item.id), URLQueryItem(name: "d", value: item.d), URLQueryItem(name: "m", value: String(item.m))]
        return parts.url ?? URL(string: "ogarniam://wpis")!
    }

    static func wipe() {
        queue.async {
            guard allowed, let calendar = ownCalendar() else { return }
            for event in ownEvents(calendar, "wpis") { try? store.remove(event, span: .thisEvent, commit: false) }
            try? store.commit()
        }
    }
}
