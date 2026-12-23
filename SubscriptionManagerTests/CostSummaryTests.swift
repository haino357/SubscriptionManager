import Foundation
import Testing

@testable import SubscriptionManager

struct CostSummaryTests {
    private let today = TestSupport.date(2026, 6, 10)

    @Test func convertsBetweenMonthlyAndYearly() {
        #expect(CostSummary.monthlyAmount(12_000, cycle: .yearly) == 1_000)
        #expect(CostSummary.monthlyAmount(980, cycle: .monthly) == 980)
        #expect(CostSummary.yearlyAmount(980, cycle: .monthly) == 11_760)
        #expect(CostSummary.yearlyAmount(12_000, cycle: .yearly) == 12_000)
    }

    @Test func convertsOtherCycles() {
        #expect(CostSummary.yearlyAmount(500, cycle: .weekly) == 26_000)
        #expect(CostSummary.yearlyAmount(3_000, cycle: .quarterly) == 12_000)
        #expect(CostSummary.yearlyAmount(6_000, cycle: .semiannual) == 12_000)
        #expect(CostSummary.monthlyAmount(300, cycle: .weekly) == 1_300)
        #expect(CostSummary.monthlyAmount(3_000, cycle: .quarterly) == 1_000)
        #expect(CostSummary.monthlyAmount(6_000, cycle: .semiannual) == 1_000)
        #expect(CostSummary.yearlyAmount(Decimal(string: "9.99")!, cycle: .weekly) == Decimal(string: "519.48"))
    }

    @Test func totalsMixAllCyclesWithinCurrency() {
        let totals = CostSummary.totals(
            of: [
                TestSupport.subscription(amount: 300, cycle: .weekly),
                TestSupport.subscription(amount: 1_000, cycle: .monthly),
                TestSupport.subscription(amount: 3_000, cycle: .quarterly),
                TestSupport.subscription(amount: 6_000, cycle: .semiannual),
                TestSupport.subscription(amount: 12_000, cycle: .yearly),
                TestSupport.subscription(amount: 30, currency: .usd, cycle: .quarterly),
            ], asOf: today)
        #expect(
            totals == [
                CurrencyTotal(currencyCode: "JPY", yearly: 63_600),
                CurrencyTotal(currencyCode: "USD", yearly: 120),
            ])
        #expect(totals.map(\.monthly) == [5_300, 10])
    }

    @Test func totalsAreSeparatedByCurrency() {
        let totals = CostSummary.totals(
            of: [
                TestSupport.subscription(amount: 20, currency: .usd),
                TestSupport.subscription(amount: 2_480),
                TestSupport.subscription(amount: 12_000, cycle: .yearly),
            ], asOf: today)
        #expect(
            totals == [
                CurrencyTotal(currencyCode: "JPY", yearly: 41_760),
                CurrencyTotal(currencyCode: "USD", yearly: 240),
            ])
        #expect(totals.map(\.monthly) == [3_480, 20])
    }

    /// 終了日の当日までは0、翌日からは支払い中の契約として数える。
    @Test func trialIsExcludedUntilItEnds() {
        let subscriptions = [
            TestSupport.subscription(amount: 1_000),
            TestSupport.subscription(amount: 500, trialEndDate: today),
            TestSupport.subscription(amount: 20, currency: .usd, trialEndDate: today),
        ]
        let calendar = TestSupport.calendar
        #expect(
            CostSummary.totals(of: subscriptions, asOf: today, calendar: calendar) == [
                CurrencyTotal(currencyCode: "JPY", yearly: 12_000),
                CurrencyTotal(currencyCode: "USD", yearly: 0),
            ])
        #expect(
            CostSummary.totals(of: subscriptions, asOf: TestSupport.date(2026, 6, 11), calendar: calendar) == [
                CurrencyTotal(currencyCode: "JPY", yearly: 18_000),
                CurrencyTotal(currencyCode: "USD", yearly: 240),
            ])
    }

    @Test func noSubscriptionsHaveNoTotals() {
        #expect(CostSummary.totals(of: [], asOf: today).isEmpty)
    }

    /// 3か月ごとの100円は月33.33…円。1件ずつ丸めると 33 × 3 = 99 になる。
    @Test func doesNotRoundQuarterlyBeforeSumming() throws {
        let subscriptions = (0..<3).map { _ in TestSupport.subscription(amount: 100, cycle: .quarterly) }
        let total = try #require(CostSummary.totals(of: subscriptions, asOf: today).first)
        #expect(total.monthly == 100)
    }

    /// 1件ずつ丸めると 83 × 3 = 249 になる。合計してから丸めれば 250。
    @Test func roundsOnlyAfterSumming() throws {
        let subscriptions = (0..<3).map { _ in TestSupport.subscription(amount: 1_000, cycle: .yearly) }
        let total = try #require(CostSummary.totals(of: subscriptions, asOf: today).first)
        #expect(total.monthly == 250)
    }

    @Test func formatsWithCurrencyAndUnit() {
        let locale = Locale(identifier: "en_US")
        #expect(AmountFormat.string(3_480, currencyCode: "JPY", per: .monthly, locale: locale) == "¥3,480／月")
        #expect(AmountFormat.string(500, currencyCode: "JPY", per: .weekly, locale: locale) == "¥500／週")
        #expect(AmountFormat.string(3_000, currencyCode: "JPY", per: .quarterly, locale: locale) == "¥3,000／3か月")
        #expect(AmountFormat.string(6_000, currencyCode: "JPY", per: .semiannual, locale: locale) == "¥6,000／6か月")
        #expect(AmountFormat.string(20, currencyCode: "USD", per: .monthly, locale: locale) == "$20.00／月")
        #expect(AmountFormat.string(Decimal(string: "0.5")!, currencyCode: "JPY", locale: locale) == "¥1")
        #expect(AmountFormat.string(Decimal(string: "2.5")!, currencyCode: "JPY", locale: locale) == "¥3")
    }
}
