import AuthenticationServices
import Foundation
import Network
import Security
import UIKit

/// Treningi z Hevy: logowanie kontem Hevy (OAuth) albo klucz API z Hevy PRO.
/// Wszystkie dane dostepowe trzyma pek kluczy. Nie trafiaja do strony, do kopii danych ani do repozytorium.
final class Hevy: NSObject, URLSessionTaskDelegate, ASWebAuthenticationPresentationContextProviding {
    static let shared = Hevy()

    private static let site = "https://hevy.com"
    private static let api = "https://api.hevyapp.com"
    private static let back = "http://127.0.0.1:8765/callback"
    typealias Answer = ([String: Any]) -> Void

    private struct Client: Codable { let id: String; let secret: String }
    private struct Tokens: Codable { var access: String; var refresh: String; var until: Date }

    private lazy var session = URLSession(configuration: .ephemeral, delegate: self, delegateQueue: .main)
    private var web: ASWebAuthenticationSession?
    private var catcher: CodeCatcher?
    private var waiting: [(String?) -> Void] = []
    private var refreshing = false

    // MARK: Pek kluczy

    private func query(_ name: String) -> [String: Any] {
        [kSecClass as String: kSecClassGenericPassword, kSecAttrService as String: "ogarniam.hevy", kSecAttrAccount as String: name]
    }

    private func read(_ name: String) -> Data? {
        var ask = query(name)
        ask[kSecReturnData as String] = true
        var result: AnyObject?
        guard SecItemCopyMatching(ask as CFDictionary, &result) == errSecSuccess else { return nil }
        return result as? Data
    }

