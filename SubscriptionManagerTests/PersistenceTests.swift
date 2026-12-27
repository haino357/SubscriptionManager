import Foundation
import SwiftData
import Testing

@testable import SubscriptionManager

struct PersistenceTests {
    /// 保存済みの契約が別の周期として読まれないよう、保存する文字列を固定する。
    @Test func storedCycleValuesAreFixed() {
        #expect(
            BillingCycle.allCases.map(\.rawValue) == ["weekly", "monthly", "quarterly", "semiannual", "yearly"]
        )
    }

    /// ファイルに保存し、保存先を開き直しても値が残ることを確かめる。
    @Test func valuesSurviveReopeningStore() throws {
        let directory = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        let configuration = ModelConfiguration(url: directory.appending(path: "test.store"))

        do {
            let container = try ModelContainer(for: Subscription.self, configurations: configuration)
            container.mainContext.insert(
                TestSupport.subscription(
                    "開発ツール",
                    amount: Decimal(string: "19.99")!,
                    currency: .usd,
                    cycle: .yearly,
                    date: TestSupport.date(2026, 1, 31),
                    trialEndDate: TestSupport.date(2026, 1, 30),
                    canceledDate: TestSupport.date(2026, 5, 1)
                )
            )
            try container.mainContext.save()
        }

        let reopened = try ModelContainer(for: Subscription.self, configurations: configuration)
        let saved = try reopened.mainContext.fetch(FetchDescriptor<Subscription>())
        #expect(saved.count == 1)
        let subscription = try #require(saved.first)
        #expect(subscription.name == "開発ツール")
        #expect(subscription.amount == Decimal(string: "19.99"))
        #expect(subscription.currencyCode == "USD")
        #expect(subscription.billingCycle == .yearly)
        #expect(subscription.registeredPaymentDate == TestSupport.date(2026, 1, 31))
        #expect(subscription.trialEndDate == TestSupport.date(2026, 1, 30))
        #expect(subscription.canceledDate == TestSupport.date(2026, 5, 1))
    }
}
