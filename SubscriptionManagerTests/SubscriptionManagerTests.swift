import Foundation
import Testing

@testable import SubscriptionManager

struct SubscriptionManagerTests {
    /// Bundle ID は iCloud 同期の識別子にも使うため、意図せず変わらないようにする。
    @Test func bundleIdentifierIsFixed() {
        #expect(Bundle.main.bundleIdentifier == "io.github.haino357.subscriptionmanager")
    }
}
