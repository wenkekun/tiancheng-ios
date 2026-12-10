import SwiftUI
import PhotosUI
import UIKit

struct CarWorkView: View {
    @EnvironmentObject private var model: AppModel
    @State private var draft = WorkDraft()
    @State private var showShot = false
    @State private var showRecords = false
    @State private var kaicheItem: PhotosPickerItem?
    @State private var daodaItem: PhotosPickerItem?
    @State private var photoBusy = false
    @State private var photoNote = ""
    @State private var showCamera = false
    @State private var cameraStage = "drive"

    private var workJobs: [QueuedJob] {
        model.queue.filter { $0.kind == "work" }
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
                        Text("车上工作")
                            .font(.system(size: 22, weight: .bold))
                            .foregroundStyle(Color.textMain)
                        Text("添乘填报 · 断网也能先存手机")
                            .font(.system(size: 12))
                            .foregroundStyle(Color.textSub)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)

                    StatusBanner(state: bannerState, message: bannerText)

                    Card(title: "开车", accent: Color.brand) {
                        VStack(spacing: 12) {
                            FieldRow(title: "开车车次", text: $draft.kaicheCheci,
                                     placeholder: "如 D96", limit: 8)
                            FieldRow(title: "开车站", text: $draft.kaicheStation,
                                     placeholder: "最多 6 个字", limit: 6)
                            timePhotoBlock(title: "开车时间",
                                           date: $draft.kaicheDate,
                                           clock: $draft.kaicheClock,
                                           stage: "drive",
                                           item: $kaicheItem,
                                           photo: draft.kaichePhoto,
                                           uploaded: draft.kaicheUploaded)
                        }
                    }

                    Card(title: "到达", accent: Color.warn) {
                        VStack(spacing: 12) {
                            FieldRow(title: "到达车次", text: $draft.daodaCheci,
                                     placeholder: "如 D96", limit: 8)
                            FieldRow(title: "到达站", text: $draft.daodaStation,
                                     placeholder: "最多 6 个字", limit: 6)
                            timePhotoBlock(title: "到达时间",
                                           date: $draft.daodaDate,
                                           clock: $draft.daodaClock,
                                           stage: "arrive",
                                           item: $daodaItem,
                                           photo: draft.daodaPhoto,
                                           uploaded: draft.daodaUploaded)
                        }
                    }

