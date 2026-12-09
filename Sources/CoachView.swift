import SwiftUI

struct CoachView: View {
    @EnvironmentObject private var model: AppModel
    @State private var draft = CoachDraft()
    @State private var showShot = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    StatusBanner(state: model.jobState, message: model.jobMessage)

                    Card(title: "机车与车次") {
                        Picker("机车型号", selection: $draft.model) {
                            ForEach(CoachDraft.models, id: \.self) { Text($0) }
                        }
                        .pickerStyle(.segmented)

                        FieldRow(title: "车号", text: $draft.number,
                                 placeholder: "4 位数字，如 0028",
                                 keyboard: .numberPad, limit: 4)

                        HStack(spacing: 8) {
                            Text("车次").font(.system(size: 14)).foregroundStyle(Color.textMain)
                            Spacer(minLength: 8)
                            Picker("", selection: $draft.checiType) {
                                ForEach(CoachDraft.checiTypes, id: \.self) { Text($0) }
                            }
                            .labelsHidden()
                            .pickerStyle(.menu)
                            TextField("4 位编号", text: $draft.checiNo)
                                .multilineTextAlignment(.trailing)
                                .keyboardType(.numberPad)
                                .font(.system(size: 15))
                                .frame(maxWidth: 110)
                                .onChange(of: draft.checiNo) { v in
                                    if v.count > 5 { draft.checiNo = String(v.prefix(5)) }
                                }
                        }
                        .padding(.vertical, 2)
                        Divider().overlay(Color.cardLine)
                        Text("例如 种类 C + 编号 1234 = C1234；种类选「无」就只填编号")
                            .font(.system(size: 11))
                            .foregroundStyle(Color.textSub)
                    }

                    Card(title: "运行") {
                        HStack(spacing: 8) {
                            Text("线别").font(.system(size: 14)).foregroundStyle(Color.textMain)
                            Spacer(minLength: 8)
                            Picker("", selection: $draft.line) {
                                ForEach(CoachDraft.lines, id: \.self) { Text($0) }
                            }
                            .labelsHidden()
                            .pickerStyle(.menu)
                        }
                        .padding(.vertical, 2)
                        Divider().overlay(Color.cardLine)

                        HStack(spacing: 8) {
                            Text("区间").font(.system(size: 14)).foregroundStyle(Color.textMain)
                            Spacer(minLength: 8)
                            TextField("起点", text: $draft.qujianA)
                                .multilineTextAlignment(.trailing)
                                .font(.system(size: 15))
                                .onChange(of: draft.qujianA) { v in
                                    if v.count > 6 { draft.qujianA = String(v.prefix(6)) }
                                }
                            Text("-").foregroundStyle(Color.textSub)
                            TextField("终点", text: $draft.qujianB)
                                .multilineTextAlignment(.trailing)
                                .font(.system(size: 15))
                                .onChange(of: draft.qujianB) { v in
                                    if v.count > 6 { draft.qujianB = String(v.prefix(6)) }
                                }
                        }
                        .padding(.vertical, 2)
                        Divider().overlay(Color.cardLine)

                        DateTimeRow(title: "开始", date: $draft.startDate, clock: $draft.startClock)
                        DateTimeRow(title: "结束", date: $draft.endDate, clock: $draft.endClock)

                        FieldRow(title: "辆数", text: $draft.liangshu, placeholder: "如 8", keyboard: .numberPad)
                        FieldRow(title: "总重", text: $draft.zongzhong, placeholder: "如 480", keyboard: .decimalPad)
                        FieldRow(title: "计长", text: $draft.jichang, placeholder: "如 24.5", keyboard: .decimalPad)
                    }

                    Card(title: "机班") {
                        FieldRow(title: "司机", text: $draft.crew,
                                 placeholder: "姓名，逗号隔开：刘安康,唐仁尧")
                        HStack(spacing: 8) {
                            Text("本指导组添乘").font(.system(size: 14)).foregroundStyle(Color.textMain)
                            Spacer(minLength: 8)
                            Picker("", selection: $draft.zhidao) {
                                Text("是").tag("是")
                                Text("否").tag("否")
                            }
                            .labelsHidden()
                            .pickerStyle(.segmented)
                            .frame(width: 120)
                        }
                        .padding(.vertical, 2)
                        Divider().overlay(Color.cardLine)
                        Text("按电脑上的配班表匹配工号，名字要和表里一致")
                            .font(.system(size: 11))
                            .foregroundStyle(Color.textSub)
                    }

