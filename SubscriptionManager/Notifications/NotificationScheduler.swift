import Observation
import UserNotifications

/// OS への通知の予約と、許可の状態。何をいつ知らせるかは `NotificationPlan` が決める。
@Observable
final class NotificationScheduler {
    static let shared = NotificationScheduler()

    /// 通知の許可の状態。確かめるまでは `nil`。
    private(set) var authorizationStatus: UNAuthorizationStatus?

    @ObservationIgnored private let center = UNUserNotificationCenter.current()
    @ObservationIgnored private var replacement: Task<Void, Never>?

    var isAllowed: Bool {
        authorizationStatus == .authorized || authorizationStatus == .provisional
    }

    func refreshAuthorizationStatus() async {
        authorizationStatus = await center.notificationSettings().authorizationStatus
    }

    /// 許可を求める。一度断られていると、OS は確認を出さずに断られたままにする。
    func requestAuthorization() async {
        _ = try? await center.requestAuthorization(options: [.alert, .sound])
        await refreshAuthorizationStatus()
    }

    /// 予約済みの通知を全て取り消し、`planned` に置き換える。
    ///
    /// 続けて呼ばれたとき、古い予約が後から混ざらないよう、前の処理を止めて終わるのを待つ。
    func replaceAll(with planned: [PlannedNotification]) {
        let previous = replacement
        previous?.cancel()
        replacement = Task {
            await previous?.value
            center.removeAllPendingNotificationRequests()
            for (index, notification) in planned.enumerated() {
                if Task.isCancelled { return }
                try? await center.add(request(for: notification, index: index))
            }
        }
    }

    private func request(for notification: PlannedNotification, index: Int) -> UNNotificationRequest {
        let content = UNMutableNotificationContent()
        content.title = notification.title
        content.body = notification.body
        content.sound = .default

        let components = Calendar.billing.dateComponents(
            [.calendar, .year, .month, .day, .hour, .minute], from: notification.date)
        let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
        return UNNotificationRequest(identifier: "reminder-\(index)", content: content, trigger: trigger)
    }
}

/// アプリを開いている間も通知を出す。設定しないと、OS は前面のアプリの通知を出さない。
final class ForegroundNotificationPresenter: NSObject, UNUserNotificationCenterDelegate {
    static let shared = ForegroundNotificationPresenter()

    nonisolated func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification
    ) async -> UNNotificationPresentationOptions {
        [.banner, .list, .sound]
    }
}
