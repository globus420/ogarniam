import Foundation
import Security
import UIKit

/// Rozmowa z wybranym AI przez jego API, kluczem wlasciciela telefonu. Klucze leza tylko w peku kluczy:
/// nie trafiaja do strony, do kopii danych ani do repozytorium. Rozmowa idzie prosto do wybranej firmy.
final class Assistant: NSObject, URLSessionTaskDelegate {
    static let shared = Assistant()
    /// Lista jest zamknieta, zeby klucz nie mogl trafic pod przypadkowy adres
    private static let firms: [String: (name: String, address: String)] = [
        "groq": ("Groq", "https://api.groq.com/openai/v1/chat/completions"),
        "mistral": ("Mistral", "https://api.mistral.ai/v1/chat/completions"),
        "openrouter": ("OpenRouter", "https://openrouter.ai/api/v1/chat/completions"),
        "openai": ("OpenAI", "https://api.openai.com/v1/chat/completions"),
        "claude": ("Claude", "https://api.anthropic.com/v1/messages")
    ]
    private lazy var session: URLSession = {
        let settings = URLSessionConfiguration.ephemeral
        settings.timeoutIntervalForRequest = 90
        return URLSession(configuration: settings, delegate: self, delegateQueue: .main)
    }()
    private var task: URLSessionDataTask?

    private func place(_ firm: String) -> [String: Any] {
        [kSecClass as String: kSecClassGenericPassword, kSecAttrService as String: "ogarniam.ai", kSecAttrAccount as String: firm]
    }

    private func key(_ firm: String) -> String? {
        var ask = place(firm)
        ask[kSecReturnData as String] = true
        var result: AnyObject?
        guard SecItemCopyMatching(ask as CFDictionary, &result) == errSecSuccess, let data = result as? Data else { return nil }
        return String(data: data, encoding: .utf8)
    }
    var ready: [String] { Assistant.firms.keys.filter { key($0) != nil }.sorted() }

    func forget(_ firm: String) {
        SecItemDelete(place(firm) as CFDictionary)
    }

    func askForKey(_ firm: String, on screen: UIViewController, done: @escaping (Bool) -> Void) {
        guard let name = Assistant.firms[firm]?.name else { return done(false) }
        let alert = UIAlertController(title: "Klucz \(name)", message: "Skopiuj go ze strony \(name). Zostanie tylko w tym telefonie.", preferredStyle: .alert)
        alert.addTextField { field in
            field.placeholder = "Wklej klucz"
            field.isSecureTextEntry = true
            field.autocorrectionType = .no
            field.autocapitalizationType = .none
            field.textContentType = .oneTimeCode
        }
        alert.addAction(UIAlertAction(title: "Anuluj", style: .cancel) { _ in done(false) })
        alert.addAction(UIAlertAction(title: "Zapisz", style: .default) { _ in
            let text = (alert.textFields?.first?.text ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
            guard (20...300).contains(text.count), text.allSatisfy({ $0.isASCII && !$0.isWhitespace }) else { return done(false) }
            self.forget(firm)
            var item = self.place(firm)
            item[kSecValueData as String] = Data(text.utf8)
            item[kSecAttrAccessible as String] = kSecAttrAccessibleWhenUnlockedThisDeviceOnly
            done(SecItemAdd(item as CFDictionary, nil) == errSecSuccess)
        })
        screen.present(alert, animated: true)
    }

    func stop() {
        task?.cancel()
        task = nil
    }

    /// Strona podaje gotowa tresc zapytania. Model i wielkosc sprawdzamy tutaj, a klucz dokladamy na koncu.
    func send(_ firm: String, _ json: String, done: @escaping ([String: Any]) -> Void) {
        guard let key = self.key(firm), let address = Assistant.firms[firm]?.address else { return done(["ok": false, "err": "none"]) }
        guard json.utf8.count < 400_000, let body = try? JSONSerialization.jsonObject(with: Data(json.utf8)) as? [String: Any],
              body["model"] is String, let limit = body["max_tokens"] as? Int, (1...8000).contains(limit),
              let data = try? JSONSerialization.data(withJSONObject: body), let url = URL(string: address)
        else { return done(["ok": false, "err": "ask"]) }
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.httpBody = data
        if firm == "claude" {
            request.setValue(key, forHTTPHeaderField: "x-api-key")
            request.setValue("2023-06-01", forHTTPHeaderField: "anthropic-version")
        } else {
            request.setValue("Bearer " + key, forHTTPHeaderField: "Authorization")
        }
        request.setValue("application/json", forHTTPHeaderField: "content-type")
        stop()
        let task = session.dataTask(with: request) { data, response, error in
            if (error as? URLError)?.code == .cancelled { return done(["ok": false, "err": "stop"]) }
            let status = (response as? HTTPURLResponse)?.statusCode ?? 0
            let text = data.flatMap { String(data: $0, encoding: .utf8) } ?? ""
            done(["ok": status == 200, "status": status, "json": text])
        }
        self.task = task
        task.resume()
    }

    /// Klucz nie moze trafic pod inny adres
    func urlSession(_ session: URLSession, task: URLSessionTask, willPerformHTTPRedirection response: HTTPURLResponse,
                    newRequest request: URLRequest, completionHandler: @escaping (URLRequest?) -> Void) {
        completionHandler(nil)
    }
}

/// Pobiera strone z przepisem, ktorej adres wkleil wlasciciel telefonu. Bez ciasteczek i bez uruchamiania skryptow.
final class Page: NSObject, URLSessionDataDelegate {
    static let shared = Page()
    private static let limit = 4_000_000
    private var data = Data()
    private var done: (([String: Any]) -> Void)?
    private var task: URLSessionDataTask?
    private lazy var session: URLSession = {
        let settings = URLSessionConfiguration.ephemeral
        settings.timeoutIntervalForRequest = 20
        settings.httpShouldSetCookies = false
        settings.httpCookieAcceptPolicy = .never
        settings.httpAdditionalHeaders = ["Accept": "text/html,application/json;q=0.9", "Accept-Language": "pl,en;q=0.7",
                                          "User-Agent": "Mozilla/5.0 (iPhone; CPU iPhone OS 18_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/18.0 Mobile/15E148 Safari/604.1 Ogarniam/3.4"]
        return URLSession(configuration: settings, delegate: self, delegateQueue: .main)
    }()

