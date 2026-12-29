import Foundation
import SwiftUI
import UIKit
import UserNotifications
import WebKit

struct Note: Decodable {
    let id: String
    let title: String
    let body: String
    let at: Double
    let cat: String?
}

struct Message: Decodable {
    let t: String
    let json: String?
    let name: String?
    let notes: [Note]?
    let k: Int?
    let dark: Bool?
    let auto: Bool?
    let title: String?
    let symbol: String?
    let start: Double?
    let end: Double?
    let url: String?
}

/// Laczy strone (JavaScript) z telefonem: zapis, powiadomienia, wibracje i udostepnianie.
final class Bridge: NSObject, ObservableObject, WKScriptMessageHandler, WKNavigationDelegate {
    static let shared = Bridge()

    @Published var scheme: ColorScheme? = .dark
    private var web: WKWebView?
    private var pageReady = false
    private var opening = 0
    private var leftAt: Date?

    func makeWebView() -> WKWebView {
        if let web = web { return web }
        let config = WKWebViewConfiguration()
        config.setURLSchemeHandler(LocalFiles(), forURLScheme: "ogarniam")
        config.userContentController.add(self, name: "og")
        let view = WKWebView(frame: .zero, configuration: config)
        view.navigationDelegate = self
        view.isOpaque = false
        view.backgroundColor = UIColor(named: "Launch")
        view.scrollView.backgroundColor = UIColor(named: "Launch")
        view.scrollView.contentInsetAdjustmentBehavior = .never
        view.scrollView.showsVerticalScrollIndicator = false
        view.scrollView.bounces = false
        view.allowsLinkPreview = false
        web = view
        openPage()
        return view
    }

    private func openPage() {
        pageReady = false
        opening += 1
        let number = opening
        let changed = Updater.shared.activate()
        let load: () -> Void = {
            if let url = URL(string: "ogarniam://app/index.html?b=\(Updater.shared.activeBuild)") {
                self.web?.load(URLRequest(url: url))
            }
            self.watch(number)
        }
        if changed {
            // Nowa wersja nie moze mieszac sie ze starymi plikami z pamieci podrecznej
            WKWebsiteDataStore.default().removeData(ofTypes: [WKWebsiteDataTypeMemoryCache, WKWebsiteDataTypeDiskCache],
                                                    modifiedSince: Date(timeIntervalSince1970: 0)) { load() }
        } else {
            load()
        }
    }

    /// Jesli nowa wersja nie ruszy w 12 sekund na widoku, wracamy do poprzedniej
    private func watch(_ number: Int) {
        DispatchQueue.main.asyncAfter(deadline: .now() + 12) {
            guard number == self.opening, !self.pageReady else { return }
            guard UIApplication.shared.applicationState == .active else { return self.watch(number) }
            if Updater.shared.failed() { self.openPage() }
        }
    }

    private func checkForUpdate(manual: Bool) {
        Updater.shared.check { state in
            self.call("update", [state.rawValue, manual])
        }
    }

    func left() {
        leftAt = Date()
    }

    // System moze zamknac strone w tle, zeby odzyskac pamiec: otwieramy ja wtedy od nowa
    func webViewWebContentProcessDidTerminate(_ webView: WKWebView) {
        openPage()
    }

    // MARK: Wiadomosci ze strony

