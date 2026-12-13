import SwiftUI

/// 添乘覆盖记录：机班里出现名单中任意一人，就自动计入覆盖。
struct CoverageView: View {
    @ObservedObject private var store = RecordStore.shared

    @State private var detail: CoverRow? = nil

    private var rows: [CoverRow] {
        Coverage.rows(records: store.records, now: Date())
    }

    private var autoCount: Int {
        store.records.filter { !Coverage.matchedNames(in: $0.crew).isEmpty }.count
    }

    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 12) {
                    summaryCard
                    rosterCard
                    noteCard
                }
                .padding(.horizontal, 14)
                .padding(.top, 10)
                .padding(.bottom, 12)
            }
            .background(Color.pageBG.ignoresSafeArea())
            .navigationTitle("添乘覆盖查询")
            .navigationBarTitleDisplayMode(.inline)
        }
        .navigationViewStyle(.stack)
        .sheet(item: $detail) { row in
            CoverageDetailView(row: row)
        }
    }

    // MARK: 汇总

    private var summaryCard: some View {
        let list = rows
        return Card(title: "第五指导组 · 90 天覆盖") {
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 8) {
                stat("安全", Coverage.count(list, .safe), Color(hex: 0x34C759))
                stat("已过 60 天", Coverage.count(list, .warn), Color(hex: 0xFFCC00))
                stat("已过 70 天", Coverage.count(list, .near), Color(hex: 0xFF9500))
                stat("已过期", Coverage.count(list, .overdue), Color(hex: 0xFF3B30))
            }
            HStack(spacing: 6) {
                let noneCount = Coverage.count(list, .none)
                Text(noneCount > 0 ? "未添乘 \(noneCount) 人" : "全部有记录")
                    .font(.system(size: 11))
                    .foregroundStyle(noneCount > 0 ? Color.textSub : Color.textHint)
                Spacer(minLength: 0)
                Text("共 \(list.count) 人")
                    .font(.system(size: 11))
                    .foregroundStyle(Color.textHint)
            }
        }
    }

    private func stat(_ title: String, _ num: Int, _ color: Color) -> some View {
        HStack(spacing: 8) {
            Text("\(num)")
                .font(.system(size: 21, weight: .bold))
                .foregroundStyle(color)
                .frame(minWidth: 22, alignment: .leading)
            Text(title)
                .font(.system(size: 11))
                .foregroundStyle(Color.textSub)
                .lineLimit(1)
            Spacer(minLength: 0)
        }
        .padding(.vertical, 8)
        .padding(.horizontal, 10)
        .background(RoundedRectangle(cornerRadius: 10, style: .continuous)
            .fill(Color.pageBG))
    }

    // MARK: 名单

    private var rosterCard: some View {
        Card(title: "机班覆盖（\(GroupRoster.people.count) 人）") {
            VStack(spacing: 0) {
                ForEach(Array(rows.enumerated()), id: \.element.id) { index, row in
                    if index > 0 {
                        Divider().background(Color.cardLine)
                    }
                    Button {
                        detail = row
                    } label: {
                        rowView(row)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private func rowView(_ row: CoverRow) -> some View {
        HStack(spacing: 10) {
            Circle()
                .fill(row.level.color)
                .frame(width: 9, height: 9)

            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 6) {
                    Text(row.person.name)
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(Color.textMain)
                    Text(row.person.empId)
                        .font(.system(size: 10))
                        .foregroundStyle(Color.textHint)
                }
                Text(row.lastText)
                    .font(.system(size: 11))
                    .foregroundStyle(Color.textSub)
                    .lineLimit(1)
            }

            Spacer(minLength: 6)

            VStack(alignment: .trailing, spacing: 3) {
                Text(row.remainText)
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(row.level.color)
                Text(row.level.title)
                    .font(.system(size: 9))
                    .foregroundStyle(Color.textSub)
            }

            Image(systemName: "chevron.right")
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(Color.textHint)
        }
        .padding(.vertical, 9)
        .contentShape(Rectangle())
    }

    // MARK: 口径说明

    private var noteCard: some View {
        Card(title: "统计口径") {
            VStack(alignment: .leading, spacing: 5) {
                Text("机班里出现名单中任意一人，就自动给这个人记一次覆盖；两人都在名单里，两人各记一次。")
                Text("日期按「开车日期」算，没有开车日期时用到达日期，再没有就用录入当天。")
                Text("一个周期 90 天：过 60 天转黄、过 70 天转橙、满 90 天转红。")
                Text("只统计次数，不看照片和明细。已识别 \(autoCount) 条填报表。")
                    .foregroundStyle(Color.brand)
            }
            .font(.system(size: 11.5))
            .foregroundStyle(Color.textSub)
        }
    }
}

// MARK: - 单人详情

struct CoverageDetailView: View {
    let row: CoverRow
    @Environment(\.dismiss) private var dismiss

    private func ymd(_ d: Date) -> String {
        let c = Calendar.current.dateComponents([.year, .month, .day], from: d)
        return String(format: "%04d-%02d-%02d", c.year ?? 0, c.month ?? 0, c.day ?? 0)
    }

    var body: some View {
        NavigationView {
            List {
                Section {
                    HStack(spacing: 14) {
                        Circle()
                            .fill(row.level.color)
                            .frame(width: 10, height: 10)
                        VStack(alignment: .leading, spacing: 3) {
                            Text(row.person.name)
                                .font(.system(size: 16, weight: .bold))
                            Text("\(row.person.empId) · \(row.level.title)")
                                .font(.system(size: 12))
                                .foregroundColor(.secondary)
                        }
                        Spacer()
                        Text(row.remainText)
                            .font(.system(size: 16, weight: .bold))
                            .foregroundStyle(row.level.color)
                    }
                    .padding(.vertical, 4)

                    HStack {
                        Text("上次添乘")
                        Spacer()
                        Text(row.lastDate.map { ymd($0) } ?? "无")
                            .foregroundColor(.secondary)
                    }
                    HStack {
                        Text("已过天数")
                        Spacer()
                        Text(row.elapsed.map { "\($0) 天" } ?? "—")
                            .foregroundColor(.secondary)
                    }
                    HStack {
                        Text("剩余天数")
                        Spacer()
                        Text(row.remaining.map { "\($0) 天" } ?? "—")
                            .foregroundColor(.secondary)
                    }
                }

                Section("添乘记录（\(row.hits.count)）") {
                    if row.hits.isEmpty {
                        Text("这个人还没有添乘记录。")
                            .font(.system(size: 12))
                            .foregroundColor(.secondary)
                    } else {
                        ForEach(row.hits) { hit in
                            HStack(spacing: 6) {
                                Text(ymd(hit.date))
                                    .font(.system(size: 13, weight: .semibold))
                                if !hit.train.isEmpty {
                                    Text(hit.train)
                                        .font(.system(size: 12))
                                        .foregroundColor(.secondary)
                                }
                                Spacer()
                            }
                            .padding(.vertical, 2)
                        }
                    }
                }
            }
            .navigationTitle("覆盖详情")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("关闭") { dismiss() }
                }
            }
        }
    }
}
