import SwiftUI

struct SettingsView: View {
    @EnvironmentObject private var model: AppModel
    @State private var showAbout = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    Card(title: "连接") {
                        FieldRow(title: "程序地址", text: $model.address, placeholder: "https://zhongjilx.loca.lt")
                        FieldRow(title: "访问密码", text: $model.pin, placeholder: "默认 1234", keyboard: .numberPad)

                        HStack(spacing: 10) {
                            BigButton(title: "保存并重连", systemImage: "arrow.triangle.2.circlepath") {
                                Task { await model.connect() }
                            }
                            BigButton(title: "断开", style: .secondary) {
                                model.disconnect()
                            }
                        }
                    }

                    Card(title: "关于") {
                        HStack {
                            Text("连接状态")
                                .font(.system(size: 14))
                            Spacer()
                            Text(model.connected ? "已连接" : "未连接")
                                .font(.system(size: 14, weight: .semibold))
                                .foregroundStyle(model.connected ? Color.green : Color.textSub)
                        }
                        Divider().overlay(Color.cardLine)
                        HStack {
                            Text("后台任务").font(.system(size: 14))
                            Spacer()
                            Text(model.jobState).font(.system(size: 14, weight: .semibold))
                                .foregroundStyle(Color.textSub)
                        }
                        Divider().overlay(Color.cardLine)
                        Text("这个 App 是手机上操作「数智重机填报助手」的原生界面：填写和提交都由你电脑上的程序在后台执行，所以电脑必须开着、程序在运行、手机能连到它。")
                            .font(.system(size: 12))
                            .foregroundStyle(Color.textSub)
                            .fixedSize(horizontal: false, vertical: true)
                    }

                    Text("添乘填报助手 1.0.0")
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
