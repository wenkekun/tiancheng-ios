import Foundation
import UIKit

// MARK: - 草稿

struct WorkDraft {
    var gonghao = ""
    var remark = ""
    var kaicheDate = WorkDraft.today()
    var kaicheClock = ""
    var kaicheStation = ""
    var kaicheType = "无"
    var kaicheCheci = ""
    var daodaDate = WorkDraft.today()
    var daodaClock = ""
    var daodaStation = ""
    var daodaType = "无"
    var daodaCheci = ""

    /// 本地已拍照片（保存在沙盒 photos 目录），上传成功后会清空。
    var kaichePhoto: String? = nil
    var daodaPhoto: String? = nil
    var kaicheUploaded = false
    var daodaUploaded = false

    static func today() -> Date { Date() }

    static func combine(_ type: String, _ number: String) -> String {
        let n = number.trimmingCharacters(in: .whitespacesAndNewlines)
        if n.isEmpty { return "" }
        return type == "无" ? n : type + n
    }

    static func ymd(_ d: Date) -> String {
        let f = DateFormatter()
        f.dateFormat = "yyyyMMdd"
        f.locale = Locale(identifier: "en_US_POSIX")
        return f.string(from: d)
    }

    var payload: [String: Any] {
        [
            "mode": "work",
            "gonghao": gonghao,
            "kaiche_date": WorkDraft.ymd(kaicheDate),
            "kaiche_clock": kaicheClock,
            "kaiche_station": kaicheStation,
            "kaiche_checi": WorkDraft.combine(kaicheType, kaicheCheci),
            "daoda_date": WorkDraft.ymd(daodaDate),
            "daoda_clock": daodaClock,
            "daoda_station": daodaStation,
            "daoda_checi": WorkDraft.combine(daodaType, daodaCheci),
            "remark": remark,
        ]
    }
}

struct CoachDraft {
    static let models = ["FXD3J", "FXD1J", "KZ25TA"]
    static let checiTypes = ["无", "C", "D", "0D", "DJ"]
    static let lines = ["兰渝线", "东环线", "襄渝线", "巴南线", "渝怀线", "沪蓉线", "高南线", "重庆枢纽"]
    static let rateItems = [
        "仪容仪表", "出退勤作业", "调车作业", "平稳操纵", "机车操纵",
        "停车对标", "确认信号及彻底瞭望", "呼唤应答及车机联控", "按图行车", "行车安全措施执行",
    ]

    var model = "FXD3J"
    var number = ""
    var checiType = "无"
    var checiNo = ""
    var line = ""
    var qujianA = ""
    var qujianB = ""
    var startDate = Date()
    var startClock = ""
    var endDate = Date()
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

    static func combine(_ type: String, _ number: String) -> String {
        let n = number.trimmingCharacters(in: .whitespacesAndNewlines)
        if n.isEmpty { return "" }
        return type == "无" ? n : type + n
    }

    static func ymd(_ d: Date) -> String {
        let f = DateFormatter()
        f.dateFormat = "yyyyMMdd"
        f.locale = Locale(identifier: "en_US_POSIX")
        return f.string(from: d)
    }

    var payload: [String: Any] {
        [
            "mode": "cc",
            "model": model,
            "number": number,
            "checi_type": checiType == "无" ? "" : checiType,
            "checi_no": checiNo,
            "line": line,
            "qujian_a": qujianA,
            "qujian_b": qujianB,
            "start_date": CoachDraft.ymd(startDate),
            "start_clock": startClock,
            "end_date": CoachDraft.ymd(endDate),
            "end_clock": endClock,
            "liangshu": liangshu,
            "zongzhong": zongzhong,
            "jichang": jichang,
            "crew": crew,
            "zhidao": zhidao,
            "buzu": buzu,
            "jianyi": jianyi,
            "liangdian": liangdian,
            "deduct": CoachDraft.rateItems.filter { scoreOf($0) < 10 },
            "scores": Dictionary(uniqueKeysWithValues: CoachDraft.rateItems.map { ($0, scoreOf($0)) }),
        ]
    }
}

// MARK: - 请求错误

enum APIError: LocalizedError {
    case badAddress
    case http(Int, String)
    case network(String)
    case badData

