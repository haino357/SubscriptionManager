import Foundation

enum AmountFormat {
    /// 通貨の最小単位に四捨五入した表示（例: `¥3,480`、`$20.00`）。
    static func string(_ amount: Decimal, currencyCode: String, locale: Locale = .current) -> String {
        amount.formatted(
            .currency(code: currencyCode)
                .rounded(rule: .toNearestOrAwayFromZero)
                .locale(locale)
        )
    }

    /// 周期を付けた表示（例: `¥3,480／月`）。
    static func string(
        _ amount: Decimal,
        currencyCode: String,
        per cycle: BillingCycle,
        locale: Locale = .current
    ) -> String {
        "\(string(amount, currencyCode: currencyCode, locale: locale))／\(cycle.unit)"
    }

    /// 入力欄の文字列を金額にする。全角数字と桁区切りも受け付け、数値と読めなければ `nil` を返す。
    ///
    /// `Decimal(string:)` は `12abc` を 12 と読むため、先に全体の形を確かめる。
    static func parse(_ text: String, locale: Locale = .current) -> Decimal? {
        let halfwidth = text.applyingTransform(.fullwidthToHalfwidth, reverse: false) ?? text
        let trimmed = halfwidth.trimmingCharacters(in: .whitespacesAndNewlines)
        let decimalSeparator = locale.decimalSeparator ?? "."
        let groupingSeparator = locale.groupingSeparator ?? ","
        let point = NSRegularExpression.escapedPattern(for: decimalSeparator)
        let comma = NSRegularExpression.escapedPattern(for: groupingSeparator)

        let pattern = "^-?([0-9]+|[0-9]{1,3}(\(comma)[0-9]{3})+)(\(point)[0-9]+)?$"
        guard trimmed.range(of: pattern, options: .regularExpression) != nil else { return nil }

        let plain =
            trimmed
            .replacingOccurrences(of: groupingSeparator, with: "")
            .replacingOccurrences(of: decimalSeparator, with: ".")
        return Decimal(string: plain, locale: Locale(identifier: "en_US_POSIX"))
    }

    /// 入力欄に入れる文字列。桁区切りも丸めも付けない。
    static func inputText(_ amount: Decimal, locale: Locale = .current) -> String {
        "\(amount)".replacingOccurrences(of: ".", with: locale.decimalSeparator ?? ".")
    }
}
