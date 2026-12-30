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