    var errorDescription: String? {
        switch self {
        case .badAddress: return "先在设置里填电脑上「手机版」页显示的地址，例如 http://192.168.1.8:8765"
        case let .http(code, msg): return "服务器返回 \(code)：\(msg)"
        case let .network(msg): return "连不上：\(msg)"
        case .badData: return "服务器返回的数据看不懂"
        }
    }
}

// MARK: - 全局状态

/// 不跟随 303 跳转，这样能直接拿到登录响应里的 Set-Cookie
private final class NoRedirectDelegate: NSObject, URLSessionTaskDelegate {
    func urlSession(
        _ session: URLSession,
        task: URLSessionTask,
        willPerformHTTPRedirection response: HTTPURLResponse,
        newRequest request: URLRequest,
        completionHandler: @escaping (URLRequest?) -> Void
    ) {
        completionHandler(nil)
    }
}

struct Presets: Codable, Equatable {
    var buzu: [String] = []
    var jianyi: [String] = []
    var liangdian: [String] = []
    var lines: [String] = []
    var zhidao: [String] = []
    var types: [String]? = nil
}

final class AppModel: ObservableObject {
    @Published var address: String
    @Published var pin: String
    @Published var connected = false
    @Published var busy = false
    @Published var errorText: String?
    @Published var jobState = "idle"
    @Published var jobMessage = ""
    @Published var screenshot: UIImage?
    @Published var queue: [QueuedJob] = QueueStore.shared.jobs
    @Published var syncing = false
    @Published var presets = AppModel.cachedPresets()
    @Published var presetsUpdated = false
    @Published var presetsMessage = ""
    @Published var autoSubmit: Bool = UserDefaults.standard.bool(forKey: "app.autoSubmit") {
        didSet { UserDefaults.standard.set(autoSubmit, forKey: "app.autoSubmit") }
    }

    private let defaultAddress = ""
    private let defaultPin = "1234"
    private var sid: String?

    private let session: URLSession
    private let loginSession: URLSession

    init() {
        address = UserDefaults.standard.string(forKey: "app.address") ?? defaultAddress
        pin = UserDefaults.standard.string(forKey: "app.pin") ?? defaultPin
        let cfg = URLSessionConfiguration.ephemeral
        cfg.timeoutIntervalForRequest = 30
        cfg.timeoutIntervalForResource = 120
        session = URLSession(configuration: cfg)

        let loginCfg = URLSessionConfiguration.ephemeral
        loginCfg.timeoutIntervalForRequest = 30
        loginSession = URLSession(configuration: loginCfg, delegate: NoRedirectDelegate(), delegateQueue: nil)
    }

    // MARK: 地址

    func resetAddress() {
        address = defaultAddress
        pin = defaultPin
        savePrefs()
    }

    private func savePrefs() {
        UserDefaults.standard.set(address, forKey: "app.address")
        UserDefaults.standard.set(pin, forKey: "app.pin")
    }

    var baseURL: URL? {
        var s = address.trimmingCharacters(in: .whitespacesAndNewlines)
        if s.isEmpty { return nil }
        if !s.lowercased().hasPrefix("http") { s = "http://" + s }
        while s.hasSuffix("/") { s.removeLast() }
        guard let u = URL(string: s), u.host != nil else { return nil }
        return u
    }

    private func url(_ path: String) throws -> URL {
        guard let base = baseURL else { throw APIError.badAddress }
        return base.appendingPathComponent(path)
    }

    // MARK: 连接

    static func cachedPresets() -> Presets {
        if let data = UserDefaults.standard.data(forKey: "app.presets"),
           let p = try? JSONDecoder().decode(Presets.self, from: data) {
            return p
        }
        return Presets(lines: ["兰渝线", "东环线", "襄渝线", "巴南线", "渝怀线", "沪蓉线", "高南线", "重庆枢纽"])
    }

    func fetchPresets() async {
        do {
            let data = try await getJSON("api/presets")
            let p = try JSONDecoder().decode(Presets.self, from: data)
            presets = p
            presetsUpdated = true
            UserDefaults.standard.set(data, forKey: "app.presets")
        } catch {
            // 离线时用上次缓存的
        }
    }

