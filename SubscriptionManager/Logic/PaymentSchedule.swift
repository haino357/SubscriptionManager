import Foundation

extension Calendar {
    /// 支払日の計算に使う暦。端末の暦の設定（和暦など）に左右されないよう、西暦に固定する。
    static var billing: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .current
        return calendar
    }
}

enum PaymentSchedule {
    /// `today` 以降で最初の支払日を返す。支払日の当日は、その日を返す。
    ///
    /// 前回の支払日ではなく、常に登録した日から数える。
    /// 1月31日の月額契約は2月28日の次が3月31日になり、28日にずれたままにならない。
    static func nextPaymentDate(
        registered: Date,
        cycle: BillingCycle,
        asOf today: Date,
        calendar: Calendar = .billing
    ) -> Date {
        upcomingPaymentDates(registered: registered, cycle: cycle, asOf: today, count: 1, calendar: calendar).first
            ?? calendar.startOfDay(for: registered)
    }

    /// `today` 以降の支払日を、近い順に `count` 回分返す。数え方は `nextPaymentDate` と同じ。
    static func upcomingPaymentDates(
        registered: Date,
        cycle: BillingCycle,
        asOf today: Date,
        count: Int,
        calendar: Calendar = .billing
    ) -> [Date] {
        let start = calendar.startOfDay(for: registered)
        let today = calendar.startOfDay(for: today)
        let interval = cycle.interval
        let elapsed = calendar.dateComponents([interval.component], from: start, to: today)
        var step = max(0, (elapsed.value(for: interval.component) ?? 0) / interval.count)

        var dates: [Date] = []
        while dates.count < count,
            let date = calendar.date(byAdding: interval.component, value: step * interval.count, to: start)
        {
            if date >= today { dates.append(date) }
            step += 1
        }
        return dates
    }

    /// 契約中のものを、次回支払日が近い順に返す。解約済みは入れない。同じ日なら名前順、名前も同じなら登録順。
    static func sorted(
        _ subscriptions: [Subscription],
        asOf today: Date,
        calendar: Calendar = .billing
    ) -> [Subscription] {
        Cancellation.active(subscriptions, asOf: today, calendar: calendar)
            .map { (subscription: $0, date: $0.nextPaymentDate(asOf: today, calendar: calendar)) }
            .sorted { lhs, rhs in
                if lhs.date != rhs.date { return lhs.date < rhs.date }
                let order = lhs.subscription.name.localizedStandardCompare(rhs.subscription.name)
                if order != .orderedSame { return order == .orderedAscending }
                return lhs.subscription.createdAt < rhs.subscription.createdAt
            }
            .map(\.subscription)
    }
}
