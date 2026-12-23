import Foundation

/// 無料期間の計算。終了日は「無料で使える最後の日」とし、当日もまだ無料期間中として扱う。
enum TrialPeriod {
    /// 終了日までの残り日数。終了日の当日は0。無料期間がない、または過ぎていれば `nil`。
    static func remainingDays(until endDate: Date?, asOf today: Date, calendar: Calendar = .billing) -> Int? {
        guard let endDate else { return nil }
        let end = calendar.startOfDay(for: endDate)
        let today = calendar.startOfDay(for: today)
        guard today <= end else { return nil }
        return calendar.dateComponents([.day], from: today, to: end).day
    }

    /// 最初の支払日の初期値。無料期間が終わった次の日にする。
    static func firstPaymentDate(after endDate: Date, calendar: Calendar = .billing) -> Date {
        let end = calendar.startOfDay(for: endDate)
        return calendar.date(byAdding: .day, value: 1, to: end) ?? end
    }

    /// 一覧に出す文字（例: `無料期間中・あと3日`）。
    static func statusText(remainingDays: Int) -> String {
        remainingDays == 0 ? "無料期間中・今日まで" : "無料期間中・あと\(remainingDays)日"
    }
}
