import Foundation
import Security
import UIKit

/// Rozmowa z Claude przez API, kluczem wlasciciela telefonu. Klucz lezy tylko w peku kluczy:
/// nie trafia do strony, do kopii danych ani do repozytorium. Rozmowa idzie prosto do api.anthropic.com.
final class Assistant: NSObject, URLSessionTaskDelegate {
    static let shared = Assistant()
    private static let address = "https://api.anthropic.com/v1/messages"
    private lazy var session: URLSession = {
        let settings = URLSessionConfiguration.ephemeral
        settings.timeoutIntervalForRequest = 90
        return URLSession(configuration: settings, delegate: self, delegateQueue: .main)
    }()
    private var task: URLSessionDataTask?

    private var place: [String: Any] {
        [kSecClass as String: kSecClassGenericPassword, kSecAttrService as String: "ogarniam.claude", kSecAttrAccount as String: "klucz"]
    }

    private var key: String? {
        var ask = place
        ask[kSecReturnData as String] = true
        var result: AnyObject?
        guard SecItemCopyMatching(ask as CFDictionary, &result) == errSecSuccess, let data = result as? Data else { return nil }
        return String(data: data, encoding: .utf8)
    }
    var hasKey: Bool { key != nil }

    func forget() {
        SecItemDelete(place as CFDictionary)
    }

    func askForKey(on screen: UIViewController, done: @escaping (Bool) -> Void) {
        let alert = UIAlertController(title: "Klucz Claude API", message: "Utwórz go w Claude Console, w zakładce API keys. Zostanie tylko w tym telefonie.", preferredStyle: .alert)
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
            guard (20...300).contains(text.count), text.hasPrefix("sk-ant-"), text.allSatisfy({ $0.isASCII && !$0.isWhitespace }) else { return done(false) }
            self.forget()
            var item = self.place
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
    func send(_ json: String, done: @escaping ([String: Any]) -> Void) {
        guard let key = key else { return done(["ok": false, "err": "none"]) }
        guard json.utf8.count < 400_000, let body = try? JSONSerialization.jsonObject(with: Data(json.utf8)) as? [String: Any],
              let model = body["model"] as? String, model.hasPrefix("claude-"), let limit = body["max_tokens"] as? Int, (1...8000).contains(limit),
              let data = try? JSONSerialization.data(withJSONObject: body), let url = URL(string: Assistant.address)
        else { return done(["ok": false, "err": "ask"]) }
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.httpBody = data
        request.setValue(key, forHTTPHeaderField: "x-api-key")
        request.setValue("2023-06-01", forHTTPHeaderField: "anthropic-version")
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
