import SwiftUI
import UIKit
import UserNotifications

@main
struct OgarniamApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @ObservedObject private var bridge = Bridge.shared

    var body: some Scene {
        WindowGroup {
            WebView()
                .ignoresSafeArea()
                .background(Color("Launch").ignoresSafeArea())
                .preferredColorScheme(bridge.scheme)
                .onReceive(NotificationCenter.default.publisher(for: UIApplication.didBecomeActiveNotification)) { _ in
                    Bridge.shared.resumed()
                }
                .onReceive(NotificationCenter.default.publisher(for: UIApplication.didEnterBackgroundNotification)) { _ in
                    Bridge.shared.left()
                    Notifier.planRefresh()
                }
                .onOpenURL { url in
                    if !Assistant.shared.open(url) { PhoneQueue.open(url) }
                }
        }
    }
}

final class AppDelegate: NSObject, UIApplicationDelegate, UNUserNotificationCenterDelegate {
    func application(_ application: UIApplication,
                     didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil) -> Bool {
        let center = UNUserNotificationCenter.current()
        center.delegate = self
        Notifier.registerCategories()
        Notifier.registerRefresh()
        Assistant.shared.forgetOld()
        // Skroty i ekran blokady moga obudzic aplikacje w tle, zanim powstanie okno
        NotificationCenter.default.addObserver(forName: PhoneQueue.changed, object: nil, queue: .main) { _ in
            if UIApplication.shared.applicationState == .background {
                Notifier.topUp()
            } else {
                Bridge.shared.flushQueue()
            }
        }
        return true
    }

    // Powiadomienie pokazuje sie takze wtedy, gdy aplikacja jest otwarta
    func userNotificationCenter(_ center: UNUserNotificationCenter,
                                willPresent notification: UNNotification,
                                withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void) {
        // Przypieta woda w otwartej aplikacji nie moze zaslaniac ekranu
        completionHandler(notification.request.content.categoryIdentifier == "PIN" ? [.list] : [.banner, .sound])
    }

    // Przyciski w powiadomieniu dzialaja bez otwierania aplikacji: wpis czeka w kolejce do nastepnego otwarcia
    func userNotificationCenter(_ center: UNUserNotificationCenter,
                                didReceive response: UNNotificationResponse,
                                withCompletionHandler completionHandler: @escaping () -> Void) {
        Notifier.handle(response, done: completionHandler)
    }
}
