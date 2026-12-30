import Foundation
import SafariServices
import SwiftUI
import UIKit
import UniformTypeIdentifiers
import UserNotifications
import WebKit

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
    let left: Int?
    let cups: [Int]?
    let cal: [CalItem]?
    let w: Int?
    let goal: Int?
    let done: Int?
    let all: Int?
    let dates: [DateItem]?
}

/// Laczy strone (JavaScript) z telefonem: zapis, powiadomienia, wibracje i udostepnianie.
final class Bridge: NSObject, ObservableObject, WKScriptMessageHandler, WKNavigationDelegate, UIDocumentPickerDelegate, SFSafariViewControllerDelegate {
    /// Strony, ktore mozna otworzyc z aplikacji, oraz numery pomocy
    private static let sites = ["https://claude.ai/", "https://platform.claude.com/", "https://console.groq.com/", "https://openrouter.ai/", "https://console.mistral.ai/", "https://admin.mistral.ai/", "https://116sos.pl/", "https://centrumwsparcia.pl/",
                                      "tel:112", "tel:116123", "tel:116111", "tel:800702222",
                                      "https://aniagotuje.pl/", "https://www.tiktok.com/", "https://diety.nfz.gov.pl/", "https://wzc.sggw.edu.pl/", "https://jez.sggw.edu.pl/", "https://www.canr.msu.edu/"]

    static let shared = Bridge()

