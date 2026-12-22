import Foundation

/// 請求の間隔。単位と数で表す（例: 3か月ごと = 月を3つ）。
struct BillingInterval: Equatable {
    let component: Calendar.Component
    let count: Int
}

/// 請求周期。
///
/// rawValue は契約と一緒に保存する。変えると、保存済みの契約が月額として読まれてしまう。
enum BillingCycle: String, CaseIterable, Identifiable {
    case weekly
    case monthly
    case quarterly
    case semiannual
    case yearly

    var id: Self { self }

    /// 選択肢に出す名前。
    var title: String {
        switch self {
        case .weekly: "週額"
        case .monthly: "月額"
        case .quarterly: "3か月ごと"
        case .semiannual: "6か月ごと"
        case .yearly: "年額"
        }
    }

    /// 金額の後ろに付ける単位（例: `¥980／月`）。
    var unit: String {
        switch self {
        case .weekly: "週"
        case .monthly: "月"
        case .quarterly: "3か月"
        case .semiannual: "6か月"
        case .yearly: "年"
        }
    }

    var interval: BillingInterval {
        switch self {
        case .weekly: BillingInterval(component: .weekOfYear, count: 1)
        case .monthly: BillingInterval(component: .month, count: 1)
        case .quarterly: BillingInterval(component: .month, count: 3)
        case .semiannual: BillingInterval(component: .month, count: 6)
        case .yearly: BillingInterval(component: .year, count: 1)
        }
    }
}
