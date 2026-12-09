import SwiftUI
import PhotosUI

struct CarWorkView: View {
    @EnvironmentObject private var model: AppModel
    @State private var draft = WorkDraft()
    @State private var showShot = false
    @State private var kaicheItem: PhotosPickerItem?
    @State private var daodaItem: PhotosPickerItem?
    @State private var photoBusy = false
    @State private var photoNote = ""

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    StatusBanner(state: model.jobState, message: model.jobMessage)

                    Card(title: "开车") {
                        FieldRow(title: "开车车次", text: $draft.kaicheCheci,
                                 placeholder: "如 D96", limit: 8)
                        FieldRow(title: "开车站", text: $draft.kaicheStation,
                                 placeholder: "最多 6 个字", limit: 6)
                        clockRow(title: "开车时间",
                                 date: $draft.kaicheDate,
                                 clock: $draft.kaicheClock,
                                 stage: "drive",
                                 item: $kaicheItem,
                                 photo: draft.kaichePhoto,
                                 uploaded: draft.kaicheUploaded)
                        if !photoNote.isEmpty {
                            Text(photoNote)
                                .font(.system(size: 11))
                                .foregroundStyle(Color.textSub)
                                .frame(maxWidth: .infinity, alignment: .leading)
                        }
                    }

                    Card(title: "到达") {
                        FieldRow(title: "到达车次", text: $draft.daodaCheci,
                                 placeholder: "如 D96", limit: 8)
                        FieldRow(title: "到达站", text: $draft.daodaStation,
                                 placeholder: "最多 6 个字", limit: 6)
                        clockRow(title: "到达时间",
                                 date: $draft.daodaDate,
                                 clock: $draft.daodaClock,
                                 stage: "arrive",
                                 item: $daodaItem,
                                 photo: draft.daodaPhoto,
                                 uploaded: draft.daodaUploaded)
                        Text("日期默认今天；时间直接敲 4 位数字，0212 → 02:12。")
                            .font(.system(size: 11))
                            .foregroundStyle(Color.textSub)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }

                    Card(title: "其他") {
                        FieldRow(title: "工号", text: $draft.gonghao,
                                 placeholder: "留空用页面默认 5503053",
                                 keyboard: .numberPad)
                    }