    /// 设置页「从电脑同步预设」：同步后把条数写进 presetsMessage，界面直接显示结果。
    func syncPresets() async {
        presetsMessage = "正在同步…"
        do {
            let data = try await getJSON("api/presets")
            let p = try JSONDecoder().decode(Presets.self, from: data)
            presets = p
            presetsUpdated = true
            UserDefaults.standard.set(data, forKey: "app.presets")
            let types = (p.types ?? []).filter { !$0.isEmpty }
            presetsMessage = "已同步：存在不足 \(p.buzu.count) 条 · 改进建议 \(p.jianyi.count) 条 · 值乘亮点 \(p.liangdian.count) 条 · 线别 \(p.lines.count) 条"
                + (types.isEmpty ? "" : " · 车次种类 \(types.count) 个")
        } catch {
            presetsMessage = "同步失败：" + message(for: error)
        }
    }

    private func getJSON(_ path: String) async throws -> Data {
        var req = URLRequest(url: try url(path))
        req.httpMethod = "GET"
        let (data, _) = try await send(req)
        return data
    }

    func connect() async {
        busy = true
        errorText = nil
        defer { busy = false }
        do {
            guard let base = baseURL else { throw APIError.badAddress }
            savePrefs()
            sid = nil

            var req = URLRequest(url: base.appendingPathComponent("login"))
            req.httpMethod = "POST"
            req.setValue("application/x-www-form-urlencoded; charset=utf-8", forHTTPHeaderField: "Content-Type")
            let body = "pin=" + (pin.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? pin)
            req.httpBody = body.data(using: .utf8)

            let (data, resp) = try await loginSession.data(for: req)
            let code = (resp as? HTTPURLResponse)?.statusCode ?? 0
            let text = String(data: data, encoding: .utf8) ?? ""

            if let http = resp as? HTTPURLResponse,
               let setCookie = http.value(forHTTPHeaderField: "Set-Cookie"),
               let m = setCookie.split(separator: ";").first,
               m.hasPrefix("sid=") {
                sid = String(m.dropFirst("sid=".count))
            }

            if code == 200 && text.contains("密码不对") {
                throw APIError.http(200, "访问密码不对")
            }
            guard sid != nil else {
                throw APIError.http(code, "登录没有成功，检查地址和密码")
            }

            let st = try await fetchState()
            jobState = st.state
            jobMessage = st.message
            connected = true
        } catch {
            connected = false
            errorText = message(for: error)
            return
        }
        await flushQueue()
        await fetchPresets()
    }

    func disconnect() {
        connected = false
        sid = nil
        errorText = nil
        jobState = "idle"
        jobMessage = ""
    }

    // MARK: 状态

    struct JobStatus: Decodable {
        var state: String
        var message: String
        var time: Int?
        var uptime: Int?
    }

    @discardableResult
    func refreshState() async -> JobStatus? {
        do {
            let st = try await fetchState()
            jobState = st.state
            jobMessage = st.message
            connected = true
            return st
        } catch {
            errorText = message(for: error)
            return nil
        }
    }

    private func fetchState() async throws -> JobStatus {
        var req = URLRequest(url: try url("api/state"))
        req.httpMethod = "GET"
        let (data, _) = try await send(req)
        guard let st = try? JSONDecoder().decode(JobStatus.self, from: data) else {
            throw APIError.badData
        }
        return st
    }

    // MARK: 操作

