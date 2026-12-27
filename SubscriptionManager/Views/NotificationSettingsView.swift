import SwiftUI

/// 通知のオン・オフと、何日前に知らせるかの設定。
struct NotificationSettingsView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    @AppStorage(NotificationSettings.isEnabledKey) private var isEnabled = false
    @AppStorage(NotificationSettings.daysBeforeKey) private var daysBefore = NotificationSettings.defaultDaysBefore

    private let scheduler = NotificationScheduler.shared

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Toggle("支払日の前に通知する", isOn: $isEnabled)
                    if isEnabled {
                        Picker("知らせる日", selection: $daysBefore) {
                            ForEach(NotificationSettings.daysBeforeChoices, id: \.self) { days in
                                Text("\(days)日前").tag(days)
                            }
                        }
                    }
                } footer: {
                    Text("支払日と無料期間の終了日の前に、朝\(NotificationPlan.hour)時に知らせます。解約済みの契約は知らせません。")
                }
                if isEnabled {
                    permissionSection
                }
            }
            .formStyle(.grouped)
            .navigationTitle("通知")
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("完了") { dismiss() }
                }
            }
        }
        // 許可は、起動したときではなく、通知を使うと決めたときに求める。
        .onChange(of: isEnabled) { _, isEnabled in
            if isEnabled {
                Task { await scheduler.requestAuthorization() }
            }
        }
        .task { await scheduler.refreshAuthorizationStatus() }
        #if os(macOS)
        .frame(minWidth: 420, minHeight: 280)
        #endif
    }

    @ViewBuilder
    private var permissionSection: some View {
        switch scheduler.authorizationStatus {
        case .denied:
            Section {
                Label("通知が許可されていません", systemImage: "bell.slash")
                Button("設定を開く") { openURL(Self.systemSettingsURL) }
            } footer: {
                Text("このままでは届きません。設定で「サブスク管理」の通知を許可してください。")
            }
        case .notDetermined:
            Section {
                Button("通知を許可する") {
                    Task { await scheduler.requestAuthorization() }
                }
            } footer: {
                Text("通知を届けるには、許可が必要です。")
            }
        default:
            EmptyView()
        }
    }

    private static var systemSettingsURL: URL {
        #if os(iOS)
        URL(string: UIApplication.openNotificationSettingsURLString)!
        #else
        URL(string: "x-apple.systempreferences:com.apple.Notifications-Settings.extension")!
        #endif
    }
}

#Preview {
    NotificationSettingsView()
}
