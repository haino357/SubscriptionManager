import Foundation
import Testing

@testable import SubscriptionManager

struct SubscriptionDraftTests {
    private let calendar = TestSupport.calendar
    private let locale = TestSupport.locale

    private func draft(name: String = "サンプル", amount: String = "980") -> SubscriptionDraft {
        var draft = SubscriptionDraft(today: TestSupport.date(2026, 1, 1))
        draft.name = name
        draft.amountText = amount
        return draft
    }

    @Test(arguments: ["", "  ", "　", "\n"])
    func emptyNameCannotBeSaved(name: String) {
        #expect(!draft(name: name).canSave(locale: locale))
        #expect(draft(name: name).makeSubscription(calendar: calendar, locale: locale) == nil)
    }

    @Test(arguments: ["", "-1", "-0.01", "abc", "12abc", "1,2", "1.2.3", "¥980"])
    func invalidAmountCannotBeSaved(amount: String) {
        #expect(!draft(amount: amount).canSave(locale: locale))
    }

    @Test(arguments: [
        ("0", "0"), ("980", "980"), ("9.99", "9.99"), ("1,480", "1480"), ("１２８０", "1280"), (" 500 ", "500"),
    ])
    func validAmountIsParsed(text: String, expected: String) {
        #expect(draft(amount: text).validAmount(locale: locale) == Decimal(string: expected))
    }

    /// 小数点が「,」の地域で「9.99」を 999 と読まない。
    @Test func respectsDecimalSeparatorOfLocale() {
        let german = Locale(identifier: "de_DE")
        #expect(AmountFormat.parse("9,99", locale: german) == Decimal(string: "9.99"))
        #expect(AmountFormat.parse("9.99", locale: german) == nil)
        #expect(AmountFormat.inputText(Decimal(string: "9.99")!, locale: german) == "9,99")
    }

    @Test func createsSubscriptionFromInput() throws {
        var draft = draft(name: " 動画 ", amount: "9.99")
        draft.currencyCode = "USD"
        draft.billingCycle = .yearly
        draft.paymentDate = TestSupport.date(2026, 4, 5, hour: 15)

        let subscription = try #require(draft.makeSubscription(calendar: calendar, locale: locale))
        #expect(subscription.name == "動画")
        #expect(subscription.amount == Decimal(string: "9.99"))
        #expect(subscription.currencyCode == "USD")
        #expect(subscription.billingCycle == .yearly)
        #expect(subscription.registeredPaymentDate == TestSupport.date(2026, 4, 5))
    }

    /// 2月に名前だけ直しても、31日払いの契約が28日払いに変わらない。
    @Test func editingOtherFieldsKeepsMonthEnd() {
        let subscription = TestSupport.subscription(date: TestSupport.date(2026, 1, 31))
        let february = TestSupport.date(2026, 2, 10)
        var draft = SubscriptionDraft(subscription, today: february, calendar: calendar, locale: locale)
        #expect(draft.paymentDate == TestSupport.date(2026, 2, 28))

        draft.name = "新しい名前"
        draft.apply(to: subscription, calendar: calendar, locale: locale)
        #expect(subscription.name == "新しい名前")
        #expect(subscription.registeredPaymentDate == TestSupport.date(2026, 1, 31))
    }

    @Test func editingDateOrCycleUsesDisplayedDate() {
        let february = TestSupport.date(2026, 2, 10)

        let dateChanged = TestSupport.subscription(date: TestSupport.date(2026, 1, 31))
        var draft = SubscriptionDraft(dateChanged, today: february, calendar: calendar, locale: locale)
        draft.paymentDate = TestSupport.date(2026, 2, 15, hour: 9)
        draft.apply(to: dateChanged, calendar: calendar, locale: locale)
        #expect(dateChanged.registeredPaymentDate == TestSupport.date(2026, 2, 15))

        let cycleChanged = TestSupport.subscription(date: TestSupport.date(2026, 1, 31))
        draft = SubscriptionDraft(cycleChanged, today: february, calendar: calendar, locale: locale)
        draft.billingCycle = .yearly
        draft.apply(to: cycleChanged, calendar: calendar, locale: locale)
        #expect(cycleChanged.nextPaymentDate(asOf: february, calendar: calendar) == TestSupport.date(2026, 2, 28))
    }

    @Test func invalidEditChangesNothing() {
        let subscription = TestSupport.subscription("元の名前", amount: 500)
        var draft = SubscriptionDraft(subscription, today: .now, calendar: calendar, locale: locale)
        draft.name = "変更後"
        draft.amountText = "-1"
        draft.apply(to: subscription, calendar: calendar, locale: locale)
        #expect(subscription.name == "元の名前")
        #expect(subscription.amount == 500)
    }

    // MARK: - 無料期間

    @Test func newSubscriptionHasNoTrialByDefault() throws {
        let subscription = try #require(draft().makeSubscription(calendar: calendar, locale: locale))
        #expect(subscription.trialEndDate == nil)
    }

