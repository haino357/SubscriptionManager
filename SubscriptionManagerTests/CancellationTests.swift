import Foundation
import Testing

@testable import SubscriptionManager

struct CancellationTests {
    private let calendar = TestSupport.calendar
    private let canceledDate = TestSupport.date(2026, 3, 10)

    private func isCanceled(asOf today: Date) -> Bool {
        Cancellation.isCanceled(on: canceledDate, asOf: today, calendar: calendar)
    }

    @Test func isActiveUntilDayBefore() {
        #expect(!isCanceled(asOf: TestSupport.date(2026, 3, 9, hour: 23)))
    }

    @Test func isCanceledFromCanceledDate() {
        #expect(isCanceled(asOf: TestSupport.date(2026, 3, 10)))
        #expect(isCanceled(asOf: TestSupport.date(2026, 3, 11)))
    }

    @Test func noDateMeansActive() {
        #expect(!Cancellation.isCanceled(on: nil, asOf: canceledDate, calendar: calendar))
    }

    /// 解約すると合計と支払予定から外れ、契約中に戻すとまた入る。
    @Test func canceledIsExcludedUntilReactivated() {
        let kept = TestSupport.subscription("残す", amount: 1_000)
        let canceled = TestSupport.subscription("解約", amount: 500, canceledDate: canceledDate)
        let onlyUSD = TestSupport.subscription("ドル", amount: 20, currency: .usd, canceledDate: canceledDate)
        let all = [kept, canceled, onlyUSD]
        let today = TestSupport.date(2026, 3, 10)

        func totals() -> [CurrencyTotal] { CostSummary.totals(of: all, asOf: today, calendar: calendar) }
        func active() -> [String] { PaymentSchedule.sorted(all, asOf: today, calendar: calendar).map(\.name) }
        #expect(totals() == [CurrencyTotal(currencyCode: "JPY", yearly: 12_000)])
        #expect(active() == ["残す"])

        canceled.canceledDate = nil
        #expect(totals() == [CurrencyTotal(currencyCode: "JPY", yearly: 18_000)])
        #expect(Set(active()) == ["残す", "解約"])
    }

    @Test func canceledIsSortedByNewestDate() {
        let subscriptions = [
            TestSupport.subscription("古い", canceledDate: TestSupport.date(2026, 1, 5)),
            TestSupport.subscription("B", canceledDate: canceledDate),
            TestSupport.subscription("契約中"),
            TestSupport.subscription("予定", canceledDate: TestSupport.date(2026, 4, 1)),
            TestSupport.subscription("A", canceledDate: canceledDate),
        ]
        let result = Cancellation.canceled(subscriptions, asOf: TestSupport.date(2026, 3, 20), calendar: calendar)
        #expect(result.map(\.name) == ["A", "B", "古い"])
    }

    /// 解約日以降の支払日は、実際には払わないので出さない。
    @Test func upcomingPaymentStopsAtCanceledDate() {
        let today = TestSupport.date(2026, 3, 1)
        let paymentDate = TestSupport.date(2026, 3, 10)
        func upcoming(canceledDate: Date?) -> Date? {
            TestSupport.subscription(date: paymentDate, canceledDate: canceledDate)
                .upcomingPaymentDate(asOf: today, calendar: calendar)
        }
        #expect(upcoming(canceledDate: nil) == paymentDate)
        #expect(upcoming(canceledDate: TestSupport.date(2026, 3, 11)) == paymentDate)
        #expect(upcoming(canceledDate: paymentDate) == nil)
        #expect(upcoming(canceledDate: today) == nil)
    }
}