    /// 直接让电脑填（不落电脑本地库）：手机点「填入/两张都填」用这个。
    func fillNow(_ payload: [String: Any]) async {
        busy = true
        errorText = nil
        defer { busy = false }
        do {
            let data = try await postJSON("api/fill_direct", body: payload)
            if let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any] {
                if let ok = obj["ok"] as? Bool, ok == false {
                    throw APIError.http(200, (obj["error"] as? String) ?? "填入失败")
                }
                if let msg = obj["message"] as? String { jobMessage = msg }
            }
        } catch {
            errorText = message(for: error)
        }
    }

    func fill(_ payload: [String: Any]) async {
        busy = true
        errorText = nil
        defer { busy = false }
        do {
            let data = try await postJSON("api/fill", body: payload)
            if let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any] {
                if let ok = obj["ok"] as? Bool, ok == false {
                    throw APIError.http(200, (obj["error"] as? String) ?? "填入失败")
                }
                if let msg = obj["message"] as? String { jobMessage = msg }
            }
            await pollUntilDone()
        } catch {
            errorText = message(for: error)
        }
    }

    struct PhotoResult: Decodable {
        var ok: Bool?
        var dt: String?
        var name: String?
        var folder: String?
        var error: String?
    }

    /// 把一张添乘照片传到电脑，电脑存进照片文件夹并认时间。成功返回识别到的时间。
    @discardableResult
    func uploadPhoto(_ data: Data, stage: String, station: String, train: String,
                     dep: String, arr: String, when: String) async throws -> PhotoResult {
        let body: [String: Any] = [
            "data": data.base64EncodedString(),
            "stage": stage,
            "station": station,
            "train": train,
            "dep_train": dep,
            "arr_train": arr,
            "when": when,
        ]
        let out = try await postJSON("api/photo", body: body)
        let res = try JSONDecoder().decode(PhotoResult.self, from: out)
        if res.ok == false { throw APIError.http(200, res.error ?? "照片上传失败") }
        return res
    }

    func submit(mode: String, action: String) async {        busy = true
        errorText = nil
        defer { busy = false }
        do {
            _ = try await postJSON("api/submit", body: ["mode": mode, "action": action])
            try? await Task.sleep(nanoseconds: 600_000_000)
            await refreshState()
        } catch {
            errorText = message(for: error)
        }
    }

    private func pollUntilDone() async {
        await waitUntilDone()
    }

    /// 等待电脑端把当前任务做完；true = 正常结束
    @discardableResult
    private func waitUntilDone() async -> Bool {
        for _ in 0..<160 {
            guard let st = try? await fetchState() else {
                jobMessage = "读取状态失败，稍后手动刷新"
                return false
            }
            jobState = st.state
            if !st.message.isEmpty { jobMessage = st.message }
            if st.state == "done" || st.state == "error" || st.state == "idle" { return true }
            try? await Task.sleep(nanoseconds: 900_000_000)
        }
        jobMessage = "等太久还没执行完，点「查看页面」看看"
        return false
    }

    // MARK: 待上传队列

    func enqueue(work: WorkDraft) {
        let job = QueuedJob(kind: "work",
                            action: autoSubmit ? "submit" : "save",
                            work: work.snapshot)
        queue.append(job)
        QueueStore.shared.save(queue)
        jobMessage = "已存到手机（共 \(queue.count) 条），连上电脑后自动上传"
        errorText = nil
    }

    func enqueue(coach: CoachDraft) {
        let job = QueuedJob(kind: "cc",
                            action: autoSubmit ? "submit" : "save",
                            coach: coach.snapshot)
        queue.append(job)
        QueueStore.shared.save(queue)
        jobMessage = "已存到手机（共 \(queue.count) 条），连上电脑后自动上传"
        errorText = nil
    }

    func removeJob(_ id: String) {
        queue.removeAll { $0.id == id }
        QueueStore.shared.save(queue)
    }

    func clearQueue() {
        queue.removeAll()
        QueueStore.shared.save(queue)
    }

    /// 连上电脑后，按保存顺序把「待上传」的一条一条填掉（照片先补传），填完标成已上传
    func flushQueue() async {
        guard connected, !syncing, queue.contains(where: { $0.isPending }) else { return }
        syncing = true
        defer { syncing = false }
        while let idx = queue.firstIndex(where: { $0.isPending }) {
            let job = queue[idx]
            do {
                if let w = job.work {
                    try await sendQueuedPhoto(w.kaichePhoto, stage: "drive", job: job)
                    try await sendQueuedPhoto(w.daodaPhoto, stage: "arrive", job: job)
                }
                let data = try await postJSON("api/fill", body: job.payload)
                if let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                   let ok = obj["ok"] as? Bool, ok == false {
                    throw APIError.http(200, (obj["error"] as? String) ?? "填入失败")
                }
                let finished = await waitUntilDone()
                if !finished { throw APIError.network("等待电脑端完成超时") }
                if jobState == "error" {
                    throw APIError.http(200, jobMessage.isEmpty ? "电脑端填写出错" : jobMessage)
                }
                if job.action == "submit" {
                    _ = try await postJSON("api/submit", body: ["mode": job.mode, "action": "submit"])
                    try? await Task.sleep(nanoseconds: 800_000_000)
                }
                if let i = queue.firstIndex(where: { $0.id == job.id }) {
                    queue[i].state = "done"
                    QueueStore.shared.save(queue)
                }
                // 照片保留在本机，方便「重新上传」；只删记录时才清理
                jobMessage = "已上传：\(job.summary)"
            } catch {
                errorText = "待上传的「\(job.summary)」失败：" + message(for: error)
                break
            }
        }
    }

    private static func dashDate(_ s: String) -> String {
        guard s.count == 8 else { return s }
        let y = s.prefix(4)
        let mo = s.dropFirst(4).prefix(2)
        let da = s.dropFirst(6).prefix(2)
        return "\(y)-\(mo)-\(da)"
    }

    private func sendQueuedPhoto(_ name: String?, stage: String, job: QueuedJob) async throws {
        guard let name, let data = PhotoStore.load(name) else { return }
        guard let w = job.work else { return }
        let station = stage == "drive" ? w.kaicheStation : w.daodaStation
        let train = stage == "drive" ? w.kaicheCheci : w.daodaCheci
        let clock = stage == "drive" ? w.kaicheClock : w.daodaClock
        let date = stage == "drive" ? w.kaicheDate : w.daodaDate
        let when = "\(Self.dashDate(date)) \(WorkSnapshot.clockText(clock))"
        _ = try await uploadPhoto(data, stage: stage, station: station, train: train,
                                  dep: w.kaicheCheci, arr: w.daodaCheci, when: when)
    }
    func refreshLogin() async {
        busy = true
        errorText = nil
        defer { busy = false }
        do {
            _ = try await postJSON("api/refresh_login", body: [:])
            jobMessage = "正在刷新登录…"
            try? await Task.sleep(nanoseconds: 800_000_000)
            await pollUntilDone()
        } catch {
            errorText = message(for: error)
        }
    }

    func loadScreenshot(mode: String) async {
        errorText = nil
        do {
            var comps = URLComponents(url: try url("api/screenshot"), resolvingAgainstBaseURL: false)
            comps?.queryItems = [URLQueryItem(name: "mode", value: mode)]
            guard let u = comps?.url else { throw APIError.badAddress }
            var req = URLRequest(url: u)
            req.httpMethod = "GET"
            let (data, _) = try await send(req)
            guard let img = UIImage(data: data) else { throw APIError.badData }
            screenshot = img
        } catch {
            errorText = message(for: error)
        }
    }

    // MARK: 网络

    private func send(_ req: URLRequest) async throws -> (Data, URLResponse) {
        var request = req
        if let sid {
            request.setValue("sid=\(sid)", forHTTPHeaderField: "Cookie")
        }
        do {
            let (data, resp) = try await session.data(for: request)
            if let http = resp as? HTTPURLResponse {
                if http.statusCode == 401 || http.statusCode == 403 {
                    connected = false
                    throw APIError.http(http.statusCode, "登录已失效，请重新输入密码打开")
                }
                if http.statusCode >= 500 {
                    throw APIError.http(http.statusCode, "电脑上的程序报错了")
                }
            }
            return (data, resp)
        } catch let e as APIError {
            throw e
        } catch {
            throw APIError.network(error.localizedDescription)
        }
    }

    private func postJSON(_ path: String, body: [String: Any]) async throws -> Data {
        var req = URLRequest(url: try url(path))
        req.httpMethod = "POST"
        req.setValue("application/json; charset=utf-8", forHTTPHeaderField: "Content-Type")
        req.httpBody = try JSONSerialization.data(withJSONObject: body)
        let (data, _) = try await send(req)
        return data
    }

    private func message(for error: Error) -> String {
        if let e = error as? APIError { return e.errorDescription ?? "未知错误" }
        return error.localizedDescription
    }
}