                    VStack(spacing: 10) {
                        BigButton(title: "存到手机（离线也能用）",
                                  systemImage: "tray.and.arrow.down.fill",
                                  style: .secondary) {
                            Task {
                                if model.connected {
                                    if draft.kaichePhoto != nil && !draft.kaicheUploaded { await upload(stage: "drive") }
                                    if draft.daodaPhoto != nil && !draft.daodaUploaded { await upload(stage: "arrive") }
                                }
                                model.enqueue(work: draft)
                                photoNote = "已存手机，连上电脑会自动上传照片并填写"
                            }
                        }

                        BigButton(title: model.busy || photoBusy ? "处理中…" : "填到电脑",
                                  systemImage: "square.and.arrow.down",
                                  enabled: !model.busy && !photoBusy) {
                            Task { await fillNow() }
                        }

                        if model.connected {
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
                                BigButton(title: "提交", systemImage: "paperplane.fill", style: .ghost) {
                                    Task { await model.submit(mode: "work", action: "submit") }
                                }
                            }
                            Text("程序只填不点提交；确认无误后再点「提交」。")
                                .font(.system(size: 11))
                                .foregroundStyle(Color.textSub)
                        } else {
                            Text("现在没连电脑：点「存到手机」，连上后会自动按顺序上传并填写。")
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
            .sheet(isPresented: $showShot) {
                if let img = model.screenshot { ScreenshotView(image: img) }
            }
            .onChange(of: kaicheItem) { _ in
                Task { await handlePick(kaicheItem, stage: "drive") }
            }
            .onChange(of: daodaItem) { _ in
                Task { await handlePick(daodaItem, stage: "arrive") }
            }
        }
    }

    // MARK: - 时间 + 照片行

    @ViewBuilder
    private func clockRow(title: String, date: Binding<Date>, clock: Binding<String>,
                          stage: String, item: Binding<PhotosPickerItem?>,
                          photo: String?, uploaded: Bool) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 8) {
                Text(title)
                    .font(.system(size: 14))
                    .foregroundStyle(Color.textMain)
                    .frame(width: 72, alignment: .leading)

                DatePicker("", selection: date, displayedComponents: .date)
                    .labelsHidden()
                    .environment(\.locale, Locale(identifier: "zh_CN"))

                ClockField(clock: clock)
                    .frame(width: 74)

                PhotosPicker(selection: item, matching: .images) {
                    Image(systemName: "camera.fill")
                        .font(.system(size: 15))
                        .foregroundStyle(Color.brand)
                        .frame(width: 36, height: 34)
                        .background(Color.brand.opacity(0.10))
                        .clipShape(RoundedRectangle(cornerRadius: 8))
                }
            }

            HStack(spacing: 6) {
                if photo == nil {
                    Text("○ 还没选照片")
                        .foregroundStyle(Color.textSub)
                } else if uploaded {
                    Text("✓ 照片已上传")
                        .foregroundStyle(Color.ok)
                } else {
                    Text("照片待上传")
                        .foregroundStyle(Color.warn)
                }
                if let c = clockWrapped(clock.wrappedValue), !c.isEmpty {
                    Text("识别时间 \(c)")
                        .foregroundStyle(Color.textSub)
                }
            }
            .font(.system(size: 11))
            .padding(.leading, 80)
        }
    }

    private func clockWrapped(_ s: String) -> String? { s.isEmpty ? nil : s }

    // MARK: - 照片处理

    private func handlePick(_ item: PhotosPickerItem?, stage: String) async {
        guard let item else { return }
        photoBusy = true
        defer { photoBusy = false }
        do {
            guard let raw = try await item.loadTransferable(type: Data.self),
                  let img = UIImage(data: raw) else { return }
            let jpeg = img.jpegData(compressionQuality: 0.85) ?? raw
            let name = try PhotoStore.save(jpeg)
            if stage == "drive" {
                draft.kaichePhoto = name
                draft.kaicheUploaded = false
            } else {
                draft.daodaPhoto = name
                draft.daodaUploaded = false
            }

            // 先本地认一遍，马上回填
            let found = await TimeOCR.recognize(img)
            if stage == "drive" {
                if !found.clock.isEmpty { draft.kaicheClock = found.clock }
                if !found.date.isEmpty { draft.kaicheDate = parseDate(found.date) ?? draft.kaicheDate }
            } else {
                if !found.clock.isEmpty { draft.daodaClock = found.clock }
                if !found.date.isEmpty { draft.daodaDate = parseDate(found.date) ?? draft.daodaDate }
            }
            photoNote = found.clock.isEmpty ? "照片已存，没认出时间，请手动填" : "照片已存，时间已填"

            if model.connected {
                await upload(stage: stage)
            } else {
                photoNote = "照片已存手机，连上电脑自动上传"
            }
        } catch {
            photoNote = "照片处理失败：\(error.localizedDescription)"
        }
    }

    private func upload(stage: String) async {
        let name = stage == "drive" ? draft.kaichePhoto : draft.daodaPhoto
        guard let name, let data = PhotoStore.load(name) else { return }
        let station = stage == "drive" ? draft.kaicheStation : draft.daodaStation
        let train = stage == "drive" ? draft.kaicheCheci : draft.daodaCheci
        let clock = stage == "drive" ? draft.kaicheClock : draft.daodaClock
        let date = stage == "drive" ? draft.kaicheDate : draft.daodaDate
        let when = "\(WorkDraft.ymd(date)) \(compact(clock))"
        do {
            let res = try await model.uploadPhoto(data, stage: stage, station: station,
                                                  train: train,
                                                  dep: draft.kaicheCheci.isEmpty ? train : draft.kaicheCheci,
                                                  arr: draft.daodaCheci.isEmpty ? train : draft.daodaCheci,
                                                  when: when)
            if stage == "drive" {
                draft.kaicheUploaded = true
                if let dt = res.dt, !dt.isEmpty { apply(dt, toDrive: true) }
            } else {
                draft.daodaUploaded = true
                if let dt = res.dt, !dt.isEmpty { apply(dt, toDrive: false) }
            }
            photoNote = "照片已上传到电脑"
        } catch {
            photoNote = "照片没传上去（\(error.localizedDescription)），连上电脑会再试"
        }
    }

    private func apply(_ dt: String, toDrive: Bool) {
        // "2026-12-10 12:57"
        let parts = dt.split(separator: " ")
        guard parts.count == 2 else { return }
        if let d = parseDate(String(parts[0])) {
            if toDrive { draft.kaicheDate = d } else { draft.daodaDate = d }
        }
        let t = String(parts[1]).replacingOccurrences(of: ":", with: "")
        if t.count == 4 {
            if toDrive { draft.kaicheClock = t } else { draft.daodaClock = t }
        }
    }

    private func parseDate(_ s: String) -> Date? {
        let f = DateFormatter()
        f.dateFormat = "yyyy-MM-dd"
        f.locale = Locale(identifier: "en_US_POSIX")
        return f.date(from: s)
    }

    private func compact(_ c: String) -> String {
        let d = c.filter { $0.isNumber }
        return d.count == 4 ? "\(d.prefix(2)):\(d.suffix(2))" : d
    }

    private func fillNow() async {
        // 有没传的照片先补传
        if draft.kaichePhoto != nil && !draft.kaicheUploaded && model.connected {
            await upload(stage: "drive")
        }
        if draft.daodaPhoto != nil && !draft.daodaUploaded && model.connected {
            await upload(stage: "arrive")
        }
        await model.fill(draft.payload)
    }
}

/// 4 位数字时间输入：0212 → 02:12
struct ClockField: View {
    @Binding var clock: String
    @State private var text = ""

    var body: some View {
        TextField("时:分", text: $text)
            .keyboardType(.numberPad)
            .multilineTextAlignment(.center)
            .font(.system(size: 15))
            .padding(.vertical, 8)
            .background(Color.pageBG)
            .clipShape(RoundedRectangle(cornerRadius: 9))
            .overlay(
                RoundedRectangle(cornerRadius: 9).stroke(Color.cardLine, lineWidth: 1)
            )
            .onAppear { text = Self.display(clock) }
            .onChange(of: text) { newValue in
                let digits = String(newValue.filter { $0.isNumber }.prefix(4))
                text = digits.count == 4 ? "\(digits.prefix(2)):\(digits.suffix(2))" : digits
                clock = digits
            }
            .onChange(of: clock) { newValue in
                let d = newValue.filter { $0.isNumber }
                if text.filter({ $0.isNumber }) != d { text = Self.display(newValue) }
            }
    }

    private static func display(_ clock: String) -> String {
        let d = clock.filter { $0.isNumber }
        return d.count == 4 ? "\(d.prefix(2)):\(d.suffix(2))" : d
    }
}

