import CryptoKit
import Foundation

private struct UpdateInfo: Decodable {
    let build: Int
    let native: Int
    let sha256: String
    let url: String
}

private struct WebBundle: Decodable {
    let build: Int
    let files: [String: String]
}

/// Automatyczne aktualizacje. Aplikacja pobiera nowy folder web z wydania "web" na GitHubie,
/// sprawdza sume kontrolna i uzywa go od nastepnego otwarcia strony. Gdy nowa wersja nie ruszy, wraca do poprzedniej.
final class Updater {
    static let shared = Updater()

    enum State: String {
        case none, ready, native, error
    }

    /// Co potrafi ta czesc natywna. 2 = kalendarz, dzwieki, Hevy, Skroty, ikony (od 3.3). 3 = logowanie przez Hevy, spalone kalorie (od 3.4). 4 = widzet, daty w Kalendarzu (od 3.5). 5 = posrednik AI, schowek (od 3.6).
    /// Strona sama chowa to, czego starszy plik .ipa nie umie, dlatego plik native-level zostaje na 1.
    static let nativeLevel = 5

    private let releases = "https://github.com/globus420/ogarniam/releases/download/"
    private let store = UserDefaults.standard
    private let files = FileManager.default
    private var busy = false
    private(set) var lastCheck = Date.distantPast
    private(set) var activeBuild = 0
    private(set) var activeRoot: URL

    private let bundledRoot = Bundle.main.bundleURL.appendingPathComponent("web", isDirectory: true).standardizedFileURL
    private let bundledBuild = Int(Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "") ?? 0

    private lazy var folder: URL = {
        var url = files.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("web", isDirectory: true)
        try? files.createDirectory(at: url, withIntermediateDirectories: true)
        var values = URLResourceValues()
        values.isExcludedFromBackup = true
        try? url.setResourceValues(values)
        return url
    }()

    private init() {
        activeRoot = bundledRoot
        activeBuild = bundledBuild
    }

    private func root(_ build: Int) -> URL {
        folder.appendingPathComponent(String(build), isDirectory: true).standardizedFileURL
    }

    /// Najnowsza pobrana wersja, jesli jest nowsza od tej w paczce i nie okazala sie zepsuta
    private var candidate: Int? {
        let build = store.integer(forKey: "webBuild")
        guard build > bundledBuild, build != store.integer(forKey: "webBad"),
              files.fileExists(atPath: root(build).appendingPathComponent("index.html").path)
        else { return nil }
        return build
    }

    var hasPending: Bool { (candidate ?? bundledBuild) != activeBuild }

    /// Wybiera wersje do otwarcia. Zwraca true, gdy zmienila sie od ostatniego razu.
    func activate() -> Bool {
        let before = activeBuild
        if let build = candidate {
            // Poprzednie otwarcie tej wersji nie zostalo potwierdzone dwa razy z rzedu: uznajemy ja za zepsuta
            let tries = store.integer(forKey: "webTries")
            if store.integer(forKey: "webGood") != build, tries >= 2 {
                markBad(build)
            } else {
                if store.integer(forKey: "webGood") != build { store.set(tries + 1, forKey: "webTries") }
                activeBuild = build
                activeRoot = root(build)
                return activeBuild != before
            }
        }
        activeBuild = bundledBuild
        activeRoot = bundledRoot
        return activeBuild != before
    }

    /// Strona ruszyla i odczytala dane
    func confirm() {
        guard activeBuild != bundledBuild else { return }
        store.set(activeBuild, forKey: "webGood")
        store.set(0, forKey: "webTries")
    }

    /// Strona nie ruszyla na czas. Zwraca true, gdy trzeba otworzyc poprzednia wersje.
    func failed() -> Bool {
        guard activeBuild != bundledBuild, store.integer(forKey: "webGood") != activeBuild else { return false }
        markBad(activeBuild)
        return true
    }

    private func markBad(_ build: Int) {
        store.set(build, forKey: "webBad")
        store.set(0, forKey: "webTries")
        try? files.removeItem(at: root(build))
    }

    // MARK: Pobieranie

    func check(done: @escaping (State) -> Void) {
        guard !busy, let url = URL(string: releases + "web/update.json") else { return }
        busy = true
        lastCheck = Date()
        let finish: (State) -> Void = { state in
            DispatchQueue.main.async {
                self.busy = false
                done(state)
            }
        }
        fetch(url) { data in
            guard let data = data, let info = try? JSONDecoder().decode(UpdateInfo.self, from: data) else { return finish(.error) }
            DispatchQueue.main.async {
                let newest = max(self.bundledBuild, self.candidate ?? 0)
                if info.build <= newest || info.build == self.store.integer(forKey: "webBad") {
                    return finish(self.hasPending ? .ready : .none)
                }
                if info.native > Updater.nativeLevel { return finish(.native) }
                guard info.url.hasPrefix(self.releases), let link = URL(string: info.url) else { return finish(.error) }
                self.fetch(link) { data in
                    guard let data = data, self.install(data, info) else { return finish(.error) }
                    finish(.ready)
                }
            }
        }
    }

    private func fetch(_ url: URL, done: @escaping (Data?) -> Void) {
        let request = URLRequest(url: url, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 30)
        URLSession.shared.dataTask(with: request) { data, response, _ in
            done((response as? HTTPURLResponse)?.statusCode == 200 ? data : nil)
        }.resume()
    }

    private func install(_ data: Data, _ info: UpdateInfo) -> Bool {
        let sum = SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined()
        guard sum == info.sha256.lowercased(),
              let bundle = try? JSONDecoder().decode(WebBundle.self, from: data),
              bundle.build == info.build, bundle.files["index.html"] != nil
        else { return false }
        let target = root(info.build)
        let temp = folder.appendingPathComponent("tmp-\(info.build)", isDirectory: true)
        try? files.removeItem(at: temp)
        do {
            for (name, text) in bundle.files {
                guard !name.hasPrefix("/"), !name.contains(".."), let content = Data(base64Encoded: text) else { return false }
                let file = temp.appendingPathComponent(name)
                try files.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
                try content.write(to: file)
            }
            try? files.removeItem(at: target)
            try files.moveItem(at: temp, to: target)
        } catch {
            try? files.removeItem(at: temp)
            return false
        }
        store.set(0, forKey: "webTries")
        store.set(info.build, forKey: "webBuild")
        // Zostaje nowa wersja i ta, ktora jest wlasnie otwarta
        let keep = [String(info.build), String(activeBuild)]
        for old in (try? files.contentsOfDirectory(atPath: folder.path)) ?? [] where !keep.contains(old) {
            try? files.removeItem(at: folder.appendingPathComponent(old))
        }
        return true
    }
}
