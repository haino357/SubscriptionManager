import Foundation
import Testing

@testable import SubscriptionManager

struct PaymentScheduleTests {
    private func next(_ registered: Date, _ cycle: BillingCycle, asOf today: Date) -> Date {
        PaymentSchedule.nextPaymentDate(
            registered: registered,
            cycle: cycle,
            asOf: today,
            calendar: TestSupport.calendar
        )
    }

    private func date(_ year: Int, _ month: Int, _ day: Int, hour: Int = 0) -> Date {
        TestSupport.date(year, month, day, hour: hour)
    }

    @Test func futureDateIsKept() {
        #expect(next(date(2026, 3, 10), .monthly, asOf: date(2026, 1, 5)) == date(2026, 3, 10))
    }

    @Test func paymentDayItselfIsNotSkipped() {
        #expect(next(date(2026, 3, 10), .monthly, asOf: date(2026, 3, 10, hour: 23)) == date(2026, 3, 10))
        #expect(next(date(2026, 3, 10), .monthly, asOf: date(2026, 4, 10, hour: 23)) == date(2026, 4, 10))
    }

    @Test func movesToNextMonthOnTheDayAfter() {
        #expect(next(date(2026, 3, 10), .monthly, asOf: date(2026, 3, 11)) == date(2026, 4, 10))
        #expect(next(date(2026, 12, 10), .monthly, asOf: date(2026, 12, 11)) == date(2027, 1, 10))
    }

    @Test func monthEndReturnsTo31AfterFebruary() {
        let registered = date(2026, 1, 31)
        #expect(next(registered, .monthly, asOf: date(2026, 2, 1)) == date(2026, 2, 28))
        #expect(next(registered, .monthly, asOf: date(2026, 2, 28)) == date(2026, 2, 28))
        #expect(next(registered, .monthly, asOf: date(2026, 3, 1)) == date(2026, 3, 31))
        #expect(next(registered, .monthly, asOf: date(2026, 4, 1)) == date(2026, 4, 30))
    }

    @Test func monthEndUsesFebruary29InLeapYear() {
        #expect(next(date(2028, 1, 31), .monthly, asOf: date(2028, 2, 1)) == date(2028, 2, 29))
    }

    @Test func yearlyMovesByYear() {
        #expect(next(date(2026, 5, 20), .yearly, asOf: date(2026, 5, 21)) == date(2027, 5, 20))
        #expect(next(date(2020, 5, 20), .yearly, asOf: date(2026, 1, 1)) == date(2026, 5, 20))
    }

    @Test func yearlyFromLeapDayReturnsTo29InLeapYear() {
        let registered = date(2024, 2, 29)
        #expect(next(registered, .yearly, asOf: date(2024, 3, 1)) == date(2025, 2, 28))
        #expect(next(registered, .yearly, asOf: date(2025, 2, 28)) == date(2025, 2, 28))
        #expect(next(registered, .yearly, asOf: date(2027, 3, 1)) == date(2028, 2, 29))
    }

    @Test func quarterlyMonthEndReturnsTo31AfterShortMonth() {
        let registered = date(2026, 1, 31)
        #expect(next(registered, .quarterly, asOf: date(2026, 2, 1)) == date(2026, 4, 30))
        #expect(next(registered, .quarterly, asOf: date(2026, 4, 30)) == date(2026, 4, 30))
        #expect(next(registered, .quarterly, asOf: date(2026, 5, 1)) == date(2026, 7, 31))
        #expect(next(registered, .quarterly, asOf: date(2026, 11, 1)) == date(2027, 1, 31))
    }

    @Test func quarterlyUsesFebruary29InLeapYear() {
        #expect(next(date(2026, 11, 30), .quarterly, asOf: date(2026, 12, 1)) == date(2027, 2, 28))
        #expect(next(date(2027, 11, 30), .quarterly, asOf: date(2027, 12, 1)) == date(2028, 2, 29))
        #expect(next(date(2027, 11, 30), .quarterly, asOf: date(2028, 3, 1)) == date(2028, 5, 30))
    }

    @Test func semiannualReturnsTo31AfterFebruary() {
        let registered = date(2027, 8, 31)
        #expect(next(registered, .semiannual, asOf: date(2027, 9, 1)) == date(2028, 2, 29))
        #expect(next(registered, .semiannual, asOf: date(2028, 3, 1)) == date(2028, 8, 31))
        #expect(next(registered, .semiannual, asOf: date(2028, 9, 1)) == date(2029, 2, 28))
    }

    @Test func weeklyKeepsWeekdayAcrossYears() {
        let registered = date(2026, 12, 24)
        #expect(next(registered, .weekly, asOf: date(2026, 12, 25)) == date(2026, 12, 31))
        #expect(next(registered, .weekly, asOf: date(2026, 12, 31, hour: 23)) == date(2026, 12, 31))
        #expect(next(registered, .weekly, asOf: date(2027, 1, 1)) == date(2027, 1, 7))
        #expect(next(registered, .weekly, asOf: date(2028, 2, 29)) == date(2028, 3, 2))
    }

    /// 1日ずつ調べて、登録日から数えた支払日のうち今日以降で最初のものと常に一致することを確かめる。
    @Test(arguments: BillingCycle.allCases, [28, 29, 30, 31])
    func matchesBruteForce(cycle: BillingCycle, day: Int) throws {
        let calendar = TestSupport.calendar
        let registered = date(2027, 12, day)
        let interval = cycle.interval
        let candidates = try (0...150).map {
            try #require(calendar.date(byAdding: interval.component, value: $0 * interval.count, to: registered))
        }
        for offset in 0..<1_000 {
            let today = try #require(calendar.date(byAdding: .day, value: offset, to: registered))
            #expect(next(registered, cycle, asOf: today) == candidates.first { $0 >= today })
        }
    }

    @Test func sortsByNextPaymentDateNotRegisteredDate() {
        let subscriptions = [
            TestSupport.subscription("B", date: date(2026, 6, 20)),
            TestSupport.subscription("古い登録", date: date(2025, 1, 25)),
            TestSupport.subscription("A", date: date(2026, 6, 20)),
            TestSupport.subscription("年額", cycle: .yearly, date: date(2025, 6, 12)),
        ]
        let sorted = PaymentSchedule.sorted(
            subscriptions,
            asOf: date(2026, 6, 10),
            calendar: TestSupport.calendar
        )
        #expect(sorted.map(\.name) == ["年額", "A", "B", "古い登録"])
    }
}
