import SwiftData
import SwiftUI
import UserNotifications

extension View {
    /// 契約・設定・許可が変わったときと、アプリを開いたときに、通知を予約し直す。
    ///
    /// プレビューやテスト用の契約で本物の予約を書き換えないよう、アプリの入口だけで使う。
    func syncsNotifications() -> some View {
        modifier(NotificationSync())
    }
}

private struct NotificationSync: ViewModifier {
    @Environment(\.scenePhase) private var scenePhase
    @Query private var subscriptions: [Subscription]
    @AppStorage(NotificationSettings.isEnabledKey) private var isEnabled = false
    @AppStorage(NotificationSettings.daysBeforeKey) private var daysBefore = NotificationSettings.defaultDaysBefore
    @State private var now = Date.now

    private let scheduler = NotificationScheduler.shared

    /// 予約し直すきっかけ。許可された直後にも予約できるよう、許可の状態も含める。
    private struct Trigger: Equatable {
        let planned: [PlannedNotification]
        let authorizationStatus: UNAuthorizationStatus?
    }

    private var trigger: Trigger {
        let planned = isEnabled ? NotificationPlan.make(for: subscriptions, daysBefore: daysBefore, now: now) : []
        return Trigger(planned: planned, authorizationStatus: scheduler.authorizationStatus)
    }

    func body(content: Content) -> some View {
        content
            .onChange(of: trigger, initial: true) { _, trigger in
                // 起動した直後は許可の状態がまだ分からない。ここで予約済みの通知を消さない。
                guard trigger.authorizationStatus != nil else { return }
                scheduler.replaceAll(with: scheduler.isAllowed ? trigger.planned : [])
            }
            .onChange(of: scenePhase, initial: true) { _, phase in
                guard phase == .active else { return }
                now = .now
                Task { await scheduler.refreshAuthorizationStatus() }
            }
    }
}
