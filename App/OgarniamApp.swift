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
                }
        }
    }
}

final class AppDelegate: NSObject, UIApplicationDelegate, UNUserNotificationCenterDelegate {
    func application(_ application: UIApplication,
                     didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil) -> Bool {
        let center = UNUserNotificationCenter.current()
        center.delegate = self
        let drink = UNNotificationAction(identifier: "ADD250", title: "Wypite, +250 ml", options: [])
        let water = UNNotificationCategory(identifier: "WATER", actions: [drink], intentIdentifiers: [], options: [])
        center.setNotificationCategories([water])
        return true
    }

    // Powiadomienie pokazuje sie takze wtedy, gdy aplikacja jest otwarta
    func userNotificationCenter(_ center: UNUserNotificationCenter,
                                willPresent notification: UNNotification,
                                withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void) {
        completionHandler([.banner, .sound])
    }

    // Przycisk "Wypite" dziala bez otwierania aplikacji: woda czeka w kolejce do nastepnego otwarcia
    func userNotificationCenter(_ center: UNUserNotificationCenter,
                                didReceive response: UNNotificationResponse,
                                withCompletionHandler completionHandler: @escaping () -> Void) {
        if response.actionIdentifier == "ADD250" {
            WaterQueue.add(ml: 250)
            DispatchQueue.main.async {
                if UIApplication.shared.applicationState == .active {
                    Bridge.shared.flushWater()
                }
            }
        }
        completionHandler()
    }
}
