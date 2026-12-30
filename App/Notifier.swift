import AudioToolbox
import AVFoundation
import BackgroundTasks
import Foundation
import UserNotifications

struct Note: Codable {
    let id: String
    let title: String
    let body: String
    let at: Double
    var cat: String?
    /// Dzwiek
    var s: String?
    /// 1 = wazny termin, ma pierwszenstwo w limicie iOS
    var p: Int?
    /// Grupa na ekranie blokady
    var g: String?
    /// Zadanie albo oplata, ktorej dotyczy
    var h: String?
    /// Dzien albo miesiac
    var d: String?
}

private struct Plan: Codable {
    var notes: [Note]
    var day: String
    var cups: [Int]
}

/// Powiadomienia. Strona uklada plan na tydzien, a telefon trzyma go w pliku
/// i dokłada kolejne powiadomienia, bo iOS przyjmuje najwyzej 64 naraz.
enum Notifier {
    static let refreshTask = "pl.ogarniam.refresh"
    private static let center = UNUserNotificationCenter.current()
    private static let store = UserDefaults.standard
    private static let limit = 60

    private static var file: URL {
        let folder = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        return folder.appendingPathComponent("plan.json")
    }

    private static func load() -> Plan {
        guard let data = try? Data(contentsOf: file), let plan = try? JSONDecoder().decode(Plan.self, from: data)
        else { return Plan(notes: [], day: "", cups: [250, 500]) }
        return plan
    }

    // MARK: Plan

    static func save(_ notes: [Note], day: String, left: Int, cups: [Int]) {
        let sizes = cups.count == 2 && cups.allSatisfy { (10...3000).contains($0) } ? cups : [250, 500]
        let plan = Plan(notes: notes, day: day, cups: sizes)
        if let data = try? JSONEncoder().encode(plan) { try? data.write(to: file, options: .atomic) }
        if PhoneQueue.isEmpty {
            PhoneQueue.waterLeft = left
            store.removeObject(forKey: "planDone")
        }
        if notes.isEmpty { store.removeObject(forKey: "snoozed") }
        registerCategories(sizes)
        apply(plan)
    }

    /// Dokłada powiadomienia z zapisanego planu. Dziala tez w tle, bez strony.
    static func topUp(done: (() -> Void)? = nil) {
        apply(load(), done: done)
    }

    private static func today() -> String {
        let format = DateFormatter()
        format.locale = Locale(identifier: "en_US_POSIX")
        format.dateFormat = "yyyy-MM-dd"
        return format.string(from: Date())
    }

    private static func apply(_ plan: Plan, done: (() -> Void)? = nil) {
        let now = Date().timeIntervalSince1970 * 1000 + 1500
        let finished = Set(store.stringArray(forKey: "planDone") ?? [])
        let goalReached = plan.day == today() && PhoneQueue.waterLeft <= 0
        let waiting = (plan.notes + snoozed()).filter { note in
            guard note.at > now else { return false }
            if let h = note.h, let d = note.d, finished.contains(h + "|" + d) { return false }
            if goalReached, note.cat == "WATER", note.d == plan.day { return false }
            return true
        }.sorted { $0.at < $1.at }

        // Najpierw wazne terminy, potem to, co najblizej
        let important = waiting.filter { $0.p == 1 }.prefix(22)
        let ids = Set(important.map(\.id))
        var chosen = Array(important) + waiting.filter { !ids.contains($0.id) }.prefix(limit - important.count)
        chosen.sort { $0.at < $1.at }

        center.removeAllPendingNotificationRequests()
        let group = DispatchGroup()
        for note in chosen { add(note, group) }
        if waiting.count > chosen.count, let last = chosen.last(where: { $0.p != 1 }) {
            add(Note(id: "tail", title: "Otwórz na chwilę Ogarniam", body: "Wtedy ułożę przypomnienia na kolejne dni.", at: last.at + 60_000), group)
        }
        pin(group)
        group.notify(queue: .main) { done?() }
    }

