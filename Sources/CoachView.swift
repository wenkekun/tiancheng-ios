import SwiftUI

/// 电子添乘簿（客车添乘）
struct CoachView: View {
    @EnvironmentObject private var model: AppModel
    @State private var draft = CoachDraft()
    @State private var showShot = false
    @State private var showRecords = false

    private var lineOptions: [String] {
        model.presets.lines.isEmpty ? CoachDraft.lines : model.presets.lines
    }

    private var coachJobs: [QueuedJob] {
        model.queue.filter { $0.kind == "cc" }
    }

    private var bannerState: String {
        if !model.connected { return "idle" }
        return model.jobState == "idle" ? "done" : model.jobState
    }

    private var bannerText: String {
        if !model.connected {
            return model.queue.isEmpty
                ? "未连接电脑 · 可先填写、存到手机"
                : "未连接电脑 · 还有 \(model.queue.count) 条待上传"
        }
        return model.jobState == "idle" ? "已连接电脑 · 空闲" : model.jobMessage
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("电子添乘簿")
                            .font(.system(size: 22, weight: .bold))
                            .foregroundStyle(Color.textMain)
                        Text("客车添乘 · 填完存手机，连电脑自动填")
                            .font(.system(size: 12))
                            .foregroundStyle(Color.textSub)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .overlay(alignment: .topTrailing) {
                        Button("清空") { clearDraft() }
                            .font(.system(size: 13))
                            .foregroundStyle(Color.brand)
                    }

                    StatusBanner(state: bannerState, message: bannerText)

                    Card(title: "机车与行车", accent: Color.brand) {
                        VStack(spacing: 10) {
                            HStack(alignment: .bottom, spacing: 6) {
                                SegmentV(title: "机车型号", value: $draft.model, options: CoachDraft.models)
                                    .frame(width: 99)
                                FieldV(title: "车号", text: $draft.number,
                                       keyboard: .numberPad, limit: 4)
                                SegmentV(title: "车次", value: $draft.checiType, options: CoachDraft.checiTypes)
                                    .frame(width: 48)
                                FieldV(title: "车次号", text: $draft.checiNo,
                                       keyboard: .numbersAndPunctuation, limit: 5)
                            }

                            HStack(alignment: .bottom, spacing: 6) {
                                SegmentV(title: "线别", value: $draft.line, options: lineOptions)
                                    .frame(width: 92)
                                FieldV(title: "区间起点", text: $draft.qujianA, limit: 6)
                                FieldV(title: "区间终点", text: $draft.qujianB, limit: 6)
                            }

                            dateClockRow(title: "开始", date: $draft.startDate, clock: $draft.startClock)
                            dateClockRow(title: "结束", date: $draft.endDate, clock: $draft.endClock)

                            HStack(spacing: 6) {
                                FieldV(title: "辆数", text: $draft.liangshu, keyboard: .numberPad, limit: 3)
                                FieldV(title: "总重", text: $draft.zongzhong, keyboard: .decimalPad, limit: 6)
                                FieldV(title: "计长", text: $draft.jichang, keyboard: .decimalPad, limit: 6)
                            }

                            FieldV(title: "机班（两人，逗号隔开）", text: $draft.crew, limit: 20)

                            SegmentRow(title: "是否本指导组添乘", value: $draft.zhidao, options: ["是", "否"])
                        }
                    }

                    Card(title: "存在不足 / 改进建议 / 值乘亮点", accent: Color.brand) {
                        VStack(alignment: .leading, spacing: 12) {
                            presetBlock(title: "存在不足", text: $draft.buzu,
                                        options: model.presets.buzu,
                                        placeholder: "点下面「选一条加入」，可加多条")
                            presetBlock(title: "改进建议", text: $draft.jianyi,
                                        options: model.presets.jianyi,
                                        placeholder: "点下面「选一条加入」，可加多条")
                            presetBlock(title: "值乘亮点", text: $draft.liangdian,
                                        options: model.presets.liangdian,
                                        placeholder: "点下面「选一条加入」，可加多条")
                        }
                    }

                    Card(title: "评分", accent: Color.brand) {
                        VStack(alignment: .leading, spacing: 8) {
                            HStack {
                                Text("默认满分 10 星，点项点名称每次 −0.5，可连续点")
                                    .font(.system(size: 11))
                                    .foregroundStyle(Color.textSub)
                                Spacer()
                                Text("合计 \(scoreTotal) 分")
                                    .font(.system(size: 11, weight: .semibold))
                                    .foregroundStyle(Color.warnText)
                            }
                            ForEach(CoachDraft.rateItems, id: \.self) { item in
                                HStack(spacing: 10) {
                                    Button {
                                        deduct(item)
                                    } label: {
                                        Text(item)
                                            .font(.system(size: 13, weight: .semibold))
                                            .foregroundStyle(Color.brand)
                                            .frame(maxWidth: .infinity, minHeight: 34)
                                            .background(Color.brandSoft)
                                            .clipShape(RoundedRectangle(cornerRadius: 9))
                                    }
                                    .buttonStyle(.plain)

                                    Text(scoreText(draft.scoreOf(item)))
                                        .font(.system(size: 17, weight: .bold))
                                        .foregroundStyle(scoreColor(draft.scoreOf(item)))
                                        .frame(width: 44)

                                    Button {
                                        draft.scores[item] = nil
                                    } label: {
                                        Text("重置")
                                            .font(.system(size: 12))
                                            .foregroundStyle(Color.textSub)
                                            .frame(width: 36, height: 34)
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                            Text("扣「停车对标」时，存在不足里自动补「营业站对标不准，误差 X.X 米」（0.5~1.8 随机），与电脑版一致。")
                                .font(.system(size: 11))
                                .foregroundStyle(Color.textSub)
                                .padding(.top, 2)
                        }
                    }

                    recordsCard

                    if let err = model.errorText {
                        Text(err)
                            .font(.system(size: 12))
                            .foregroundStyle(.red)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }

                    HStack(spacing: 8) {
                        Button {
                            Task {
                                await model.loadScreenshot(mode: "cc")
                                showShot = model.screenshot != nil
                            }
                        } label: {
                            Label("看页面", systemImage: "eye")
                                .font(.system(size: 12))
                        }
                        Spacer()
                        Text("程序只填不点提交，核对后再自己提交")
                            .font(.system(size: 11))
                            .foregroundStyle(Color.textSub)
                    }
                    .padding(.horizontal, 4)
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
                .padding(.bottom, 96)
                .contentShape(Rectangle())
                .onTapGesture { hideKeyboard() }
            }
            .background(Color.pageBG.ignoresSafeArea())
            .scrollDismissesKeyboard(.immediately)
            .toolbar(.hidden, for: .navigationBar)
            .safeAreaInset(edge: .bottom) { bottomBar }
            .sheet(isPresented: $showShot) {
                if let img = model.screenshot { ScreenshotView(image: img) }
            }
            .sheet(isPresented: $showRecords) {
                RecordsView(kind: "cc").environmentObject(model)
            }
            .task {
                loadMemory()
                if model.address.isEmpty == false, !model.connected {
                    await model.connect()
                }
                await model.fetchPresets()
            }
            .onChange(of: draft.model) { v in UserDefaults.standard.set(v, forKey: "coach.model") }
            .onChange(of: draft.line) { v in UserDefaults.standard.set(v, forKey: "coach.line") }
            .onChange(of: draft.crew) { v in UserDefaults.standard.set(v, forKey: "coach.crew") }
            .onChange(of: model.connected) { connected in
                if connected {
                    Task {
                        await model.flushQueue()
                        await model.fetchPresets()
                    }
                }
            }
        }
    }

    // MARK: 组件

    @ViewBuilder
    private func dateClockRow(title: String, date: Binding<Date>, clock: Binding<String>) -> some View {
        HStack(alignment: .bottom, spacing: 6) {
            VStack(alignment: .leading, spacing: 5) {
                Text("\(title)日期")
                    .font(.system(size: 12))
                    .foregroundStyle(Color.textSub)
                DateField(date: date)
            }
            VStack(alignment: .leading, spacing: 5) {
                Text("\(title)时间")
                    .font(.system(size: 12))
                    .foregroundStyle(Color.textSub)
                ClockField(clock: clock)
            }
        }
    }

    @ViewBuilder
    private func presetBlock(title: String, text: Binding<String>,
                             options: [String], placeholder: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            TextAreaRow(title: title, text: text, placeholder: placeholder, minHeight: 60)
            Menu {
                if options.isEmpty {
                    Text("电脑上还没设预设")
                } else {
                    ForEach(options, id: \.self) { opt in
                        Button(opt) { append(opt, to: text) }
                    }
                }
            } label: {
                Text("+ 选一条加入")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(Color.brand)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(Color.brand.opacity(0.10))
                    .clipShape(Capsule())
            }
        }
    }

