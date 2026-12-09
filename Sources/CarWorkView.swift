import SwiftUI

struct CarWorkView: View {
    @EnvironmentObject private var model: AppModel
    @State private var draft = WorkDraft()
    @State private var showShot = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    StatusBanner(state: model.jobState, message: model.jobMessage)

                    Card(title: "基本信息") {
                        FieldRow(title: "工号", text: $draft.gonghao,
                                 placeholder: "留空用页面默认 5503053",
                                 keyboard: .numberPad)
                        multiline("工作备注", text: $draft.remark, placeholder: "工作备注（可留空）")
                    }

                    Card(title: "开车") {
                        DateTimeRow(title: "日期 / 时间", date: $draft.kaicheDate, clock: $draft.kaicheClock)
                        FieldRow(title: "车站", text: $draft.kaicheStation,
                                 placeholder: "最多 6 个字", limit: 6)
                        FieldRow(title: "车次", text: $draft.kaicheCheci,
                                 placeholder: "如 D155", limit: 8)
                    }

                    Card(title: "到达") {
                        DateTimeRow(title: "日期 / 时间", date: $draft.daodaDate, clock: $draft.daodaClock)
                        FieldRow(title: "车站", text: $draft.daodaStation,
                                 placeholder: "最多 6 个字", limit: 6)
                        FieldRow(title: "车次", text: $draft.daodaCheci,
                                 placeholder: "如 D156", limit: 8)
                    }

                    VStack(spacing: 10) {
                        BigButton(title: "存到手机（离线也能用）",
                                  systemImage: "tray.and.arrow.down.fill",
                                  style: .secondary) {
                            model.enqueue(work: draft)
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
                                        await model.loadScreenshot(mode: "work")
                                        showShot = model.screenshot != nil
                                    }
                                }
                                BigButton(title: "暂存", systemImage: "tray.and.arrow.down", style: .secondary) {
                                    Task { await model.submit(mode: "work", action: "save") }
                                }
                            }
                            BigButton(title: "提交", systemImage: "paperplane.fill", style: .ghost) {
                                Task { await model.submit(mode: "work", action: "submit") }
                            }
                            Text("程序只填不点提交；确认无误后再点「提交」。")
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
            .navigationTitle("车上工作")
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
                    .frame(height: 76)
                    .scrollContentBackground(.hidden)
                    .background(Color.pageBG)
                    .clipShape(RoundedRectangle(cornerRadius: 10))
            }
            Divider().overlay(Color.cardLine)
        }
    }
}
