import Foundation

/// 解約の判定。解約日の当日から解約済みとし、未来の解約日なら前日までは契約中として扱う。
enum Cancellation {
    static func isCanceled(on canceledDate: Date?, asOf today: Date, calendar: Calendar = .billing) -> Bool {
        guard let canceledDate else { return false }
        return calendar.startOfDay(for: today) >= calendar.startOfDay(for: canceledDate)
    }

    /// 契約中のもの。順番は変えない。
    static func active(
        _ subscriptions: [Subscription],
        asOf today: Date,
        calendar: Calendar = .billing
    ) -> [Subscription] {
        subscriptions.filter { !$0.isCanceled(asOf: today, calendar: calendar) }
    }

    /// 解約済みのもの。解約日が新しい順。同じ日なら名前順、名前も同じなら登録順。
    static func canceled(
        _ subscriptions: [Subscription],
        asOf today: Date,
        calendar: Calendar = .billing
    ) -> [Subscription] {
        subscriptions
            .filter { $0.isCanceled(asOf: today, calendar: calendar) }
            .sorted { lhs, rhs in
                let lhsDate = lhs.canceledDate ?? .distantPast
                let rhsDate = rhs.canceledDate ?? .distantPast
                if lhsDate != rhsDate { return lhsDate > rhsDate }
                let order = lhs.name.localizedStandardCompare(rhs.name)
                if order != .orderedSame { return order == .orderedAscending }
                return lhs.createdAt < rhs.createdAt
            }
    }
}
