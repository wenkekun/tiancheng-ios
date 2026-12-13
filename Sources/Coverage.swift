import Foundation
import SwiftUI

// MARK: - 第五指导组名单

struct RosterPerson: Identifiable, Hashable {
    let name: String
    let empId: String
    var id: String { empId }
}

enum GroupRoster {
    /// 第五指导组 11 名机车主司机。改动这里即可增减人员。
    static let people: [RosterPerson] = [
        RosterPerson(name: "向永祺", empId: "5503213"),
        RosterPerson(name: "王偲宇", empId: "5505683"),
        RosterPerson(name: "张磊",   empId: "5506588"),
        RosterPerson(name: "何洋",   empId: "5503621"),
        RosterPerson(name: "李杰",   empId: "5503219"),
        RosterPerson(name: "谢银亮", empId: "5505586"),
        RosterPerson(name: "朱洪进", empId: "5505884"),
        RosterPerson(name: "高庆",   empId: "5508335"),
        RosterPerson(name: "邓志豪", empId: "5505787"),
        RosterPerson(name: "熊杰",   empId: "5503747"),
    ]

    /// 覆盖周期（天）
    static let cycleDays = 90

    /// 期初基准：App 装好之前最后一次添乘（2026-12-13 由派班台账一次性导入）。
    /// 只是起算点，不算填报记录、不参与上传；以后有更新的填报表时两者并存，以新的为准算天数。
    static let baseline: [(name: String, date: String, train: String)] = [
        ("张磊",   "2026-10-10", "0051/2"),
        ("向永祺", "2026-11-16", "C831"),
        ("王偲宇", "2026-11-08", "DJ8886"),
        ("高庆",   "2026-11-26", "C334"),
        ("熊杰",   "2026-11-23", "C78"),
        ("谢银亮", "2026-11-28", "C733"),
        ("李杰",   "2026-11-16", "C831"),
        ("朱洪进", "2026-12-02", "C77"),
        ("何洋",   "2026-12-11", "C4034"),
        ("邓志豪", "2026-12-01", "D156"),
    ]
}

// MARK: - 等级

enum CoverLevel: Equatable {
    case none      // 没有记录
    case safe      // 安全
    case warn      // 70 天内到期
    case near      // 即将到期
    case overdue   // 已过期

    var color: Color {
        switch self {
        case .none:    return Color(hex: 0x9CA3AF)
        case .safe:    return Color(hex: 0x34C759)
        case .warn:    return Color(hex: 0xFFCC00)
        case .near:    return Color(hex: 0xFF9500)
        case .overdue: return Color(hex: 0xFF3B30)
        }
    }

    var title: String {
        switch self {
        case .none:    return "未添乘"
        case .safe:    return "安全"
        case .warn:    return "已过 60 天"
        case .near:    return "已过 70 天"
        case .overdue: return "已过期"
        }
    }
}

// MARK: - 一条添乘命中

struct CoverHit: Identifiable {
    var id = UUID()
    var date: Date
    var train: String
    /// true 表示这条来自「期初基准」，不是真实填报表
    var isBaseline: Bool = false
}

// MARK: - 一个人一行

struct CoverRow: Identifiable {
    let person: RosterPerson
    var lastDate: Date?
    var lastTrain: String = ""
    var elapsed: Int?
    var remaining: Int?
    var level: CoverLevel
    var hits: [CoverHit] = []

    var id: String { person.empId }

    /// 右侧大字：「剩 16 天」「超 25 天」「—」
    var remainText: String {
        guard let remaining else { return "—" }
        return remaining >= 0 ? "剩 \(remaining) 天" : "超 \(-remaining) 天"
    }

    var lastText: String {
        guard let lastDate else { return "还没有添乘记录" }
        let c = Calendar.current.dateComponents([.month, .day], from: lastDate)
        let d = String(format: "%02d-%02d", c.month ?? 0, c.day ?? 0)
        return lastTrain.isEmpty ? "上次 \(d)" : "上次 \(d) · \(lastTrain)"
    }
}

// MARK: - 统计

enum Coverage {

    /// 机班里出现名单中任意一人，就算覆盖了这个人（支持一个机班同时命中两人）
    static func matchedNames(in crew: String) -> [String] {
        let text = crew.replacingOccurrences(of: " ", with: "")
                  .replacingOccurrences(of: "　", with: "")
        guard !text.isEmpty else { return [] }
        return GroupRoster.people.map { $0.name }.filter { text.contains($0) }
    }

