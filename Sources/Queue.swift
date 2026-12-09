import Foundation

// MARK: - 可离线保存的草稿快照

struct WorkSnapshot: Codable, Equatable {
    var gonghao = ""
    var remark = ""
    var kaicheDate = ""
    var kaicheClock = "0800"
    var kaicheStation = ""
    var kaicheCheci = ""
    var daodaDate = ""
    var daodaClock = "1200"
    var daodaStation = ""
    var daodaCheci = ""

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
        let a = kaicheStation.isEmpty ? "?" : kaicheStation
        let b = daodaStation.isEmpty ? "?" : daodaStation
        let t = WorkSnapshot.clockText(kaicheClock)
        return "车上工作 \(a)→\(b) \(t)"
    }

    static func clockText(_ s: String) -> String {
        guard s.count == 4 else { return s }
        let i = s.index(s.startIndex, offsetBy: 2)
        return "\(s[..<i]):\(s[i...])"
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
            daodaCheci: daodaCheci
        )
    }
}

struct CoachSnapshot: Codable, Equatable {
    var model = "FXD3J"
    var number = ""
    var checiType = "C"
    var checiNo = ""
    var line = "兰渝线"
    var qujianA = ""
    var qujianB = ""
    var startDate = ""
    var startClock = "0800"
    var endDate = ""
    var endClock = "1200"
    var liangshu = "8"
    var zongzhong = ""
    var jichang = ""
    var crew = ""
    var zhidao = "是"
    var buzu = ""
    var jianyi = ""
    var liangdian = ""
    var deduct: [String] = []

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
            "deduct": deduct,
        ]
    }

    var summary: String {
        let who = crew.isEmpty ? "?" : crew
        let no = checiNo.isEmpty ? (number.isEmpty ? "" : number) : checiNo
        return "客车添乘 \(who) \(checiType)\(no)"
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
            deduct: Array(deduct).sorted()
        )
    }
}

// MARK: - 待上传队列

struct QueuedJob: Codable, Identifiable, Equatable {
    var id = UUID().uuidString
    var kind = "work"          // work / cc
    var action = "save"        // save / submit
    var createdAt = Date()
    var work: WorkSnapshot? = nil
    var coach: CoachSnapshot? = nil

    var title: String { kind == "work" ? "车上工作" : "客车添乘" }
    var summary: String {
        if kind == "work" { return work?.summary ?? "车上工作" }
        return coach?.summary ?? "客车添乘"
    }
    var payload: [String: Any] {
        kind == "work" ? (work?.payload ?? [:]) : (coach?.payload ?? [:])
    }
    var mode: String { kind == "work" ? "work" : "cc" }
}

final class QueueStore {
    static let shared = QueueStore()

    private(set) var jobs: [QueuedJob] = []
    private let fileURL: URL

    private init() {
        let dir = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        fileURL = dir.appendingPathComponent("pending-jobs.json")
        load()
    }

    private func load() {
        guard let data = try? Data(contentsOf: fileURL) else { return }
        let dec = JSONDecoder()
        dec.dateDecodingStrategy = .iso8601
        jobs = (try? dec.decode([QueuedJob].self, from: data)) ?? []
    }

    func save(_ newJobs: [QueuedJob]) {
        jobs = newJobs
        let enc = JSONEncoder()
        enc.dateEncodingStrategy = .iso8601
        if let data = try? enc.encode(newJobs) {
            try? data.write(to: fileURL, options: .atomic)
        }
    }
}
