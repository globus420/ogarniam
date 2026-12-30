import AuthenticationServices
import CoreImage.CIFilterBuiltins
import CryptoKit
import Foundation
import Security
import UIKit

/// Rozmowa z wybranym AI przez jego API, kluczem wlasciciela telefonu. Klucze leza tylko w peku kluczy:
/// nie trafiaja do strony, do kopii danych ani do repozytorium. Rozmowa idzie prosto do wybranej firmy.
final class Assistant: NSObject, URLSessionTaskDelegate, ASWebAuthenticationPresentationContextProviding {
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
    private var web: ASWebAuthenticationSession?
    private var catcher: CodeCatcher?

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
            done(self.keep(alert.textFields?.first?.text ?? "", firm))
        })
        screen.present(alert, animated: true)
    }

    private func keep(_ raw: String, _ firm: String) -> Bool {
        let text = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard Assistant.firms[firm] != nil, (20...300).contains(text.count), text.allSatisfy({ $0.isASCII && !$0.isWhitespace }) else { return false }
        forget(firm)
        var item = place(firm)
        item[kSecValueData as String] = Data(text.utf8)
        item[kSecAttrAccessible as String] = kSecAttrAccessibleWhenUnlockedThisDeviceOnly
        return SecItemAdd(item as CFDictionary, nil) == errSecSuccess
    }

    /// Firme poznajemy po poczatku klucza
    private static func firm(of text: String) -> String? {
        for (start, firm) in [("gsk_", "groq"), ("sk-or-", "openrouter"), ("sk-ant-", "claude"), ("sk-", "openai")] where text.hasPrefix(start) { return firm }
        return text.count == 32 && text.allSatisfy({ $0.isASCII && ($0.isLetter || $0.isNumber) }) ? "mistral" : nil
    }

    /// Klucz skopiowany na stronie firmy: zapisujemy go i czyscimy schowek
    func paste() -> [String: Any] {
        let text = (UIPasteboard.general.string ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        guard let firm = Assistant.firm(of: text), keep(text, firm) else { return ["ok": false, "err": text.isEmpty ? "empty" : "kind"] }
        UIPasteboard.general.items = []
        return ["ok": true, "firm": firm]
    }

    // MARK: Logowanie przez OpenRouter

    func presentationAnchor(for session: ASWebAuthenticationSession) -> ASPresentationAnchor {
        UIApplication.shared.connectedScenes.compactMap { ($0 as? UIWindowScene)?.keyWindow }.first ?? ASPresentationAnchor()
    }

    private func random(_ count: Int) -> Data? {
        var bytes = [UInt8](repeating: 0, count: count)
        return SecRandomCopyBytes(kSecRandomDefault, count, &bytes) == errSecSuccess ? Data(bytes) : nil
    }

    private func base(_ data: Data) -> String {
        data.base64EncodedString().replacingOccurrences(of: "+", with: "-").replacingOccurrences(of: "/", with: "_").replacingOccurrences(of: "=", with: "")
    }

    /// Klucz powstaje na stronie OpenRouter po zgodzie wlasciciela konta, od razu z limitem wydatkow
    private func login(done: @escaping (String?, String) -> Void) {
        guard let secret = random(48).map(base), let state = random(18).map(base) else { return done(nil, "port") }
        var parts = URLComponents(string: "https://openrouter.ai/auth")
        parts?.queryItems = [URLQueryItem(name: "callback_url", value: "http://localhost:3000/callback"),
                             URLQueryItem(name: "code_challenge", value: base(Data(SHA256.hash(data: Data(secret.utf8))))),
                             URLQueryItem(name: "code_challenge_method", value: "S256"), URLQueryItem(name: "state", value: state),
                             URLQueryItem(name: "limit", value: "5")]
        guard let url = parts?.url else { return done(nil, "port") }
        var finished = false
        let finish: (String?, String) -> Void = { key, error in
            guard !finished else { return }
            finished = true
            self.catcher?.stop()
            self.catcher = nil
            self.web?.cancel()
            self.web = nil
            done(key, error)
        }
        let catcher = CodeCatcher(state: state, port: 3000, home: "ai-gotowe") { result in
            switch result {
            case .ready:
                let web = ASWebAuthenticationSession(url: url, callbackURLScheme: "ogarniam") { _, error in
                    if let error = error as? ASWebAuthenticationSessionError, error.code == .canceledLogin, self.catcher?.caught != true { finish(nil, "cancel") }
                }
                web.presentationContextProvider = self
                self.web = web
                if !web.start() { finish(nil, "port") }
            case .code(let code): self.exchange(code, secret) { finish($0, "net") }
            case .denied: finish(nil, "denied")
            case .failed: finish(nil, "port")
            }
        }
        self.catcher = catcher
        catcher.start()
    }

    private func exchange(_ code: String, _ secret: String, done: @escaping (String?) -> Void) {
        guard let url = URL(string: "https://openrouter.ai/api/v1/auth/keys"),
              let data = try? JSONSerialization.data(withJSONObject: ["code": code, "code_verifier": secret, "code_challenge_method": "S256"]) else { return done(nil) }
        var request = URLRequest(url: url, timeoutInterval: 20)
        request.httpMethod = "POST"
        request.httpBody = data
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        session.dataTask(with: request) { data, response, _ in
            guard (response as? HTTPURLResponse)?.statusCode == 200, let data = data,
                  let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any], let key = json["key"] as? String else { return done(nil) }
            done(key)
        }.resume()
    }

    func connect(done: @escaping ([String: Any]) -> Void) {
        login { key, error in
            guard let key = key else { return done(["ok": false, "err": error]) }
            done(self.keep(key, "openrouter") ? ["ok": true, "firm": "openrouter"] : ["ok": false, "err": "save"])
        }
    }

    /// Osobny klucz dla drugiej osoby. Ten telefon go nie zapisuje, pokazuje tylko kod do zeskanowania.
    func share(on screen: UIViewController, done: @escaping ([String: Any]) -> Void) {
        login { key, error in
            guard let key = key else { return done(["ok": false, "err": error]) }
            var parts = URLComponents()
            parts.scheme = "ogarniam"
            parts.host = "ai"
            parts.queryItems = [URLQueryItem(name: "f", value: "openrouter"), URLQueryItem(name: "k", value: key)]
            let filter = CIFilter.qrCodeGenerator()
            filter.message = Data((parts.string ?? "").utf8)
            guard let image = filter.outputImage?.transformed(by: CGAffineTransform(scaleX: 9, y: 9)),
                  let picture = CIContext().createCGImage(image, from: image.extent) else { return done(["ok": false, "err": "save"]) }
            // Okno logowania musi zdazyc sie zamknac
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) {
                screen.present(CodeScreen(UIImage(cgImage: picture)), animated: true)
                done(["ok": true])
            }
        }
    }

    /// Kod z telefonu drugiej osoby: ogarniam://ai?f=...&k=... Nic nie zapisujemy bez wyraznej zgody.
    func open(_ url: URL) -> Bool {
        guard url.scheme == "ogarniam", url.host == "ai" || url.host == "ai-gotowe" else { return false }
        guard url.host == "ai", let parts = URLComponents(url: url, resolvingAgainstBaseURL: false) else { return true }
        let text = { (name: String) in parts.queryItems?.first { $0.name == name }?.value ?? "" }
        let firm = text("f"), key = text("k")
        guard let name = Assistant.firms[firm]?.name, Assistant.firm(of: key) == firm else { return true }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.7) {
            guard var screen = self.presentationAnchor(for: ASWebAuthenticationSession(url: url, callbackURLScheme: nil) { _, _ in }).rootViewController else { return }
            while let next = screen.presentedViewController { screen = next }
            let alert = UIAlertController(title: "Podłączyć AI?", message: "Rozmowy pójdą przez konto \(name) osoby, która pokazała Ci ten kod. Zgódź się tylko wtedy, gdy ją znasz.", preferredStyle: .alert)
            alert.addAction(UIAlertAction(title: "Anuluj", style: .cancel))
            alert.addAction(UIAlertAction(title: "Podłącz", style: .default) { _ in
                if self.keep(key, firm) { Bridge.shared.aiChanged(firm) }
            })
            screen.present(alert, animated: true)
        }
        return true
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