    private static func add(_ note: Note, _ group: DispatchGroup) {
        let content = UNMutableNotificationContent()
        content.title = note.title
        content.body = note.body
        content.sound = sound(note.s)
        if let cat = note.cat { content.categoryIdentifier = cat }
        if let g = note.g { content.threadIdentifier = g }
        var info: [String: String] = [:]
        if let data = try? JSONEncoder().encode(note) { info["note"] = String(data: data, encoding: .utf8) }
        content.userInfo = info
        let date = Date(timeIntervalSince1970: note.at / 1000)
        let parts = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute, .second], from: date)
        let trigger = UNCalendarNotificationTrigger(dateMatching: parts, repeats: false)
        group.enter()
        center.add(UNNotificationRequest(identifier: note.id, content: content, trigger: trigger)) { _ in group.leave() }
    }

    static func test(_ name: String) {
        let content = UNMutableNotificationContent()
        content.title = "Tak będą wyglądać przypomnienia"
        content.body = "Dźwięk i przyciski działają. Przytrzymaj, aby je zobaczyć."
        content.sound = sound(name)
        content.categoryIdentifier = "WATERTEST"
        center.add(UNNotificationRequest(identifier: "test", content: content,
                                         trigger: UNTimeIntervalNotificationTrigger(timeInterval: 5, repeats: false)))
    }

    // MARK: Przypieta woda

    /// iOS nie pozwala zrobic powiadomienia nie do usuniecia. To wraca samo po zamknieciu, az do celu na dzis.
    static func setPin(_ on: Bool, from: Int, to: Int) {
        store.set(on, forKey: "pin")
        store.set(max(0, min(23, from)), forKey: "pinFrom")
        store.set(max(1, min(24, to)), forKey: "pinTo")
        topUp()
    }

    /// Tuz po usunieciu iOS potrafi jeszcze pokazywac je na liscie, wiec wtedy wysylamy je bez sprawdzania
    private static var dismissed = false

    private static func pinned(_ state: WaterState) -> UNMutableNotificationContent {
        let content = UNMutableNotificationContent()
        content.title = "Woda: \(WaterState.liters(state.water)) z \(WaterState.liters(state.goal)) l"
        content.body = "\(state.name) czeka. Zostało \(WaterState.liters(max(0, state.goal - state.water))) l."
        content.categoryIdentifier = "PIN"
        content.threadIdentifier = "przypiete"
        content.interruptionLevel = .passive
        return content
    }

    private static func pin(_ group: DispatchGroup) {
        let ids = ["stala", "stala-rano"]
        guard store.bool(forKey: "pin"), let state = WaterState.load()?.on(Date()), state.goal > 0 else {
            return center.removeDeliveredNotifications(withIdentifiers: ids)
        }
        let now = Date()
        let from = store.integer(forKey: "pinFrom"), to = store.integer(forKey: "pinTo")
        // Codziennie rano zaczyna sie samo, nawet gdy nikt nie otworzyl aplikacji
        var morning = state
        morning.water = 0
        var start = DateComponents()
        start.hour = from
        start.minute = 1
        group.enter()
        center.add(UNNotificationRequest(identifier: "stala-rano", content: pinned(morning), trigger: UNCalendarNotificationTrigger(dateMatching: start, repeats: true))) { _ in group.leave() }

        let hour = Calendar.current.component(.hour, from: now)
        guard state.water < state.goal, hour >= from, hour < to else { return center.removeDeliveredNotifications(withIdentifiers: ids) }
        let content = pinned(state)
        // Ten sam identyfikator zastepuje poprzednie, wiec na liscie zawsze jest tylko jedno.
        // Za 2 godziny przychodzi ponownie, na wypadek gdyby iOS nie dal znac o wyczyszczeniu listy.
        let again = {
            guard hour + 2 < to else { return group.leave() }
            center.add(UNNotificationRequest(identifier: "stala", content: content, trigger: UNTimeIntervalNotificationTrigger(timeInterval: 7200, repeats: false))) { _ in group.leave() }
        }
        let force = dismissed
        dismissed = false
        group.enter()
        center.getDeliveredNotifications { list in
            let same = list.contains { $0.request.identifier == "stala" && $0.request.content.title == content.title && $0.request.content.body == content.body }
            if same, !force { return again() }
            center.removeDeliveredNotifications(withIdentifiers: ["stala-rano"])
            center.add(UNNotificationRequest(identifier: "stala", content: content, trigger: nil)) { _ in again() }
        }
    }

    // MARK: Drzemka

    private static func snoozed() -> [Note] {
        guard let data = store.data(forKey: "snoozed"), let list = try? JSONDecoder().decode([Note].self, from: data) else { return [] }
        let now = Date().timeIntervalSince1970 * 1000
        return list.filter { $0.at > now }
    }

    private static func snooze(_ note: Note, until date: Date) {
        let at = (date.timeIntervalSince1970 * 1000).rounded()
        let copy = Note(id: "sn-\(Int(at / 1000))-\(note.id.prefix(40))", title: note.title, body: note.body, at: at,
                        cat: note.cat, s: note.s, p: 1, g: note.g, h: note.h, d: note.d)
        if let data = try? JSONEncoder().encode(Array((snoozed() + [copy]).suffix(20))) { store.set(data, forKey: "snoozed") }
    }

    // MARK: Przyciski

    static func registerCategories(_ sizes: [Int]? = nil) {
        let cups = sizes ?? load().cups
        let small = UNNotificationAction(identifier: "ADD0", title: "+\(cups[0]) ml", options: [], icon: UNNotificationActionIcon(systemImageName: "drop"))
        let big = UNNotificationAction(identifier: "ADD1", title: "+\(cups[1]) ml", options: [], icon: UNNotificationActionIcon(systemImageName: "drop.fill"))
        let other = UNTextInputNotificationAction(identifier: "ADDTEXT", title: "Inna ilość", options: [],
                                                  icon: UNNotificationActionIcon(systemImageName: "square.and.pencil"),
                                                  textInputButtonTitle: "Dodaj", textInputPlaceholder: "Ile ml, np. 330")
        let done = UNNotificationAction(identifier: "DONE", title: "Zrobione", options: [], icon: UNNotificationActionIcon(systemImageName: "checkmark.circle"))
        let paid = UNNotificationAction(identifier: "DONE", title: "Zapłacone", options: [], icon: UNNotificationActionIcon(systemImageName: "checkmark.circle"))
        let half = UNNotificationAction(identifier: "LATER30", title: "Za 30 minut", options: [], icon: UNNotificationActionIcon(systemImageName: "clock"))
        let quarter = UNNotificationAction(identifier: "LATER15", title: "Za 15 minut", options: [], icon: UNNotificationActionIcon(systemImageName: "clock"))
        let hours = UNNotificationAction(identifier: "LATER180", title: "Za 3 godziny", options: [], icon: UNNotificationActionIcon(systemImageName: "clock"))
        let day = UNNotificationAction(identifier: "TOMORROW", title: "Przypomnij jutro", options: [], icon: UNNotificationActionIcon(systemImageName: "calendar"))
        let unpin = UNNotificationAction(identifier: "UNPIN", title: "Wyłącz to powiadomienie", options: [.destructive], icon: UNNotificationActionIcon(systemImageName: "pin.slash"))
        let make = { (id: String, actions: [UNNotificationAction]) in
            UNNotificationCategory(identifier: id, actions: actions, intentIdentifiers: [], options: [])
        }
        center.setNotificationCategories([
            make("WATER", [small, big, other, half]),
            make("WATERTEST", [small, big, other]),
            UNNotificationCategory(identifier: "PIN", actions: [small, big, other, unpin], intentIdentifiers: [], options: [.customDismissAction]),
            make("CHECK", [small, half]),
            make("TASK", [done, half]),
            make("BILL", [paid, day]),
            make("DATE", [hours]),
            make("EVENT", [quarter])
        ])
    }

    static func handle(_ response: UNNotificationResponse, done: @escaping () -> Void) {
        let content = response.notification.request.content
        let note = (content.userInfo["note"] as? String).flatMap { try? JSONDecoder().decode(Note.self, from: Data($0.utf8)) }
        let cups = load().cups
        func drink(_ ml: Int) {
            PhoneQueue.water(ml)
            Task { await DayLive.add(ml) }
        }
        switch response.actionIdentifier {
        case "ADD0": drink(cups[0])
        case "ADD1": drink(cups[1])
        case "ADD250": drink(250)
        case "ADDTEXT":
            let text = (response as? UNTextInputNotificationResponse)?.userText ?? ""
            if let ml = Int(text.filter(\.isNumber).prefix(5)) { drink(ml) }
        case "DONE":
            if let h = note?.h, let d = note?.d {
                store.set((store.stringArray(forKey: "planDone") ?? []) + [h + "|" + d], forKey: "planDone")
                PhoneQueue.add(["k": note?.cat == "BILL" ? "b" : "h", "id": h, "d": d])
            }
        case UNNotificationDismissActionIdentifier:
            dismissed = content.categoryIdentifier == "PIN"
        case "UNPIN":
            store.set(false, forKey: "pin")
            PhoneQueue.add(["k": "pin"])
        case "LATER15", "LATER30", "LATER180":
            if let note = note, let minutes = Double(response.actionIdentifier.dropFirst(5)) {
                snooze(note, until: Date().addingTimeInterval(minutes * 60))
            }
        case "TOMORROW":
            if let note = note, let next = Calendar.current.date(byAdding: .day, value: 1, to: Date()),
               let ten = Calendar.current.date(bySettingHour: 10, minute: 0, second: 0, of: next) {
                snooze(note, until: ten)
            }
        case UNNotificationDefaultActionIdentifier:
            switch content.categoryIdentifier {
            case "WATER", "PIN": PhoneQueue.add(["k": "go", "n": "woda"])
            case "DATE": PhoneQueue.add(["k": "go", "n": "dates"])
            default: PhoneQueue.add(["k": "go", "n": "dzis"])
            }
        default: break
        }
        topUp(done: done)
    }

    // MARK: Odswiezanie w tle

    static func registerRefresh() {
        BGTaskScheduler.shared.register(forTaskWithIdentifier: refreshTask, using: .main) { task in
            planRefresh()
            topUp { task.setTaskCompleted(success: true) }
        }
    }

    static func planRefresh() {
        let request = BGAppRefreshTaskRequest(identifier: refreshTask)
        request.earliestBeginDate = Date(timeIntervalSinceNow: 4 * 3600)
        try? BGTaskScheduler.shared.submit(request)
    }

    // MARK: Dzwieki

    static func sound(_ name: String?) -> UNNotificationSound? {
        guard let name = name, name != "default" else { return .default }
        if name == "none" { return nil }
        guard let file = SoundLibrary.file(name) else { return .default }
        return UNNotificationSound(named: UNNotificationSoundName(file.lastPathComponent))
    }
}

