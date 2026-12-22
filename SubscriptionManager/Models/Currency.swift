import Foundation

/// 登録で選べる通貨。
enum Currency: String, CaseIterable, Identifiable {
    case jpy = "JPY"
    case usd = "USD"
    case eur = "EUR"

    var id: Self { self }
    var code: String { rawValue }

    var title: String {
        switch self {
        case .jpy: "日本円（JPY）"
        case .usd: "米ドル（USD）"
        case .eur: "ユーロ（EUR）"
        }
    }
}
