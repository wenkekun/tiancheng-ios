import Foundation

// MARK: - 可离线保存的草稿快照

struct WorkSnapshot: Codable, Equatable {
    var gonghao = ""
    var remark = ""
    var kaicheDate = ""
    var kaicheClock = ""
    var kaicheStation = ""
    var kaicheCheci = ""
    var daodaDate = ""
    var daodaClock = ""
    var daodaStation = ""
    var daodaCheci = ""
    var kaichePhoto: String? = nil
    var daodaPhoto: String? = nil

    var payload: [String: Any] {
        [
            "mode": "work",
            "gonghao": gonghao,
            "kaiche_date": kaicheDate,
            "kaiche_clock": kaicheClock,
            "kaiche_station": kaicheStation,
            "kaiche_checi": kaicheCheci,
            "daoda_date": daodaDate,
            "daoda_clock": daodaClock,
            "daoda_station": daodaStation,
            "daoda_checi": daodaCheci,
            "remark": remark,
        ]
    }

    var summary: String {
        let no = kaicheCheci.isEmpty ? (daodaCheci.isEmpty ? "车上工作" : daodaCheci) : kaicheCheci
        let a = kaicheStation.isEmpty ? "?" : kaicheStation
        let b = daodaStation.isEmpty ? "?" : daodaStation
        return "\(no) · \(a) → \(b)"
    }

    var subtitle: String {
        let d1 = WorkSnapshot.shortDate(kaicheDate)
        let d2 = WorkSnapshot.shortDate(daodaDate)
        let day = d1 == d2 ? d1 : "\(d1)→\(d2)"
        let photos = [kaichePhoto, daodaPhoto].compactMap { $0 }.count
        return "\(day) \(WorkSnapshot.clockText(kaicheClock)) → \(WorkSnapshot.clockText(daodaClock)) · \(photos) 张照片"
    }

    static func clockText(_ s: String) -> String {
        guard s.count == 4 else { return s.isEmpty ? "--:--" : s }
        let i = s.index(s.startIndex, offsetBy: 2)
        return "\(s[..<i]):\(s[i...])"
    }

    static func shortDate(_ s: String) -> String {
        // 2026-12-10 -> 12-10
        guard s.count == 10 else { return s }
        return String(s.suffix(5))
    }
}

extension WorkDraft {
    var snapshot: WorkSnapshot {
        WorkSnapshot(
            gonghao: gonghao,
            remark: remark,
            kaicheDate: WorkDraft.ymd(kaicheDate),
            kaicheClock: kaicheClock,
            kaicheStation: kaicheStation,
            kaicheCheci: kaicheCheci,
            daodaDate: WorkDraft.ymd(daodaDate),
            daodaClock: daodaClock,
            daodaStation: daodaStation,
            daodaCheci: daodaCheci,
            kaichePhoto: kaichePhoto,
            daodaPhoto: daodaPhoto
        )
    }
}

struct CoachSnapshot: Codable, Equatable {
    var model = "FXD3J"
    var number = ""
    var checiType = "C"
    var checiNo = ""
    var line = ""
    var qujianA = ""
    var qujianB = ""
    var startDate = ""
    var startClock = ""
    var endDate = ""
    var endClock = ""
    var liangshu = ""
    var zongzhong = ""
    var jichang = ""
    var crew = ""
    var zhidao = "是"
    var buzu = ""
    var jianyi = ""
    var liangdian = ""
    var scores: [String: Double] = [:]

    func scoreOf(_ name: String) -> Double { scores[name] ?? 10 }

    var payload: [String: Any] {
        [
            "mode": "cc",
            "model": model,
            "number": number,
            "checi_type": checiType,
            "checi_no": checiNo,
            "line": line,
            "qujian_a": qujianA,
            "qujian_b": qujianB,
            "start_date": startDate,
            "start_clock": startClock,
            "end_date": endDate,
            "end_clock": endClock,
            "liangshu": liangshu,
            "zongzhong": zongzhong,
            "jichang": jichang,
            "crew": crew,
            "zhidao": zhidao,
            "buzu": buzu,
            "jianyi": jianyi,
            "liangdian": liangdian,
            "deduct": scores.filter { $0.value < 10 }.keys.sorted(),
            "scores": scores,
        ]
    }

    var summary: String {
        let name = model.isEmpty ? "电子添乘簿" : model
        let no = checiNo.isEmpty ? (number.isEmpty ? "" : number) : checiType + checiNo
        return no.isEmpty ? "\(name) 添乘" : "\(name) · \(no)"
    }

    var subtitle: String {
        let a = qujianA.isEmpty ? "?" : qujianA
        let b = qujianB.isEmpty ? "?" : qujianB
        let n = scores.filter { $0.value < 10 }.count
        return "\(a) → \(b) · \(WorkSnapshot.shortDate(startDate)) \(WorkSnapshot.clockText(startClock))\(n > 0 ? " · 扣 \(n) 星" : "")"
    }
}

extension CoachDraft {
    var snapshot: CoachSnapshot {
        CoachSnapshot(
            model: model,
            number: number,
            checiType: checiType,
            checiNo: checiNo,
            line: line,
            qujianA: qujianA,
            qujianB: qujianB,
            startDate: CoachDraft.ymd(startDate),
            startClock: startClock,
            endDate: CoachDraft.ymd(endDate),
            endClock: endClock,
            liangshu: liangshu,
            zongzhong: zongzhong,
            jichang: jichang,
            crew: crew,
            zhidao: zhidao,
            buzu: buzu,
            jianyi: jianyi,
            liangdian: liangdian,
            scores: scores
        )
    }
}

// MARK: - 记录（含待上传 / 已上传）

struct QueuedJob: Codable, Identifiable, Equatable {
    var id = UUID().uuidString
    var kind = "work"          // work / cc
    var action = "save"        // save / submit
    var state = "pending"      // pending / done
    var createdAt = Date()
    var work: WorkSnapshot? = nil
    var coach: CoachSnapshot? = nil

    var title: String { kind == "work" ? "车上工作" : "电子添乘簿" }
    var summary: String {
        if kind == "work" { return work?.summary ?? "车上工作" }
        return coach?.summary ?? "电子添乘簿"
    }
    var subtitle: String {
        if kind == "work" { return work?.subtitle ?? "" }
        return coach?.subtitle ?? ""
    }
    var stateText: String { state == "done" ? "已上传" : "待上传" }
    var payload: [String: Any] {
        kind == "work" ? (work?.payload ?? [:]) : (coach?.payload ?? [:])
    }
    var mode: String { kind == "work" ? "work" : "cc" }
    var isPending: Bool { state != "done" }
}

final class QueueStore {
    static let shared = QueueStore()

    private(set) var jobs: [QueuedJob] = []
    private let fileURL: URL

    private init() {
        let dir = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        fileURL = dir.appendingPathComponent("jobs.json")
        load()
    }

    private func load() {
        guard let data = try? Data(contentsOf: fileURL) else { return }
        let dec = JSONDecoder()
        dec.dateDecodingStrategy = .iso8601
        jobs = (try? dec.decode([QueuedJob].self, from: data)) ?? []
    }

    func save(_ newJobs: [QueuedJob]) {
        var keep = newJobs
        if keep.count > 200 { keep = Array(keep.prefix(200)) }
        jobs = keep
        let enc = JSONEncoder()
        enc.dateEncodingStrategy = .iso8601
        if let data = try? enc.encode(keep) {
            try? data.write(to: fileURL, options: .atomic)
        }
    }
}
