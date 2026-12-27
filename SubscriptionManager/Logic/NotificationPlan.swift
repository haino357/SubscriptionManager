import Foundation

/// 予定する通知。OS の通知の仕組みには依存しない。
struct PlannedNotification: Equatable {
    let date: Date
    let title: String
    let body: String
}

enum NotificationPlan {
    /// iOS で予約できる通知の上限。超えた分は OS に捨てられる。
    static let maximumCount = 64
    /// 1つの契約で、何回先の支払日まで予定するか。アプリをしばらく開かなくても途切れないようにする。
    static let paymentsPerSubscription = 12
    /// 知らせる時刻（時）。
    static let hour = 9
    /// 知らせる時刻（分）。
    static let minute = 0

    /// これから届く通知を、近い順に返す。知らせる日時を過ぎたものは入れない。
    ///
    /// 解約済みの契約と、解約日以降の支払日は対象にしない。
    static func make(
        for subscriptions: [Subscription],
        daysBefore: Int,
        now: Date,
        calendar: Calendar = .billing,
        locale: Locale = .current,
        limit: Int = maximumCount
    ) -> [PlannedNotification] {
        let planned = Cancellation.active(subscriptions, asOf: now, calendar: calendar)
            .flatMap { subscription in
                let trialEnd = trialEndNotification(
                    for: subscription, daysBefore: daysBefore, calendar: calendar, locale: locale)
                let payments = paymentNotifications(
                    for: subscription, daysBefore: daysBefore, now: now, calendar: calendar, locale: locale)
                return [trialEnd].compactMap { $0 } + payments
            }
            .filter { $0.date > now }
            .sorted { ($0.date, $0.title, $0.body) < ($1.date, $1.title, $1.body) }
        return Array(planned.prefix(limit))
    }

    private static func paymentNotifications(
        for subscription: Subscription,
        daysBefore: Int,
        now: Date,
        calendar: Calendar,
        locale: Locale
    ) -> [PlannedNotification] {
        PaymentSchedule.upcomingPaymentDates(
            registered: subscription.registeredPaymentDate,
            cycle: subscription.billingCycle,
            asOf: now,
            count: paymentsPerSubscription,
            calendar: calendar
        )
        .filter { !Cancellation.isCanceled(on: subscription.canceledDate, asOf: $0, calendar: calendar) }
        .compactMap { paymentDate in
            let amount = AmountFormat.string(
                subscription.amount, currencyCode: subscription.currencyCode, locale: locale)
            let day = dayText(paymentDate, calendar: calendar, locale: locale)
            return notificationDate(before: paymentDate, days: daysBefore, calendar: calendar).map {
                PlannedNotification(date: $0, title: subscription.name, body: "\(day)に\(amount)の支払いがあります。")
            }
        }
    }

    /// 無料期間の終了前の通知。解約日を入れてある契約は、もう決めているので知らせない。
    private static func trialEndNotification(
        for subscription: Subscription,
        daysBefore: Int,
        calendar: Calendar,
        locale: Locale
    ) -> PlannedNotification? {
        guard let endDate = subscription.trialEndDate, subscription.canceledDate == nil else { return nil }
        let day = dayText(endDate, calendar: calendar, locale: locale)
        return notificationDate(before: endDate, days: daysBefore, calendar: calendar).map {
            PlannedNotification(
                date: $0,
                title: subscription.name,
                body: "無料期間は\(day)までです。続けない場合は、それまでに解約してください。"
            )
        }
    }

    private static func notificationDate(before date: Date, days: Int, calendar: Calendar) -> Date? {
        calendar.date(byAdding: .day, value: -days, to: date).flatMap {
            calendar.date(bySettingHour: hour, minute: minute, second: 0, of: $0)
        }
    }

    private static func dayText(_ date: Date, calendar: Calendar, locale: Locale) -> String {
        date.formatted(
            Date.FormatStyle(locale: locale, calendar: calendar, timeZone: calendar.timeZone).month().day().weekday()
        )
    }
}
