import SwiftUI
import PhotosUI
import UIKit

/// 合并页：一张表同时喂「车上工作」和「电子添乘」，控件沿用现有样式。
struct MergeFormView: View {
    @EnvironmentObject private var model: AppModel
    @State private var work = WorkDraft()
    @State private var coach = CoachDraft()
    @State private var askTarget: String? = nil
    @State private var pendingTarget = ""
    @State private var photoItem: [String: PhotosPickerItem] = [:]
    @State private var photoNote: [String: String] = [:]

    private let brands = ["FXD3J", "FXD1J", "KZ25TA"]
    private let types = ["无", "C", "D", "0D", "DJ"]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                header
                basicCard
                tripCard
                carCard
                textCard
                rateCard
                actionBar
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .padding(.bottom, 24)
        }
        .environment(\.locale, Locale(identifier: "zh_CN"))
        .background(Color(red: 0.96, green: 0.97, blue: 0.99))
        .simultaneousGesture(TapGesture().onEnded { dismissKeyboard() })
        .confirmationDialog("怎么填？", isPresented: Binding(
            get: { askTarget != nil },
            set: { if !$0 { askTarget = nil } }
        ), titleVisibility: .visible) {
            Button("仅填入（不点暂存/提交）") { run(target: pendingTarget, mode: "fill") }
            Button("填入并暂存") { run(target: pendingTarget, mode: "save") }
            Button("填入并提交") { run(target: pendingTarget, mode: "submit") }
            Button("取消", role: .cancel) { askTarget = nil }
        } message: {
            Text(targetTitle(pendingTarget))
        }
    }

    // MARK: - 头部
    private var header: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text("添乘填报助手").font(.system(size: 26, weight: .bold))
                Spacer()
            }
            Text("车上工作 + 电子添乘 · 填一次，两张表一起填")
                .font(.system(size: 12))
                .foregroundColor(.secondary)
        }
        .padding(.top, 4)
    }

    // MARK: - 基本信息
    private var basicCard: some View {
        card("基本信息（两张表共用）") {
            VStack(spacing: 10) {
                pickerRow("机车型号", $coach.model, brands)
                row("车号（4 位）") {
                    TextField("", text: $coach.number)
                        .keyboardType(.numberPad)
                        .textFieldStyle(.roundedBorder)
                }
                pickerRow("车次种类", $coach.checiType, types)
                row("车次号") {
                    TextField("", text: $coach.checiNo)
                        .keyboardType(.numberPad)
                        .textFieldStyle(.roundedBorder)
                }
                pickerRow("线别", $coach.line, (model.presets.lines.isEmpty ? CoachDraft.lines : model.presets.lines))
                row("机班（两人）") {
                    TextField("", text: $coach.crew).textFieldStyle(.roundedBorder)
                }
                row("本指导组添乘") {
                    Picker("", selection: $coach.zhidao) {
                        Text("是").tag("是"); Text("否").tag("否")
                    }.pickerStyle(.segmented)
                }
            }
        }
    }

    // MARK: - 行程
    private var tripCard: some View {
        card("行程（照片只进车上工作；时间可拍照识别）") {
            VStack(alignment: .leading, spacing: 12) {
                tripLine(title: "开车", station: $work.kaicheStation,
                         date: $work.kaicheDate, clock: $work.kaicheClock,
                         type: $work.kaicheType, no: $work.kaicheCheci, key: "kaiche")
                Divider()
                tripLine(title: "到达", station: $work.daodaStation,
                         date: $work.daodaDate, clock: $work.daodaClock,
                         type: $work.daodaType, no: $work.daodaCheci, key: "daoda")
            }
        }
    }

    private func tripLine(title: String, station: Binding<String>, date: Binding<Date>,
                          clock: Binding<String>, type: Binding<String>, no: Binding<String>,
                          key: String) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(title).font(.system(size: 14, weight: .bold)).foregroundColor(.brand)
                Spacer()
            }
            HStack(spacing: 8) {
                Text("车站").font(.system(size: 12)).foregroundColor(.secondary).frame(width: 34, alignment: .leading)
                TextField("", text: station).textFieldStyle(.roundedBorder)
            }
            HStack(spacing: 8) {
                Text("时间").font(.system(size: 12)).foregroundColor(.secondary).frame(width: 34, alignment: .leading)
                DatePicker("", selection: date, displayedComponents: .date)
                    .labelsHidden()
                    .datePickerStyle(.compact)
                    .frame(width: 132)
                TextField("时:分", text: clock)
                    .keyboardType(.numbersAndPunctuation)
                    .textFieldStyle(.roundedBorder)
                    .frame(width: 78)
                PhotosPicker(selection: Binding(
                    get: { photoItem[key] },
                    set: { photoItem[key] = $0 }
                ), matching: .images) {
                    Image(systemName: "photo.on.rectangle").font(.system(size: 16))
                }
                .onChange(of: photoItem[key]) { item in
                    guard let item = item else { return }
                    Task {
                        if let data = try? await item.loadTransferable(type: Data.self) {
                            photoNote[key] = "已选 \(data.count / 1024) KB"
                            await upload(data: data, key: key)
                        }
                    }
                }
                Text(photoNote[key] ?? "未选")
                    .font(.system(size: 11)).foregroundColor(.secondary)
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
            photoNote[key] = "已上传 \(res.name)"
        } catch {
            photoNote[key] = "上传失败"
        }
    }

    // MARK: - 车辆参数
    private var carCard: some View {
        card("车辆参数（只进电子添乘）") {
            HStack(spacing: 10) {
                labeled("辆数", $coach.liangshu)
                labeled("总重", $coach.zongzhong)
                labeled("计长", $coach.jichang)
            }
        }
    }

    // MARK: - 文字
    private var textCard: some View {
        card("文字（只进电子添乘）") {
            VStack(alignment: .leading, spacing: 10) {
                textBlock("存在不足", text: $coach.buzu, items: model.presets.buzu)
                textBlock("改进建议", text: $coach.jianyi, items: model.presets.jianyi)
                textBlock("值乘亮点", text: $coach.liangdian, items: model.presets.liangdian)
            }
        }
    }

    private func textBlock(_ title: String, text: Binding<String>, items: [String]) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(title).font(.system(size: 13, weight: .semibold))
                Spacer()
                if !items.isEmpty {
                    Menu("选一条加入") {
                        ForEach(items, id: \.self) { item in
                            Button(item) {
                                text.wrappedValue = text.wrappedValue.isEmpty
                                    ? item : text.wrappedValue + "；" + item
                            }
                        }
                    }
                    .font(.system(size: 12))
                }
            }
            TextEditor(text: text)
                .frame(height: 62)
                .padding(6)
                .background(Color(red: 0.98, green: 0.99, blue: 1))
                .overlay(RoundedRectangle(cornerRadius: 8).stroke(Color(red: 0.85, green: 0.89, blue: 0.95)))
        }
    }

    // MARK: - 评分
    private var rateCard: some View {
        card("评分（点名称 −0.5，重置回 10）") {
            VStack(spacing: 8) {
                ForEach(CoachDraft.rateItems, id: \.self) { name in
                    HStack {
                        Button {
                            let cur = coach.scoreOf(name)
                            coach.scores[name] = max(0, cur - 0.5)
                        } label: {
                            Text(name)
                                .font(.system(size: 13, weight: .medium))
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 8)
                                .background(Color(red: 0.95, green: 0.97, blue: 1))
                                .overlay(RoundedRectangle(cornerRadius: 8)
                                    .stroke(Color(red: 0.81, green: 0.88, blue: 1)))
                        }
                        .buttonStyle(.plain)
                        Text(coach.scoreOf(name).truncatingRemainder(dividingBy: 1) == 0 ? String(Int(coach.scoreOf(name))) : String(format: "%.1f", coach.scoreOf(name)))
                            .font(.system(size: 17, weight: .bold))
                            .foregroundColor(scoreColor(coach.scoreOf(name)))
                            .frame(width: 52)
                        Button("重置") { coach.scores[name] = 10 }
                            .font(.system(size: 12))
                            .foregroundColor(.secondary)
                            .frame(width: 46)
                    }
                }
            }
        }
    }

    private func scoreColor(_ s: Double) -> Color {
        s >= 10 ? Color(red: 0.18, green: 0.42, blue: 1)
            : (s >= 9 ? Color(red: 0.94, green: 0.54, blue: 0.11) : Color(red: 0.86, green: 0.15, blue: 0.15))
    }

    // MARK: - 底部按钮
    private var actionBar: some View {
        VStack(spacing: 8) {
            HStack(spacing: 8) {
                fillButton("只填车上", target: "work", primary: false)
                fillButton("只填电子", target: "cc", primary: false)
                fillButton("两张都填", target: "both", primary: true)
            }
            if model.busy {
                ProgressView().padding(.top, 4)
            }
            if let err = model.errorText {
                Text(err).font(.system(size: 12)).foregroundColor(.red)
            } else if !model.jobMessage.isEmpty {
                Text(model.jobMessage).font(.system(size: 12)).foregroundColor(.secondary)
            }
        }
        .padding(.top, 6)
    }

    private func fillButton(_ title: String, target: String, primary: Bool) -> some View {
        Button {
            pendingTarget = target
            askTarget = target
        } label: {
            Text(title)
                .font(.system(size: 15, weight: .bold))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12)
                .background(primary ? Color.brand : Color(red: 0.93, green: 0.95, blue: 1))
                .foregroundColor(primary ? .white : .brand)
                .cornerRadius(12)
        }
        .buttonStyle(.plain)
        .disabled(model.busy)
    }

    private func targetTitle(_ target: String) -> String {
        switch target {
        case "work": return "只填「车上工作」"
        case "cc": return "只填「电子添乘」"
        default: return "两张都填"
        }
    }

    // MARK: - 提交
    private func run(target: String, mode: String) {
        askTarget = nil
        Task {
            if target == "work" || target == "both" {
                let payload = work.payload
                await model.fill(payload)
                if mode != "fill" { await model.submit(mode: "work", action: mode) }
            }
            if target == "cc" || target == "both" {
                let payload = coach.payload
                await model.fill(payload)
                if mode != "fill" { await model.submit(mode: "cc", action: mode) }
            }
        }
    }

    // MARK: - 小组件
    private func card<Content: View>(_ title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title)
                .font(.system(size: 14, weight: .bold))
                .foregroundColor(.brand)
            content()
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.white)
        .cornerRadius(14)
        .shadow(color: Color.brand.opacity(0.08), radius: 10, y: 4)
    }

    private func dismissKeyboard() {
        UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder),
                                       to: nil, from: nil, for: nil)
    }

    private func pickerRow(_ title: String, _ value: Binding<String>, _ options: [String],
                           emptyText: String = "请选择") -> some View {
        HStack(spacing: 8) {
            Text(title)
                .font(.system(size: 12))
                .foregroundColor(.secondary)
                .frame(width: 78, alignment: .leading)
            Menu {
                ForEach(options.filter { !$0.isEmpty }, id: \.self) { opt in
                    Button(opt) { value.wrappedValue = opt }
                }
            } label: {
                HStack(spacing: 4) {
                    Text(value.wrappedValue.isEmpty ? emptyText : value.wrappedValue)
                        .font(.system(size: 14))
                        .foregroundColor(value.wrappedValue.isEmpty ? Color.secondary : Color.primary)
                    Spacer(minLength: 2)
                    Image(systemName: "chevron.up.chevron.down")
                        .font(.system(size: 10))
                        .foregroundColor(.secondary)
                }
                .padding(.horizontal, 10)
                .frame(height: 34)
                .background(
                    RoundedRectangle(cornerRadius: 8)
                        .stroke(Color.gray.opacity(0.35), lineWidth: 1)
                )
            }
        }
    }

    private func row<Content: View>(_ title: String, @ViewBuilder content: () -> Content) -> some View {
        HStack(spacing: 8) {
            Text(title)
                .font(.system(size: 12))
                .foregroundColor(.secondary)
                .frame(width: 78, alignment: .leading)
            content()
                .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private func labeled(_ title: String, _ text: Binding<String>) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title).font(.system(size: 12)).foregroundColor(.secondary)
            TextField("", text: text)
                .keyboardType(.decimalPad)
                .textFieldStyle(.roundedBorder)
        }
    }
}
