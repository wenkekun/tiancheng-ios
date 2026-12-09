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
                .tabItem { Label("杞︿笂宸ヤ綔", systemImage: "train.side.front.car") }
            CoachView()
                .tabItem { Label("瀹㈣溅娣讳箻", systemImage: "tram.fill") }
            SettingsView()
                .tabItem { Label("璁剧疆", systemImage: "gearshape") }
        }
        .tint(Color.brand)
        .onAppear {
            Task { await model.refreshState() }
        }
    }
}

// MARK: - 杩炴帴椤?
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
                                Text("濉?)
                                    .font(.system(size: 42, weight: .bold))
                                    .foregroundStyle(.white)
                            )
                            .shadow(color: Color.brand.opacity(0.35), radius: 14, x: 0, y: 8)

                        Text("娣讳箻濉姤鍔╂墜")
                            .font(.system(size: 26, weight: .bold))
                            .foregroundStyle(Color.textMain)
                        Text("杩炴帴浣犵數鑴戜笂鐨勫～鎶ョ▼搴?)
                            .font(.system(size: 14))
                            .foregroundStyle(Color.textSub)
                    }
                    .padding(.top, 60)

                    Card {
                        VStack(alignment: .leading, spacing: 14) {
                            Text("绋嬪簭鍦板潃")
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundStyle(Color.textSub)

                            TextField("https://zhongjilx.loca.lt", text: $model.address)
                                .keyboardType(.URL)
                                .textInputAutocapitalization(.never)
                                .autocorrectionDisabled()
                                .focused($focus)
                                .padding(12)
                                .background(RoundedRectangle(cornerRadius: 10).fill(Color.pageBG))

                            Text("璁块棶瀵嗙爜")
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundStyle(Color.textSub)

                            SecureField("榛樿 1234", text: $model.pin)
                                .keyboardType(.numberPad)
                                .padding(12)
                                .background(RoundedRectangle(cornerRadius: 10).fill(Color.pageBG))

                            HStack(spacing: 10) {
                                BigButton(title: model.busy ? "杩炴帴涓€? : "鎵撳紑", systemImage: "arrow.right.circle.fill",
                                          enabled: !model.busy) {
                                    focus = false
                                    Task { await model.connect() }
                                }
                                BigButton(title: "鎭㈠榛樿", style: .secondary) {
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

                    Text("榛樿鍦板潃 https://zhongjilx.loca.lt锛堢數鑴戜笂銆屾墜鏈虹増銆嶉〉绛炬樉绀虹殑鍏綉鍦板潃锛夈€俓n鍚屼竴涓?Wi-Fi 涓嬩篃鍙互濉數鑴戠殑灞€鍩熺綉鍦板潃锛屼緥濡?http://192.168.1.8:8765锛屾洿蹇€?)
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

// MARK: - 鎴浘鏍稿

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
            .navigationTitle("椤甸潰鎴浘")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("鍏抽棴") { dismiss() }
                }
            }
        }
    }
}