                    if !photoNote.isEmpty {
                        Text(photoNote)
                            .font(.system(size: 11))
                            .foregroundStyle(Color.textSub)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(.horizontal, 2)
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
                                await model.loadScreenshot(mode: "work")
                                showShot = model.screenshot != nil
                            }
                        } label: {
                            Label("看页面", systemImage: "eye")
                                .font(.system(size: 12))
                        }
                        Spacer()
                        Text("连上电脑后照片自动上传、自动填写")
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
            .safeAreaInset(edge: .bottom) {
                bottomBar
            }
            .sheet(isPresented: $showShot) {
                if let img = model.screenshot { ScreenshotView(image: img) }
            }
            .sheet(isPresented: $showRecords) {
                RecordsView(kind: "work")
                    .environmentObject(model)
            }
            .sheet(isPresented: $showCamera) {
                CameraPicker { image in
                    Task { await handleImage(image, stage: cameraStage) }
                }
                .ignoresSafeArea()
            }
            .onChange(of: kaicheItem) { _ in
                Task { await handlePick(kaicheItem, stage: "drive") }
            }
            .onChange(of: daodaItem) { _ in
                Task { await handlePick(daodaItem, stage: "arrive") }
            }
            .task {
                if model.address.isEmpty == false && model.connected == false {
                    await model.connect()
                }
            }
            .onChange(of: model.connected) { connected in
                if connected {
                    Task { await uploadPendingPhotos(); await model.flushQueue() }
                }
            }
        }
    }

    // MARK: 记录区

    private var recordsCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("记录")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(Color.textSub)
                Spacer()
                Button {
                    showRecords = true
                } label: {
                    Text("共 \(workJobs.count) 条 ›")
                        .font(.system(size: 12))
                        .foregroundStyle(Color.brand)
                }
                .buttonStyle(.plain)
            }
            if workJobs.isEmpty {
                Text("还没有记录。填好点「存到手机」就会出现在这里。")
                    .font(.system(size: 12))
                    .foregroundStyle(Color.textSub)
            } else {
                ForEach(Array(workJobs.prefix(3))) { job in
                    HStack(alignment: .center, spacing: 8) {
                        VStack(alignment: .leading, spacing: 3) {
                            Text(job.summary)
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundStyle(Color.textMain)
                                .lineLimit(1)
                            Text(job.subtitle)
                                .font(.system(size: 11))
                                .foregroundStyle(Color.textSub)
                                .lineLimit(1)
                        }
                        Spacer()
                        StatusPill(text: job.stateText, color: job.stateColor)
                    }
                    .padding(.vertical, 2)
                    if job.id != workJobs.prefix(3).last?.id {
                        Divider().opacity(0.5)
                    }
                }
            }
        }
        .padding(14)
        .background(Color.cardBG)
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
    }

    // MARK: 底部按钮

    private var bottomBar: some View {
        HStack(spacing: 8) {
            BigButton(title: "存到手机", systemImage: "tray.and.arrow.down",
                      style: .secondary) {
                Task {
                    if model.connected {
                        await uploadPendingPhotos()
                    }
                    model.enqueue(work: draft)
                    photoNote = "已存到手机，连上电脑会自动上传照片并填写"
                }
            }
            BigButton(title: model.busy || photoBusy ? "处理中…" : "填到电脑",
                      systemImage: "square.and.arrow.down",
                      enabled: !model.busy && !photoBusy) {
                Task { await fillNow() }
            }
            BigButton(title: "新建一条", systemImage: "plus",
                      style: .ghost) {
                draft = WorkDraft()
                photoNote = ""
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(.ultraThinMaterial)
    }

    // MARK: 时间 + 照片

    @ViewBuilder
    private func timePhotoBlock(title: String, date: Binding<Date>, clock: Binding<String>,
                                stage: String, item: Binding<PhotosPickerItem?>,
                                photo: String?, uploaded: Bool) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 8) {
                Text(title)
                    .font(.system(size: 13))
                    .foregroundStyle(Color.textLabel)
                    .lineLimit(1)
                    .frame(width: 62, alignment: .trailing)

                DateField(date: date)
                    .frame(width: 108)

                ClockField(clock: clock)
                    .frame(width: 62)

                Button {
                    cameraStage = stage
                    showCamera = true
                } label: {
                    Image(systemName: "camera.fill")
                        .font(.system(size: 14))
                        .foregroundStyle(Color.brand)
                        .frame(width: 34, height: 34)
                        .background(Color.brandSoft)
                        .clipShape(RoundedRectangle(cornerRadius: 9))
                }
                .buttonStyle(.plain)

                PhotosPicker(selection: item, matching: .images) {
                    Image(systemName: "photo.on.rectangle")
                        .font(.system(size: 14))
                        .foregroundStyle(Color.brand)
                        .frame(width: 34, height: 34)
                        .background(Color.brandSoft)
                        .clipShape(RoundedRectangle(cornerRadius: 9))
                }
                .buttonStyle(.plain)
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
                Text("时间敲 4 位数字，0212 → 02:12")
                    .foregroundStyle(Color.textSub)
            }
            .font(.system(size: 11))
            .padding(.leading, 70)
        }
    }

    // MARK: 动作

    private func handlePick(_ item: PhotosPickerItem?, stage: String) async {
        guard let item else { return }
        photoBusy = true
        defer { photoBusy = false }
        do {
            guard let raw = try await item.loadTransferable(type: Data.self),
                  let img = UIImage(data: raw) else { return }
            await handleImage(img, stage: stage)
        } catch {
            photoNote = "照片读取失败：\(error.localizedDescription)"
        }
    }

    private func handleImage(_ img: UIImage, stage: String) async {
        photoBusy = true
        defer { photoBusy = false }
        let jpeg = img.jpegData(compressionQuality: 0.85) ?? Data()
        guard let name = try? PhotoStore.save(jpeg) else {
            photoNote = "照片保存失败"
            return
        }
        if stage == "drive" {
            draft.kaichePhoto = name
            draft.kaicheUploaded = false
        } else {
            draft.daodaPhoto = name
            draft.daodaUploaded = false
        }

        let found = await TimeOCR.recognize(img)
        if stage == "drive" {
            if !found.clock.isEmpty { draft.kaicheClock = found.clock }
            if !found.date.isEmpty, let d = parseDate(found.date) { draft.kaicheDate = d }
        } else {
            if !found.clock.isEmpty { draft.daodaClock = found.clock }
            if !found.date.isEmpty, let d = parseDate(found.date) { draft.daodaDate = d }
        }
        photoNote = found.clock.isEmpty ? "照片已存，没认出时间，请手动填" : "照片已存，时间已自动填好"

        if model.connected {
            await upload(stage: stage)
        } else {
            photoNote = "照片已存手机，连上电脑自动上传"
        }
    }

    private func uploadPendingPhotos() async {
        if draft.kaichePhoto != nil && !draft.kaicheUploaded && model.connected {
            await upload(stage: "drive")
        }
        if draft.daodaPhoto != nil && !draft.daodaUploaded && model.connected {
            await upload(stage: "arrive")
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
            if stage == "drive" { draft.kaicheUploaded = true } else { draft.daodaUploaded = true }
            if let dt = res.dt, !dt.isEmpty { apply(dt, toDrive: stage == "drive") }
            photoNote = "照片已上传到电脑"
        } catch {
            photoNote = "照片没传上去（\(error.localizedDescription)），连上电脑会再试"
        }
    }

    private func apply(_ dt: String, toDrive: Bool) {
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
        if model.connected {
            await uploadPendingPhotos()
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

struct StatusPill: View {
    let text: String
    let color: Color

    var body: some View {
        Text(text)
            .font(.system(size: 11, weight: .semibold))
            .foregroundStyle(color)
            .padding(.horizontal, 8)
            .padding(.vertical, 3)
            .background(color.opacity(0.12))
            .clipShape(Capsule())
    }
}

extension QueuedJob {
    var stateColor: Color { isPending ? Color.warn : Color.ok }
}

/// 相机拍照（模拟器没有相机，会回退到相册入口）
struct CameraPicker: UIViewControllerRepresentable {
    var onImage: (UIImage) -> Void

    func makeUIViewController(context: Context) -> UIImagePickerController {
        let picker = UIImagePickerController()
        picker.sourceType = UIImagePickerController.isSourceTypeAvailable(.camera) ? .camera : .photoLibrary
        picker.delegate = context.coordinator
        return picker
    }

    func updateUIViewController(_ uiViewController: UIImagePickerController, context: Context) {}

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    final class Coordinator: NSObject, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
        let parent: CameraPicker
        init(_ parent: CameraPicker) { self.parent = parent }

        func imagePickerController(_ picker: UIImagePickerController,
                                   didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]) {
            if let img = info[.originalImage] as? UIImage {
                parent.onImage(img)
            }
            picker.dismiss(animated: true)
        }

        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
            picker.dismiss(animated: true)
        }
    }
}
