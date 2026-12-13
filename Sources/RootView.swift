import UIKit
import SwiftUI

struct RootView: View {
    @EnvironmentObject private var model: AppModel

    var body: some View {
        MainTabView()
    }
}

struct MainTabView: View {
    @EnvironmentObject private var model: AppModel
    @State private var showConnect = false

    var body: some View {
        VStack(spacing: 0) {
            TabView {
                CarWorkView()
                    .tabItem { Label("车上工作", systemImage: "train.side.front.car") }
                CoachView()
                    .tabItem { Label("电子添乘簿", systemImage: "tram.fill") }
                SettingsView()
                    .tabItem { Label("设置", systemImage: "gearshape") }
            }
            .tint(Color.brand)
        }
        .sheet(isPresented: $showConnect) {
            ConnectView()
        }
        .onAppear {
            if model.connected {
                Task {
                    await model.refreshState()
                    await model.flushQueue()
                }
            }
        }
    }
}

// MARK: - 未连接时的提示条

struct OfflineBar: View {
    @EnvironmentObject private var model: AppModel
    @Binding var showConnect: Bool

    var body: some View {
        HStack(spacing: 8) {
            Circle()
                .fill(Color.orange)
                .frame(width: 8, height: 8)
            Text(model.queue.isEmpty ? "未连接电脑（可先填写、存到手机）"
                                     : "未连接电脑 · 待上传 \(model.queue.count) 条")
                .font(.system(size: 12))
                .foregroundStyle(Color.textMain)
                .lineLimit(1)
            Spacer(minLength: 6)
            Button {
                showConnect = true
            } label: {
                Text("连接")
                    .font(.system(size: 12, weight: .semibold))
                    .padding(.horizontal, 12)
                    .padding(.vertical, 5)
                    .background(Capsule().fill(Color.brand.opacity(0.12)))
                    .foregroundStyle(Color.brand)
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 7)
        .background(Color.orange.opacity(0.10))
    }
}

// MARK: - 连接页

struct ConnectView: View {
    @EnvironmentObject private var model: AppModel
    @Environment(\.dismiss) private var dismiss
    @FocusState private var focus: Bool

    var body: some View {
        NavigationStack {
            ZStack {
                Color.pageBG.ignoresSafeArea()
                ScrollView {
                    VStack(spacing: 22) {
                        VStack(spacing: 12) {
                            RoundedRectangle(cornerRadius: 22, style: .continuous)
                                .fill(LinearGradient(colors: [Color(hex: 0x3F7DFF), Color(hex: 0x1E4FD6)],
                                                     startPoint: .topLeading, endPoint: .bottomTrailing))
                                .frame(width: 76, height: 76)
                                .overlay(
                                    Text("填")
                                        .font(.system(size: 38, weight: .bold))
                                        .foregroundStyle(.white)
                                )
                                .shadow(color: Color.brand.opacity(0.35), radius: 12, x: 0, y: 6)

                            Text("连接电脑")
                                .font(.system(size: 22, weight: .bold))
                                .foregroundStyle(Color.textMain)
                            Text("手机和电脑连同一个 Wi-Fi，地址填电脑上显示的局域网地址")
                                .font(.system(size: 13))
                                .foregroundStyle(Color.textSub)
                                .multilineTextAlignment(.center)
                        }
                        .padding(.top, 28)

                        Card {
                            VStack(alignment: .leading, spacing: 14) {
                                Text("程序地址（局域网）")
                                    .font(.system(size: 13, weight: .semibold))
                                    .foregroundStyle(Color.textSub)

                                TextField("http://192.168.1.8:8765", text: $model.address)
                                    .keyboardType(.URL)
                                    .textInputAutocapitalization(.never)
                                    .autocorrectionDisabled()
                                    .focused($focus)
                                    .padding(12)
                                    .background(RoundedRectangle(cornerRadius: 10).fill(Color.pageBG))

                                Text("访问密码")
                                    .font(.system(size: 13, weight: .semibold))
                                    .foregroundStyle(Color.textSub)

                                SecureField("默认 1234", text: $model.pin)
                                    .keyboardType(.numberPad)
                                    .padding(12)
                                    .background(RoundedRectangle(cornerRadius: 10).fill(Color.pageBG))

                                HStack(spacing: 10) {
                                    BigButton(title: model.busy ? "连接中…" : "连接",
                                              systemImage: "arrow.right.circle.fill",
                                              enabled: !model.busy) {
                                        focus = false
                                        Task {
                                            await model.connect()
                                            if model.connected { dismiss() }
                                        }
                                    }
                                    BigButton(title: "清空", style: .secondary) {
                                        model.resetAddress()
                                    }
                                }

                                if let err = model.errorText {
                                    Text(err)
                                        .font(.system(size: 12))
                                        .foregroundStyle(.red)
                                }

                                if !model.queue.isEmpty {
                                    Divider().overlay(Color.cardLine)
                                    Text("连上后会自动上传 \(model.queue.count) 条已保存的记录（按保存顺序）。")
                                        .font(.system(size: 12))
                                        .foregroundStyle(Color.textSub)
                                }
                            }
                        }

                        Text("地址在电脑上「数智重机填报助手 → 手机版」页签里显示，形如 http://192.168.1.8:8765。\n公网访问已关闭，出门在外连不上是正常的。")
                            .font(.system(size: 12))
                            .foregroundStyle(Color.textSub)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(.horizontal, 4)
                    }
                    .padding(.horizontal, 20)
                    .padding(.bottom, 40)
                }
                .scrollDismissesKeyboard(.interactively)
            }
            .navigationTitle("连接电脑")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("关闭") { dismiss() }
                }
            }
        }
    }
}

// MARK: - 截图核对

struct ScreenshotView: View {
    @Environment(\.dismiss) private var dismiss
    let image: UIImage

    var body: some View {
        NavigationStack {
            ScrollView([.horizontal, .vertical]) {
                Image(uiImage: image)
                    .resizable()
                    .aspectRatio(contentMode: .fit)
                    .frame(maxWidth: .infinity)
            }
            .navigationTitle("页面截图")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("关闭") { dismiss() }
                }
            }
        }
    }
}
