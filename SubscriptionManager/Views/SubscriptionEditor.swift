import SwiftData
import SwiftUI

/// 登録と編集で共通のフォーム。`subscription` が `nil` なら新規登録。
struct SubscriptionEditor: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext

    private let subscription: Subscription?
    @State private var draft: SubscriptionDraft
    @State private var saveErrorMessage: String?

    init(subscription: Subscription?, today: Date) {
        self.subscription = subscription
        _draft = State(
            initialValue: subscription.map { SubscriptionDraft($0, today: today) } ?? SubscriptionDraft(today: today)
        )
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("サービス名", text: $draft.name)
                    TextField("金額", text: $draft.amountText)
                        #if os(iOS)
                    .keyboardType(.decimalPad)
                        #endif
                    Picker("通貨", selection: $draft.currencyCode) {
                        ForEach(Currency.allCases) { currency in
                            Text(currency.title).tag(currency.code)
                        }
                    }
                    Picker("請求周期", selection: $draft.billingCycle) {
                        ForEach(BillingCycle.allCases) { cycle in
                            Text(cycle.title).tag(cycle)
                        }
                    }
                } footer: {
                    if !draft.amountText.isEmpty, draft.validAmount() == nil {
                        Text("金額は0以上の数値で入力してください。")
                            .foregroundStyle(.red)
                    }
                }
                Section {
                    Toggle("無料期間", isOn: Binding(get: { draft.hasTrial }, set: { draft.setTrial($0) }))
                    if draft.hasTrial {
                        DatePicker(
                            "無料期間の終了日",
                            selection: Binding(get: { draft.trialEndDate }, set: { draft.setTrialEndDate($0) }),
                            displayedComponents: .date
                        )
                    }
                } footer: {
                    if draft.hasTrial {
                        Text("無料で使える最後の日を選んでください。次回支払日には、その翌日が入ります。")
                    }
                }
                Section {
                    DatePicker("次回支払日", selection: $draft.paymentDate, displayedComponents: .date)
                } footer: {
                    if draft.isPaymentBeforeTrialEnd() {
                        Text("次回支払日は、無料期間の終了日以降にしてください。")
                            .foregroundStyle(.red)
                    } else {
                        Text("過ぎた日付は、請求周期に合わせて次の支払日に進めて表示します。")
                    }
                }
                if subscription != nil {
                    Section {
                        Toggle("解約", isOn: $draft.hasCanceledDate)
                        if draft.hasCanceledDate {
                            DatePicker("解約日", selection: $draft.canceledDate, displayedComponents: .date)
                        }
                    } footer: {
                        if draft.hasCanceledDate {
                            Text("解約日からは、合計と支払予定に含めません。未来の日付なら、前日までは契約中として扱います。")
                        }
                    }
                }
            }
            .formStyle(.grouped)
            .navigationTitle(subscription == nil ? "サブスクを追加" : "サブスクを編集")
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("キャンセル") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存", action: save)
                        .disabled(!draft.canSave())
                }
            }
        }
        .saveErrorAlert(message: $saveErrorMessage)
        #if os(macOS)
        .frame(minWidth: 420, minHeight: 500)
        #endif
    }

    private func save() {
        if let subscription {
            draft.apply(to: subscription)
        } else if let newSubscription = draft.makeSubscription() {
            modelContext.insert(newSubscription)
        }

        do {
            try modelContext.save()
            dismiss()
        } catch {
            modelContext.rollback()
            saveErrorMessage = error.localizedDescription
        }
    }
}

extension View {
    /// 保存に失敗したときのアラート。`message` が入ると表示する。
    func saveErrorAlert(message: Binding<String?>) -> some View {
        alert(
            "保存できませんでした",
            isPresented: Binding(
                get: { message.wrappedValue != nil },
                set: { if !$0 { message.wrappedValue = nil } }
            )
        ) {
            Button("OK") {}
        } message: {
            Text(message.wrappedValue ?? "")
        }
    }
}

#Preview {
    SubscriptionEditor(subscription: nil, today: .now)
        .modelContainer(for: Subscription.self, inMemory: true)
}
