import SwiftUI

private struct PhotoRef: Identifiable {
    let id: String
    let names: [String]
}

/// 本机记录：看照片 / 编辑已存表格 / 单条上传 / 全部上传 / 删除
struct RecordsListView: View {
    @EnvironmentObject var model: AppModel
    @Environment(\.dismiss) private var dismiss

    @ObservedObject private var store = RecordStore.shared
    @State private var working = false
    @State private var tip = ""
    @State private var editing: LocalRecord? = nil
    @State private var preview: PhotoRef? = nil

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
                        .disabled(working || !model.connected || store.records.filter { $0.status != .uploaded }.isEmpty)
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
            .fullScreenCover(item: $preview) { ref in
                photoViewer(ref)
            }
        }
    }

    private func row(_ rec: LocalRecord) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                Text(rec.title)
                    .font(.system(size: 15, weight: .semibold))
                Spacer()
                Text(statusText(rec.status))
                    .font(.system(size: 11))
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(statusColor(rec.status))
                    .cornerRadius(6)
            }
            Text(rec.subtitle)
                .font(.system(size: 12))
                .foregroundColor(.secondary)

            HStack(spacing: 8) {
                actionChip("编辑", color: .brand) { editing = rec }
                actionChip(photoLabel(rec), color: .brand, enabled: hasPhoto(rec)) {
                    preview = photoRef(rec)
                }
                if rec.status == .uploaded {
                    actionChip("已上传", color: .secondary, enabled: false) {}
                } else {
                    actionChip("上传到电脑", color: .brand, enabled: model.connected && !working) { upload(rec) }
                }
                actionChip("删除", color: .red) { store.remove(rec) }
            }
        }
        .padding(.vertical, 4)
    }

    private func hasPhoto(_ rec: LocalRecord) -> Bool {
        rec.kaichePhoto != nil || rec.daodaPhoto != nil
    }

    private func photoLabel(_ rec: LocalRecord) -> String {
        let n = [rec.kaichePhoto, rec.daodaPhoto].compactMap { $0 }.count
        return n == 0 ? "无照片" : "照片 \(n)"
    }

    private func photoRef(_ rec: LocalRecord) -> PhotoRef {
        var names: [String] = []
        if let n = rec.kaichePhoto { names.append(n) }
        if let n = rec.daodaPhoto { names.append(n) }
        return PhotoRef(id: rec.id, names: names)
    }

    /// 一排四个按钮，等宽铺满
    @ViewBuilder
    private func actionChip(_ title: String, color: Color, enabled: Bool = true,
                            action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 12, weight: .medium))
                .lineLimit(1)
                .minimumScaleFactor(0.8)
                .frame(maxWidth: .infinity)
                .frame(height: 32)
                .foregroundColor(enabled ? color : Color.secondary.opacity(0.6))
                .background((color == .red ? Color.red : color).opacity(enabled ? 0.10 : 0.05))
                .cornerRadius(8)
        }
        .buttonStyle(.plain)
        .disabled(!enabled)
    }

    private func photoViewer(_ ref: PhotoRef) -> some View {
        ZStack {
            Color.black.ignoresSafeArea()
            TabView {
                ForEach(ref.names, id: \.self) { name in
                    if let data = store.photoData(name), let img = UIImage(data: data) {
                        Image(uiImage: img)
                            .resizable()
                            .scaledToFit()
                            .tag(name)
                    }
                }
            }
            .tabViewStyle(.page)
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

    private func upload(_ rec: LocalRecord) {
        guard !working else { return }
        working = true
        tip = "正在上传 \(rec.title)…"
        Task {
            let ok = await model.uploadLocal(rec, action: "save")
            await MainActor.run {
                working = false
                tip = ok ? "\(rec.title) 已填入电脑" : (model.errorText ?? "上传失败")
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
