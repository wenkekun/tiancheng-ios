import SwiftUI
import PhotosUI
import UIKit

/// 合并页：一张表同时喂「车上工作」和「电子添乘」。布局按设计稿：状态条 + 卡片 + 多列。
private struct ViewerName: Identifiable {
    let id: String
}

struct MergeFormView: View {
    /// 非 nil 表示在编辑一条已有记录（保存时覆盖它，而不是新增）
    @State private var editing: LocalRecord? = nil
    @Environment(\.dismiss) private var dismissSelf
    @State private var showLeaveAsk = false
    @Environment(\.scenePhase) private var scenePhase

    init(editing: LocalRecord? = nil) {
        _editing = State(initialValue: editing)
        guard let r = editing else { return }
        let (w, c, files, notes) = Self.drafts(from: r)
        _work = State(initialValue: w)
        _coach = State(initialValue: c)
        _photoFile = State(initialValue: files)
        _photoNote = State(initialValue: notes)
    }

    /// 把一条记录拆成表单四块草稿（初始化与「记录里点编辑」共用一份逻辑）
    private static func drafts(from r: LocalRecord)
    -> (WorkDraft, CoachDraft, [String: String], [String: String]) {
        var w = WorkDraft()
        w.kaicheStation = r.kaicheStation
        w.kaicheDate = Self.parseDate(r.kaicheDate)
        w.kaicheClock = r.kaicheClock
        w.kaicheType = r.kaicheType.isEmpty ? "无" : r.kaicheType
        w.kaicheCheci = r.kaicheNo
        w.daodaStation = r.daodaStation
        w.daodaDate = Self.parseDate(r.daodaDate)
        w.daodaClock = r.daodaClock
        w.daodaType = r.daodaType.isEmpty ? "无" : r.daodaType
        w.daodaCheci = r.daodaNo

        var c = CoachDraft()
        c.model = r.model
        c.number = r.number
        c.checiType = r.checiType.isEmpty ? "无" : r.checiType
        c.checiNo = r.checiNo
        c.line = r.line
        c.crew = r.crew
        c.zhidao = r.zhidao
        c.liangshu = r.liangshu
        c.zongzhong = r.zongzhong
        c.jichang = r.jichang
        c.buzu = r.buzu
        c.jianyi = r.jianyi
        c.liangdian = r.liangdian
        c.scores = r.scores

        var files: [String: String] = [:]
        var notes: [String: String] = [:]
        if let n = r.kaichePhoto { files["kaiche"] = n; notes["kaiche"] = "已存手机" }
        if let n = r.daodaPhoto { files["daoda"] = n; notes["daoda"] = "已存手机" }
        return (w, c, files, notes)
    }

    /// 把一条记录直接填进当前表单（不弹新页）
    private func fill(with r: LocalRecord?) {
        editing = r
        askTarget = nil
        photoItem = [:]
        guard let r else {
            work = WorkDraft()
            coach = CoachDraft()
            photoFile = [:]
            photoNote = [:]
            return
        }
        let (w, c, files, notes) = Self.drafts(from: r)
        work = w
        coach = c
        photoFile = files
        photoNote = notes
    }

    private static func parseDate(_ s: String) -> Date {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.dateFormat = "yyyyMMdd"
        return f.date(from: s) ?? Date()
    }

    @EnvironmentObject private var model: AppModel
    @State private var work = WorkDraft()
    @State private var coach = CoachDraft()
    @State private var askTarget: String? = nil
    @State private var pendingTarget = ""
    @State private var photoItem: [String: PhotosPickerItem] = [:]
    @State private var photoNote: [String: String] = [:]
    @State private var photoFile: [String: String] = [:]
    @State private var showRecords = false
    @State private var pendingEdit: LocalRecord? = nil
    @State private var showReplaceAsk = false
    @State private var draftBanner = false
    @State private var didRestore = false          // 恢复只做一次，避免切 tab 回来又覆盖
    @State private var draftSavedAt: Date? = nil   // 可见提示：草稿写到哪儿了
    @State private var draftTask: Task<Void, Never>? = nil
    @State private var datePickerKey: String? = nil
    @State private var viewerName: String? = nil
    @ObservedObject private var store = RecordStore.shared
    @Namespace private var segNS

