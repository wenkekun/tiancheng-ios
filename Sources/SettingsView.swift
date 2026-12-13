import SwiftUI

struct SettingsView: View {
    @EnvironmentObject private var model: AppModel

    private var pendingJobs: [QueuedJob] { model.queue.filter { $0.isPending } }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    Card(title: "连接（同一 Wi-Fi）") {
                        FieldRow(title: "程序地址", text: $model.address, placeholder: "http://192.168.1.8:8765")
                        FieldRow(title: "访问密码", text: $model.pin, placeholder: "默认 1234", keyboard: .numberPad)

                        HStack(spacing: 10) {
                            BigButton(title: "保存并连接", systemImage: "arrow.triangle.2.circlepath",
                                      enabled: !model.busy) {
                                Task { await model.connect() }
                            }
                            BigButton(title: "断开", style: .secondary) {
                                model.disconnect()
                            }
                        }
                        Text("地址在电脑上「数智重机填报助手 → 手机版」页签里；只走局域网，出门在外连不上是正常的。")
                            .font(.system(size: 11))
                            .foregroundStyle(Color.textSub)
                            .fixedSize(horizontal: false, vertical: true)
                    }

                    Card(title: "待上传（\(pendingJobs.count) 条）") {
                        if pendingJobs.isEmpty {
                            Text("没有待上传的记录。没连电脑时点「存到手机」，会先存在手机里，连上自动补传。")
                                .font(.system(size: 13))
                                .foregroundStyle(Color.textSub)
                                .fixedSize(horizontal: false, vertical: true)
                        } else {
                            ForEach(pendingJobs) { job in
                                HStack(spacing: 8) {
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(job.summary)
                                            .font(.system(size: 13, weight: .semibold))
                                        Text(job.subtitle)
                                            .font(.system(size: 11))
                                            .foregroundStyle(Color.textSub)
                                            .lineLimit(1)
                                    }
                                    Spacer()
                                    Button {
                                        model.removeJob(job.id)
                                    } label: {
                                        Image(systemName: "trash")
                                            .font(.system(size: 13))
                                            .foregroundStyle(Color.textSub)
                                    }
                                }
                                .padding(.vertical, 3)
                                Divider().overlay(Color.cardLine)
                            }

                            HStack(spacing: 10) {
                                BigButton(title: model.syncing ? "上传中…" : "立即上传",
                                          systemImage: "arrow.up.circle.fill",
                                          enabled: model.connected && !model.syncing) {
                                    Task { await model.flushQueue() }
                                }
                                BigButton(title: "清空", style: .secondary) {
                                    model.clearQueue()
                                }
                            }
                            if !model.connected {
                                Text("连上电脑后会自动按顺序上传并填写。")
                                    .font(.system(size: 11))
                                    .foregroundStyle(Color.textSub)
                            }
                        }
                    }

                    Card(title: "预设（从电脑同步）") {
                        Text("文字三条、线别、车次种类都来自电脑上的「预设…」；在电脑改完，点下面同步，手机立刻用新的。")
                            .font(.system(size: 12))
                            .foregroundStyle(Color.textSub)
                            .fixedSize(horizontal: false, vertical: true)
                        BigButton(title: "从电脑同步预设",
                                  systemImage: "arrow.down.circle.fill",
                                  enabled: model.connected && !model.busy) {
                            Task { await model.syncPresets() }
                        }
                        if !model.presetsMessage.isEmpty {
                            Text(model.presetsMessage)
                                .font(.system(size: 11))
                                .foregroundStyle(model.presetsMessage.hasPrefix("同步失败") ? Color.danger : Color.textSub)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        Text("当前：存在不足 \(model.presets.buzu.count) 条 · 改进建议 \(model.presets.jianyi.count) 条 · 值乘亮点 \(model.presets.liangdian.count) 条 · 线别 \(model.presets.lines.count) 条")
                            .font(.system(size: 11))
                            .foregroundStyle(Color.textSub)
                            .fixedSize(horizontal: false, vertical: true)
                    }

                    Card(title: "说明") {
                        Text("两页都只「填好」不自动提交：填到电脑后请核对页面，确认无误再自己点提交。记录存在手机里，杀后台也不会丢。")
                            .font(.system(size: 12))
                            .foregroundStyle(Color.textSub)
                            .fixedSize(horizontal: false, vertical: true)
                    }

                    Card(title: "关于") {
                        HStack {
                            Text("连接状态").font(.system(size: 14))
                            Spacer()
                            Text(model.connected ? "已连接" : "未连接")
                                .font(.system(size: 14, weight: .semibold))
                                .foregroundStyle(model.connected ? Color.green : Color.textSub)
                        }
                        Divider().overlay(Color.cardLine)
                        HStack {
                            Text("记录总数").font(.system(size: 14))
                            Spacer()
                            Text("\(model.queue.count) 条").font(.system(size: 14, weight: .semibold))
                                .foregroundStyle(Color.textSub)
                        }
                        Divider().overlay(Color.cardLine)
                        Text("这个 App 是手机上操作「数智重机填报助手」的原生界面：填写由你电脑上的程序在后台执行，所以电脑要开着、程序在运行、手机和电脑在同一个 Wi-Fi。")
                            .font(.system(size: 12))
                            .foregroundStyle(Color.textSub)
                            .fixedSize(horizontal: false, vertical: true)
                    }

                    Text("添乘填报助手 1.3.4")
                        .font(.system(size: 12))
                        .foregroundStyle(Color.textSub)
                        .padding(.top, 6)
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
                .contentShape(Rectangle())
                .onTapGesture { hideKeyboard() }
            }
            .background(Color.pageBG.ignoresSafeArea())
            .scrollDismissesKeyboard(.immediately)
            .navigationTitle("设置")
            .navigationBarTitleDisplayMode(.inline)
        }
    }
}
