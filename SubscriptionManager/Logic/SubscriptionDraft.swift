import Foundation

/// 登録・編集フォームの入力内容。保存するまで契約には反映しない。
struct SubscriptionDraft {
    var name = ""
    var amountText = ""
    var currencyCode = Currency.jpy.code
    var billingCycle = BillingCycle.monthly
    var paymentDate: Date

    /// 無料期間があるか。変えるときは `setTrial` を使う。
    private(set) var hasTrial = false
    /// 無料期間の終了日。`hasTrial` が `false` の間は使わない。変えるときは `setTrialEndDate` を使う。
    private(set) var trialEndDate: Date

    /// 解約日を入れるか。
    var hasCanceledDate = false
    /// 解約日。`hasCanceledDate` が `false` の間は使わない。
    var canceledDate: Date

    /// 無料期間に合わせて動かす前の支払日。無料期間を取り消したときに戻す。
    private var paymentDateBeforeTrial: Date?

    /// 編集を始めたときの周期と支払日。新規登録では `nil`。
    private var initialSchedule: (cycle: BillingCycle, date: Date)?

    /// 新規登録。
    init(today: Date, calendar: Calendar = .billing) {
        paymentDate = today
        trialEndDate = Self.defaultTrialEndDate(today: today, calendar: calendar)
        canceledDate = today
    }

    /// 既存の契約の編集。支払日には、登録した日ではなく次回支払日を出す。
    init(_ subscription: Subscription, today: Date, calendar: Calendar = .billing, locale: Locale = .current) {
        name = subscription.name
        amountText = AmountFormat.inputText(subscription.amount, locale: locale)
        currencyCode = subscription.currencyCode
        billingCycle = subscription.billingCycle
        paymentDate = subscription.nextPaymentDate(asOf: today, calendar: calendar)
        hasTrial = subscription.trialEndDate != nil
        trialEndDate = subscription.trialEndDate ?? Self.defaultTrialEndDate(today: today, calendar: calendar)
        hasCanceledDate = subscription.canceledDate != nil
        canceledDate = subscription.canceledDate ?? today
        initialSchedule = (billingCycle, paymentDate)
    }

    /// 終了日の初期値。今日始めた1か月の無料期間に合わせ、最初の支払日がちょうど1か月後になる日にする。
    private static func defaultTrialEndDate(today: Date, calendar: Calendar) -> Date {
        calendar.date(byAdding: DateComponents(month: 1, day: -1), to: today) ?? today
    }

    /// 無料期間の有無を切り替える。取り消したら、動かした支払日を元に戻す。
    mutating func setTrial(_ isOn: Bool, calendar: Calendar = .billing) {
        guard isOn != hasTrial else { return }
        hasTrial = isOn
        if isOn {
            if isPaymentBeforeTrialEnd(calendar: calendar) { movePaymentDateAfterTrial(calendar: calendar) }
        } else {
            if let paymentDateBeforeTrial, isPaymentRightAfterTrial(calendar: calendar) {
                paymentDate = paymentDateBeforeTrial
            }
            paymentDateBeforeTrial = nil
        }
    }

    /// 無料期間の終了日を変える。支払日が終了日の翌日のままなら、一緒に動かす。
    /// 自分で選んだ支払日は、終了日より前になるときだけ動かす。
    mutating func setTrialEndDate(_ date: Date, calendar: Calendar = .billing) {
        let wasRightAfterTrial = isPaymentRightAfterTrial(calendar: calendar)
        trialEndDate = date
        if wasRightAfterTrial || isPaymentBeforeTrialEnd(calendar: calendar) {
            movePaymentDateAfterTrial(calendar: calendar)
        }
    }

    /// 支払日が無料期間の終了日より前になっているか。この内容では保存できない。
    func isPaymentBeforeTrialEnd(calendar: Calendar = .billing) -> Bool {
        hasTrial && calendar.startOfDay(for: paymentDate) < calendar.startOfDay(for: trialEndDate)
    }

    private func isPaymentRightAfterTrial(calendar: Calendar) -> Bool {
        calendar.isDate(
            paymentDate,
            inSameDayAs: TrialPeriod.firstPaymentDate(after: trialEndDate, calendar: calendar)
        )
    }

    private mutating func movePaymentDateAfterTrial(calendar: Calendar) {
        if paymentDateBeforeTrial == nil { paymentDateBeforeTrial = paymentDate }
        paymentDate = TrialPeriod.firstPaymentDate(after: trialEndDate, calendar: calendar)
    }

    /// 保存する無料期間の終了日。無料期間がなければ `nil`。
    private func savedTrialEndDate(calendar: Calendar) -> Date? {
        hasTrial ? calendar.startOfDay(for: trialEndDate) : nil
    }

    /// 保存する解約日。解約していなければ `nil`。
    private func savedCanceledDate(calendar: Calendar) -> Date? {
        hasCanceledDate ? calendar.startOfDay(for: canceledDate) : nil
    }

    var trimmedName: String {
        name.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    /// 保存できる金額。数値でない、または0未満なら `nil`。
    func validAmount(locale: Locale = .current) -> Decimal? {
        guard let amount = AmountFormat.parse(amountText, locale: locale), amount >= 0 else { return nil }
        return amount
    }

    func canSave(calendar: Calendar = .billing, locale: Locale = .current) -> Bool {
        !trimmedName.isEmpty && validAmount(locale: locale) != nil && !isPaymentBeforeTrialEnd(calendar: calendar)
    }

    /// 入力内容から新しい契約を作る。保存できない内容なら `nil`。
    func makeSubscription(calendar: Calendar = .billing, locale: Locale = .current) -> Subscription? {
        guard canSave(calendar: calendar, locale: locale), let amount = validAmount(locale: locale) else { return nil }
        return Subscription(
            name: trimmedName,
            amount: amount,
            currencyCode: currencyCode,
            billingCycle: billingCycle,
            registeredPaymentDate: calendar.startOfDay(for: paymentDate),
            trialEndDate: savedTrialEndDate(calendar: calendar),
            canceledDate: savedCanceledDate(calendar: calendar)
        )
    }

    /// 入力内容を契約に反映する。保存できない内容なら何もしない。
    func apply(to subscription: Subscription, calendar: Calendar = .billing, locale: Locale = .current) {
        guard canSave(calendar: calendar, locale: locale), let amount = validAmount(locale: locale) else { return }
        subscription.name = trimmedName
        subscription.amount = amount
        subscription.currencyCode = currencyCode
        subscription.billingCycle = billingCycle
        subscription.trialEndDate = savedTrialEndDate(calendar: calendar)
        subscription.canceledDate = savedCanceledDate(calendar: calendar)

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