    private let brands = ["FXD3J", "FXD1J", "KZ25TA"]
    /// 车次种类：优先用电脑上同步来的预设，没同步过才用内置默认
    private var types: [String] {
        let t = (model.presets.types ?? []).filter { !$0.isEmpty }
        return t.isEmpty ? ["无", "C", "D", "0D", "DJ"] : t
    }
    private let rateNames = ["仪容仪表", "出退勤作业", "调车作业", "平稳操纵", "机车操纵", "停车对标",
                             "确认信号及彻底瞭望", "呼唤应答及车机联控", "按图行车", "行车安全措施执行"]

    /// 编辑模式下：当前表单是否和原记录不一样
    private var isDirty: Bool {
        guard let r = editing else { return false }
        let pairs: [(String, String)] = [
            (work.kaicheStation, r.kaicheStation),
            (work.daodaStation, r.daodaStation),
            (WorkDraft.combine(work.kaicheType, work.kaicheCheci), r.kaicheNo),
            (WorkDraft.combine(work.daodaType, work.daodaCheci), r.daodaNo),
            (coach.model, r.model),
            (coach.number, r.number),
            (coach.line, r.line),
            (coach.crew, r.crew),
            (coach.liangshu, r.liangshu),
            (coach.zongzhong, r.zongzhong),
            (coach.jichang, r.jichang),
            (coach.buzu, r.buzu),
            (coach.jianyi, r.jianyi),
            (coach.liangdian, r.liangdian),
        ]
        return pairs.contains { $0.0 != $0.1 }
    }


    /// 固定在导航栏下方、不随内容滚动：连接状态条
    @ViewBuilder private var pinnedTop: some View {
        VStack(alignment: .leading, spacing: 8) {
            statusStrip
            if draftBanner {
                HStack(spacing: 6) {
                    Image(systemName: "clock.arrow.circlepath")
                        .font(.system(size: 12))
                    Text("已恢复上次填到一半的内容")
                        .font(.system(size: 12))
                    Spacer()
                    Button("丢弃") {
                        RecordStore.shared.clearDraft()
                        fill(with: nil)
                        draftBanner = false
                    }
                    .font(.system(size: 12, weight: .medium))
                    .foregroundColor(Color(red: 0.78, green: 0.19, blue: 0.22))
                }
                .foregroundColor(.brand)
                .padding(.horizontal, 10)
                .padding(.vertical, 7)
                .background(Color(red: 0.92, green: 0.95, blue: 1.0))
                .cornerRadius(9)
            }
            if let t = draftSavedAt {
                Text("草稿已自动保存 \(Self.hhmmss(t))")
                    .font(.system(size: 10))
                    .foregroundStyle(Color.textHint)
            }
        }
        .padding(.horizontal, 14)
        .padding(.top, 8)
        .padding(.bottom, 6)
        .background(Color(red: 0.96, green: 0.97, blue: 0.99))
    }

    @ViewBuilder private var formsChunk: some View {
        kaicheTrip
        daodaTrip
        carCard
    }

    @ViewBuilder private var textChunk: some View {
        textCard
        rateCard
    }

    /// 固定在页面最下方、不随内容滚动：本机记录入口 + 四个动作按钮
    @ViewBuilder private var pinnedBottom: some View {
        VStack(spacing: 8) {
            recordsBar
            actionBar
        }
        .padding(.horizontal, 14)
        .padding(.top, 8)
        .padding(.bottom, 6)
        .background(Color(red: 0.96, green: 0.97, blue: 0.99))
        .overlay(alignment: .top) {
            Rectangle()
                .fill(Color.black.opacity(0.07))
                .frame(height: 0.5)
        }
    }
    var body: some View {
        layeredBody
            .onAppear { restoreDraftIfAny() }
            .onChange(of: formSignature) { _ in scheduleDraftSave() }
            .onChange(of: scenePhase) { phase in
                // 切后台/锁屏时立刻存一次草稿，不等 1.5 秒防抖
                if phase != .active { writeDraft() }
            }
    }

