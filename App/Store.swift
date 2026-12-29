import Foundation

/// Dane uzytkownika: jeden plik JSON w prywatnym folderze aplikacji i kopie z ostatnich 7 dni.
enum Store {
    private static let folder: URL = {
        let url = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        try? FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        return url
    }()

    private static var file: URL { folder.appendingPathComponent("ogarniam.json") }

    private static func backups() -> [URL] {
        let all = (try? FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil)) ?? []
        return all
            .filter { $0.lastPathComponent.hasPrefix("kopia-") }
            .sorted { $0.lastPathComponent > $1.lastPathComponent }
    }

    private static func read(_ url: URL) -> String? {
        guard let data = try? Data(contentsOf: url),
              (try? JSONSerialization.jsonObject(with: data)) != nil
        else { return nil }
        return String(data: data, encoding: .utf8)
    }

    /// Pusty tekst oznacza pierwsze uruchomienie, nil oznacza blad odczytu (wtedy nic nie nadpisujemy).
    static func load() -> String? {
        if !FileManager.default.fileExists(atPath: file.path) { return "" }
        if let text = read(file) { return text }
        for copy in backups() {
            if let text = read(copy) { return text }
        }
        return nil
    }

    static func save(_ text: String) -> Bool {
        dailyBackup()
        do {
            try Data(text.utf8).write(to: file, options: .atomic)
            return true
        } catch {
            return false
        }
    }

    private static func dailyBackup() {
        let format = DateFormatter()
        format.locale = Locale(identifier: "en_US_POSIX")
        format.dateFormat = "yyyy-MM-dd"
        let copy = folder.appendingPathComponent("kopia-\(format.string(from: Date())).json")
        let manager = FileManager.default
        guard manager.fileExists(atPath: file.path), !manager.fileExists(atPath: copy.path) else { return }
        try? manager.copyItem(at: file, to: copy)
        for old in backups().dropFirst(7) {
            try? manager.removeItem(at: old)
        }
    }
}

/// Woda dodana przyciskiem w powiadomieniu
enum WaterQueue {
    private static let key = "waterQueue"

    static func add(ml: Int) {
        var list = UserDefaults.standard.array(forKey: key) as? [[String: Double]] ?? []
        list.append(["ml": Double(ml), "at": Date().timeIntervalSince1970 * 1000])
        UserDefaults.standard.set(list, forKey: key)
    }

    static func take() -> [[String: Double]] {
        let list = UserDefaults.standard.array(forKey: key) as? [[String: Double]] ?? []
        UserDefaults.standard.removeObject(forKey: key)
        return list
    }
}
