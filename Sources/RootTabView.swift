import SwiftUI

/// 底栏三个面板：添乘填报 / 添乘覆盖查询 / 设置
struct RootTabView: View {
    @ObservedObject private var store = RecordStore.shared
    @State private var tab = 0

    /// 快到期（含已过期）人数，挂在「添乘覆盖查询」角标上
    private var urgent: Int {
        Coverage.rows(records: store.records).filter {
            $0.level == .overdue || $0.level == .near
        }.count
    }

    var body: some View {
        TabView(selection: $tab) {
            MergeFormView()
                .tabItem { Label("添乘填报", systemImage: "square.and.pencil") }
                .tag(0)

            CoverageView()
                .tabItem { Label("添乘覆盖查询", systemImage: "chart.bar.doc.horizontal") }
                .badge(urgent)
                .tag(1)

            SettingsView()
                .tabItem { Label("设置", systemImage: "gearshape") }
                .tag(2)
        }
        .tint(Color.brand)
        .onAppear {
            CoverageNotify.requestAuth()
            CoverageNotify.reschedule(records: store.records)
        }
        .onChange(of: store.records.count) { _ in
            CoverageNotify.reschedule(records: store.records)
        }
    }
}