    @discardableResult
    private func save(_ data: Data, _ name: String) -> Bool {
        let change = SecItemUpdate(query(name) as CFDictionary, [kSecValueData as String: data] as CFDictionary)
        if change == errSecSuccess { return true }
        var item = query(name)
        item[kSecValueData as String] = data
        item[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
        return SecItemAdd(item as CFDictionary, nil) == errSecSuccess
    }

    private func drop(_ name: String) {
        SecItemDelete(query(name) as CFDictionary)
    }

    private var key: String? { read("klucz").flatMap { String(data: $0, encoding: .utf8) } }
    private var client: Client? { read("aplikacja").flatMap { try? JSONDecoder().decode(Client.self, from: $0) } }
    private var tokens: Tokens? { read("logowanie").flatMap { try? JSONDecoder().decode(Tokens.self, from: $0) } }
    var hasClient: Bool { client != nil }

    /// Rozlaczenie: klucz i logowanie znikaja, a zarejestrowana aplikacja zostaje na nastepny raz
    func forget() {
        drop("klucz")
        drop("logowanie")
    }

    // MARK: Okienka

    private func field(_ alert: UIAlertController, _ text: String, hidden: Bool) {
        alert.addTextField { field in
            field.placeholder = text
            field.isSecureTextEntry = hidden
            field.autocorrectionType = .no
            field.autocapitalizationType = .none
            field.textContentType = .oneTimeCode
        }
    }

    private func value(_ alert: UIAlertController, _ index: Int) -> String? {
        let text = (alert.textFields?[index].text ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        return (8...400).contains(text.count) && text.allSatisfy { $0.isASCII && !$0.isWhitespace } ? text : nil
    }

    func askForKey(on screen: UIViewController, done: @escaping (Bool) -> Void) {
        let alert = UIAlertController(title: "Klucz z Hevy", message: "Skopiuj go z hevy.com/settings, zakładka Developer. Zostanie tylko w tym telefonie.", preferredStyle: .alert)
        field(alert, "Wklej klucz", hidden: true)
        alert.addAction(UIAlertAction(title: "Anuluj", style: .cancel) { _ in done(false) })
        alert.addAction(UIAlertAction(title: "Zapisz", style: .default) { _ in
            guard let text = self.value(alert, 0) else { return done(false) }
            self.drop("logowanie")
            done(self.save(Data(text.utf8), "klucz"))
        })
        screen.present(alert, animated: true)
    }

    /// Dane aplikacji, ktora wlasciciel telefonu zarejestrowal w portalu Hevy
    func askForClient(on screen: UIViewController, done: @escaping Answer) {
        let alert = UIAlertController(title: "Aplikacja z portalu Hevy", message: "Możesz przełączać się do Safari i wracać tutaj, okienko poczeka. Dane zostaną tylko w tym telefonie.", preferredStyle: .alert)
        field(alert, "Client ID", hidden: false)
        field(alert, "Client Secret", hidden: true)
        alert.addAction(UIAlertAction(title: "Anuluj", style: .cancel) { _ in done(["ok": false]) })
        alert.addAction(UIAlertAction(title: "Zapisz", style: .default) { _ in
            guard let id = self.value(alert, 0), let secret = self.value(alert, 1),
                  let data = try? JSONEncoder().encode(Client(id: id, secret: secret)), self.save(data, "aplikacja")
            else { return done(["ok": false, "err": "fields"]) }
            self.drop("logowanie")
            done(["ok": true])
        })
        screen.present(alert, animated: true)
    }

    // MARK: Logowanie

    func presentationAnchor(for session: ASWebAuthenticationSession) -> ASPresentationAnchor {
        UIApplication.shared.connectedScenes.compactMap { ($0 as? UIWindowScene)?.keyWindow }.first ?? ASPresentationAnchor()
    }

    /// Strona Hevy otwiera sie w oknie systemowym, wiec aplikacja nie widzi hasla.
    /// Kod powrotny odbiera maly serwer dostepny wylacznie z tego telefonu.
    func login(done: @escaping Answer) {
        guard let client = client else { return done(["ok": false, "err": "app"]) }
        var bytes = [UInt8](repeating: 0, count: 24)
        guard SecRandomCopyBytes(kSecRandomDefault, bytes.count, &bytes) == errSecSuccess else { return done(["ok": false, "err": "port"]) }
        let state = bytes.map { String(format: "%02x", $0) }.joined()
        var parts = URLComponents(string: Hevy.site + "/oauth/authorize")
        parts?.queryItems = [URLQueryItem(name: "client_id", value: client.id), URLQueryItem(name: "redirect_uri", value: Hevy.back),
                             URLQueryItem(name: "state", value: state)]
        guard let url = parts?.url else { return done(["ok": false, "err": "app"]) }

        var finished = false
        let finish: Answer = { result in
            guard !finished else { return }
            finished = true
            self.catcher?.stop()
            self.catcher = nil
            self.web?.cancel()
            self.web = nil
            done(result)
        }
        let catcher = CodeCatcher(state: state) { result in
            switch result {
            case .ready:
                let web = ASWebAuthenticationSession(url: url, callbackURLScheme: "ogarniam") { _, error in
                    // Po udanym logowaniu wynik poda wymiana kodu, a nie zamkniecie okna
                    if let error = error as? ASWebAuthenticationSessionError, error.code == .canceledLogin, self.catcher?.caught != true {
                        finish(["ok": false, "err": "cancel"])
                    }
                }
                web.presentationContextProvider = self
                self.web = web
                if !web.start() { finish(["ok": false, "err": "port"]) }
            case .code(let code):
                self.exchange(["grant_type": "authorization_code", "code": code], client: client) { answer, status in
                    guard let answer = answer else { return finish(["ok": false, "err": (400...499).contains(status) ? "app" : "net"]) }
                    self.drop("klucz")
                    finish(["ok": true, "user": answer["username"] as? String ?? ""])
                }
            case .denied: finish(["ok": false, "err": "denied"])
            case .failed: finish(["ok": false, "err": "port"])
            }
        }
        self.catcher = catcher
        catcher.start()
    }

    /// Token odswiezania dziala tylko raz, dlatego nowy zapisujemy przed uzyciem nowego dostepu
    private func exchange(_ fields: [String: String], client: Client, done: @escaping ([String: Any]?, Int) -> Void) {
        guard let url = URL(string: Hevy.site + "/api/token") else { return done(nil, 0) }
        var form = fields
        form["client_id"] = client.id
        form["client_secret"] = client.secret
        var allowed = CharacterSet.alphanumerics
        allowed.insert(charactersIn: "-._~")
        var request = URLRequest(url: url, timeoutInterval: 20)
        request.httpMethod = "POST"
        request.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        request.httpBody = Data(form.map { $0.key + "=" + ($0.value.addingPercentEncoding(withAllowedCharacters: allowed) ?? "") }.joined(separator: "&").utf8)
        session.dataTask(with: request) { data, response, _ in
            let status = (response as? HTTPURLResponse)?.statusCode ?? 0
            guard (200...299).contains(status), let data = data,
                  let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                  let access = json["access_token"] as? String, let refresh = json["refresh_token"] as? String
            else { return done(nil, status) }
            let life = json["expires_in"] as? Double ?? 3600
            let fresh = Tokens(access: access, refresh: refresh, until: Date().addingTimeInterval(max(60, min(life, 86_400)) - 60))
            guard let saved = try? JSONEncoder().encode(fresh), self.save(saved, "logowanie") else { return done(nil, 0) }
            done(json, status)
        }.resume()
    }

    /// Jedno odswiezenie naraz, reszta czeka na jego wynik. nil = brak sieci albo wylogowanie.
    private func freshToken(force: Bool = false, done: @escaping (String?) -> Void) {
        guard let now = tokens, let client = client else { return done(nil) }
        if !force, now.until > Date() { return done(now.access) }
        waiting.append(done)
        guard !refreshing else { return }
        refreshing = true
        exchange(["grant_type": "refresh_token", "refresh_token": now.refresh], client: client) { _, status in
            if status == 400 || status == 401 { self.drop("logowanie") }
            let access = (200...299).contains(status) ? self.tokens?.access : nil
            self.refreshing = false
            let list = self.waiting
            self.waiting = []
            list.forEach { $0(access) }
        }
    }

    // MARK: Treningi

    /// Kolejne strony listy, od najnowszych treningow
    func workouts(pages: Int, done: @escaping Answer) {
        let last = min(max(pages, 1), 20)
        guard tokens != nil else {
            guard let key = key else { return done(["ok": false, "err": "none"]) }
            return load(1, last: last, header: ("api-key", key), again: false, found: [], done: done)
        }
        freshToken { access in
            guard let access = access else { return done(["ok": false, "err": self.tokens == nil ? "login" : "net"]) }
            self.load(1, last: last, header: ("Authorization", "Bearer " + access), again: true, found: [], done: done)
        }
    }

    private func load(_ page: Int, last: Int, header: (String, String), again: Bool, found: [String], done: @escaping Answer) {
        guard let url = URL(string: Hevy.api + "/v1/workouts?page=\(page)&pageSize=10") else { return done(["ok": false, "err": "net"]) }
        var request = URLRequest(url: url, timeoutInterval: 20)
        request.setValue(header.1, forHTTPHeaderField: header.0)
        request.setValue("application/json", forHTTPHeaderField: "accept")
        session.dataTask(with: request) { data, response, _ in
            let code = (response as? HTTPURLResponse)?.statusCode ?? 0
            let login = header.0 == "Authorization"
            if code == 401, again {
                return self.freshToken(force: true) { access in
                    guard let access = access else { return done(["ok": false, "err": self.tokens == nil ? "login" : "net"]) }
                    self.load(page, last: last, header: ("Authorization", "Bearer " + access), again: false, found: found, done: done)
                }
            }
            if code == 401 || code == 403 { return done(["ok": false, "err": login ? (code == 403 ? "scope" : "login") : "key"]) }
            guard code == 200, let data = data, let text = String(data: data, encoding: .utf8),
                  let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any]
            else {
                // Czesc stron juz mamy: lepiej oddac to, co sie udalo
                return done(found.isEmpty ? ["ok": false, "err": "net"] : ["ok": true, "list": found])
            }
            let list = found + [text]
            let total = json["page_count"] as? Int ?? 1
            if page >= last || page >= total { return done(["ok": true, "list": list]) }
            self.load(page + 1, last: last, header: header, again: again, found: list, done: done)
        }.resume()
    }

    // Dane dostepowe nie moga zostac przekazane pod inny adres
    func urlSession(_ session: URLSession, task: URLSessionTask, willPerformHTTPRedirection response: HTTPURLResponse,
                    newRequest request: URLRequest, completionHandler: @escaping (URLRequest?) -> Void) {
        completionHandler(nil)
    }
}

/// Odbiera jeden powrot z logowania pod adresem dostepnym wylacznie z tego telefonu. Dziala tylko w trakcie logowania.
final class CodeCatcher {
    enum Result { case ready, code(String), denied, failed }

