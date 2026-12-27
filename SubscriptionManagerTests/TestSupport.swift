import Foundation

@testable import SubscriptionManager

enum TestSupport {
    /// 実行する端末の設定で結果が変わらないよう、暦と時間帯を固定する。
    static let calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Asia/Tokyo")!
        return calendar
    }()

    static let locale = Locale(identifier: "ja_JP")

    static func date(_ year: Int, _ month: Int, _ day: Int, hour: Int = 0) -> Date {
        calendar.date(from: DateComponents(year: year, month: month, day: day, hour: hour))!
    }

    static func subscription(
        _ name: String = "サンプル",
        amount: Decimal = 1_000,
        currency: Currency = .jpy,
        cycle: BillingCycle = .monthly,
        date: Date = date(2026, 1, 1),
        trialEndDate: Date? = nil,
        canceledDate: Date? = nil,
        createdAt: Date = date(2026, 1, 1)
    ) -> Subscription {
        Subscription(
            name: name,
            amount: amount,
            currencyCode: currency.code,
            billingCycle: cycle,
            registeredPaymentDate: date,
            trialEndDate: trialEndDate,
            canceledDate: canceledDate,
            createdAt: createdAt
        )
    }
}