    private var layeredBody: some View {
        sheetLayer
            .environment(\.locale, Locale(identifier: "zh_CN"))
            .background(Color(red: 0.96, green: 0.97, blue: 0.99))
    }

    private var sheetLayer: some View {
        coverLayer
            .interactiveDismissDisabled(editing != nil && isDirty)
            .simultaneousGesture(TapGesture().onEnded { dismissKeyboard() })
            .sheet(isPresented: $showRecords) {
                AnyView(
                    RecordsListView(onEdit: { rec in
                        showRecords = false
                        // 表单里还有没保存的内容，先问一句，别把人刚填的东西冲掉
                        if isDirty && editing?.id != rec.id {
                            pendingEdit = rec
                            showReplaceAsk = true
                        } else {
                            fill(with: rec)
                        }
                    })
                    .environmentObject(model)
                )
            }
    }

    private var coverLayer: some View {
        alertLayer
            .fullScreenCover(item: Binding(
                get: { viewerName.map { ViewerName(id: $0) } },
                set: { viewerName = $0?.id }
            )) { ref in AnyView(photoViewer(ref.id)) }
    }

    private var alertLayer: some View {
        mainScroll
            .alert("这条记录改过，要保存吗？", isPresented: $showLeaveAsk) {
                Button("保存") { saveToPhone(); dismissSelf() }
                Button("不保存", role: .destructive) { dismissSelf() }
                Button("取消", role: .cancel) { }
            } message: {
                Text("不保存的话，这次修改无效，记录保持原样。")
            }
    }

