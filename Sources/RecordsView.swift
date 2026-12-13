import SwiftUI

/// 记录页：本地保存过的每一条都在这里，待上传的会在连上电脑后自动补传。
struct RecordsView: View {
    let kind: String
    @EnvironmentObject private var model: AppModel
    @Environment(\.dismiss) private var dismiss
    @State private var selected: QueuedJob?

    private var jobs: [QueuedJob] {
        model.queue.filter { $0.kind == kind }
    }
    private var pending: [QueuedJob] { jobs.filter { $0.isPending } }
    private var done: [QueuedJob] { jobs.filter { !$0.isPending } }

    var body: some View {
        NavigationStack {
            List {
                if !pending.isEmpty {
                    Section("待上传（\(pending.count)）") {
                        ForEach(pending) { job in row(job) }
                    }
                }
                if !done.isEmpty {
                    Section("已上传（\(done.count)）") {
                        ForEach(done) { job in row(job) }
                    }
                }
                if jobs.isEmpty {
                    Section {
                        Text("还没有记录")
                            .font(.system(size: 13))
                            .foregroundStyle(Color.textSub)
                    }
                }
            }
            .listStyle(.insetGrouped)
            .navigationTitle(kind == "work" ? "车上工作记录" : "电子添乘簿记录")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("关闭") { dismiss() }
                }
                ToolbarItem(placement: .primaryAction) {
                    Button {
                        Task { await model.flushQueue() }
                    } label: {
                        Image(systemName: "arrow.triangle.2.circlepath")
                    }
                    .disabled(!model.connected)
                }
            }
            .sheet(item: $selected) { job in
                RecordDetailView(job: job)
                    .environmentObject(model)
            }
        }
    }

    private func row(_ job: QueuedJob) -> some View {
        Button {
            selected = job
        } label: {
            HStack(spacing: 10) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(job.summary)
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(Color.textMain)
                        .lineLimit(1)
                    Text(job.subtitle)
                        .font(.system(size: 11))
                        .foregroundStyle(Color.textSub)
                        .lineLimit(1)
                }
                Spacer()
                StatusPill(text: job.stateText,
                           color: job.isPending ? Color.warn : Color.ok)
            }
            .padding(.vertical, 2)
        }
        .buttonStyle(.plain)
        .swipeActions(edge: .trailing) {
            Button(role: .destructive) {
                model.removeJob(job.id)
            } label: {
                Label("删除", systemImage: "trash")
            }
        }
    }
}

/// 单条记录：可改字、重新填到电脑、删除
struct RecordDetailView: View {
    let job: QueuedJob
    @EnvironmentObject private var model: AppModel
    @Environment(\.dismiss) private var dismiss

    @State private var gonghao = ""
    @State private var remark = ""
    @State private var kaicheStation = ""
    @State private var kaicheCheci = ""
    @State private var kaicheClock = ""
    @State private var daodaStation = ""
    @State private var daodaCheci = ""
    @State private var daodaClock = ""

    var body: some View {
        NavigationStack {
            Form {
                if let w = job.work {
                    Section("车上工作") {
                        LabeledContent("工号", value: w.gonghao.isEmpty ? "默认" : w.gonghao)
                        LabeledContent("开车", value: "\(w.kaicheDate) \(WorkSnapshot.clockText(w.kaicheClock))")
                        LabeledContent("开车站/车次", value: "\(w.kaicheStation) \(w.kaicheCheci)")
                        LabeledContent("到达", value: "\(w.daodaDate) \(WorkSnapshot.clockText(w.daodaClock))")
                        LabeledContent("到达站/车次", value: "\(w.daodaStation) \(w.daodaCheci)")
                    }
                    Section("修改后重新填") {
                        TextField("开车站", text: $kaicheStation)
                        TextField("开车车次", text: $kaicheCheci)
                        TextField("到达站", text: $daodaStation)
                        TextField("到达车次", text: $daodaCheci)
                        TextField("工作备注", text: $remark)
                    }
                }
                if let c = job.coach {
                    Section("电子添乘簿") {
                        LabeledContent("机型/车号", value: "\(c.model) \(c.number)")
                        LabeledContent("车次", value: "\(c.checiType)\(c.checiNo)")
                        LabeledContent("区间", value: "\(c.qujianA)→\(c.qujianB)")
                        LabeledContent("时间", value: "\(c.startDate) \(WorkSnapshot.clockText(c.startClock))→\(c.endDate) \(WorkSnapshot.clockText(c.endClock))")
                        LabeledContent("机班", value: c.crew)
                        let low = c.scores.filter { $0.value < 10 }.sorted { $0.key < $1.key }
                        LabeledContent("扣分项", value: low.isEmpty ? "无" : low.map { "\($0.key) \(String(format: "%g", $0.value))" }.joined(separator: "、"))
                    }
                    Section("修改后重新填") {
                        TextField("区间起点", text: $kaicheStation)
                        TextField("区间终点", text: $daodaStation)
                        TextField("机班", text: $remark)
                    }
                }
            }
            .navigationTitle(job.summary)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("关闭") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("填到电脑") { Task { await refill() } }
                        .disabled(!model.connected || model.busy)
                }
            }
            .onAppear(perform: load)
        }
    }

    private func load() {
        if let w = job.work {
            gonghao = w.gonghao
            remark = w.remark
            kaicheStation = w.kaicheStation
            kaicheCheci = w.kaicheCheci
            kaicheClock = w.kaicheClock
            daodaStation = w.daodaStation
            daodaCheci = w.daodaCheci
            daodaClock = w.daodaClock
        }
        if let c = job.coach {
            kaicheStation = c.qujianA
            daodaStation = c.qujianB
            remark = c.crew
        }
    }

    private func refill() async {
        var payload = job.payload
        if job.kind == "work" {
            payload["kaiche_station"] = kaicheStation
            payload["kaiche_checi"] = kaicheCheci
            payload["daoda_station"] = daodaStation
            payload["daoda_checi"] = daodaCheci
            payload["remark"] = remark
        } else {
            payload["qujian_a"] = kaicheStation
            payload["qujian_b"] = daodaStation
            payload["crew"] = remark
        }
        await model.fill(payload)
        dismiss()
    }
}
