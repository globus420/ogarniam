import EventKit
import XCTest

@available(iOS 17.0, *)
final class Tests: XCTestCase {
    let board = XCUIApplication(bundleIdentifier: "com.apple.springboard")
    let app = XCUIApplication()
    var number = 0

    func shot(_ name: String) {
        number += 1
        let item = XCTAttachment(screenshot: XCUIScreen.main.screenshot(), quality: .medium)
        item.name = String(format: "%02d-%@", number, name)
        item.lifetime = .keepAlways
        add(item)
    }

    func note(_ text: String) { print("WYNIK| " + text) }

    @discardableResult
    func allow(_ wait: TimeInterval) -> Bool {
        for name in ["Allow Full Access", "Allow", "Zezwalaj na pełny dostęp", "Zezwalaj", "OK", "Open"] {
            let button = board.buttons[name]
            if button.waitForExistence(timeout: name == "Allow Full Access" ? wait : 0.5) { button.tap(); note("alert: " + name); return true }
        }
        return false
    }

    func log() -> String {
        let item = app.descendants(matching: .any).matching(NSPredicate(format: "label BEGINSWITH 'LOG '")).firstMatch
        return item.waitForExistence(timeout: 10) ? item.label : "BRAK LOGU"
    }

    func testAll() throws {
        continueAfterFailure = true
        let store = EKEventStore()
        let ready = expectation(description: "kalendarz")
        store.requestFullAccessToEvents { _, _ in ready.fulfill() }
        allow(20)
        wait(for: [ready], timeout: 60)
        if let calendar = store.defaultCalendarForNewEvents {
            let event = EKEvent(eventStore: store)
            event.title = "Dentysta"; event.calendar = calendar; event.location = "Centrum"
            event.startDate = Date().addingTimeInterval(7200); event.endDate = Date().addingTimeInterval(9000)
            try store.save(event, span: .thisEvent)
            note("wydarzenie testowe zapisane")
        }
        app.launch()
        shot("start")
        allow(40)
        allow(25)
        sleep(12)
        allow(5)
        shot("po-zgodach")
        note(log())
        XCUIDevice.shared.press(.home)
        sleep(3)
        shot("ekran-glowny")
        // Woda z powiadomienia
        let banner = board.otherElements.matching(NSPredicate(format: "label CONTAINS 'Test wody' OR label CONTAINS 'wodę'")).firstMatch
        note("baner wody: \(banner.waitForExistence(timeout: 60))")
        shot("baner")
        if banner.exists {
            banner.press(forDuration: 1.6)
            sleep(2)
            shot("przyciski")
            let add = board.buttons["+330 ml"]
            note("przycisk +330: \(add.waitForExistence(timeout: 5)), +750: \(board.buttons["+750 ml"].exists), inna: \(board.buttons["Inna ilość"].exists)")
            if add.exists { add.tap() }
        }
        sleep(3)
        let task = board.otherElements.matching(NSPredicate(format: "label CONTAINS 'Test zadania'")).firstMatch
        note("baner zadania: \(task.waitForExistence(timeout: 70))")
        if task.exists {
            task.press(forDuration: 1.6)
            sleep(2)
            shot("zadanie")
            let done = board.buttons["Zrobione"]
            note("przycisk Zrobione: \(done.waitForExistence(timeout: 5))")
            if done.exists { done.tap() }
        }
        let again = board.otherElements.matching(NSPredicate(format: "label CONTAINS 'Nie powinno'")).firstMatch
        note("ponowienie po odhaczeniu przyszlo: \(again.waitForExistence(timeout: 30))")
        XCUIDevice.shared.perform(NSSelectorFromString("pressLockButton"))
        sleep(2)
        XCUIDevice.shared.press(.home)
        sleep(3)
        shot("blokada")
        let live = board.buttons.matching(NSPredicate(format: "label CONTAINS '250'")).firstMatch
        note("przycisk na blokadzie: \(live.exists)")
        if live.exists { live.tap(); sleep(3); shot("blokada-po") }
        app.activate()
        sleep(8)
        shot("powrot")
        note(log())
        app.open(URL(string: "ogarniam://kcal?k=1840,5&b=120")!)
        allow(4)
        sleep(6)
        shot("kalorie")
        note(log())
        if let own = store.calendars(for: .event).first(where: { $0.title == "Ogarniam" }) {
            let list = store.events(matching: store.predicateForEvents(withStart: Date(), end: Date().addingTimeInterval(864_000), calendars: [own]))
            note("kalendarz Ogarniam: \(list.map { "\($0.title ?? "") \($0.isAllDay)" })")
        } else {
            note("brak kalendarza Ogarniam")
        }
    }
}
