import SwiftUI

struct ContentView: View {
    var body: some View {
        NavigationStack {
            ContentUnavailableView(
                "サブスクはまだありません",
                systemImage: "creditcard",
                description: Text("登録機能はこれから追加します。")
            )
            .navigationTitle("サブスク管理")
        }
        #if os(macOS)
        .frame(minWidth: 480, minHeight: 360)
        #endif
    }
}

#Preview {
    ContentView()
}
