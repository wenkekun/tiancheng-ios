import UIKit
import SwiftUI

struct RootView: View {
    @EnvironmentObject private var model: AppModel

    var body: some View {
        Group {
            if model.connected {
                MainTabView()
            } else {
                ConnectView()
            }
        }
        .animation(.easeInOut(duration: 0.2), value: model.connected)
    }
}

struct MainTabView: View {
    @EnvironmentObject private var model: AppModel

    var body: some View {
        TabView {
            CarWorkView()
                .tabItem { Label("车上工作", systemImage: "train.side.front.car") }
            CoachView()
                .tabItem { Label("客车添乘", systemImage: "tram.fill") }
            SettingsView()
                .tabItem { Label("设置", systemImage: "gearshape") }
        }
        .tint(Color.brand)
        .onAppear {
            Task { await model.refreshState() }
        }
    }
}

// MARK: - 连接页

struct ConnectView: View {
    @EnvironmentObject private var model: AppModel
    @FocusState private var focus: Bool

    var body: some View {
        ZStack {
            Color.pageBG.ignoresSafeArea()
            ScrollView {
                VStack(spacing: 22) {
                    VStack(spacing: 12) {
                        RoundedRectangle(cornerRadius: 22, style: .continuous)
                            .fill(LinearGradient(colors: [Color(hex: 0x3F7DFF), Color(hex: 0x1E4FD6)],
                                                 startPoint: .topLeading, endPoint: .bottomTrailing))
                            .frame(width: 84, height: 84)
                            .overlay(
                                Text("填")
                                    .font(.system(size: 42, weight: .bold))
                                    .foregroundStyle(.white)
                            )
                            .shadow(color: Color.brand.opacity(0.35), radius: 14, x: 0, y: 8)

                        Text("添乘填报助手")
                            .font(.system(size: 26, weight: .bold))
                            .foregroundStyle(Color.textMain)
                        Text("连接你电脑上的填报程序")
                            .font(.system(size: 14))
                            .foregroundStyle(Color.textSub)
                    }
                    .padding(.top, 60)

                    Card {
                        VStack(alignment: .leading, spacing: 14) {
                            Text("程序地址")
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundStyle(Color.textSub)

                            TextField("https://zhongjilx.loca.lt", text: $model.address)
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
                                BigButton(title: model.busy ? "连接中…" : "打开",
                                          systemImage: "arrow.right.circle.fill",
                                          enabled: !model.busy) {
                                    focus = false
                                    Task { await model.connect() }
                                }
                                BigButton(title: "恢复默认", style: .secondary) {
                                    model.resetAddress()
                                }
                            }

                            if let err = model.errorText {
                                Text(err)
                                    .font(.system(size: 12))
                                    .foregroundStyle(.red)
                            }
                        }
                    }

                    Text("默认地址 https://zhongjilx.loca.lt（电脑上「手机版」页签显示的公网地址）。\n同一个 Wi-Fi 下也可以填电脑的局域网地址，例如 http://192.168.1.8:8765，更快。")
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