    func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage) {
        guard let text = message.body as? String,
              let msg = try? JSONDecoder().decode(Message.self, from: Data(text.utf8))
        else { return }

        switch msg.t {
        case "load":
            let saved = Store.load()
            reply("load", [
                "ok": saved != nil,
                "json": saved ?? "",
                "low": ProcessInfo.processInfo.isLowPowerModeEnabled,
                "level": Updater.nativeLevel,
                "build": Updater.shared.activeBuild,
                "app": Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? ""
            ])
        case "save":
            let ok = msg.json.map { Store.save($0) } ?? false
            if !ok { call("saveFailed", []) }
        case "ready":
            pageReady = true
            Updater.shared.confirm()
            flushWater()
            if Date().timeIntervalSince(Updater.shared.lastCheck) > 3600 { checkForUpdate(manual: false) }
        case "alive":
            // Strona dziala, ale nie mogla odczytac danych: to nie wina aktualizacji
            pageReady = true
            Updater.shared.confirm()
        case "update":
            checkForUpdate(manual: true)
        case "reload":
            openPage()
        case "open":
            if let text = msg.url, text.hasPrefix("sidestore://") || text.hasPrefix("https://github.com/globus420/ogarniam"),
               let url = URL(string: text) {
                UIApplication.shared.open(url)
            }
        case "ask":
            askForNotifications()
        case "status":
            sendStatus()
        case "schedule":
            schedule(msg.notes ?? [])
        case "haptic":
            haptic(msg.k ?? 1)
        case "theme":
            // W trybie Auto decyduje ustawienie telefonu
            let value: ColorScheme? = msg.auto == true ? nil : (msg.dark == false ? .light : .dark)
            if value != scheme { scheme = value }
        case "activity":
            if let start = msg.start, let end = msg.end {
                TimerActivity.start(title: msg.title ?? "Ogarniam", symbol: msg.symbol ?? "timer",
                                    from: Date(timeIntervalSince1970: start / 1000), to: Date(timeIntervalSince1970: end / 1000))
            }
        case "activityEnd":
            TimerActivity.end()
        case "copy":
            UIPasteboard.general.string = msg.json
        case "share":
            share(msg.json ?? "", name: msg.name ?? "ogarniam-kopia.json")
        case "settings":
            if let url = URL(string: UIApplication.openSettingsURLString) {
                UIApplication.shared.open(url)
            }
        default:
            break
        }
    }

    // MARK: Odpowiedzi do strony

    private func call(_ name: String, _ args: [Any]) {
        guard let data = try? JSONSerialization.data(withJSONObject: args),
              let list = String(data: data, encoding: .utf8)
        else { return }
        web?.evaluateJavaScript("window.__og&&window.__og.\(name)(...\(list))", completionHandler: nil)
    }

    private func reply(_ key: String, _ value: [String: Any]) {
        call("reply", [key, value])
    }

    func resumed() {
        guard pageReady else { return }
        let away = leftAt.map { Date().timeIntervalSince($0) } ?? 0
        leftAt = nil
        // Po dluzszej przerwie pobrana aktualizacja wlacza sie sama
        if away > 300, Updater.shared.hasPending { return openPage() }
        flushWater()
        sendStatus()
        if Date().timeIntervalSince(Updater.shared.lastCheck) > 3600 { checkForUpdate(manual: false) }
    }

    func flushWater() {
        guard pageReady else { return }
        let list = WaterQueue.take()
        if !list.isEmpty { call("water", [list]) }
    }

    // MARK: Powiadomienia

    private func askForNotifications() {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge]) { granted, _ in
            DispatchQueue.main.async {
                Bridge.shared.reply("ask", ["ok": granted])
            }
        }
    }

    private func sendStatus() {
        UNUserNotificationCenter.current().getNotificationSettings { settings in
            let allowed = settings.authorizationStatus == .authorized || settings.authorizationStatus == .provisional
            DispatchQueue.main.async {
                Bridge.shared.call("status", [allowed])
            }
        }
    }

    private func schedule(_ notes: [Note]) {
        let center = UNUserNotificationCenter.current()
        center.removeAllPendingNotificationRequests()
        // iOS trzyma najwyzej 64 zaplanowane powiadomienia
        for note in notes.prefix(60) {
            let date = Date(timeIntervalSince1970: note.at / 1000)
            guard date.timeIntervalSinceNow > 1 else { continue }
            let content = UNMutableNotificationContent()
            content.title = note.title
            content.body = note.body
            content.sound = .default
            if let cat = note.cat { content.categoryIdentifier = cat }
            let parts = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute, .second], from: date)
            let trigger = UNCalendarNotificationTrigger(dateMatching: parts, repeats: false)
            center.add(UNNotificationRequest(identifier: note.id, content: content, trigger: trigger), withCompletionHandler: nil)
        }
    }

    // MARK: Telefon

    private func haptic(_ strength: Int) {
        if strength > 1 {
            UINotificationFeedbackGenerator().notificationOccurred(.success)
        } else {
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
        }
    }

    private func share(_ text: String, name: String) {
        let file = FileManager.default.temporaryDirectory.appendingPathComponent(name)
        do {
            try Data(text.utf8).write(to: file, options: .atomic)
        } catch {
            return
        }
        guard var top = web?.window?.rootViewController else { return }
        while let next = top.presentedViewController { top = next }
        let sheet = UIActivityViewController(activityItems: [file], applicationActivities: nil)
        sheet.popoverPresentationController?.sourceView = web
        top.present(sheet, animated: true)
    }
}