// MARK: - 本地记录 → 上传到电脑
extension AppModel {
    static func workPayload(_ r: LocalRecord) -> [String: Any] {
        let kc = r.kaicheType == "无" ? r.kaicheNo : r.kaicheType + r.kaicheNo
        let dd = r.daodaType == "无" ? r.daodaNo : r.daodaType + r.daodaNo
        return [
            "mode": "work",
            "kaiche_date": r.kaicheDate,
            "kaiche_clock": r.kaicheClock,
            "kaiche_station": r.kaicheStation,
            "kaiche_checi": kc,
            "daoda_date": r.daodaDate,
            "daoda_clock": r.daodaClock,
            "daoda_station": r.daodaStation,
            "daoda_checi": dd,
            "remark": "",
        ]
    }

    static func ccPayload(_ r: LocalRecord) -> [String: Any] {
        [
            "mode": "cc",
            "model": r.model,
            "number": r.number,
            "checi_type": r.checiType,
            "checi_no": r.checiNo,
            "line": r.line,
            "qujian_a": r.kaicheStation,
            "qujian_b": r.daodaStation,
            "start_date": r.kaicheDate,
            "start_clock": r.kaicheClock,
            "end_date": r.daodaDate,
            "end_clock": r.daodaClock,
            "liangshu": r.liangshu,
            "zongzhong": r.zongzhong,
            "jichang": r.jichang,
            "crew": r.crew,
            "zhidao": r.zhidao,
            "buzu": r.buzu,
            "jianyi": r.jianyi,
            "liangdian": r.liangdian,
            "deduct": r.scores.filter { $0.value < 10 }.keys.sorted(),
            "scores": r.scores,
        ]
    }