/// Dzwieki z paczki i jeden wlasny, dodany z pliku
enum SoundLibrary {
    private static var player: AVAudioPlayer?

    private static let folder: URL = {
        let url = FileManager.default.urls(for: .libraryDirectory, in: .userDomainMask)[0].appendingPathComponent("Sounds", isDirectory: true)
        try? FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        return url
    }()

    static var own: String {
        get { UserDefaults.standard.string(forKey: "mySound") ?? "" }
        set { UserDefaults.standard.set(newValue, forKey: "mySound") }
    }

    static func file(_ name: String) -> URL? {
        if name == "wlasny" {
            let url = folder.appendingPathComponent(own)
            return !own.isEmpty && FileManager.default.fileExists(atPath: url.path) ? url : nil
        }
        return Bundle.main.url(forResource: "og-" + name, withExtension: "wav")
    }

    static func play(_ name: String) {
        guard name != "none" else { return }
        guard name != "default", let url = file(name) else { return AudioServicesPlaySystemSound(1007) }
        try? AVAudioSession.sharedInstance().setCategory(.playback, options: [.mixWithOthers])
        player = try? AVAudioPlayer(contentsOf: url)
        player?.play()
    }

    /// iOS przyjmuje w powiadomieniach tylko dzwieki krotsze niz 30 sekund w kilku formatach
    static func add(_ source: URL) -> Bool {
        let name = "moj-\(Int(Date().timeIntervalSince1970)).caf"
        let target = folder.appendingPathComponent(name)
        do {
            let input = try AVAudioFile(forReading: source)
            let format = input.processingFormat
            guard format.channelCount <= 2, input.length > 0 else { return false }
            let settings: [String: Any] = [
                AVFormatIDKey: kAudioFormatLinearPCM, AVSampleRateKey: format.sampleRate, AVNumberOfChannelsKey: format.channelCount,
                AVLinearPCMBitDepthKey: 16, AVLinearPCMIsFloatKey: false, AVLinearPCMIsBigEndianKey: false
            ]
            // Plik musi zostac zamkniety, zanim iOS zacznie z niego korzystac
            try autoreleasepool {
                let output = try AVAudioFile(forWriting: target, settings: settings, commonFormat: format.commonFormat, interleaved: format.isInterleaved)
                var left = AVAudioFramePosition(format.sampleRate * 28)
                while left > 0, input.framePosition < input.length {
                    let count = AVAudioFrameCount(min(left, 32_768))
                    guard let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: count) else { return }
                    try input.read(into: buffer, frameCount: count)
                    if buffer.frameLength == 0 { break }
                    try output.write(from: buffer)
                    left -= AVAudioFramePosition(buffer.frameLength)
                }
            }
        } catch {
            try? FileManager.default.removeItem(at: target)
            return false
        }
        for old in (try? FileManager.default.contentsOfDirectory(atPath: folder.path)) ?? [] where old.hasPrefix("moj-") && old != name {
            try? FileManager.default.removeItem(at: folder.appendingPathComponent(old))
        }
        own = name
        return true
    }
}
