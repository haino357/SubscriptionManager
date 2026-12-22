import Foundation
import Testing

@testable import SubscriptionManager

struct CostSummaryTests {
    @Test func convertsBetweenMonthlyAndYearly() {
        #expect(CostSummary.monthlyAmount(12_000, cycle: .yearly) == 1_000)
        #expect(CostSummary.monthlyAmount(980, cycle: .monthly) == 980)
        #expect(CostSummary.yearlyAmount(980, cycle: .monthly) == 11_760)
        #expect(CostSummary.yearlyAmount(12_000, cycle: .yearly) == 12_000)
    }

    @Test func totalsAreSeparatedByCurrency() {
        let totals = CostSummary.totals(of: [
            TestSupport.subscription(amount: 20, currency: .usd),
            TestSupport.subscription(amount: 2_480),
            TestSupport.subscription(amount: 12_000, cycle: .yearly),
        ])
        #expect(
            totals == [
                CurrencyTotal(currencyCode: "JPY", yearly: 41_760),
                CurrencyTotal(currencyCode: "USD", yearly: 240),
            ])
        #expect(totals.map(\.monthly) == [3_480, 20])
    }

    @Test func noSubscriptionsHaveNoTotals() {
        #expect(CostSummary.totals(of: []).isEmpty)
    }

    /// 1件ずつ丸めると 83 × 3 = 249 になる。合計してから丸めれば 250。
    @Test func roundsOnlyAfterSumming() throws {
        let subscriptions = (0..<3).map { _ in TestSupport.subscription(amount: 1_000, cycle: .yearly) }
        let total = try #require(CostSummary.totals(of: subscriptions).first)
        #expect(total.monthly == 250)
    }

    @Test func formatsWithCurrencyAndUnit() {
        let locale = Locale(identifier: "en_US")
        #expect(AmountFormat.string(3_480, currencyCode: "JPY", per: .monthly, locale: locale) == "¥3,480／月")
        #expect(AmountFormat.string(20, currencyCode: "USD", per: .monthly, locale: locale) == "$20.00／月")
        #expect(AmountFormat.string(Decimal(string: "0.5")!, currencyCode: "JPY", locale: locale) == "¥1")
        #expect(AmountFormat.string(Decimal(string: "2.5")!, currencyCode: "JPY", locale: locale) == "¥3")
    }
}