    /// 上传一条本地记录：先补传照片，再填表（both 时两张表都填），成功后标记已上传
    func uploadLocal(_ rec: LocalRecord, action: String = "save") async -> Bool {
        guard connected else { errorText = "未连接电脑"; return false }
        guard !busy else { return false }
        busy = true
        errorText = nil
        defer { busy = false }
        do {
            try await pushLocalPhotos(rec)
            var merged = Self.workPayload(rec)
            if rec.mode != "work" {
                for (k, v) in Self.ccPayload(rec) where k != "mode" { merged[k] = v }
            }
            merged["mode"] = rec.mode == "cc" ? "cc" : (rec.mode == "work" ? "work" : "both")
            try await fillOnce(merged)
            if action == "submit" {
                let m = rec.mode == "cc" ? "cc" : "work"
                _ = try await postJSON("api/submit", body: ["mode": m, "action": "submit"])
            }
            RecordStore.shared.setStatus(rec, .uploaded)
            return true
        } catch {
            errorText = message(for: error)
            return false
        }
    }

    private func fillOnce(_ payload: [String: Any]) async throws {
        let data = try await postJSON("api/fill", body: payload)
        if let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
           let ok = obj["ok"] as? Bool, ok == false {
            throw APIError.http(200, (obj["error"] as? String) ?? "填入失败")
        }
        _ = await waitUntilDone()
    }

    private func pushLocalPhotos(_ rec: LocalRecord) async throws {
        let store = RecordStore.shared
        let dep = Self.workPayload(rec)["kaiche_checi"] as? String ?? ""
        let arr = Self.workPayload(rec)["daoda_checi"] as? String ?? ""
        if let name = rec.kaichePhoto, !name.isEmpty {
            guard let d = store.photoData(name) else { throw APIError.http(0, "开车的照片在手机里找不到了，请重选") }
            _ = try await uploadPhoto(d, stage: "drive", station: rec.kaicheStation,
                                      train: dep, dep: dep, arr: arr,
                                      when: rec.kaicheDate.replacingOccurrences(of: "-", with: "") + rec.kaicheClock)
        }
        if let name = rec.daodaPhoto, !name.isEmpty {
            guard let d = store.photoData(name) else { throw APIError.http(0, "到达的照片在手机里找不到了，请重选") }
            _ = try await uploadPhoto(d, stage: "arrive", station: rec.daodaStation,
                                      train: arr, dep: dep, arr: arr,
                                      when: rec.daodaDate.replacingOccurrences(of: "-", with: "") + rec.daodaClock)
        }
    }
}
