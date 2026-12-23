import SwiftData
import SwiftUI

struct ContentView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.scenePhase) private var scenePhase
    @Query private var subscriptions: [Subscription]

    /// 次回支払日の基準日。開いたまま日付が変わっても更新する。
    @State private var today = Date.now
    @State private var editorTarget: EditorTarget?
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
                }
        }
        .sheet(item: $editorTarget) { target in
            SubscriptionEditor(subscription: target.subscription, today: today)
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
            let sorted = PaymentSchedule.sorted(subscriptions, asOf: today)
            List {
                Section {
                    ForEach(CostSummary.totals(of: subscriptions, asOf: today)) { total in
                        CurrencyTotalRow(total: total)
                    }
                } header: {
                    Text("合計")
                } footer: {
                    if subscriptions.contains(where: { $0.trialRemainingDays(asOf: today) != nil }) {
                        Text("無料期間中の契約は、合計に含めていません。")
                    }
                }
                Section("次回支払日が近い順") {
                    ForEach(sorted) { subscription in
                        row(for: subscription)
                    }
                    .onDelete { offsets in
                        delete(offsets.map { sorted[$0] })
                    }
                }
            }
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
            Button("削除", systemImage: "trash", role: .destructive) {
                delete([subscription])
            }
        }
    }

    private func delete(_ targets: [Subscription]) {
        targets.forEach(modelContext.delete)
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