    @Published var scheme: ColorScheme? = .dark
    private var web: WKWebView?
    private var pageReady = false
    private var opening = 0
    private var leftAt: Date?
    private var askedForSound = false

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
                "icon": UIApplication.shared.alternateIconName ?? "",
                "sound": SoundLibrary.own,
                "hevyApp": Hevy.shared.hasClient,
                "ai": Assistant.shared.ready,
                "group": SharedStore.defaults != nil,
                "app": Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? ""
            ])
        case "save":
            let ok = msg.json.map { Store.save($0) } ?? false
            if !ok { call("saveFailed", []) }
        case "ready":
            pageReady = true
            Updater.shared.confirm()
            flushQueue()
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
            if let text = msg.url, text.hasPrefix("sidestore://") || text.hasPrefix("shortcuts://") || text.hasPrefix("https://developers.hevy.com/") || text.hasPrefix("https://github.com/globus420/ogarniam") || Bridge.sites.contains(where: { text.hasPrefix($0) }),
               let url = URL(string: text) {
                UIApplication.shared.open(url)
            }
        case "ask":
            askForNotifications()
        case "status":
            sendStatus()
        case "schedule":
            Notifier.save(msg.notes ?? [], day: msg.name ?? "", left: msg.left ?? 1, cups: msg.cups ?? [])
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
        case "day":
            DayActivity.show(.init(water: msg.w ?? 0, goal: max(1, msg.goal ?? 1500), done: msg.done ?? 0, all: msg.all ?? 0,
                                   next: msg.title ?? "", portion: msg.k ?? 250), day: msg.name ?? "") { self.reply("day", $0) }
        case "dayEnd":
            DayActivity.end()
        case "test":
            Notifier.test(msg.name ?? "default")
        case "play":
            SoundLibrary.play(msg.name ?? "default")
        case "sound":
            pickSound()
        case "cal":
            CalendarSync.open(ask: msg.k == 1) { self.reply("cal", $0) }
        case "calWrite":
            CalendarSync.write(msg.cal ?? [])
        case "dates":
            CalendarSync.dates(msg.dates ?? [], ask: msg.k == 1) { self.reply("dates", $0) }
        case "pet":
            // Woda dodana poza aplikacja czeka jeszcze w kolejce, wiec stan ze strony bylby nieaktualny
            if PhoneQueue.isEmpty {
                WaterState(day: msg.name ?? "", water: msg.w ?? 0, goal: max(1, msg.goal ?? 1500), cups: (msg.cups ?? []).filter { (10...3000).contains($0) },
                           streak: msg.all ?? 0, name: String((msg.title ?? "Kropek").prefix(16)), skin: msg.k ?? 0).save()
            }
        case "pin":
            Notifier.setPin(msg.k == 1, from: Int(msg.start ?? 9), to: Int(msg.end ?? 21))
        case "aiLogin":
            Assistant.shared.connect { self.reply("aiLogin", $0) }
        case "aiShare":
            guard let screen = top() else { return reply("aiShare", ["ok": false]) }
            Assistant.shared.share(on: screen) { self.reply("aiShare", $0) }
        case "aiPaste":
            reply("aiPaste", Assistant.shared.paste())
        case "calWipe":
            CalendarSync.wipe()
        case "hevyKey":
            if msg.k == 1 { openHevy() } else { askForHevyKey() }
        case "site":
            // Strona przepisu, ktory ktos sam zapisal
            if let url = msg.url.flatMap({ URL(string: $0) }), Page.allowed(url) { UIApplication.shared.open(url) }
        case "aiKey":
            guard let screen = top() else { return reply("aiKey", ["ok": false]) }
            Assistant.shared.askForKey(msg.name ?? "", on: screen) { self.reply("aiKey", ["ok": $0]) }
        case "aiOff":
            Assistant.shared.forget(msg.name ?? "")
        case "aiStop":
            Assistant.shared.stop()
        case "ai":
            Assistant.shared.send(msg.name ?? "", msg.json ?? "") { self.reply("ai", $0) }
        case "page":
            Page.shared.open(msg.url ?? "") { self.reply("page", $0) }
        case "food":
            Food.find(msg.name ?? "") { self.reply("food", $0) }
        case "foodCode":
            Food.code(msg.name ?? "") { self.reply("foodCode", $0) }
        case "scan":
            guard let screen = top() else { return reply("scan", ["ok": false]) }
            Scanner.open(on: screen) { self.reply("scan", $0) }
        case "hevyApp":
            guard let screen = top() else { return reply("hevyApp", ["ok": false]) }
            Hevy.shared.askForClient(on: screen) { self.reply("hevyApp", $0) }
        case "hevyLogin":
            Hevy.shared.login { self.reply("hevyLogin", $0) }
        case "hevy":
            Hevy.shared.workouts(pages: msg.k ?? 1) { self.reply("hevy", $0) }
        case "hevyOff":
            Hevy.shared.forget()
        case "icon":
            let name = msg.name ?? ""
            UIApplication.shared.setAlternateIconName(name.isEmpty ? nil : name) { error in
                DispatchQueue.main.async { self.reply("icon", ["ok": error == nil]) }
            }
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
        flushQueue()
        sendStatus()
        call("resumed", [])
        if Date().timeIntervalSince(Updater.shared.lastCheck) > 3600 { checkForUpdate(manual: false) }
    }

    func flushQueue() {
        guard pageReady, UIApplication.shared.applicationState != .background else { return }
        let list = PhoneQueue.take()
        if !list.isEmpty { call("queue", [list]) }
    }

    func aiChanged(_ firm: String) {
        if pageReady { call("aiOn", [firm]) }
    }

    func calendarChanged() {
        if pageReady { call("calChanged", []) }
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

    // MARK: Hevy

    /// Prawdziwa strona Hevy w oknie Safari: aplikacja nie widzi ani hasla, ani niczego, co tam wpisano
    private func openHevy() {
        guard let screen = top(), let url = URL(string: "https://hevy.com/settings?developer") else { return reply("hevyKey", ["ok": false]) }
        let page = SFSafariViewController(url: url)
        page.delegate = self
        page.dismissButtonStyle = .done
        screen.present(page, animated: true)
    }

    func safariViewControllerDidFinish(_ controller: SFSafariViewController) {
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) { self.askForHevyKey() }
    }

    private func askForHevyKey() {
        guard let screen = top() else { return reply("hevyKey", ["ok": false]) }
        Hevy.shared.askForKey(on: screen) { ok in self.reply("hevyKey", ["ok": ok]) }
    }

    // MARK: Wlasny dzwiek

    private func pickSound() {
        guard let screen = top() else { return reply("sound", ["ok": false]) }
        let picker = UIDocumentPickerViewController(forOpeningContentTypes: [.audio], asCopy: true)
        picker.delegate = self
        askedForSound = true
        screen.present(picker, animated: true)
    }

    func documentPicker(_ controller: UIDocumentPickerViewController, didPickDocumentsAt urls: [URL]) {
        guard askedForSound, let url = urls.first else { return }
        askedForSound = false
        DispatchQueue.global(qos: .userInitiated).async {
            let ok = SoundLibrary.add(url)
            DispatchQueue.main.async {
                if ok { SoundLibrary.play("wlasny") }
                self.reply("sound", ok ? ["ok": true, "name": SoundLibrary.own] : ["ok": false, "err": "format"])
            }
        }
    }

    func documentPickerWasCancelled(_ controller: UIDocumentPickerViewController) {
        askedForSound = false
        reply("sound", ["ok": false])
    }

    // MARK: Telefon

    private func haptic(_ strength: Int) {
        if strength > 1 {
            UINotificationFeedbackGenerator().notificationOccurred(.success)
        } else {
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
        }
    }

    private func top() -> UIViewController? {
        var screen = web?.window?.rootViewController
        while let next = screen?.presentedViewController { screen = next }
        return screen
    }

    private func share(_ text: String, name: String) {
        let file = FileManager.default.temporaryDirectory.appendingPathComponent(name)
        do {
            try Data(text.utf8).write(to: file, options: .atomic)
        } catch {
            return
        }
        guard let top = top() else { return }
        let sheet = UIActivityViewController(activityItems: [file], applicationActivities: nil)
        sheet.popoverPresentationController?.sourceView = web
        top.present(sheet, animated: true)
    }
}
