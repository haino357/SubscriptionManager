#if DEBUG
import Foundation
import SwiftData

/// Xcode のプレビュー用の架空の契約。
enum PreviewData {
    static let container: ModelContainer = {
        let configuration = ModelConfiguration(isStoredInMemoryOnly: true)
        // メモリ上の保存先なので、失敗するのはモデルの定義が誤っているときだけ。
        let container = try! ModelContainer(for: Subscription.self, configurations: configuration)
        let day: TimeInterval = 24 * 60 * 60
        [
            Subscription(name: "動画サービス", amount: 1_490, registeredPaymentDate: .now + 12 * day),
            Subscription(name: "開発ツール", amount: 20, currencyCode: "USD", registeredPaymentDate: .now + 3 * day),
            Subscription(
                name: "お花の定期便", amount: 3_000, billingCycle: .quarterly, registeredPaymentDate: .now + 30 * day),
            Subscription(
                name: "音楽サービス", amount: 1_080, registeredPaymentDate: .now + 6 * day, trialEndDate: .now + 5 * day),
            Subscription(
                name: "英会話", amount: 6_480, registeredPaymentDate: .now - 60 * day, canceledDate: .now - 20 * day),
            Subscription(name: "クラウド保存", amount: 13_000, billingCycle: .yearly, registeredPaymentDate: .now + 90 * day),
        ].forEach(container.mainContext.insert)
        return container
    }()
}
#endif
