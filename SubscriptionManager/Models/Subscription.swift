import Foundation
import SwiftData

/// 登録したサブスク。解約しても、記録として残せる。
///
/// 後から CloudKit 同期を足せるよう、全プロパティにデフォルト値を付け、
/// `@Attribute(.unique)` は使わない。
@Model
final class Subscription {
    var name: String = ""
    var amount: Decimal = Decimal.zero
    var currencyCode: String = "JPY"
    /// `BillingCycle` の rawValue。読み書きには `billingCycle` を使う。
    var billingCycleRawValue: String = "monthly"
    /// 登録した支払日。過ぎても書き換えず、次の支払日を計算する起点にする。
    /// 月末の契約が、2月を過ぎた後も31日に戻れるようにするため。
    var registeredPaymentDate: Date = Date.distantPast
    /// 無料期間の終了日（無料で使える最後の日）。無料期間がなければ `nil`。
    var trialEndDate: Date?
    /// 解約日。この日から解約済みとして扱う。解約していなければ `nil`。
    var canceledDate: Date?
    var createdAt: Date = Date.distantPast

    init(
        name: String,
        amount: Decimal,
        currencyCode: String = Currency.jpy.code,
        billingCycle: BillingCycle = .monthly,
        registeredPaymentDate: Date,
        trialEndDate: Date? = nil,
        canceledDate: Date? = nil,
        createdAt: Date = .now
    ) {
        self.name = name
        self.amount = amount
        self.currencyCode = currencyCode
        self.billingCycleRawValue = billingCycle.rawValue
        self.registeredPaymentDate = registeredPaymentDate
        self.trialEndDate = trialEndDate
        self.canceledDate = canceledDate
        self.createdAt = createdAt
    }

    var billingCycle: BillingCycle {
        get { BillingCycle(rawValue: billingCycleRawValue) ?? .monthly }
        set { billingCycleRawValue = newValue.rawValue }
    }

    /// `today` 以降で最初の支払日。
    func nextPaymentDate(asOf today: Date, calendar: Calendar = .billing) -> Date {
        PaymentSchedule.nextPaymentDate(
            registered: registeredPaymentDate,
            cycle: billingCycle,
            asOf: today,
            calendar: calendar
        )
    }

    /// 次に実際に払う日。解約日以降は払わないので、それまでに支払日が来なければ `nil`。
    func upcomingPaymentDate(asOf today: Date, calendar: Calendar = .billing) -> Date? {
        let date = nextPaymentDate(asOf: today, calendar: calendar)
        return Cancellation.isCanceled(on: canceledDate, asOf: date, calendar: calendar) ? nil : date
    }

    func isCanceled(asOf today: Date, calendar: Calendar = .billing) -> Bool {
        Cancellation.isCanceled(on: canceledDate, asOf: today, calendar: calendar)
    }

    /// 無料期間の残り日数。終了日の当日は0。無料期間中でなければ `nil`。
    func trialRemainingDays(asOf today: Date, calendar: Calendar = .billing) -> Int? {
        TrialPeriod.remainingDays(until: trialEndDate, asOf: today, calendar: calendar)
    }
}
