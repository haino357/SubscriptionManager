import SwiftUI

/// 1つの通貨の月額・年額の合計。
struct CurrencyTotalRow: View {
    let total: CurrencyTotal

    var body: some View {
        HStack(alignment: .firstTextBaseline) {
            Text(AmountFormat.string(total.monthly, currencyCode: total.currencyCode, per: .monthly))
                .font(.title2.bold())
            Spacer()
            Text(AmountFormat.string(total.yearly, currencyCode: total.currencyCode, per: .yearly))
                .foregroundStyle(.secondary)
        }
        .monospacedDigit()
        .accessibilityElement(children: .combine)
    }
}

/// 一覧に出す1件の契約。解約済みなら、支払日の代わりに解約日を出す。
struct SubscriptionRow: View {
    let subscription: Subscription
    let today: Date

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(subscription.name)
                if !isCanceled, let remainingDays = subscription.trialRemainingDays(asOf: today) {
                    // Label を使うと、行の区切り線が文字の位置に合わせてずれる。
                    HStack(spacing: 4) {
                        Image(systemName: "gift")
                            .accessibilityHidden(true)
                        Text(TrialPeriod.statusText(remainingDays: remainingDays))
                    }
                    .font(.subheadline.weight(.semibold))
                }
                Group {
                    if let upcomingPaymentDate = subscription.upcomingPaymentDate(asOf: today) {
                        Text(upcomingPaymentDate, format: Self.dateFormat)
                    }
                    if let canceledDate = subscription.canceledDate {
                        Text("\(isCanceled ? "解約日" : "解約予定日"): \(canceledDate.formatted(Self.dateFormat))")
                    }
                }
                .font(.subheadline)
                .foregroundStyle(.secondary)
            }
            Spacer()
            Text(
                AmountFormat.string(
                    subscription.amount,
                    currencyCode: subscription.currencyCode,
                    per: subscription.billingCycle
                )
            )
            .monospacedDigit()
            .foregroundStyle(isCanceled ? .secondary : .primary)
        }
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
    }

    private static let dateFormat = Date.FormatStyle.dateTime.year().month().day().weekday()

    private var isCanceled: Bool {
        subscription.isCanceled(asOf: today)
    }
}
