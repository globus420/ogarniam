import EventKit
import XCTest

@available(iOS 17.0, *)
final class Tests: XCTestCase {
    let board = XCUIApplication(bundleIdentifier: "com.apple.springboard")
    let app = XCUIApplication()
    var number = 0

    override func setUp() { continueAfterFailure = true }

    func shot(_ name: String) {
        number += 1
        let item = XCTAttachment(screenshot: XCUIScreen.main.screenshot(), quality: .medium)
        item.name = String(format: "%02d-%@", number, name)
        item.lifetime = .keepAlways
        add(item)
    }

    func note(_ text: String) { print("WYNIK| " + text) }

    @discardableResult
    func allow(_ wait: Double) -> Bool {
        let end = Date().addingTimeInterval(wait)
        repeat {
            for name in ["Allow Full Access", "Allow", "Open", "OK"] {
                let button = board.buttons[name]
                if button.exists { button.tap(); note("alert: " + name); return true }
            }
            sleep(1)
        } while Date() < end
        note("brak alertu")
        return false
    }

    func log() -> String {
        let item = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'LOG '")).firstMatch
        return item.exists ? item.label : "BRAK LOGU"
    }

    func ready(_ wait: Double) {
        let end = Date().addingTimeInterval(wait)
        while Date() < end, !log().contains("GOTOWE") { sleep(3) }
        note(log())
    }

    func banner(_ text: String, _ wait: Double) -> XCUIElement? {
        let look = board.descendants(matching: .any).matching(NSPredicate(format: "identifier == 'NotificationShortLookView' OR label CONTAINS %@", text)).firstMatch
        return look.waitForExistence(timeout: wait) ? look : nil
    }

    /// Otwiera Centrum powiadomien i przytrzymuje wpis, zeby pokazac przyciski
    func center(_ text: String) {
        for _ in 1...3 {
            let item = board.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS %@", text)).firstMatch
            if !item.exists {
                board.coordinate(withNormalizedOffset: CGVector(dx: 0.25, dy: 0.004)).press(forDuration: 0.15, thenDragTo: board.coordinate(withNormalizedOffset: CGVector(dx: 0.25, dy: 0.85)))
                sleep(3)
            }
            if item.waitForExistence(timeout: 15) {
                shot("centrum")
                item.press(forDuration: 2)
                sleep(4)
                return
            }
        }
        note("nie ma wpisu w Centrum: " + text)
    }

    func testNotif() {
        app.launch()
        allow(200)
        ready(200)
        XCUIDevice.shared.press(.home)
        let water = banner("Test wody", 180)
        note("baner wody: \(water != nil)")
        shot("baner")
        center("Test wody")
        shot("przyciski")
        for name in ["+330 ml", "+750 ml", "Inna ilość", "Za 30 minut"] { note("\(name): \(board.buttons[name].exists)") }
        if board.buttons["+330 ml"].exists { board.buttons["+330 ml"].tap() }
        let task = banner("Test zadania", 200)
        note("baner zadania: \(task != nil)")
        center("Test zadania")
        shot("zadanie")
        note("Zrobione: \(board.buttons["Zrobione"].exists)")
        if board.buttons["Zrobione"].exists { board.buttons["Zrobione"].tap() }
        note("ponowienie po odhaczeniu: \(banner("Nie powinno", 110) != nil)")
        app.activate()
        sleep(12)
        shot("powrot")
        note(log())
    }

    func testCal() throws {
        let store = EKEventStore()
        let done = expectation(description: "kalendarz")
        store.requestFullAccessToEvents { _, _ in done.fulfill() }
        allow(60)
        wait(for: [done], timeout: 60)
        if let calendar = store.defaultCalendarForNewEvents {
            let event = EKEvent(eventStore: store)
            event.title = "Dentysta"; event.calendar = calendar; event.location = "Centrum"
            event.startDate = Date().addingTimeInterval(7200); event.endDate = Date().addingTimeInterval(9000)
            try store.save(event, span: .thisEvent)
        }
        app.launch()
        allow(200)
        allow(60)
        ready(200)
        shot("aplikacja")
        store.reset()
        if let own = store.calendars(for: .event).first(where: { $0.title == "Ogarniam" }) {
            let list = store.events(matching: store.predicateForEvents(withStart: Date(), end: Date().addingTimeInterval(864_000), calendars: [own]))
            note("kalendarz Ogarniam: \(list.map { "\($0.title ?? "") \($0.isAllDay) \($0.url?.absoluteString ?? "")" })")
        } else { note("brak kalendarza Ogarniam") }
        app.open(URL(string: "ogarniam://kcal?k=1840,5&b=120")!)
        allow(8)
        sleep(10)
        shot("kalorie")
        note(log())
        XCUIDevice.shared.press(.home)
        sleep(4)
        shot("ekran-glowny")
    }

