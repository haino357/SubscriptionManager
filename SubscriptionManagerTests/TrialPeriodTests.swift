import Foundation
import Testing

@testable import SubscriptionManager

struct TrialPeriodTests {
    private let calendar = TestSupport.calendar
    private let endDate = TestSupport.date(2026, 3, 1)

    private func remaining(asOf today: Date) -> Int? {
        TrialPeriod.remainingDays(until: endDate, asOf: today, calendar: calendar)
    }

    @Test func countsDaysUntilEndDate() {
        #expect(remaining(asOf: TestSupport.date(2026, 2, 26)) == 3)
        #expect(remaining(asOf: TestSupport.date(2026, 2, 28, hour: 23)) == 1)
    }

    @Test func endDateItselfIsStillFree() {
        #expect(remaining(asOf: TestSupport.date(2026, 3, 1)) == 0)
        #expect(remaining(asOf: TestSupport.date(2026, 3, 1, hour: 23)) == 0)
    }

    @Test func dayAfterEndDateIsNotTrial() {
        #expect(remaining(asOf: TestSupport.date(2026, 3, 2)) == nil)
    }

    @Test func noEndDateMeansNoTrial() {
        #expect(TrialPeriod.remainingDays(until: nil, asOf: endDate, calendar: calendar) == nil)
    }

    @Test func firstPaymentIsDayAfterTrial() {
        let monthEnd = TestSupport.date(2026, 2, 28, hour: 12)
        #expect(TrialPeriod.firstPaymentDate(after: monthEnd, calendar: calendar) == TestSupport.date(2026, 3, 1))
    }

    @Test func statusIsReadableWithoutColor() {
        #expect(TrialPeriod.statusText(remainingDays: 3) == "無料期間中・あと3日")
        #expect(TrialPeriod.statusText(remainingDays: 0) == "無料期間中・今日まで")
    }
}