    /// 一条记录归到哪一天：优先开车日期，其次到达日期，最后录入时间
    static func day(of record: LocalRecord) -> Date? {
        if let d = parseDate(record.kaicheDate) { return d }
        if let d = parseDate(record.daodaDate) { return d }
        return record.createdAt
    }

    /// 覆盖列表里显示的车次：取出发车次；出发与到达不同时用「/」连起来
    static func trainText(of record: LocalRecord) -> String {
        let dep = record.kaicheType == "无" ? record.kaicheNo : record.kaicheType + record.kaicheNo
        let arr = record.daodaType == "无" ? record.daodaNo : record.daodaType + record.daodaNo
        if dep.isEmpty { return arr.isEmpty ? record.title : arr }
        if arr.isEmpty || arr == dep { return dep }
        return dep + "/" + arr
    }

    static func parseDate(_ raw: String) -> Date? {
        let text = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return nil }

        let formats = ["yyyy-MM-dd", "yyyy/MM/dd", "yyyy.MM.dd", "yyyyMMdd",
                       "yyyy年M月d日", "M月d日", "MM-dd", "MM/dd", "M/d"]
        let df = DateFormatter()
        df.locale = Locale(identifier: "zh_CN")
        df.timeZone = TimeZone.current

        for f in formats {
            df.dateFormat = f
            guard let d = df.date(from: text) else { continue }
            let comps = Calendar.current.dateComponents([.year, .month, .day], from: d)
            // 格式里没有年份时，DateFormatter 会补 2000 年，这里换成今年
            if !f.contains("y"), let mo = comps.month, let dd = comps.day {
                var c = DateComponents()
                c.year = Calendar.current.component(.year, from: Date())
                c.month = mo
                c.day = dd
                if let fixed = Calendar.current.date(from: c) { return fixed }
            }
            return d
        }
        return nil
    }

    static func level(elapsed: Int?) -> CoverLevel {
        guard let elapsed else { return .none }
        if elapsed >= GroupRoster.cycleDays { return .overdue }
        if elapsed >= 71 { return .near }
        if elapsed >= 61 { return .warn }
        return .safe
    }

    /// 汇总：records 是手机上所有填报记录
    static func rows(records: [LocalRecord],
                     now: Date = Date()) -> [CoverRow] {

        var hits: [String: [CoverHit]] = [:]

        // 期初基准先垫底，后面有更新的真实记录会顶上去
        for base in GroupRoster.baseline {
            guard let d = parseDate(base.date) else { continue }
            hits[base.name, default: []].append(
                CoverHit(date: d, train: base.train, isBaseline: true))
        }

        for rec in records {
            let names = matchedNames(in: rec.crew)
            guard !names.isEmpty, let day = day(of: rec) else { continue }
            let train = trainText(of: rec)
            for name in names {
                hits[name, default: []].append(CoverHit(date: day, train: train))
            }
        }

        let cal = Calendar.current
        let today = cal.startOfDay(for: now)

        let list = GroupRoster.people.map { person -> CoverRow in
            let items = (hits[person.name] ?? []).sorted { $0.date > $1.date }
            let last = items.first
            var elapsed: Int?
            if let last {
                elapsed = cal.dateComponents([.day],
                                             from: cal.startOfDay(for: last.date),
                                             to: today).day
            }
            let remaining = elapsed.map { GroupRoster.cycleDays - $0 }
            return CoverRow(person: person,
                            lastDate: last?.date,
                            lastTrain: last?.train ?? "",
                            elapsed: elapsed,
                            remaining: remaining,
                            level: level(elapsed: elapsed),
                            hits: items)
        }

        // 越紧急越靠前：剩余天数升序（负数=已过期排最前），未添乘的排最后
        return list.sorted { a, b in
            let ra = a.remaining ?? Int.max
            let rb = b.remaining ?? Int.max
            if ra != rb { return ra < rb }
            return a.person.name < b.person.name
        }
    }

    static func count(_ rows: [CoverRow], _ level: CoverLevel) -> Int {
        rows.filter { $0.level == level }.count
    }
}
