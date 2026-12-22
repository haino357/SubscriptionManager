import SwiftData
import SwiftUI

@main
struct SubscriptionManagerApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
        }
        .modelContainer(for: Subscription.self)
    }
}