    private let state: String
    private let port: UInt16
    private let home: String
    private let done: (Result) -> Void
    private var listener: NWListener?
    private var links: [NWConnection] = []
    private(set) var caught = false

    init(state: String, port: UInt16 = 8765, home: String = "hevy", done: @escaping (Result) -> Void) {
        self.state = state
        self.port = port
        self.home = home
        self.done = done
    }

    func start() {
        let settings = NWParameters.tcp
        settings.allowLocalEndpointReuse = true
        settings.requiredLocalEndpoint = .hostPort(host: "127.0.0.1", port: NWEndpoint.Port(rawValue: port) ?? 8765)
        guard let listener = try? NWListener(using: settings) else { return done(.failed) }
        self.listener = listener
        listener.stateUpdateHandler = { [weak self] status in
            switch status {
            case .ready: self?.done(.ready)
            case .failed: self?.done(.failed)
            default: break
            }
        }
        listener.newConnectionHandler = { [weak self] link in
            self?.links.append(link)
            link.start(queue: .main)
            self?.read(link, Data())
        }
        listener.start(queue: .main)
    }

    func stop() {
        listener?.stateUpdateHandler = nil
        listener?.cancel()
        listener = nil
        // Przegladarka musi zdazyc odebrac odpowiedz
        let old = links
        links = []
        DispatchQueue.main.asyncAfter(deadline: .now() + 2) { old.forEach { $0.cancel() } }
    }

