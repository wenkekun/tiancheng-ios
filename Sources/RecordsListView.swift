import SwiftUI

private struct PhotoRef: Identifiable {
    let id: String
}

/// 本机记录：看照片 / 编辑已存表格 / 单条上传 / 全部上传 / 删除
struct RecordsListView: View {
    @EnvironmentObject var model: AppModel
    @Environment(\.dismiss) private var dismiss

    @ObservedObject private var store = RecordStore.shared
    @State private var working = false
    @State private var tip = ""
    @State private var editing: LocalRecord? = nil
    @State private var confirmDelete: LocalRecord? = nil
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
                Text(rec.status == .uploaded ? "已上传" : "未上传")
                    .font(.system(size: 11))
                    .foregroundColor(rec.status == .uploaded ? Color(red: 0.11, green: 0.55, blue: 0.31) : .secondary)
                Button { editing = rec } label: {
                    Text("编辑").font(.system(size: 12, weight: .medium)).foregroundColor(Color.brand)
                }
                .buttonStyle(.plain)
                .padding(.leading, 2)
                Button { upload(rec) } label: {
                    Text(rec.status == .uploaded ? "重传" : "上传")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundColor(Color.brand)
                }
                .buttonStyle(.plain)
                .disabled(working)
                Button { confirmDelete = rec } label: {
                    Text("删除").font(.system(size: 12, weight: .medium))
                        .foregroundColor(Color(red: 0.80, green: 0.22, blue: 0.24))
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
