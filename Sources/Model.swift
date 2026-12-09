import Foundation
import UIKit

// MARK: - 鏈嶅姟鍣ㄧ姸鎬?
struct JobState: Decodable {
    var state: String = "idle"
    var message: String = ""
    var time: Double = 0
    var uptime: Int = 0
}

enum APIError: LocalizedError {
    case badAddress
    case wrongPin
    case notReachable
    case server(String)

    var errorDescription: String? {
        switch self {
        case .badAddress:   return "鍦板潃涓嶅锛屽簲璇ュ儚 https://zhongjilx.loca.lt"
        case .wrongPin:     return "璁块棶瀵嗙爜涓嶅锛堢數鑴戜笂鏄?web_cfg.json 閲岀殑 pin锛岄粯璁?1234锛?
        case .notReachable: return "杩炰笉涓婄數鑴戜笂鐨勭▼搴忥細纭鐢佃剳绋嬪簭寮€鐫€銆佸湴鍧€娌″彉銆佹墜鏈烘湁缃?
        case .server(let s): return s
        }
    }
}

// MARK: - 琛ㄥ崟鑽夌

struct WorkDraft {
    var gonghao = ""
    var kaicheDate = Date()
    var kaicheClock = Date()
    var kaicheStation = ""
    var kaicheCheci = ""
    var daodaDate = Date()
    var daodaClock = Date()
    var daodaStation = ""
    var daodaCheci = ""
    var remark = ""

    var payload: [String: Any] {
        [
            "mode": "work",
            "gonghao": gonghao,
            "kaiche_date": Self.day(kaicheDate),
            "kaiche_clock": Self.clock(kaicheClock),
            "kaiche_station": kaicheStation,
            "kaiche_checi": kaicheCheci,
            "daoda_date": Self.day(daodaDate),
            "daoda_clock": Self.clock(daodaClock),
            "daoda_station": daodaStation,
            "daoda_checi": daodaCheci,
            "remark": remark
        ]
    }

    static func day(_ d: Date) -> String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.dateFormat = "yyyyMMdd"
        return f.string(from: d)
    }

    static func clock(_ d: Date) -> String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.dateFormat = "HHmm"
        return f.string(from: d)
    }
}

struct CoachDraft {
    static let models = ["FXD3J", "FXD1J", "KZ25TA"]
    static let checiTypes = ["鏃?, "C", "D", "0C", "DJ"]
    static let lines = ["鍏版笣绾?, "涓滅幆绾?, "瑗勬笣绾?, "宸村崡绾?, "娓濇€€绾?, "娌搲绾?, "楂樺崡绾?, "閲嶅簡鏋㈢航"]
    static let rateItems = ["浠浠〃", "鍑洪€€鍕や綔涓?, "璋冭溅浣滀笟", "骞崇ǔ鎿嶇旱", "鏈鸿溅鎿嶇旱",
                            "鍋滆溅瀵规爣", "纭淇″彿鍙婂交搴曠灜鏈?, "鍛煎敜搴旂瓟鍙婅溅鏈鸿仈鎺?,
                            "鎸夊浘琛岃溅", "琛岃溅瀹夊叏鎺柦鎵ц"]

    var model = "FXD3J"
    var number = ""
    var checiType = "C"
    var checiNo = ""
    var line = "鍏版笣绾?
    var qujianA = ""
    var qujianB = ""
    var startDate = Date()
    var startClock = Date()
    var endDate = Date()
    var endClock = Date()
    var liangshu = ""
    var zongzhong = ""
    var jichang = ""
    var crew = ""
    var zhidao = "鏄?
    var buzu = ""
    var jianyi = ""
    var liangdian = ""
    var deduct: Set<String> = []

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
            "start_date": WorkDraft.day(startDate),
            "start_clock": WorkDraft.clock(startClock),
            "end_date": WorkDraft.day(endDate),
            "end_clock": WorkDraft.clock(endClock),
            "liangshu": liangshu,
            "zongzhong": zongzhong,
            "jichang": jichang,
            "crew": crew,
            "zhidao": zhidao,
            "buzu": buzu,
            "jianyi": jianyi,
            "liangdian": liangdian,
            "deduct": Array(deduct)
        ]
    }
}

// MARK: - 涓绘ā鍨?
@MainActor
final class AppModel: ObservableObject {
    @Published var address: String
    @Published var pin: String
    @Published var connected = false
    @Published var busy = false
    @Published var jobState = "idle"
    @Published var jobMessage = ""
    @Published var errorText: String?
    @Published var screenshot: UIImage?

    private let defaults = UserDefaults.standard
    private static let defaultAddress = "https://zhongjilx.loca.lt"

    init() {
        address = defaults.string(forKey: "tiancheng.server") ?? Self.defaultAddress
        pin = defaults.string(forKey: "tiancheng.pin") ?? "1234"
    }

    var baseURL: URL? {
        var s = address.trimmingCharacters(in: .whitespacesAndNewlines)
        if s.isEmpty { return nil }
        if !s.lowercased().hasPrefix("http://") && !s.lowercased().hasPrefix("https://") {
            s = "https://" + s
        }
        while s.hasSuffix("/") { s.removeLast() }
        return URL(string: s)
    }

    func resetAddress() {
        address = Self.defaultAddress
        saveAddress()
    }

