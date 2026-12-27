import SwiftData
import SwiftUI

struct ContentView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.scenePhase) private var scenePhase
    @Query private var subscriptions: [Subscription]

    /// 次回支払日の基準日。開いたまま日付が変わっても更新する。
    @State private var today = Date.now
    @State private var editorTarget: EditorTarget?
    @State private var isShowingNotificationSettings = false
    @State private var saveErrorMessage: String?

    var body: some View {
        NavigationStack {
            content
                .navigationTitle("サブスク管理")
                .toolbar {
                    ToolbarItem(placement: .primaryAction) {
                        Button("サブスクを追加", systemImage: "plus") {
                            editorTarget = .new
                        }
                        .keyboardShortcut("n")
                    }
                    ToolbarItem(placement: Self.settingsPlacement) {
                        Button("通知の設定", systemImage: "bell") {
                            isShowingNotificationSettings = true
                        }
                    }
                }
        }
        .sheet(item: $editorTarget) { target in
            SubscriptionEditor(subscription: target.subscription, today: today)
        }
        .sheet(isPresented: $isShowingNotificationSettings) {
            NotificationSettingsView()
        }
        .saveErrorAlert(message: $saveErrorMessage)
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { today = .now }
        }
        .onReceive(
            NotificationCenter.default.publisher(for: .NSCalendarDayChanged).receive(on: DispatchQueue.main)
        ) { _ in
            today = .now
        }
        #if os(macOS)
        .frame(minWidth: 480, minHeight: 360)
        #endif
    }

    private static var settingsPlacement: ToolbarItemPlacement {
        #if os(iOS)
        .topBarLeading
        #else
        .automatic
        #endif
    }

    @ViewBuilder
    private var content: some View {
        if subscriptions.isEmpty {
            ContentUnavailableView {
                Label("サブスクはまだありません", systemImage: "creditcard")
            } description: {
                Text("契約中のサブスクを登録すると、合計と次回支払日を確認できます。")
            } actions: {
                Button("サブスクを追加") { editorTarget = .new }
            }
        } else {
            let active = PaymentSchedule.sorted(subscriptions, asOf: today)
            let canceled = Cancellation.canceled(subscriptions, asOf: today)
            List {
                if active.isEmpty {
                    Text("契約中のサブスクはありません。")
                        .foregroundStyle(.secondary)
                } else {
                    activeSections(active)
                }
                if !canceled.isEmpty {
                    Section("解約済み") {
                        ForEach(canceled) { row(for: $0) }
                    }
                }
            }
        }
    }

    @ViewBuilder
    private func activeSections(_ active: [Subscription]) -> some View {
        Section {
            ForEach(CostSummary.totals(of: active, asOf: today)) { total in
                CurrencyTotalRow(total: total)
            }
        } header: {
            Text("合計")
        } footer: {
            if active.contains(where: { $0.trialRemainingDays(asOf: today) != nil }) {
                Text("無料期間中の契約は、合計に含めていません。")
            }
        }
        Section("次回支払日が近い順") {
            ForEach(active) { row(for: $0) }
        }
    }

    private func row(for subscription: Subscription) -> some View {
        Button {
            editorTarget = .edit(subscription)
        } label: {
            SubscriptionRow(subscription: subscription, today: today)
        }
        .buttonStyle(.plain)
        .contextMenu {
            Button("編集", systemImage: "pencil") {
                editorTarget = .edit(subscription)
            }
            cancellationButton(for: subscription)
            deleteButton(for: subscription)
        }
        .swipeActions(edge: .leading) {
            cancellationButton(for: subscription)
                .tint(.indigo)
        }
        .swipeActions(edge: .trailing) {
            deleteButton(for: subscription)
        }
    }

    /// 解約と、その取り消し。どちらもすぐ元に戻せるので、確認は出さない。
    @ViewBuilder
    private func cancellationButton(for subscription: Subscription) -> some View {
        if subscription.canceledDate == nil {
            Button("解約済みにする", systemImage: "archivebox") {
                subscription.canceledDate = Calendar.billing.startOfDay(for: today)
                save()
            }
        } else {
            Button(
                subscription.isCanceled(asOf: today) ? "契約中に戻す" : "解約予定を取り消す",
                systemImage: "arrow.uturn.backward"
            ) {
                subscription.canceledDate = nil
                save()
            }
        }
    }

    private func deleteButton(for subscription: Subscription) -> some View {
        Button("削除", systemImage: "trash", role: .destructive) {
            modelContext.delete(subscription)
            save()
        }
    }

    private func save() {
        do {
            try modelContext.save()
        } catch {
            modelContext.rollback()
            saveErrorMessage = error.localizedDescription
        }
    }
}

private enum EditorTarget: Identifiable {
    case new
    case edit(Subscription)

    var id: PersistentIdentifier? { subscription?.persistentModelID }

    var subscription: Subscription? {
        switch self {
        case .new: nil
        case .edit(let subscription): subscription
        }
    }
}

#if DEBUG
#Preview("契約あり") {
    ContentView()
        .modelContainer(PreviewData.container)
}
#endif

#Preview("契約なし") {
    ContentView()
        .modelContainer(for: Subscription.self, inMemory: true)
}