    private var mainScroll: some View {
        NavigationView {
            VStack(spacing: 0) {
                pinnedTop
                ScrollView {
                    VStack(alignment: .leading, spacing: 12) {
                        basicCard
                        formsChunk
                        textChunk
                    }
                    .padding(.horizontal, 14)
                    .padding(.top, 4)
                    .padding(.bottom, 14)
                }
                .confirmationDialog(targetTitle(pendingTarget), isPresented: Binding(
                    get: { askTarget != nil },
                    set: { if !$0 { askTarget = nil } }
                ), titleVisibility: .visible) {
                    Button("仅填入") { run(target: pendingTarget, mode: "fill") }
                    Button("填入并暂存") { run(target: pendingTarget, mode: "save") }
                    Button("填入并提交") { run(target: pendingTarget, mode: "submit") }
                    Button("取消", role: .cancel) { askTarget = nil }
                }

                pinnedBottom
            }
            .navigationTitle("添乘填报")
            .navigationBarTitleDisplayMode(.inline)
            .alert("表单里还有没保存的内容", isPresented: $showReplaceAsk) {
                Button("替换成这条") {
                    fill(with: pendingEdit)
                    pendingEdit = nil
                }
                Button("取消", role: .cancel) { pendingEdit = nil }
            } message: {
                Text("点「替换成这条」会用记录覆盖当前表单；点「取消」保留现在填的内容。")
            }
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    if editing != nil {
                        Button {
                            if isDirty { showLeaveAsk = true } else { dismissSelf() }
                        } label: {
                            Image(systemName: "xmark")
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundColor(.brand)
                        }
                    }
                }
            }
        }
        .navigationViewStyle(.stack)
    }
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
                        .padding(2)
                        .frame(height: 34)
                        .background(Color(red: 0.94, green: 0.96, blue: 0.99))
                        .cornerRadius(9)
                    }
                }
            }
        }
    }

    // MARK: - 行程卡
    private static func dateText(_ d: Date) -> String {
        let f = DateFormatter()
        f.dateFormat = "yyyy-MM-dd"
        return f.string(from: d)
    }

    @ViewBuilder private var kaicheTrip: some View {
        tripCard(title: "开车", key: "kaiche",
                 station: $work.kaicheStation, date: $work.kaicheDate,
                 clock: $work.kaicheClock, type: $work.kaicheType, no: $work.kaicheCheci)
    }

    @ViewBuilder private var daodaTrip: some View {
        tripCard(title: "到达", key: "daoda",
                 station: $work.daodaStation, date: $work.daodaDate,
                 clock: $work.daodaClock, type: $work.daodaType, no: $work.daodaCheci)
    }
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
                    box(TextField("", text: clock).keyboardType(.numberPad))
                        .frame(width: 84)
                        .onChange(of: clock.wrappedValue) { v in
                            let digits = v.filter { $0.isNumber }
                            if digits.count == 4 {
                                let hh = digits.prefix(2)
                                let mm = digits.suffix(2)
                                let fixed = "\(hh):\(mm)"
                                if clock.wrappedValue != fixed { clock.wrappedValue = fixed }
                            } else if digits.count > 4 {
                                clock.wrappedValue = String(digits.prefix(4))
                            }
                        }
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
                                photoNote[key] = "正在识别…"
                                await loadPhoto(data: data, key: key)
                            }
                        }
                    }
                    Button {
                        if let n = photoFile[key] { RecordStore.shared.deletePhoto(n) }
                        photoFile[key] = nil
                        photoItem[key] = nil
                        photoNote[key] = nil
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .font(.system(size: 15))
                            .foregroundColor(Color(red: 0.72, green: 0.75, blue: 0.8))
                    }
                    .buttonStyle(.plain)
                    .opacity(photoFile[key] == nil && photoItem[key] == nil ? 0.35 : 1.0)

                    if let name = photoFile[key] {
                        Button {
                            viewerName = name
                        } label: {
                            Text("查看照片")
                                .font(.system(size: 13, weight: .medium))
                                .foregroundColor(.brand)
                                .frame(maxWidth: .infinity)
                                .frame(height: 34)
                                .background(Color(red: 0.92, green: 0.95, blue: 1.0))
                                .cornerRadius(8)
                        }
                        .buttonStyle(.plain)
                    } else {
                        Text("查看照片")
                            .font(.system(size: 13, weight: .medium))
                            .foregroundColor(Color(red: 0.75, green: 0.78, blue: 0.83))
                            .frame(maxWidth: .infinity)
                            .frame(height: 34)
                            .background(Color(red: 0.95, green: 0.96, blue: 0.97))
                            .cornerRadius(8)
                    }
                }
                if let note = photoNote[key], !note.isEmpty {
                    Text(note)
                        .font(.system(size: 11))
                        .foregroundColor(.secondary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
        }
    }

    /// 选完照片：只存手机，并立刻在手机本地识别照片上的时间（不联网、不传电脑）
    private func loadPhoto(data: Data, key: String) async {
        if let name = RecordStore.shared.savePhoto(data, recordID: "draft", kind: key) {
            photoFile[key] = name
            photoNote[key] = "已存手机 · 识别中…"
            await recognize(key: key)
        } else {
            photoNote[key] = "保存失败"
        }
    }
    /// 点「识别」才跑 OCR（后台线程，失败只提示不崩）
    private func recognize(key: String) async {
        guard let name = photoFile[key], let data = RecordStore.shared.photoData(name) else { return }
        photoNote[key] = "识别中…"
        let fmt = DateFormatter()
        fmt.dateFormat = "yyyy-MM-dd"
        let hit = await Task.detached(priority: .userInitiated) { () -> (Date, String)? in
            guard let t = PhotoOCR.timeFrom(data) else { return nil }
            return (t.date, t.clock)
        }.value
        guard let t = hit else {
            photoNote[key] = "没认出时间，请手填"
            return
        }
        if key == "kaiche" {
            work.kaicheDate = t.0
            work.kaicheClock = t.1
        } else {
            work.daodaDate = t.0
            work.daodaClock = t.1
        }
        photoNote[key] = "已识别 \(fmt.string(from: t.0)) \(t.1)"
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
            textBox(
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
                                .lineLimit(2)
                                .minimumScaleFactor(0.8)
                                .multilineTextAlignment(.center)
                                .fixedSize(horizontal: false, vertical: true)
                                .padding(.vertical, 9)
                                .frame(maxWidth: .infinity)
                                .background(Color(red: 0.94, green: 0.97, blue: 1.0))
                                .cornerRadius(8)
                        }
                        .buttonStyle(.plain)
                        Text(scoreText(coach.scoreOf(name)))
                            .font(.system(size: 17, weight: .bold))
                            .foregroundColor(scoreColor(coach.scoreOf(name)))
                            .frame(width: 44, alignment: .trailing)
                            .fixedSize()
                        Button {
                            coach.scores[name] = 10
                        } label: {
                            Text("重置")
                                .font(.system(size: 11))
                                .foregroundColor(.secondary)
                                .padding(.vertical, 6)
                                .frame(width: 40)
                        }
                        .buttonStyle(.plain)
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
        Button { saveToPhone() } label: {
            HStack(spacing: 6) {
                Image(systemName: "tray.and.arrow.down.fill").font(.system(size: 14))
                Text("保存").font(.system(size: 15, weight: .semibold))
            }
            .foregroundColor(.white)
            .frame(maxWidth: .infinity)
            .frame(height: 46)
            .background(Color.brand)
            .cornerRadius(10)
        }
        .disabled(model.busy)
    }

    private func fillButton(_ title: String, target: String, primary: Bool) -> some View {
        Button {
            if target == "save" {
                saveToPhone()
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
            // 照片只进「车上工作」：填之前先把两张照片传到电脑的照片文件夹
            if target == "work" || target == "both" {
                await uploadPhotosIfNeeded()
            }
            if target == "both" {
                // 两张表合成**一条** payload 上传，电脑端一次入库、字段齐全
                var merged = work.payload
                for (k, v) in coach.payload where k != "mode" {
                    merged[k] = v
                }
                merged["mode"] = "both"
                await model.fillNow(merged)
                if mode != "fill" { await model.submit(mode: "both", action: mode) }
            } else if target == "work" {
                await model.fillNow(work.payload)
                if mode != "fill" { await model.submit(mode: "work", action: mode) }
            } else if target == "cc" {
                await model.fillNow(coach.payload)
                if mode != "fill" { await model.submit(mode: "cc", action: mode) }
            }
        }
    }

    /// 把已选照片先发到电脑（失败不阻断填表）。
    private func uploadPhotosIfNeeded() async {
        let depTrain = WorkDraft.combine(work.kaicheType, work.kaicheCheci)
        let arrTrain = WorkDraft.combine(work.daodaType, work.daodaCheci)
        if let path = work.kaichePhoto,
           let data = try? Data(contentsOf: URL(fileURLWithPath: path)), !data.isEmpty {
            _ = try? await model.uploadPhoto(data, stage: "drive",
                                             station: work.kaicheStation,
                                             train: depTrain, dep: depTrain, arr: arrTrain,
                                             when: WorkDraft.ymd(work.kaicheDate))
        }
        if let path = work.daodaPhoto,
           let data = try? Data(contentsOf: URL(fileURLWithPath: path)), !data.isEmpty {
            _ = try? await model.uploadPhoto(data, stage: "arrive",
                                             station: work.daodaStation,
                                             train: arrTrain, dep: depTrain, arr: arrTrain,
                                             when: WorkDraft.ymd(work.daodaDate))
        }
    }

    // MARK: - 本机记录入口 + 存到手机
    private var recordsBar: some View {
        Button { showRecords = true } label: {
            HStack(spacing: 8) {
                Image(systemName: "tray.full").font(.system(size: 13))
                Text("本机记录 \(store.records.count) 条").font(.system(size: 13, weight: .semibold))
                Spacer()
                Text("查看 / 上传").font(.system(size: 12)).foregroundColor(.secondary)
                Image(systemName: "chevron.right").font(.system(size: 11)).foregroundColor(.secondary)
            }
            .foregroundColor(.brand)
            .padding(.horizontal, 12)
            .frame(height: 42)
            .background(Color.white)
            .cornerRadius(12)
        }
    }

    private func photoViewer(_ name: String) -> some View {
        ZStack {
            Color.black.ignoresSafeArea()
            if let data = RecordStore.shared.photoData(name), let img = UIImage(data: data) {
                Image(uiImage: img).resizable().scaledToFit()
            }
            VStack {
                HStack {
                    Spacer()
                    Button { viewerName = nil } label: {
                        Image(systemName: "xmark.circle.fill")
                            .font(.system(size: 26))
                            .foregroundColor(.white.opacity(0.85))
                    }
                    .padding(16)
                }
                Spacer()
            }
        }
    }

    // MARK: - 草稿：填到一半被系统杀掉 / 来电切走，回来接着填
    /// 上一次「保存」或「清空」时的表单指纹；等于当前指纹说明没有未保存的变化
    @State private var cleanSignature: String = ""

    /// 表单里有没有值得存草稿的内容（新建记录时 isDirty 恒为 false，不能拿它判断）
    private var hasContent: Bool {
        if !work.kaicheStation.isEmpty || !work.daodaStation.isEmpty { return true }
        if !work.kaicheCheci.isEmpty || !work.daodaCheci.isEmpty { return true }
        if !coach.number.isEmpty || !coach.line.isEmpty { return true }
        if !coach.crew.isEmpty { return true }
        if !coach.liangshu.isEmpty || !coach.zongzhong.isEmpty || !coach.jichang.isEmpty { return true }
        if !coach.buzu.isEmpty || !coach.jianyi.isEmpty || !coach.liangdian.isEmpty { return true }
        if !photoFile.isEmpty { return true }
        return coach.scores.values.contains { $0 != 10 }
    }

    private static func hhmmss(_ d: Date) -> String {
        let f = DateFormatter()
        f.dateFormat = "HH:mm:ss"
        return f.string(from: d)
    }

    /// 表单指纹：任何一个字段变了就变，用来触发草稿自动保存
    private var formSignature: String {
        [
            work.kaicheStation, work.kaicheClock, work.kaicheType, work.kaicheCheci,
            WorkDraft.ymd(work.kaicheDate),
            work.daodaStation, work.daodaClock, work.daodaType, work.daodaCheci,
            WorkDraft.ymd(work.daodaDate),
            coach.model, coach.number, coach.checiType, coach.checiNo,
            coach.line, coach.crew, coach.zhidao,
            coach.liangshu, coach.zongzhong, coach.jichang,
            coach.buzu, coach.jianyi, coach.liangdian,
            photoFile["kaiche"] ?? "", photoFile["daoda"] ?? "",
            String(describing: coach.scores)
        ].joined(separator: "\u{1}")
    }

    private func scheduleDraftSave() {
        draftTask?.cancel()
        draftTask = Task {
            try? await Task.sleep(nanoseconds: 1_500_000_000)
            if Task.isCancelled { return }
            await MainActor.run { writeDraft() }
        }
    }

    private func writeDraft() {
        // 编辑已有记录时不写草稿：草稿只服务于「新建」这条路径
        guard editing == nil else { return }
        guard hasContent, formSignature != cleanSignature else {
            RecordStore.shared.clearDraft()
            draftSavedAt = nil
            return
        }
        RecordStore.shared.saveDraft(formRecord())
        draftSavedAt = Date()
    }

    private func restoreDraftIfAny() {
        guard !didRestore else { return }
        didRestore = true
        guard editing == nil else { return }
        guard let d = RecordStore.shared.loadDraft() else { return }
        let (w, c, files, notes) = Self.drafts(from: d)
        work = w
        coach = c
        photoFile = files
        photoNote = notes
        draftBanner = true
        cleanSignature = ""
    }

    /// 把当前表单拼成一条 LocalRecord（保存与草稿共用同一套映射）
    private func formRecord() -> LocalRecord {
        var r = editing ?? LocalRecord()
        if editing == nil {
            r.mode = "both"
            r.status = .pending
        }
        r.model = coach.model
        r.number = coach.number
        r.checiType = coach.checiType
        r.checiNo = coach.checiNo
        r.line = coach.line
        r.crew = coach.crew
        r.zhidao = coach.zhidao
        r.kaicheStation = work.kaicheStation
        r.kaicheDate = WorkDraft.ymd(work.kaicheDate)
        r.kaicheClock = work.kaicheClock
        r.kaicheType = work.kaicheType
        r.kaicheNo = work.kaicheCheci
        r.daodaStation = work.daodaStation
        r.daodaDate = WorkDraft.ymd(work.daodaDate)
        r.daodaClock = work.daodaClock
        r.daodaType = work.daodaType
        r.daodaNo = work.daodaCheci
        r.liangshu = coach.liangshu
        r.zongzhong = coach.zongzhong
        r.jichang = coach.jichang
        r.buzu = coach.buzu
        r.jianyi = coach.jianyi
        r.liangdian = coach.liangdian
        r.scores = coach.scores
        return r
    }

    private func saveToPhone() {
        var r = formRecord()
        if let name = photoFile["kaiche"], name != r.kaichePhoto,
           let d = RecordStore.shared.photoData(name) {
            r.kaichePhoto = RecordStore.shared.savePhoto(d, recordID: r.id, kind: "kaiche")
        }
        if let name = photoFile["daoda"], name != r.daodaPhoto,
           let d = RecordStore.shared.photoData(name) {
            r.daodaPhoto = RecordStore.shared.savePhoto(d, recordID: r.id, kind: "daoda")
        }
        RecordStore.shared.upsert(r)
        RecordStore.shared.clearDraft()
        draftBanner = false
        model.jobMessage = editing == nil
            ? "已存到手机（共 \(RecordStore.shared.records.count) 条），到「本机记录」里选提交"
            : "已保存修改"
        model.errorText = nil
        if editing == nil {
            photoFile = [:]
            photoNote = [:]
        }
        cleanSignature = formSignature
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

    /// 多行输入框：高度随内容长，最小 88pt（放得下 3 行）
    private func textBox<Content: View>(_ content: Content) -> some View {
        content
            .font(.system(size: 14))
            .padding(.horizontal, 8)
            .padding(.vertical, 8)
            .frame(minHeight: 88, alignment: .topLeading)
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
            withAnimation(.easeInOut(duration: 0.18)) { coach.zhidao = title }
        } label: {
            ZStack {
                if on {
                    RoundedRectangle(cornerRadius: 7)
                        .fill(Color.brand)
                        .matchedGeometryEffect(id: "segThumb", in: segNS)
                }
                Text(title)
                    .font(.system(size: 13, weight: on ? .semibold : .regular))
                    .foregroundColor(on ? .white : .secondary)
            }
            .frame(maxWidth: .infinity)
            .frame(height: 30)
        }
        .buttonStyle(.plain)
    }

    private func menu(_ value: Binding<String>, _ options: [String]) -> some View {
        Picker("", selection: value) {
            ForEach(options.filter { !$0.isEmpty }, id: \.self) { opt in
                Text(opt).tag(opt)
            }
        }
        .pickerStyle(.menu)
        .labelsHidden()
        .frame(maxWidth: .infinity, alignment: .leading)
        .frame(height: 34)
        .background(Color(red: 0.97, green: 0.98, blue: 1.0))
        .overlay(
            RoundedRectangle(cornerRadius: 8)
                .stroke(Color.gray.opacity(0.28), lineWidth: 1)
        )
        .cornerRadius(8)
    }
    private func clearAll() {
        work = WorkDraft()
        coach = CoachDraft()
        photoItem = [:]
        photoNote = [:]
        photoFile = [:]
        draftBanner = false
        RecordStore.shared.clearDraft()
        cleanSignature = formSignature
    }

    private func dismissKeyboard() {
        UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder),
                                       to: nil, from: nil, for: nil)
    }
}
