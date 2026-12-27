import Foundation
import Testing

@testable import SubscriptionManager

struct NotificationPlanTests {
    private func date(_ year: Int, _ month: Int, _ day: Int, hour: Int = 0) -> Date {
        TestSupport.date(year, month, day, hour: hour)
    }

    private func plan(
        _ subscriptions: [Subscription],
        daysBefore: Int = 3,
        now: Date
    ) -> [PlannedNotification] {
        NotificationPlan.make(
            for: subscriptions,
            daysBefore: daysBefore,
            now: now,
            calendar: TestSupport.calendar,
            locale: TestSupport.locale
        )
    }

    @Test func notifiesInTheMorningBeforePayment() throws {
        let subscription = TestSupport.subscription("動画", amount: 1_490, date: date(2026, 3, 10))
        let first = try #require(plan([subscription], now: date(2026, 3, 1)).first)
        #expect(first.date == date(2026, 3, 7, hour: 9))
        #expect(first.title == "動画")
        #expect(first.body.contains("3月10日"))
        #expect(first.body.contains("1,490"))
    }

    /// 月末払いは、短い月のあとも31日に戻る。
    @Test func monthEndIsCountedFromRegisteredDate() {
        let subscription = TestSupport.subscription(date: date(2026, 1, 31))
        let dates = plan([subscription], daysBefore: 1, now: date(2026, 2, 1)).prefix(3).map(\.date)
        #expect(dates == [date(2026, 2, 27, hour: 9), date(2026, 3, 30, hour: 9), date(2026, 4, 29, hour: 9)])
    }

    @Test func yearlyIsPlannedForYearsAhead() {
        let subscription = TestSupport.subscription(cycle: .yearly, date: date(2026, 3, 2))
        let planned = plan([subscription], daysBefore: 7, now: date(2026, 3, 3))
        #expect(planned.count == NotificationPlan.paymentsPerSubscription)
        #expect(planned.first?.date == date(2027, 2, 23, hour: 9))
    }

    /// 知らせる日時を過ぎていたら、その回は飛ばして次の支払日から知らせる。
    @Test func pastNotificationIsSkipped() {
        let subscription = TestSupport.subscription(date: date(2026, 3, 10))
        func first(_ now: Date) -> Date? { plan([subscription], now: now).first?.date }
        #expect(first(date(2026, 3, 7, hour: 8)) == date(2026, 3, 7, hour: 9))
        #expect(first(date(2026, 3, 7, hour: 9)) == date(2026, 4, 7, hour: 9))
        #expect(first(date(2026, 3, 9)) == date(2026, 4, 7, hour: 9))
    }

    /// 上限を超えるときは、契約に関係なく近いものから残す。
    @Test func keepsNearestWithinLimit() {
        let monthly = (1...9).map { TestSupport.subscription("月額\($0)", date: date(2026, 3, 10 + $0)) }
        let yearly = TestSupport.subscription("年額", cycle: .yearly, date: date(2026, 3, 20))
        let planned = plan(monthly + [yearly], now: date(2026, 3, 1))
        #expect(planned.count == NotificationPlan.maximumCount)
        #expect(planned.map(\.date) == planned.map(\.date).sorted())
        #expect(planned.filter { $0.title == "年額" }.map(\.date) == [date(2026, 3, 17, hour: 9)])
        #expect(Set(planned.map(\.title)).count == 10)
    }

    @Test func canceledIsNotNotified() {
        let now = date(2026, 3, 1)
        let canceled = TestSupport.subscription(date: date(2026, 3, 10), canceledDate: now)
        #expect(plan([canceled], now: now).isEmpty)

        let scheduled = TestSupport.subscription(date: date(2026, 3, 10), canceledDate: date(2026, 4, 10))
        #expect(plan([scheduled], now: now).map(\.date) == [date(2026, 3, 7, hour: 9)])
    }

    @Test func trialEndIsNotifiedBeforeFirstPayment() throws {
        let subscription = TestSupport.subscription(date: date(2026, 3, 11), trialEndDate: date(2026, 3, 10))
        let planned = plan([subscription], now: date(2026, 3, 1))
        #expect(planned.prefix(2).map(\.date) == [date(2026, 3, 7, hour: 9), date(2026, 3, 8, hour: 9)])
        let first = try #require(planned.first)
        #expect(first.body.contains("無料期間"))
        #expect(first.body.contains("3月10日"))

        // 解約日を入れたら、もう決めているので知らせない。
        subscription.canceledDate = date(2026, 3, 10)
        #expect(plan([subscription], now: date(2026, 3, 1)).isEmpty)
    }
}