    private func read(_ link: NWConnection, _ before: Data) {
        link.receive(minimumIncompleteLength: 1, maximumLength: 8192) { [weak self] data, _, end, error in
            guard let self = self else { return link.cancel() }
            let all = before + (data ?? Data())
            if let head = String(data: all, encoding: .utf8), head.contains("\r\n\r\n") { return self.answer(link, head) }
            if end || error != nil || all.count > 16_384 { return link.cancel() }
            self.read(link, all)
        }
    }

    private func answer(_ link: NWConnection, _ head: String) {
        let words = head.split(separator: "\r\n").first?.split(separator: " ") ?? []
        guard words.count >= 2, words[0] == "GET", let parts = URLComponents(string: String(words[1])), parts.path == "/callback" else {
            return send(link, "404 Not Found", "")
        }
        let item = { (name: String) in parts.queryItems?.first { $0.name == name }?.value }
        guard !caught, item("state") == state else { return send(link, "400 Bad Request", "") }
        // Przekierowanie na adres aplikacji zamyka okno logowania
        caught = true
        send(link, "302 Found", "Location: ogarniam://\(home)\r\n")
        if let code = item("code"), !code.isEmpty { done(.code(code)) } else { done(.denied) }
    }

    private func send(_ link: NWConnection, _ status: String, _ extra: String) {
        let text = "HTTP/1.1 \(status)\r\n\(extra)Content-Length: 0\r\nCache-Control: no-store\r\nConnection: close\r\n\r\n"
        link.send(content: Data(text.utf8), contentContext: .finalMessage, isComplete: true, completion: .contentProcessed { _ in })
    }
}
