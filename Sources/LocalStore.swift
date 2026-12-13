import Foundation

/// 手机上的一条填报记录：表单字段 + 两张照片（相对文件名）+ 状态。
struct LocalRecord: Codable, Identifiable {
    enum Status: String, Codable {
        case draft      // 草稿
        case pending    // 待上传
        case uploaded   // 已上传
    }

    var id: String = UUID().uuidString
    var mode: String = "both"          // work / cc / both
    var createdAt: Date = Date()
    var status: Status = .pending

    // 基本信息
    var model = ""
    var number = ""
    var checiType = ""
    var checiNo = ""
    var line = ""
    var crew = ""
    var zhidao = "是"

    // 开车 / 到达
    var kaicheStation = ""
    var kaicheDate = ""
    var kaicheClock = ""
    var kaicheType = ""
    var kaicheNo = ""
    var daodaStation = ""
    var daodaDate = ""
    var daodaClock = ""
    var daodaType = ""
    var daodaNo = ""

    // 编组与文字
    var liangshu = ""
    var zongzhong = ""
    var jichang = ""
    var buzu = ""
    var jianyi = ""
    var liangdian = ""
    var scores: [String: Double] = [:]

    // 照片文件名（在 Documents/photos 下）
    var kaichePhoto: String?
    var daodaPhoto: String?

    var title: String {
        let n = checiNo.isEmpty ? (kaicheNo.isEmpty ? "未填车次" : kaicheNo) : checiNo
        let t = checiType == "无" ? n : checiType + n
        return t.isEmpty ? "未填车次" : t
    }

    var subtitle: String {
        let a = kaicheStation.isEmpty ? "—" : kaicheStation
        let b = daodaStation.isEmpty ? "—" : daodaStation
        return "\(a) → \(b)"
    }
}

/// 本地记录仓库：JSON 落盘 + 照片文件管理。
final class RecordStore: ObservableObject {
    static let shared = RecordStore()

    @Published private(set) var records: [LocalRecord] = []

    private let fm = FileManager.default
    private var root: URL { fm.urls(for: .documentDirectory, in: .userDomainMask)[0] }
    private var storeURL: URL { root.appendingPathComponent("records.json") }
    private var photoDir: URL { root.appendingPathComponent("photos", isDirectory: true) }
    private var draftURL: URL { root.appendingPathComponent("draft.json") }

    private init() {
        try? fm.createDirectory(at: photoDir, withIntermediateDirectories: true)
        load()
    }

    // MARK: - 照片
    func savePhoto(_ data: Data, recordID: String, kind: String) -> String? {
        let name = "\(recordID)-\(kind).jpg"
        let url = photoDir.appendingPathComponent(name)
        do {
            try data.write(to: url, options: .atomic)
            return name
        } catch {
            return nil
        }
    }

    func photoURL(_ name: String?) -> URL? {
        guard let name = name, !name.isEmpty else { return nil }
        let url = photoDir.appendingPathComponent(name)
        return fm.fileExists(atPath: url.path) ? url : nil
    }

    func photoData(_ name: String?) -> Data? {
        guard let url = photoURL(name) else { return nil }
        return try? Data(contentsOf: url)
    }

    func deletePhoto(_ name: String?) {
        guard let url = photoURL(name) else { return }
        try? fm.removeItem(at: url)
    }

    // MARK: - 记录
    // MARK: - 草稿（填一半被系统杀掉也不丢）
    func saveDraft(_ r: LocalRecord) {
        let enc = JSONEncoder()
        enc.dateEncodingStrategy = .iso8601
        enc.outputFormatting = [.prettyPrinted]
        if let d = try? enc.encode(r) { try? d.write(to: draftURL, options: .atomic) }
    }

    func loadDraft() -> LocalRecord? {
        guard let d = try? Data(contentsOf: draftURL) else { return nil }
        let dec = JSONDecoder()
        dec.dateDecodingStrategy = .iso8601
        return try? dec.decode(LocalRecord.self, from: d)
    }

    func clearDraft() {
        try? fm.removeItem(at: draftURL)
    }

    func upsert(_ record: LocalRecord) {
        if let i = records.firstIndex(where: { $0.id == record.id }) {
            records[i] = record
        } else {
            records.insert(record, at: 0)
        }
        save()
    }

    func remove(_ record: LocalRecord) {
        deletePhoto(record.kaichePhoto)
        deletePhoto(record.daodaPhoto)
        records.removeAll { $0.id == record.id }
        save()
    }

    func setStatus(_ record: LocalRecord, _ status: LocalRecord.Status) {
        var r = record
        r.status = status
        upsert(r)
    }

    var pending: [LocalRecord] {
        records.filter { $0.status == .pending }
    }

    // MARK: - 落盘
    private func load() {
        guard let data = try? Data(contentsOf: storeURL) else { return }
        let dec = JSONDecoder()
        dec.dateDecodingStrategy = .iso8601
        records = (try? dec.decode([LocalRecord].self, from: data)) ?? []
    }

    private func save() {
        let enc = JSONEncoder()
        enc.dateEncodingStrategy = .iso8601
        enc.outputFormatting = [.prettyPrinted]
        if let data = try? enc.encode(records) {
            try? data.write(to: storeURL, options: .atomic)
        }
    }
}
