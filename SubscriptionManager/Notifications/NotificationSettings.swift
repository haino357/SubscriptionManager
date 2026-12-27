/// 通知の設定。全ての契約で共通にし、`UserDefaults`（`@AppStorage`）に保存する。
enum NotificationSettings {
    static let isEnabledKey = "notificationsEnabled"
    static let daysBeforeKey = "notificationDaysBefore"

    static let defaultDaysBefore = 3
    static let daysBeforeChoices = [1, 3, 7, 14]
}