                    Card(title: "文字与评分") {
                        multiline("存在不足", text: $draft.buzu, placeholder: "可留空；勾选停车对标时会自动补一句误差")
                        multiline("改进建议", text: $draft.jianyi, placeholder: "可留空")
                        multiline("值乘亮点", text: $draft.liangdian, placeholder: "可留空")
                        Text("勾选 = 该项扣一颗星（默认全部满星）")
                            .font(.system(size: 11))
                            .foregroundStyle(Color.textSub)
                        FlowChips(items: CoachDraft.rateItems, selected: draft.deduct) { item in
                            if draft.deduct.contains(item) { draft.deduct.remove(item) }
                            else { draft.deduct.insert(item) }
                        }
                    }

                    VStack(spacing: 10) {
                        BigButton(title: "存到手机（离线也能用）",
                                  systemImage: "tray.and.arrow.down.fill",
                                  style: .secondary) {
                            model.enqueue(coach: draft)
                        }

                        if model.connected {
                            BigButton(title: model.busy ? "处理中…" : "立即填到电脑",
                                      systemImage: "square.and.arrow.down",
                                      enabled: !model.busy) {
                                Task { await model.fill(draft.payload) }
                            }
                            HStack(spacing: 10) {
                                BigButton(title: "查看页面", systemImage: "eye", style: .secondary) {
                                    Task {
                                        await model.loadScreenshot(mode: "cc")
                                        showShot = model.screenshot != nil
                                    }
                                }
                                BigButton(title: "暂存", systemImage: "tray.and.arrow.down", style: .secondary) {
                                    Task { await model.submit(mode: "cc", action: "save") }
                                }
                            }
                            BigButton(title: "提交", systemImage: "paperplane.fill", style: .ghost) {
                                Task { await model.submit(mode: "cc", action: "submit") }
                            }
                            Text("提交前先「查看页面」核对一遍，签认情况程序自动选「认可」。")
                                .font(.system(size: 11))
                                .foregroundStyle(Color.textSub)
                        } else {
                            Text("现在没连电脑：点上面「存到手机」，连上后会自动按顺序上传并填写。")
                                .font(.system(size: 11))
                                .foregroundStyle(Color.textSub)
                        }
                    }

                    if let err = model.errorText {
                        Text(err)
                            .font(.system(size: 12))
                            .foregroundStyle(.red)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
            }
            .background(Color.pageBG.ignoresSafeArea())
            .scrollDismissesKeyboard(.interactively)
            .navigationTitle("客车添乘")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        Task { await model.refreshLogin() }
                    } label: {
                        Label("刷新登录", systemImage: "arrow.clockwise")
                    }
                }
            }
            .sheet(isPresented: $showShot) {
                if let img = model.screenshot { ScreenshotView(image: img) }
            }
        }
    }

    private func multiline(_ title: String, text: Binding<String>, placeholder: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title).font(.system(size: 14)).foregroundStyle(Color.textMain)
            ZStack(alignment: .topLeading) {
                if text.wrappedValue.isEmpty {
                    Text(placeholder)
                        .font(.system(size: 14))
                        .foregroundStyle(Color.textSub.opacity(0.7))
                        .padding(.horizontal, 8)
                        .padding(.vertical, 8)
                }
                TextEditor(text: text)
                    .font(.system(size: 14))
                    .frame(height: 66)
                    .scrollContentBackground(.hidden)
                    .background(Color.pageBG)
                    .clipShape(RoundedRectangle(cornerRadius: 10))
            }
            Divider().overlay(Color.cardLine)
        }
    }
}

// 自动换行的标签流
struct FlowChips: View {
    let items: [String]
    let selected: Set<String>
    let onTap: (String) -> Void

    var body: some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 108), spacing: 8)], spacing: 8) {
            ForEach(items, id: \.self) { item in
                Chip(text: item, selected: selected.contains(item)) { onTap(item) }
            }
        }
    }
}
