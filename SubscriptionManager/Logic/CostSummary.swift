import Foundation

/// 1つの通貨の合計。丸めていない値を持ち、丸めは表示するときだけ行う。
struct CurrencyTotal: Equatable, Identifiable {
    let currencyCode: String
    let yearly: Decimal

    var id: String { currencyCode }

    /// 契約ごとに12で割ると端数の誤差が積もるため、年額の合計から求める。
    var monthly: Decimal { yearly / 12 }
}

enum CostSummary {
    static func monthlyAmount(_ amount: Decimal, cycle: BillingCycle) -> Decimal {
        yearlyAmount(amount, cycle: cycle) / 12
    }

    static func yearlyAmount(_ amount: Decimal, cycle: BillingCycle) -> Decimal {
        amount * paymentsPerYear(cycle)
    }

    /// 1年に支払う回数。
    ///
    /// 週ごとは52回とする。実際は1年が52週と1〜2日なので53回払う年もあるが、
    /// 差は1年で1回分までで、年によって合計が変わらず、「週の金額 × 52」と手元で確かめられる。
    private static func paymentsPerYear(_ cycle: BillingCycle) -> Decimal {
        switch cycle {
        case .weekly: 52
        case .monthly: 12
        case .quarterly: 4
        case .semiannual: 2
        case .yearly: 1
        }
    }

    /// 通貨別の合計。円換算はしない。`Currency` の並び順で返す。
    ///
    /// 解約済みの契約は入れない。無料期間中の契約は、まだ払っていないので0として数える。
    /// その通貨の契約が無料期間中のものだけでも、合計が0だと分かるように行は残す。
    static func totals(
        of subscriptions: [Subscription],
        asOf today: Date,
        calendar: Calendar = .billing
    ) -> [CurrencyTotal] {
        var yearlyByCode: [String: Decimal] = [:]
        for subscription in Cancellation.active(subscriptions, asOf: today, calendar: calendar) {
            let isInTrial = subscription.trialRemainingDays(asOf: today, calendar: calendar) != nil
            yearlyByCode[subscription.currencyCode, default: 0] +=
                isInTrial ? 0 : yearlyAmount(subscription.amount, cycle: subscription.billingCycle)
        }

        let knownCodes = Currency.allCases.map(\.code)
        let otherCodes = yearlyByCode.keys.filter { !knownCodes.contains($0) }.sorted()
        return (knownCodes + otherCodes).compactMap { code in
            yearlyByCode[code].map { CurrencyTotal(currencyCode: code, yearly: $0) }
        }
    }
}
