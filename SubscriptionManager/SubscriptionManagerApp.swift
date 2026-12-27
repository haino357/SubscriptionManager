import SwiftData
import SwiftUI
import UserNotifications

@main
struct SubscriptionManagerApp: App {
    init() {
        UNUserNotificationCenter.current().delegate = ForegroundNotificationPresenter.shared
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
                .syncsNotifications()
        }
        .modelContainer(for: Subscription.self)
    }
}