    /// Tylko zwykle strony w internecie: bez adresow IP, bez domowej sieci i bez nietypowych portow
    static func allowed(_ url: URL?) -> Bool {
        guard let url = url, url.scheme?.lowercased() == "https", url.user == nil, url.port == nil || url.port == 443,
              let host = url.host?.lowercased(), host.contains("."), !host.contains(":") else { return false }
        guard let last = host.split(separator: ".").last, last.contains(where: { $0.isLetter }) else { return false }
        return !["local", "localhost", "internal", "lan", "home", "arpa", "test"].contains(String(last))
    }

    func open(_ text: String, done: @escaping ([String: Any]) -> Void) {
        let url = URL(string: text)
        guard Page.allowed(url), let url = url else { return done(["ok": false, "err": "url"]) }
        task?.cancel()
        finish(["ok": false, "err": "stop"])
        data = Data()
        self.done = done
        let task = session.dataTask(with: url)
        self.task = task
        task.resume()
    }

    private func finish(_ answer: [String: Any]) {
        let call = done
        done = nil
        call?(answer)
    }

    func urlSession(_ session: URLSession, task: URLSessionTask, willPerformHTTPRedirection response: HTTPURLResponse,
                    newRequest request: URLRequest, completionHandler: @escaping (URLRequest?) -> Void) {
        completionHandler(Page.allowed(request.url) ? request : nil)
    }

    func urlSession(_ session: URLSession, dataTask: URLSessionDataTask, didReceive more: Data) {
        guard dataTask == task else { return }
        data.append(more)
        if data.count > Page.limit { dataTask.cancel(); finish(["ok": false, "err": "big"]) }
    }

    func urlSession(_ session: URLSession, task: URLSessionTask, didCompleteWithError error: Error?) {
        guard task == self.task else { return }
        let status = (task.response as? HTTPURLResponse)?.statusCode ?? 0
        guard error == nil, status == 200 else { return finish(["ok": false, "err": "net", "status": status]) }
        let text = String(data: data, encoding: .utf8) ?? String(data: data, encoding: .isoLatin2) ?? ""
        finish(["ok": true, "text": text, "url": task.currentRequest?.url?.absoluteString ?? ""])
    }
}
