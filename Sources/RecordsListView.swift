import SwiftUI

private struct PhotoRef: Identifiable {
    let id: String
}

/// 本机记录：看照片 / 编辑已存表格 / 单条上传 / 全部上传 / 删除
struct RecordsListView: View {
    @EnvironmentObject var model: AppModel
    @Environment(\.dismiss) private var dismiss

    /// 外部接管「编辑」：把记录直接填回首页表单，而不是再弹一层
    var onEdit: ((LocalRecord) -> Void)? = nil

    init(onEdit: ((LocalRecord) -> Void)? = nil) {
        self.onEdit = onEdit
    }

    @ObservedObject private var store = RecordStore.shared
    @State private var working = false
    @State private var tip = ""
    @State private var editing: LocalRecord? = nil
    @State private var confirmDelete: LocalRecord? = nil
    @State private var preview: PhotoRef? = nil
    @State private var submitPick: LocalRecord? = nil

    var body: some View {
        NavigationView {
            List {

                if store.records.isEmpty {
                    Text("还没有记录。填好点「存到手机」就会出现在这里。")
                        .font(.system(size: 13))
                        .foregroundColor(.secondary)
                        .padding(.vertical, 8)
                } else {
                    ForEach(store.records) { rec in
                        row(rec)
                    }
                }
            }
            .listStyle(.plain)
            .navigationTitle("记录（\(store.records.count)）")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("关闭") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(working ? "上传中…" : "全部上传") { uploadAll() }
                        .disabled(working || store.records.isEmpty)
                }
            }
            .safeAreaInset(edge: .bottom) {
                if !tip.isEmpty {
                    Text(tip)
                        .font(.system(size: 12))
                        .foregroundColor(.secondary)
                        .padding(10)
                        .frame(maxWidth: .infinity)
                        .background(Color.white.opacity(0.9))
                }
            }
            .sheet(item: $editing) { rec in
                MergeFormView(editing: rec)
                    .environmentObject(model)
            }
            .confirmationDialog(submitPick.map { "提交「\($0.title)」到电脑" } ?? "提交到电脑",
                                isPresented: Binding(
                                    get: { submitPick != nil },
                                    set: { if !$0 { submitPick = nil } }
                                ), titleVisibility: .visible) {
                Button("只填车上工作") { pick("work") }
                Button("只填电子添乘") { pick("cc") }
                Button("两张都填（先车上，再电子）") { pick("both") }
                Button("取消", role: .cancel) { submitPick = nil }
            } message: {
                Text("提交会驱动电脑上的程序去填对应页面，电脑要开着、连着同一个 Wi-Fi。")
            }
            .fullScreenCover(item: $preview) { ref in
                photoViewer(ref.id)
            }
        }
    }

    private func row(_ rec: LocalRecord) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                Text(rec.title)
                    .font(.system(size: 15, weight: .semibold))
                Spacer()
                Button { submitPick = rec } label: {
                    Text(rec.status == .uploaded ? "重传" : "提交")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundColor(Color.brand)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(Capsule().fill(Color.brand.opacity(0.08)))
                }
                .buttonStyle(.plain)
                .disabled(working)
            }
            Text(rec.subtitle)
                .font(.system(size: 12))
                .foregroundColor(.secondary)

            HStack(spacing: 8) {
                thumb(rec.kaichePhoto, label: "开车")
                thumb(rec.daodaPhoto, label: "到达")
                Spacer()
            }

            HStack(spacing: 12) {
                Button {
                if let handler = onEdit {
                    handler(rec)
                } else {
                    editing = rec
                }
            } label: {
                    Text("编辑").font(.system(size: 13, weight: .medium))
                        .foregroundColor(Color.brand)
                        .frame(width: 62, height: 32)
                        .background(
                            Capsule().fill(Color.white)
                                .overlay(Capsule().stroke(Color.brand.opacity(0.7), lineWidth: 1))
                        )
                }
                .buttonStyle(.plain)

                Text(rec.status == .uploaded ? "已上传" : "未上传")
                    .font(.system(size: 12))
                    .foregroundColor(rec.status == .uploaded ? Color(red: 0.11, green: 0.55, blue: 0.31) : .secondary)

                Spacer(minLength: 24)

                Button { confirmDelete = rec } label: {
                    HStack(spacing: 3) {
                        Image(systemName: "trash").font(.system(size: 11, weight: .semibold))
                        Text("删除").font(.system(size: 13, weight: .semibold))
                    }
                    .foregroundColor(Color(red: 0.78, green: 0.19, blue: 0.22))
                    .frame(width: 70, height: 32)
                    .background(
                        Capsule().fill(Color(red: 0.99, green: 0.93, blue: 0.93))
                            .overlay(Capsule().stroke(Color(red: 0.88, green: 0.45, blue: 0.45), lineWidth: 1))
                    )
                }
                .buttonStyle(.plain)
            }
        }        .padding(.vertical, 4)
        .confirmationDialog("确定删除这条记录？", isPresented: Binding(
            get: { confirmDelete?.id == rec.id },
            set: { if !$0 { confirmDelete = nil } }
        ), titleVisibility: .visible) {
            Button("删除", role: .destructive) {
                store.remove(rec)
                confirmDelete = nil
            }
            Button("取消", role: .cancel) { confirmDelete = nil }
        } message: {
            Text("删掉之后手机上就找不回来了。")
        }
    }

    @ViewBuilder
    private func thumb(_ name: String?, label: String) -> some View {
        if let name = name, let data = store.photoData(name), let img = UIImage(data: data) {
            Image(uiImage: img)
                .resizable()
                .scaledToFill()
                .frame(width: 52, height: 52)
                .clipShape(RoundedRectangle(cornerRadius: 8))
                .overlay(Text(label).font(.system(size: 9)).foregroundColor(.white)
                    .padding(2).background(Color.black.opacity(0.35))
                    .cornerRadius(4).padding(3), alignment: .bottomLeading)
                .onTapGesture { preview = PhotoRef(id: name) }
        }
    }

    private func photoViewer(_ name: String) -> some View {
        ZStack {
            Color.black.ignoresSafeArea()
            if let data = store.photoData(name), let img = UIImage(data: data) {
                Image(uiImage: img)
                    .resizable()
                    .scaledToFit()
            }
            VStack {
                HStack {
                    Spacer()
                    Button {
                        preview = nil
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .font(.system(size: 26))
                            .foregroundColor(.white.opacity(0.85))
                    }
                    .padding(16)
                }
                Spacer()
            }
        }
    }

    private func statusText(_ s: LocalRecord.Status) -> String {
        switch s {
        case .draft: return "草稿"
        case .pending: return "待上传"
        case .uploaded: return "已上传"
        }
    }

    private func statusColor(_ s: LocalRecord.Status) -> Color {
        switch s {
        case .draft: return Color(red: 0.93, green: 0.94, blue: 0.96)
        case .pending: return Color(red: 1.0, green: 0.95, blue: 0.83)
        case .uploaded: return Color(red: 0.88, green: 0.96, blue: 0.90)
        }
    }

    private func pick(_ target: String) {
        guard let rec = submitPick else { return }
        submitPick = nil
        upload(rec, mode: target)
    }

    private func upload(_ rec: LocalRecord, mode: String = "both") {
        guard !working else { return }
        working = true
        tip = "正在提交 \(rec.title)…"
        Task {
            let ok = await model.uploadLocal(rec, action: "save", mode: mode)
            await MainActor.run {
                working = false
                tip = ok ? "\(rec.title) 已填入电脑" : (model.errorText ?? "提交失败")
            }
        }
    }

    private func uploadAll() {
        guard !working else { return }
        working = true
        Task {
            var done = 0
            for rec in RecordStore.shared.records where rec.status != .uploaded {
                await MainActor.run { tip = "正在上传 \(done + 1)/\(RecordStore.shared.records.filter { $0.status != .uploaded }.count)…" }
                if await model.uploadLocal(rec, action: "save") { done += 1 }
            }
            await MainActor.run {
                working = false
                tip = "已上传 \(done) 条"
            }
        }
    }
}
