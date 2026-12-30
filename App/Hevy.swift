import Foundation
import Security
import UIKit

/// Treningi z Hevy. Klucz wpisuje wlasciciel telefonu w okienku systemowym,
/// trzyma go pek kluczy i nigdy nie trafia do strony ani do kopii danych.
final class Hevy: NSObject, URLSessionTaskDelegate {
    static let shared = Hevy()
    private lazy var session = URLSession(configuration: .ephemeral, delegate: self, delegateQueue: nil)

    private var query: [String: Any] {
        [kSecClass as String: kSecClassGenericPassword, kSecAttrService as String: "ogarniam.hevy", kSecAttrAccount as String: "klucz"]
    }

    private var key: String? {
        var ask = query
        ask[kSecReturnData as String] = true
        var result: AnyObject?
        guard SecItemCopyMatching(ask as CFDictionary, &result) == errSecSuccess, let data = result as? Data else { return nil }
        return String(data: data, encoding: .utf8)
    }

    private func save(_ text: String) -> Bool {
        SecItemDelete(query as CFDictionary)
        var item = query
        item[kSecValueData as String] = Data(text.utf8)
        item[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
        return SecItemAdd(item as CFDictionary, nil) == errSecSuccess
    }

    func forget() {
        SecItemDelete(query as CFDictionary)
    }

    func askForKey(on screen: UIViewController, done: @escaping (Bool) -> Void) {
        let alert = UIAlertController(title: "Klucz z Hevy", message: "Skopiuj go z hevy.com/settings, zakładka Developer. Zostanie tylko w tym telefonie.", preferredStyle: .alert)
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
            let good = text.count >= 16 && text.count <= 200 && text.allSatisfy { $0.isASCII && !$0.isWhitespace }
            done(good && self.save(text))
        })
        screen.present(alert, animated: true)
    }

    /// Kolejne strony listy, od najnowszych treningow
    func workouts(pages: Int, done: @escaping ([String: Any]) -> Void) {
        guard let key = key else { return done(["ok": false, "err": "none"]) }
        load(1, last: min(max(pages, 1), 20), key: key, found: [], done: done)
    }

    private func load(_ page: Int, last: Int, key: String, found: [String], done: @escaping ([String: Any]) -> Void) {
        let finish: ([String: Any]) -> Void = { result in DispatchQueue.main.async { done(result) } }
        guard let url = URL(string: "https://api.hevyapp.com/v1/workouts?page=\(page)&pageSize=10") else { return finish(["ok": false, "err": "net"]) }
        var request = URLRequest(url: url, timeoutInterval: 20)
        request.setValue(key, forHTTPHeaderField: "api-key")
        request.setValue("application/json", forHTTPHeaderField: "accept")
        session.dataTask(with: request) { data, response, _ in
            let code = (response as? HTTPURLResponse)?.statusCode ?? 0
            if code == 401 || code == 403 { return finish(["ok": false, "err": "key"]) }
            guard code == 200, let data = data, let text = String(data: data, encoding: .utf8),
                  let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any]
            else {
                // Czesc stron juz mamy: lepiej oddac to, co sie udalo
                return finish(found.isEmpty ? ["ok": false, "err": "net"] : ["ok": true, "list": found])
            }
            let list = found + [text]
            let total = json["page_count"] as? Int ?? 1
            if page >= last || page >= total { return finish(["ok": true, "list": list]) }
            self.load(page + 1, last: last, key: key, found: list, done: done)
        }.resume()
    }

    // Klucz nie moze zostac przekazany pod inny adres
    func urlSession(_ session: URLSession, task: URLSessionTask, willPerformHTTPRedirection response: HTTPURLResponse,
                    newRequest request: URLRequest, completionHandler: @escaping (URLRequest?) -> Void) {
        completionHandler(nil)
    }
}