    func testHevy() {
        app.launch()
        let id = app.alerts.textFields.firstMatch
        note("okienko: \(id.waitForExistence(timeout: 240))")
        shot("okienko")
        id.tap(); id.typeText("moje-id-123")
        let secret = app.alerts.secureTextFields.firstMatch
        secret.tap(); secret.typeText("sekret+/=123")
        app.alerts.buttons["Zapisz"].tap()
        let end = Date().addingTimeInterval(60)
        while Date() < end {
            if board.buttons["Continue"].exists { shot("zgoda"); board.buttons["Continue"].tap(); note("alert: Continue"); break }
            sleep(1)
        }
        let again = Date().addingTimeInterval(180)
        while Date() < again, !log().contains("PONOWNIE") { sleep(2) }
        let second = Date().addingTimeInterval(60)
        while Date() < second {
            if board.buttons["Continue"].exists { board.buttons["Continue"].tap(); note("alert 2: Continue"); break }
            sleep(1)
        }
        ready(120)
        shot("koniec")
        let probe = expectation(description: "port")
        URLSession.shared.dataTask(with: URLRequest(url: URL(string: "http://127.0.0.1:8765/callback?code=x&state=y")!, timeoutInterval: 8)) { _, answer, error in
            self.note("port po logowaniu: \(answer == nil ? "bez odpowiedzi" : "OTWARTY") \((error as NSError?)?.code ?? 0)")
            probe.fulfill()
        }.resume()
        wait(for: [probe], timeout: 30)
    }