    private func append(_ text: String, to binding: Binding<String>) {
        let cur = binding.wrappedValue.trimmingCharacters(in: .whitespacesAndNewlines)
        binding.wrappedValue = cur.isEmpty ? text : cur + "；" + text
        if text.contains("停车对标") || text.contains("营业站对标") {
            // 「停车对标」扣星时电脑端会自动补误差句，这里不重复补
        }
    }

    // MARK: 记录

    private func deduct(_ item: String) {
        let cur = draft.scoreOf(item)
        draft.scores[item] = max(0, cur - 0.5)
    }

    private func scoreText(_ v: Double) -> String {
        String(format: "%.1f", v).replacingOccurrences(of: ".0", with: "")
    }

    private func scoreColor(_ v: Double) -> Color {
        if v >= 10 { return .brand }
        if v >= 9 { return .warnText }
        return .danger
    }

    private var scoreTotal: String {
        let total = CoachDraft.rateItems.reduce(0.0) { $0 + draft.scoreOf($1) }
        return String(format: "%.1f", total).replacingOccurrences(of: ".0", with: "")
    }

    private var recordsCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("记录")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(Color.textSub)
                Spacer()
                Button { showRecords = true } label: {
                    Text("共 \(coachJobs.count) 条 ›")
                        .font(.system(size: 12))
                        .foregroundStyle(Color.brand)
                }
                .buttonStyle(.plain)
            }
            if coachJobs.isEmpty {
                Text("还没有记录。填好点「存到手机」会出现在这里。")
                    .font(.system(size: 12))
                    .foregroundStyle(Color.textSub)
            } else {
                ForEach(Array(coachJobs.prefix(3))) { job in
                    HStack {
                        VStack(alignment: .leading, spacing: 3) {
                            Text(job.summary)
                                .font(.system(size: 14, weight: .semibold))
                                .lineLimit(1)
                            Text(job.subtitle)
                                .font(.system(size: 11))
                                .foregroundStyle(Color.textSub)
                                .lineLimit(1)
                        }
                        Spacer()
                        StatusPill(text: job.stateText, color: job.isPending ? Color.warn : Color.ok)
                    }
                    if job.id != coachJobs.prefix(3).last?.id {
                        Divider().opacity(0.5)
                    }
                }
            }
        }
        .padding(14)
        .background(Color.cardBG)
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
    }

    // MARK: 底部

    private var bottomBar: some View {
        HStack(spacing: 8) {
            BigButton(title: "存到手机", systemImage: "tray.and.arrow.down", style: .secondary) {
                model.enqueue(coach: draft)
            }
            BigButton(title: model.busy ? "处理中…" : "填到电脑",
                      systemImage: "square.and.arrow.down", enabled: !model.busy) {
                Task { await model.fill(draft.payload) }
            }
            BigButton(title: "新建一条", systemImage: "plus", style: .ghost) {
                draft = CoachDraft()
                loadMemory()
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(.ultraThinMaterial)
    }

    private func clearDraft() {
        let keepModel = draft.model
        let keepLine = draft.line
        let keepCrew = draft.crew
        draft = CoachDraft()
        draft.model = keepModel
        draft.line = keepLine
        draft.crew = keepCrew
    }

    private func loadMemory() {
        let d = UserDefaults.standard
        if let m = d.string(forKey: "coach.model"), CoachDraft.models.contains(m) { draft.model = m }
        if let l = d.string(forKey: "coach.line"), !l.isEmpty { draft.line = l }
        if let c = d.string(forKey: "coach.crew"), !c.isEmpty { draft.crew = c }
    }
}
