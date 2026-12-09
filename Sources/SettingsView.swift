import SwiftUI

struct SettingsView: View {
    @EnvironmentObject private var model: AppModel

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
                        Text("地址在电脑上「数智重机填报助手 → 手机版」页签里；公网访问已关闭，出门在外连不上是正常的。")
                            .font(.system(size: 11))
                            .foregroundStyle(Color.textSub)
                            .fixedSize(horizontal: false, vertical: true)
                    }

                    Card(title: "待上传（\(model.queue.count) 条）") {
                        if model.queue.isEmpty {
                            Text("没有待上传的记录。没连电脑时点「存到手机」，会先存在这里。")
                                .font(.system(size: 13))
                                .foregroundStyle(Color.textSub)
                                .fixedSize(horizontal: false, vertical: true)
                        } else {
                            ForEach(model.queue) { job in
                                HStack(spacing: 8) {
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(job.title)
                                            .font(.system(size: 13, weight: .semibold))
                                        Text(job.summary + (job.action == "submit" ? " · 自动提交" : " · 只填写"))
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
                                Text("连上电脑后会自动上传。").font(.system(size: 11))
                                    .foregroundStyle(Color.textSub)
                            }
                        }
                    }

                    Card(title: "上传时") {
                        Toggle(isOn: $model.autoSubmit) {
                            VStack(alignment: .leading, spacing: 2) {
                                Text("上传后自动提交").font(.system(size: 14))
                                Text("关：只填好，等你自己核对再提交（推荐）")
                                    .font(.system(size: 11))
                                    .foregroundStyle(Color.textSub)
                            }
                        }
                        .tint(Color.brand)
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
                            Text("电脑端任务").font(.system(size: 14))
                            Spacer()
                            Text(model.jobState).font(.system(size: 14, weight: .semibold))
                                .foregroundStyle(Color.textSub)
                        }
                        Divider().overlay(Color.cardLine)
                        Text("这个 App 是手机上操作「数智重机填报助手」的原生界面：填写和提交都由你电脑上的程序在后台执行，所以电脑要开着、程序在运行、手机和电脑在同一个 Wi-Fi。")
                            .font(.system(size: 12))
                            .foregroundStyle(Color.textSub)
                            .fixedSize(horizontal: false, vertical: true)
                    }

                    Text("添乘填报助手 1.1.0")
                        .font(.system(size: 12))
                        .foregroundStyle(Color.textSub)
                        .padding(.top, 6)
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
            }
            .background(Color.pageBG.ignoresSafeArea())
            .scrollDismissesKeyboard(.interactively)
            .navigationTitle("设置")
            .navigationBarTitleDisplayMode(.inline)
        }
    }
}