    func saveAddress() {
        defaults.set(address, forKey: "tiancheng.server")
        defaults.set(pin, forKey: "tiancheng.pin")
    }

    // MARK: 杩炴帴 / 鐧诲綍

    func connect() async {
        saveAddress()
        guard let base = baseURL else {
            errorText = APIError.badAddress.errorDescription
            return
        }
        busy = true
        errorText = nil
        defer { busy = false }

        var req = URLRequest(url: base.appendingPathComponent("login"))
        req.httpMethod = "POST"
        req.setValue("application/x-www-form-urlencoded; charset=utf-8", forHTTPHeaderField: "Content-Type")
        req.httpBody = "pin=\(pin.addingPercentEncoding(withAllowedCharacters: .alphanumerics) ?? pin)".data(using: .utf8)
        req.timeoutInterval = 20

        do {
            let (data, _) = try await URLSession.shared.data(for: req)
            let cookies = HTTPCookieStorage.shared.cookies(for: base) ?? []
            let hasSession = cookies.contains { $0.name == "sid" }
            if hasSession {
                connected = true
                await refreshState()
                return
            }
            // 娌℃嬁鍒?cookie锛氱湅鏄笉鏄瘑鐮侀敊浜嗭紙椤甸潰閲屽甫銆屽瘑鐮佷笉瀵广€嶏級
            let html = String(data: data, encoding: .utf8) ?? ""
            if html.contains("瀵嗙爜涓嶅") || html.contains("瀵嗙爜涓嶅") {
                throw APIError.wrongPin
            }
            throw APIError.wrongPin
        } catch let e as APIError {
            errorText = e.errorDescription
        } catch {
            errorText = APIError.notReachable.errorDescription
        }
    }

    func disconnect() {
        if let base = baseURL {
            for c in HTTPCookieStorage.shared.cookies(for: base) ?? [] {
                HTTPCookieStorage.shared.deleteCookie(c)
            }
        }
        connected = false
        jobState = "idle"
        jobMessage = ""
    }

    private func request(_ path: String, method: String = "GET", body: Data? = nil) async throws -> Data {
        guard let base = baseURL else { throw APIError.badAddress }
        var req = URLRequest(url: base.appendingPathComponent(path))
        req.httpMethod = method
        req.timeoutInterval = 30
        if let body {
            req.httpBody = body
            req.setValue("application/json; charset=utf-8", forHTTPHeaderField: "Content-Type")
        }
        let (data, resp) = try await URLSession.shared.data(for: req)
        if let http = resp as? HTTPURLResponse, http.statusCode == 401 {
            connected = false
            throw APIError.server("鐧诲綍宸插け鏁堬紝璇烽噸鏂拌繛鎺?)
        }
        return data
    }

    // MARK: 鐘舵€?
    func refreshState() async {
        do {
            let data = try await request("api/state")
            let st = try JSONDecoder().decode(JobState.self, from: data)
            jobState = st.state
            jobMessage = st.message
        } catch {
            // 鍚庡彴闈欓粯澶辫触锛屼笉鎵撴壈鐢ㄦ埛
        }
    }

    // MARK: 鍔ㄤ綔

    func fill(_ payload: [String: Any]) async {
        await run { [weak self] in
            guard let self else { return }
            let body = try JSONSerialization.data(withJSONObject: payload)
            _ = try await self.request("api/fill", method: "POST", body: body)
            self.jobState = "running"
            self.jobMessage = "宸叉敹鍒帮紝姝ｅ湪濉啓鈥?
        }
        await pollUntilDone()
    }

    func submit(mode: String, action: String) async {
        await run { [weak self] in
            guard let self else { return }
            let body = try JSONSerialization.data(withJSONObject: ["mode": mode, "action": action])
            _ = try await self.request("api/submit", method: "POST", body: body)
            self.jobState = "running"
            self.jobMessage = action == "save" ? "姝ｅ湪鐐规殏瀛樷€? : "姝ｅ湪鐐规彁浜も€?
        }
        await pollUntilDone()
    }

    func refreshLogin() async {
        await run { [weak self] in
            guard let self else { return }
            _ = try await self.request("api/refresh_login", method: "POST", body: Data("{}".utf8))
            self.jobMessage = "姝ｅ湪閫氳繃鎴愰搧閫氬埛鏂扮櫥褰曗€?
        }
        await pollUntilDone()
    }

    func loadScreenshot(mode: String) async {
        do {
            let data = try await request(mode == "cc" ? "api/screenshot?mode=cc" : "api/screenshot")
            if let img = UIImage(data: data), data.count > 2000 {
                screenshot = img
            } else if let text = String(data: data, encoding: .utf8) {
                errorText = text
            }
        } catch {
            errorText = error.localizedDescription
        }
    }

    private func run(_ work: @escaping () async throws -> Void) async {
        busy = true
        errorText = nil
        do {
            try await work()
        } catch let e as APIError {
            errorText = e.errorDescription
        } catch {
            errorText = (error as NSError).localizedDescription
        }
        busy = false
    }

    private func pollUntilDone() async {
        for _ in 0..<120 {
            try? await Task.sleep(nanoseconds: 1_200_000_000)
            await refreshState()
            if jobState != "running" { return }
        }
    }
}
