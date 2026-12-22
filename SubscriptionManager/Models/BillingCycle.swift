import Foundation

/// 請求周期。
enum BillingCycle: String, CaseIterable, Identifiable {
    case monthly
    case yearly

    var id: Self { self }

    /// 選択肢に出す名前。
    var title: String {
        switch self {
        case .monthly: "月額"
        case .yearly: "年額"
        }
    }

    /// 金額の後ろに付ける単位（例: `¥980／月`）。
    var unit: String {
        switch self {
        case .monthly: "月"
        case .yearly: "年"
        }
    }

    var calendarComponent: Calendar.Component {
        switch self {
        case .monthly: .month
        case .yearly: .year
        }
    }
}
