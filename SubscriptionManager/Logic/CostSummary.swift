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
        switch cycle {
        case .monthly: amount
        case .yearly: amount / 12
        }
    }

    static func yearlyAmount(_ amount: Decimal, cycle: BillingCycle) -> Decimal {
        switch cycle {
        case .monthly: amount * 12
        case .yearly: amount
        }
    }

    /// 通貨別の合計。円換算はしない。`Currency` の並び順で返す。
    static func totals(of subscriptions: [Subscription]) -> [CurrencyTotal] {
        var yearlyByCode: [String: Decimal] = [:]
        for subscription in subscriptions {
            yearlyByCode[subscription.currencyCode, default: 0] += yearlyAmount(
                subscription.amount,
                cycle: subscription.billingCycle
            )
        }

        let knownCodes = Currency.allCases.map(\.code)
        let otherCodes = yearlyByCode.keys.filter { !knownCodes.contains($0) }.sorted()
        return (knownCodes + otherCodes).compactMap { code in
            yearlyByCode[code].map { CurrencyTotal(currencyCode: code, yearly: $0) }
        }
    }
}