/// Ekran z kodem QR dla drugiej osoby
final class CodeScreen: UIViewController {
    private let picture: UIImage

    init(_ picture: UIImage) {
        self.picture = picture
        super.init(nibName: nil, bundle: nil)
        modalPresentationStyle = .pageSheet
    }

    required init?(coder: NSCoder) { nil }

    private func label(_ text: String, _ style: UIFont.TextStyle, _ color: UIColor) -> UILabel {
        let label = UILabel()
        label.text = text
        label.font = .preferredFont(forTextStyle: style)
        label.textColor = color
        label.numberOfLines = 0
        label.textAlignment = .center
        return label
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .systemBackground
        let code = UIImageView(image: picture)
        code.contentMode = .scaleAspectFit
        code.layer.magnificationFilter = .nearest
        code.backgroundColor = .white
        code.isAccessibilityElement = true
        code.accessibilityLabel = "Kod QR do podłączenia AI"
        let close = UIButton(type: .system, primaryAction: UIAction(title: "Gotowe") { [weak self] _ in self?.dismiss(animated: true) })
        close.titleLabel?.font = .preferredFont(forTextStyle: .headline)
        let stack = UIStackView(arrangedSubviews: [label("Zeskanuj aparatem drugiego iPhone'a", .title2, .label), code,
                                                   label("Tam musi już być Ogarniam. Kod to osobny klucz z limitem, który możesz w każdej chwili skasować na openrouter.ai. Nie wysyłaj go nikomu obcemu.", .footnote, .secondaryLabel), close])
        stack.axis = .vertical
        stack.spacing = 22
        stack.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.centerYAnchor.constraint(equalTo: view.safeAreaLayoutGuide.centerYAnchor),
            stack.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 34),
            stack.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -34),
            code.heightAnchor.constraint(equalTo: code.widthAnchor)
        ])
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
                                          "User-Agent": "Mozilla/5.0 (iPhone; CPU iPhone OS 18_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/18.0 Mobile/15E148 Safari/604.1 Ogarniam/3.5"]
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