    /// 支払日は終了日の翌日になり、終了日を変えると一緒に動く。
    @Test func paymentDateFollowsTrialEnd() throws {
        var draft = draft()
        draft.setTrial(true, calendar: calendar)
        #expect(draft.trialEndDate == TestSupport.date(2026, 1, 31))
        #expect(draft.paymentDate == TestSupport.date(2026, 2, 1))
        draft.setTrialEndDate(TestSupport.date(2026, 1, 14, hour: 9), calendar: calendar)
        #expect(draft.paymentDate == TestSupport.date(2026, 1, 15))

        let subscription = try #require(draft.makeSubscription(calendar: calendar, locale: locale))
        #expect(subscription.trialEndDate == TestSupport.date(2026, 1, 14))
        #expect(subscription.registeredPaymentDate == TestSupport.date(2026, 1, 15))
    }

    @Test func chosenPaymentDateIsKeptWhileAfterTrial() {
        var draft = draft()
        draft.setTrial(true, calendar: calendar)
        draft.paymentDate = TestSupport.date(2026, 3, 1)
        draft.setTrialEndDate(TestSupport.date(2026, 2, 10), calendar: calendar)
        #expect(draft.paymentDate == TestSupport.date(2026, 3, 1))
        draft.setTrialEndDate(TestSupport.date(2026, 3, 5), calendar: calendar)
        #expect(draft.paymentDate == TestSupport.date(2026, 3, 6))
    }

    @Test func paymentBeforeTrialEndCannotBeSaved() {
        var draft = draft()
        draft.setTrial(true, calendar: calendar)
        draft.setTrialEndDate(TestSupport.date(2026, 1, 14), calendar: calendar)
        draft.paymentDate = TestSupport.date(2026, 1, 13, hour: 23)
        #expect(!draft.canSave(calendar: calendar, locale: locale))
        draft.paymentDate = TestSupport.date(2026, 1, 14)
        #expect(draft.canSave(calendar: calendar, locale: locale))
    }

    @Test func trialSurvivesEditingOtherFields() {
        let trialEnd = TestSupport.date(2026, 2, 10)
        let subscription = TestSupport.subscription(date: TestSupport.date(2026, 2, 11), trialEndDate: trialEnd)
        var draft = SubscriptionDraft(
            subscription, today: TestSupport.date(2026, 2, 1), calendar: calendar, locale: locale)
        #expect(draft.hasTrial)
        #expect(draft.trialEndDate == trialEnd)
        draft.name = "新しい名前"
        draft.apply(to: subscription, calendar: calendar, locale: locale)
        #expect(subscription.trialEndDate == trialEnd)
        #expect(subscription.registeredPaymentDate == TestSupport.date(2026, 2, 11))

        draft.setTrial(false, calendar: calendar)
        draft.apply(to: subscription, calendar: calendar, locale: locale)
        #expect(subscription.trialEndDate == nil)
        #expect(subscription.registeredPaymentDate == TestSupport.date(2026, 2, 11))
    }

    /// 無料期間を間違えて入れてから取り消しても、31日払いが変わらない。
    @Test func cancelingTrialRestoresPaymentDate() {
        let subscription = TestSupport.subscription(date: TestSupport.date(2026, 1, 31))
        var draft = SubscriptionDraft(
            subscription, today: TestSupport.date(2026, 2, 10), calendar: calendar, locale: locale)
        draft.setTrial(true, calendar: calendar)
        #expect(draft.paymentDate == TestSupport.date(2026, 3, 10))
        draft.setTrialEndDate(TestSupport.date(2026, 4, 1), calendar: calendar)
        draft.setTrial(false, calendar: calendar)
        #expect(draft.paymentDate == TestSupport.date(2026, 2, 28))
        draft.apply(to: subscription, calendar: calendar, locale: locale)
        #expect(subscription.registeredPaymentDate == TestSupport.date(2026, 1, 31))
        #expect(subscription.trialEndDate == nil)
    }

    // MARK: - 解約

    @Test func cancellationIsSavedAndCleared() {
        let subscription = TestSupport.subscription(date: TestSupport.date(2026, 1, 31))
        let today = TestSupport.date(2026, 2, 10, hour: 15)
        var draft = SubscriptionDraft(subscription, today: today, calendar: calendar, locale: locale)
        #expect(!draft.hasCanceledDate)
        draft.hasCanceledDate = true
        draft.apply(to: subscription, calendar: calendar, locale: locale)
        #expect(subscription.canceledDate == TestSupport.date(2026, 2, 10))
        #expect(subscription.registeredPaymentDate == TestSupport.date(2026, 1, 31))

        draft = SubscriptionDraft(subscription, today: today, calendar: calendar, locale: locale)
        #expect(draft.hasCanceledDate)
        draft.name = "新しい名前"
        draft.apply(to: subscription, calendar: calendar, locale: locale)
        #expect(subscription.canceledDate == TestSupport.date(2026, 2, 10))

        draft.hasCanceledDate = false
        draft.apply(to: subscription, calendar: calendar, locale: locale)
        #expect(subscription.canceledDate == nil)
    }
}
