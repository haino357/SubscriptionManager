import Foundation

/// 登録・編集フォームの入力内容。保存するまで契約には反映しない。
struct SubscriptionDraft {
    var name = ""
    var amountText = ""
    var currencyCode = Currency.jpy.code
    var billingCycle = BillingCycle.monthly
    var paymentDate: Date

    /// 編集を始めたときの周期と支払日。新規登録では `nil`。
    private var initialSchedule: (cycle: BillingCycle, date: Date)?

    /// 新規登録。
    init(today: Date) {
        paymentDate = today
    }

    /// 既存の契約の編集。支払日には、登録した日ではなく次回支払日を出す。
    init(_ subscription: Subscription, today: Date, calendar: Calendar = .billing, locale: Locale = .current) {
        name = subscription.name
        amountText = AmountFormat.inputText(subscription.amount, locale: locale)
        currencyCode = subscription.currencyCode
        billingCycle = subscription.billingCycle
        paymentDate = subscription.nextPaymentDate(asOf: today, calendar: calendar)
        initialSchedule = (billingCycle, paymentDate)
    }

    var trimmedName: String {
        name.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    /// 保存できる金額。数値でない、または0未満なら `nil`。
    func validAmount(locale: Locale = .current) -> Decimal? {
        guard let amount = AmountFormat.parse(amountText, locale: locale), amount >= 0 else { return nil }
        return amount
    }

    func canSave(locale: Locale = .current) -> Bool {
        !trimmedName.isEmpty && validAmount(locale: locale) != nil
    }

    /// 入力内容から新しい契約を作る。保存できない内容なら `nil`。
    func makeSubscription(calendar: Calendar = .billing, locale: Locale = .current) -> Subscription? {
        guard canSave(locale: locale), let amount = validAmount(locale: locale) else { return nil }
        return Subscription(
            name: trimmedName,
            amount: amount,
            currencyCode: currencyCode,
            billingCycle: billingCycle,
            registeredPaymentDate: calendar.startOfDay(for: paymentDate)
        )
    }

    /// 入力内容を契約に反映する。保存できない内容なら何もしない。
    func apply(to subscription: Subscription, calendar: Calendar = .billing, locale: Locale = .current) {
        guard canSave(locale: locale), let amount = validAmount(locale: locale) else { return }
        subscription.name = trimmedName
        subscription.amount = amount
        subscription.currencyCode = currencyCode
        subscription.billingCycle = billingCycle

        // 名前や金額だけの編集で起点を2月28日などに置き換えると、31日払いに戻れなくなる。
        let isScheduleUnchanged =
            initialSchedule.map {
                $0.cycle == billingCycle && calendar.isDate($0.date, inSameDayAs: paymentDate)
            } ?? false
        if !isScheduleUnchanged {
            subscription.registeredPaymentDate = calendar.startOfDay(for: paymentDate)
        }
    }
}
