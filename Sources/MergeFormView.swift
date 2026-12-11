import SwiftUI
import PhotosUI
import UIKit

/// 合并页：一张表同时喂「车上工作」和「电子添乘」。布局按设计稿：状态条 + 卡片 + 多列。
struct MergeFormView: View {
    @EnvironmentObject private var model: AppModel
    @State private var work = WorkDraft()
    @State private var coach = CoachDraft()
    @State private var askTarget: String? = nil
    @State private var pendingTarget = ""
    @State private var photoItem: [String: PhotosPickerItem] = [:]
    @State private var photoNote: [String: String] = [:]
    @State private var showSettings = false

    private let brands = ["FXD3J", "FXD1J", "KZ25TA"]
    private let types = ["无", "C", "D", "0D", "DJ"]
    private let rateNames = ["仪容仪表", "出退勤作业", "调车作业", "平稳操纵", "机车操纵", "停车对标",
                             "确认信号及彻底瞭望", "呼唤应答及车机联控", "按图行车", "行车安全措施执行"]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                statusStrip
                basicCard
                tripCard(title: "开车", key: "kaiche",
                         station: $work.kaicheStation, date: $work.kaicheDate,
                         clock: $work.kaicheClock, type: $work.kaicheType, no: $work.kaicheCheci)
                tripCard(title: "到达", key: "daoda",
                         station: $work.daodaStation, date: $work.daodaDate,
                         clock: $work.daodaClock, type: $work.daodaType, no: $work.daodaCheci)
                carCard
                textCard
                rateCard
                actionBar
            }
            .padding(.horizontal, 14)
            .padding(.top, 8)
            .padding(.bottom, 28)
        }
        .environment(\.locale, Locale(identifier: "zh_CN"))
        .background(Color(red: 0.96, green: 0.97, blue: 0.99))
        .simultaneousGesture(TapGesture().onEnded { dismissKeyboard() })
        .sheet(isPresented: $showSettings) {
            SettingsView().environmentObject(model)
        }
        .confirmationDialog(targetTitle(pendingTarget), isPresented: Binding(
            get: { askTarget != nil },
            set: { if !$0 { askTarget = nil } }
        ), titleVisibility: .visible) {
            Button("仅填入（不点暂存/提交）") { run(target: pendingTarget, mode: "fill") }
            Button("填入并暂存") { run(target: pendingTarget, mode: "save") }
            Button("填入并提交") { run(target: pendingTarget, mode: "submit") }
            Button("取消", role: .cancel) { askTarget = nil }
        }
    }

    // MARK: - 状态条
    private var statusStrip: some View {
        HStack(spacing: 8) {
            Circle()
                .fill(model.connected ? Color.green : Color.orange)
                .frame(width: 7, height: 7)
            Text(model.connected ? "已连接电脑（可直接填入）" : "未连接电脑（可先填写、存到手机）")
                .font(.system(size: 13))
                .foregroundColor(.secondary)
            Spacer()
            if !model.connected {
                Button("连接") { Task { await model.connect() } }
                    .font(.system(size: 13, weight: .semibold))
            }
            Button("清空") { clearAll() }
                .font(.system(size: 13))
                .foregroundColor(.brand)
            Button {
                showSettings = true
            } label: {
                Image(systemName: "gearshape")
                    .font(.system(size: 15))
                    .foregroundColor(.secondary)
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 9)
        .background(Color.white.opacity(0.9))
        .cornerRadius(10)
    }

    // MARK: - 基本信息
    private var basicCard: some View {
        card("基本信息（两张表共用）") {
            VStack(spacing: 10) {
                HStack(alignment: .bottom, spacing: 8) {
                    col("机车型号", width: nil) { menu($coach.model, brands) }
                    col("车号（4 位）", width: nil) {
                        box(TextField("", text: $coach.number).keyboardType(.numberPad))
                    }
                    col("线别", width: nil) {
                        menu($coach.line, model.presets.lines.isEmpty ? CoachDraft.lines : model.presets.lines)
                    }
                }
                HStack(alignment: .bottom, spacing: 8) {
                    col("机班（两人）", width: nil) {
                        box(TextField("", text: $coach.crew))
                    }
                    col("是否指导组添乘", width: 150) {
                        HStack(spacing: 0) {
                            segButton("是")
                            segButton("否")
                        }
                        .frame(height: 34)
                        .background(Color(red: 0.94, green: 0.96, blue: 0.99))
                        .cornerRadius(8)
                    }
                }
            }
        }
    }

    // MARK: - 行程卡
    private func tripCard(title: String, key: String, station: Binding<String>,
                          date: Binding<Date>, clock: Binding<String>,
                          type: Binding<String>, no: Binding<String>) -> some View {
        card("\(title)　（照片只进车上工作）") {
            VStack(spacing: 10) {
                HStack(alignment: .bottom, spacing: 8) {
                    col("车次种类", width: 62) { menu(type, types) }
                    col("车次号", width: 66) {
                        box(TextField("", text: no).keyboardType(.numberPad))
                    }
                    col("车站", width: nil) { box(TextField("", text: station)) }
                }
                HStack(spacing: 8) {
                    DatePicker("", selection: date, displayedComponents: .date)
                        .labelsHidden()
                        .datePickerStyle(.compact)
                        .background(Color.clear)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    box(TextField("时:分", text: clock).keyboardType(.numbersAndPunctuation))
                        .frame(width: 72)
                    PhotosPicker(selection: Binding(
                        get: { photoItem[key] },
                        set: { photoItem[key] = $0 }
                    ), matching: .images) {
                        Image(systemName: "photo.on.rectangle")
                            .font(.system(size: 16))
                            .frame(width: 34, height: 34)
                            .background(Color(red: 0.9, green: 0.93, blue: 1.0))
                            .cornerRadius(8)
                    }
                    .onChange(of: photoItem[key]) { item in
                        guard let item = item else { return }
                        Task {
                            if let data = try? await item.loadTransferable(type: Data.self) {
                                photoNote[key] = "已选"
                                await upload(data: data, key: key)
                            }
                        }
                    }
                    Text(photoNote[key] ?? "未选")
                        .font(.system(size: 11))
                        .foregroundColor(.secondary)
                    Spacer()
                }
            }
        }
    }

    private func upload(data: Data, key: String) async {
        let stage = key == "kaiche" ? "depart" : "arrive"
        let station = key == "kaiche" ? work.kaicheStation : work.daodaStation
        let train = key == "kaiche"
            ? WorkDraft.combine(work.kaicheType, work.kaicheCheci)
            : WorkDraft.combine(work.daodaType, work.daodaCheci)
        let dep = WorkDraft.combine(work.kaicheType, work.kaicheCheci)
        let arr = WorkDraft.combine(work.daodaType, work.daodaCheci)
        let when = "\(WorkDraft.ymd(key == "kaiche" ? work.kaicheDate : work.daodaDate))\(key == "kaiche" ? work.kaicheClock : work.daodaClock)"
        do {
            let res = try await model.uploadPhoto(data, stage: stage, station: station,
                                                  train: train, dep: dep, arr: arr, when: when)
            photoNote[key] = "已传 \(res.name)"
        } catch {
            photoNote[key] = "失败"
        }
    }

    // MARK: - 编组
    private var carCard: some View {
        card("编组（只进电子添乘）") {
            HStack(alignment: .bottom, spacing: 8) {
                col("辆数", width: nil) { box(TextField("", text: $coach.liangshu).keyboardType(.decimalPad)) }
                col("总重", width: nil) { box(TextField("", text: $coach.zongzhong).keyboardType(.decimalPad)) }
                col("计长", width: nil) { box(TextField("", text: $coach.jichang).keyboardType(.decimalPad)) }
            }
        }
    }

    // MARK: - 文字
    private var textCard: some View {
        card("文字（只进电子添乘）") {
            VStack(alignment: .leading, spacing: 12) {
                textBlock("存在不足", text: $coach.buzu, items: model.presets.buzu)
                textBlock("改进建议", text: $coach.jianyi, items: model.presets.jianyi)
                textBlock("值乘亮点", text: $coach.liangdian, items: model.presets.liangdian)
            }
        }
    }

    private func textBlock(_ title: String, text: Binding<String>, items: [String]) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title).font(.system(size: 13, weight: .semibold))
            box(
                TextField("", text: text, axis: .vertical)
                    .lineLimit(3...6)
                    .font(.system(size: 14))
            )
            HStack(spacing: 8) {
                Menu {
                    if items.isEmpty {
                        Text("暂无预设")
                    } else {
                        ForEach(items, id: \.self) { item in
                            Button(item) {
                                text.wrappedValue = text.wrappedValue.isEmpty ? item
                                    : text.wrappedValue + "；" + item
                            }
                        }
                    }
                } label: {
                    HStack(spacing: 4) {
                        Text("选一条加入").font(.system(size: 13)).foregroundColor(.brand)
                        Image(systemName: "chevron.down").font(.system(size: 9)).foregroundColor(.brand)
                    }
                    .padding(.horizontal, 10)
                    .frame(height: 30)
                    .background(Color(red: 0.93, green: 0.96, blue: 1.0))
                    .cornerRadius(8)
                }
                Spacer()
            }
        }
    }

    // MARK: - 评分
    private var rateCard: some View {
        card("评分（点名称 −0.5，重置回 10）") {
            VStack(spacing: 8) {
                ForEach(rateNames, id: \.self) { name in
                    HStack(spacing: 8) {
                        Button {
                            coach.scores[name] = max(0, coach.scoreOf(name) - 0.5)
                        } label: {
                            Text(name)
                                .font(.system(size: 13))
                                .foregroundColor(.primary)
                                .frame(maxWidth: .infinity)
                                .frame(height: 34)
                                .background(Color(red: 0.94, green: 0.97, blue: 1.0))
                                .cornerRadius(8)
                        }
                        Text(scoreText(coach.scoreOf(name)))
                            .font(.system(size: 17, weight: .bold))
                            .foregroundColor(scoreColor(coach.scoreOf(name)))
                            .frame(width: 44, alignment: .trailing)
                        Button("重置") { coach.scores[name] = 10 }
                            .font(.system(size: 11))
                            .foregroundColor(.secondary)
                            .frame(width: 34)
                    }
                }
            }
        }
    }

    private func scoreText(_ v: Double) -> String {
        v.truncatingRemainder(dividingBy: 1) == 0 ? String(Int(v)) : String(format: "%.1f", v)
    }

    private func scoreColor(_ v: Double) -> Color {
        if v >= 10 { return .brand }
        if v >= 9 { return .orange }
        return .red
    }

    // MARK: - 底部按钮
    private var actionBar: some View {
        HStack(spacing: 8) {
            fillButton("存到手机", target: "save", primary: false)
            fillButton("只填车上", target: "work", primary: false)
            fillButton("只填电子", target: "cc", primary: false)
            fillButton("两张都填", target: "both", primary: true)
        }
        .padding(.top, 4)
    }

    private func fillButton(_ title: String, target: String, primary: Bool) -> some View {
        Button {
            if target == "save" {
                model.enqueue(work: work)
                model.enqueue(coach: coach)
            } else {
                pendingTarget = target
                askTarget = target
            }
        } label: {
            Text(title)
                .font(.system(size: 14, weight: .semibold))
                .foregroundColor(primary ? .white : .brand)
                .frame(maxWidth: .infinity)
                .frame(height: 44)
                .background(primary ? Color.brand : Color(red: 0.92, green: 0.95, blue: 1.0))
                .cornerRadius(10)
        }
        .disabled(model.busy)
    }

    private func targetTitle(_ target: String) -> String {
        switch target {
        case "work": return "填入：车上工作"
        case "cc": return "填入：电子添乘"
        case "both": return "两张都填（先车上工作，再电子添乘）"
        default: return ""
        }
    }

    private func run(target: String, mode: String) {
        askTarget = nil
        Task {
            if target == "work" || target == "both" {
                await model.fill(work.payload)
                if mode != "fill" { await model.submit(mode: "work", action: mode) }
            }
            if target == "cc" || target == "both" {
                await model.fill(coach.payload)
                if mode != "fill" { await model.submit(mode: "cc", action: mode) }
            }
        }
    }

    // MARK: - 小组件
    private func card<Content: View>(_ title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title)
                .font(.system(size: 13, weight: .bold))
                .foregroundColor(.brand)
            content()
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.white)
        .cornerRadius(12)
        .shadow(color: Color.brand.opacity(0.06), radius: 8, y: 3)
    }

    private func col<Content: View>(_ title: String, width: CGFloat?, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title).font(.system(size: 11)).foregroundColor(.secondary)
            content()
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .frame(width: width)
    }

    private func box<Content: View>(_ content: Content) -> some View {
        content
            .font(.system(size: 14))
            .padding(.horizontal, 8)
            .frame(height: 34)
            .background(Color(red: 0.97, green: 0.98, blue: 1.0))
            .overlay(
                RoundedRectangle(cornerRadius: 8)
                    .stroke(Color.gray.opacity(0.28), lineWidth: 1)
            )
            .cornerRadius(8)
    }

    private func segButton(_ title: String) -> some View {
        let on = coach.zhidao == title
        return Button {
            coach.zhidao = title
        } label: {
            Text(title)
                .font(.system(size: 13, weight: on ? .semibold : .regular))
                .foregroundColor(on ? .white : .secondary)
                .frame(maxWidth: .infinity)
                .frame(height: 34)
                .background(on ? Color.brand : Color.clear)
                .cornerRadius(8)
        }
        .buttonStyle(.plain)
    }

    private func menu(_ value: Binding<String>, _ options: [String]) -> some View {        Menu {
            ForEach(options.filter { !$0.isEmpty }, id: \.self) { opt in
                Button(opt) { value.wrappedValue = opt }
            }
        } label: {
            HStack(spacing: 2) {
                Text(value.wrappedValue.isEmpty ? "请选择" : value.wrappedValue)
                    .font(.system(size: 13))
                    .foregroundColor(value.wrappedValue.isEmpty ? .secondary : .primary)
                    .lineLimit(1)
                Spacer(minLength: 0)
                Image(systemName: "chevron.up.chevron.down")
                    .font(.system(size: 9))
                    .foregroundColor(.secondary)
            }
            .padding(.horizontal, 6)
            .frame(height: 34)
            .background(Color(red: 0.97, green: 0.98, blue: 1.0))
            .overlay(
                RoundedRectangle(cornerRadius: 8)
                    .stroke(Color.gray.opacity(0.28), lineWidth: 1)
            )
            .cornerRadius(8)
        }
    }

    private func clearAll() {
        work = WorkDraft()
        coach = CoachDraft()
        photoItem = [:]
        photoNote = [:]
    }

    private func dismissKeyboard() {
        UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder),
                                       to: nil, from: nil, for: nil)
    }
}
