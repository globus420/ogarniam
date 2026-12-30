import Foundation

/// Rzeczy zrobione poza strona: w powiadomieniu, w Skrotach albo na ekranie blokady.
/// Czekaja tutaj do chwili, gdy aplikacja jest otwarta i moze je zapisac.
enum PhoneQueue {
    static let changed = Notification.Name("ogarniam.kolejka")
    private static let key = "phoneQueue"
    private static let lock = NSLock()

    static func add(_ item: [String: Any]) {
        lock.lock()
        var list = UserDefaults.standard.array(forKey: key) as? [[String: Any]] ?? []
        var item = item
        item["at"] = Date().timeIntervalSince1970 * 1000
        list.append(item)
        UserDefaults.standard.set(Array(list.suffix(200)), forKey: key)
        lock.unlock()
        DispatchQueue.main.async { NotificationCenter.default.post(name: changed, object: nil) }
    }

    static func take() -> [[String: Any]] {
        lock.lock()
        defer { lock.unlock() }
        var list = UserDefaults.standard.array(forKey: key) as? [[String: Any]] ?? []
        UserDefaults.standard.removeObject(forKey: key)
        // Woda z powiadomien poprzedniej wersji aplikacji
        for old in UserDefaults.standard.array(forKey: "waterQueue") as? [[String: Double]] ?? [] {
            list.append(["k": "w", "ml": old["ml"] ?? 0, "at": old["at"] ?? 0])
        }
        UserDefaults.standard.removeObject(forKey: "waterQueue")
        return list
    }

    static var isEmpty: Bool {
        (UserDefaults.standard.array(forKey: key) ?? []).isEmpty
    }

    /// Ile wody brakuje dzis do celu: po jego osiagnieciu przypomnienia o wodzie milkna
    static var waterLeft: Int {
        get { UserDefaults.standard.integer(forKey: "waterLeft") }
        set { UserDefaults.standard.set(newValue, forKey: "waterLeft") }
    }

    static func water(_ ml: Int) {
        guard (10...3000).contains(ml) else { return }
        waterLeft = max(0, waterLeft - ml)
        add(["k": "w", "ml": ml])
    }
}