    func testPin() {
        app.launch()
        allow(200)
        ready(200)
        XCUIDevice.shared.press(.home)
        sleep(3)
        openCenter()
        let pin = board.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS 'Woda:'")).firstMatch
        note("jest: \(pin.waitForExistence(timeout: 20)) \(pin.exists ? pin.label : "")")
        pin.swipeLeft()
        sleep(2)
        for name in ["Clear", "Wyczyść"] where board.buttons[name].exists { board.buttons[name].tap(); note("wyczyszczone") }
        for i in 1...12 { sleep(2); if pin.exists { note("wrocilo po \(i * 2) s"); break } }
        shot("po-usunieciu")
        note("wrocilo: \(pin.exists) \(pin.exists ? pin.label : "")")
        if pin.exists {
            pin.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).press(forDuration: 1.8)
            sleep(4)
            shot("przyciski")
            for name in ["+250 ml", "+500 ml", "Inna ilość", "Wyłącz to powiadomienie"] { note("\(name): \(board.buttons[name].exists)") }
            if board.buttons["+250 ml"].exists { board.buttons["+250 ml"].tap(); sleep(8); shot("po-wodzie"); note("po wodzie: \(pin.exists ? pin.label : "brak")") }
        }
    }

    func openCenter() {
        board.coordinate(withNormalizedOffset: CGVector(dx: 0.25, dy: 0.004)).press(forDuration: 0.15, thenDragTo: board.coordinate(withNormalizedOffset: CGVector(dx: 0.25, dy: 0.85)))
        sleep(3)
    }

    func testWidzet() {
        app.launch()
        allow(200)
        ready(200)
        XCUIDevice.shared.press(.home)
        sleep(3)
        board.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.72)).press(forDuration: 2.5)
        sleep(3)
        for name in ["Edit", "Edytuj"] where board.buttons[name].exists { board.buttons[name].tap(); sleep(2); break }
        for name in ["Add Widget", "Add Widgets"] where board.buttons[name].exists { board.buttons[name].tap(); sleep(4); break }
        let find = board.searchFields.firstMatch
        guard find.waitForExistence(timeout: 20) else { shot("brak"); return note("nie ma galerii") }
        find.tap(); find.typeText("Ogarniam"); sleep(5)
        // Pierwszy wynik pod polem szukania
        board.coordinate(withNormalizedOffset: CGVector(dx: 0.3, dy: 0.29)).tap(); sleep(6)
        shot("maly")
        board.coordinate(withNormalizedOffset: CGVector(dx: 0.8, dy: 0.5)).press(forDuration: 0.05, thenDragTo: board.coordinate(withNormalizedOffset: CGVector(dx: 0.1, dy: 0.5)))
        sleep(3)
        shot("sredni")
        let add = board.buttons.matching(NSPredicate(format: "label CONTAINS 'Add Widget'")).firstMatch
        note("przycisk dodania: \(add.exists)")
        if add.exists { add.tap(); sleep(5) }
        XCUIDevice.shared.press(.home); sleep(6)
        shot("widzet")
        let plus = board.descendants(matching: .any).matching(NSPredicate(format: "label == '+250'")).firstMatch
        note("przycisk na widzecie: \(plus.exists)")
        if plus.exists { plus.tap(); sleep(10); shot("widzet-po") }
    }

    func testAi() {
        app.launch()
        for _ in 1...2 {
            let end = Date().addingTimeInterval(200)
            while Date() < end {
                if board.buttons["Continue"].exists { shot("zgoda"); board.buttons["Continue"].tap(); note("alert: Continue"); break }
                sleep(1)
            }
            sleep(8)
        }
        ready(120)
        shot("kod")
        note("ekran z kodem: \(app.images["Kod QR do podłączenia AI"].exists)")
        app.buttons["Gotowe"].tap()
        sleep(3)
        app.open(URL(string: "ogarniam://ai?f=openrouter&k=sk-or-v1-" + String(repeating: "b", count: 40))!)
        sleep(6)
        shot("pytanie")
        note("pytanie o zgode: \(app.alerts.buttons["Podłącz"].exists)")
        if app.alerts.buttons["Podłącz"].exists { app.alerts.buttons["Podłącz"].tap() }
        sleep(12)
        shot("po-kodzie")
        note(log())
    }

    func testTrzy() {
        UIPasteboard.general.string = "Zobacz to https://kuchnia.example.com/zupa"
        app.launch()
        func wait(_ mark: String, _ time: Double) {
            let end = Date().addingTimeInterval(time)
            while Date() < end, !log().contains(mark) {
                for name in ["Allow Paste", "Allow", "OK"] {
                    if board.buttons[name].exists { shot("alert"); board.buttons[name].tap(); note("alert: " + name) }
                    if app.alerts.buttons[name].exists { shot("alert-app"); app.alerts.buttons[name].tap(); note("alert w aplikacji: " + name) }
                }
                sleep(1)
            }
            note(mark + ": \(log().contains(mark))")
        }
        for mark in ["E1", "E2", "E3", "E4", "E5"] { wait("## " + mark, 260); sleep(1); shot("ekran") }
        wait("GOTOWE", 60)
        note(log())
        XCUIDevice.shared.press(.home)
        sleep(3)
        shot("ikona")
    }

    func testNowe() throws {
        let store = EKEventStore()
        app.launch()
        allow(240)
        allow(60)
        let end = Date().addingTimeInterval(200)
        while Date() < end, !log().contains("DATY1") { sleep(2) }
        let done = expectation(description: "kalendarz")
        store.requestFullAccessToEvents { _, _ in done.fulfill() }
        allow(30)
        wait(for: [done], timeout: 60)
        func own() -> String {
            store.reset()
            guard let own = store.calendars(for: .event).first(where: { $0.title == "Ogarniam" }) else { return "brak kalendarza" }
            let list = store.events(matching: store.predicateForEvents(withStart: Date(), end: Date().addingTimeInterval(86_400 * 800), calendars: [own]))
            return list.map { "\($0.title ?? "") | \($0.startDate.formatted(.iso8601.year().month().day())) caly=\($0.isAllDay) corok=\($0.recurrenceRules?.first?.frequency == .yearly) alarmy=\($0.alarms?.map { $0.relativeOffset / 3600 } ?? []) \($0.notes ?? "") \($0.url?.absoluteString ?? "")" }.joined(separator: " ;; ")
        }
        note("po pierwszym: " + own())
        while Date() < end, !log().contains("DATY2") { sleep(2) }
        note("po zmianie: " + own())
        ready(200)
        note("na koncu: " + own())
        shot("aplikacja")
        XCUIDevice.shared.press(.home)
        sleep(2)
        let pin = board.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS 'Woda:'")).firstMatch
        board.coordinate(withNormalizedOffset: CGVector(dx: 0.25, dy: 0.004)).press(forDuration: 0.15, thenDragTo: board.coordinate(withNormalizedOffset: CGVector(dx: 0.25, dy: 0.85)))
        sleep(3)
        if pin.waitForExistence(timeout: 10) {
            note("przed usunieciem: " + pin.label)
            pin.swipeLeft()
            sleep(2)
            shot("przesuniete")
            for name in ["Clear", "Wyczyść"] where board.buttons[name].exists { board.buttons[name].tap(); note("wyczyszczone") }
            for _ in 1...10 where !pin.exists { sleep(2) }
            shot("po-usunieciu")
            note("wrocilo: \(pin.exists) \(pin.exists ? pin.label : "")")
            if pin.exists {
                pin.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).press(forDuration: 1.8)
                sleep(4)
                shot("przyciski-dwa")
                for name in ["+250 ml", "+500 ml", "Inna ilość", "Wyłącz to powiadomienie"] { note("po przytrzymaniu \(name): \(board.buttons[name].exists)") }
                if board.buttons["+250 ml"].exists { board.buttons["+250 ml"].tap(); sleep(6); shot("po-wodzie") }
            }
        }
        XCUIDevice.shared.press(.home)
        sleep(2)
        // Widzet na ekranie glownym
        board.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.72)).press(forDuration: 2.5)
        sleep(3)
        shot("edycja")
        for name in ["Edit", "Edytuj"] where board.buttons[name].exists { board.buttons[name].tap(); sleep(2); break }
        for name in ["Add Widget", "Add Widgets"] where board.buttons[name].exists { board.buttons[name].tap(); sleep(4); break }
        shot("galeria")
        let find = board.searchFields.firstMatch
        if find.waitForExistence(timeout: 8) {
            find.tap(); find.typeText("Ogarniam"); sleep(4)
            shot("szukanie")
            let cell = board.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS 'Ogarniam' AND elementType != 49")).allElementsBoundByIndex.last
            cell?.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap(); sleep(5)
            shot("maly")
            let add = board.buttons.matching(NSPredicate(format: "label CONTAINS 'Add Widget'")).firstMatch
            if add.exists { add.tap(); sleep(4) }
            XCUIDevice.shared.press(.home); sleep(4)
            shot("widzet")
            let plus = board.buttons["+250"].firstMatch
            note("przycisk na widzecie: \(plus.exists)")
            if plus.exists { plus.tap(); sleep(8); shot("widzet-po") }
        } else { note("nie ma galerii widzetow") }
        app.activate()
        sleep(10)
        shot("powrot")
        note(log())
    }

    func testLock() {
        app.launch()
        ready(240)
        XCUIDevice.shared.press(.home)
        sleep(4)
        shot("wyspa")
        XCUIDevice.shared.perform(NSSelectorFromString("pressLockButton"))
        sleep(4)
        XCUIDevice.shared.press(.home)
        sleep(5)
        shot("blokada")
        allow(3)
        let live = board.buttons.matching(NSPredicate(format: "label CONTAINS '250'")).firstMatch
        note("przycisk na blokadzie: \(live.waitForExistence(timeout: 10))")
        if live.exists { live.tap(); sleep(6); shot("blokada-po") }
        app.activate()
        sleep(12)
        shot("powrot")
        note(log())
    }
}
