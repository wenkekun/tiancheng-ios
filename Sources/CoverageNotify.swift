import Foundation
import UserNotifications

/// 添乘覆盖到期提醒（本地通知，不联网、不上传）
///
/// 规则：每人按「上次添乘 + 90 天」算出到期日，在到期前 30 天、前 7 天、到期当天各提醒一次。
/// 10 个人 × 3 条 = 30 条，远低于 iOS 的 64 条上限。
enum CoverageNotify {
    static let enabledKey = "coverageReminderOn"
    static let hourKey = "coverageReminderHour"

    /// 三个提醒点：到期前多少天
    private static let offsets = [30, 7, 0]

    static var isEnabled: Bool {
        get {
            let d = UserDefaults.standard
            if d.object(forKey: enabledKey) == nil { return true }
            return d.bool(forKey: enabledKey)
        }
        set { UserDefaults.standard.set(newValue, forKey: enabledKey) }
    }

    static var hour: Int {
        get {
            let d = UserDefaults.standard
            if d.object(forKey: hourKey) == nil { return 9 }
            let h = d.integer(forKey: hourKey)
            return (0...23).contains(h) ? h : 9
        }
        set { UserDefaults.standard.set(newValue, forKey: hourKey) }
    }

    static func requestAuth() {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge]) { _, _ in }
    }

    /// 按当前记录重排全部提醒（先清掉旧的，避免重复）
    static func reschedule(records: [LocalRecord]) {
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: pendingIDs())

        guard isEnabled else {
            center.removeAllDeliveredNotifications()
            return
        }

        let rows = Coverage.rows(records: records)
        let cal = Calendar.current
        let now = Date()
        var counter = 0

        for row in rows {
            guard let last = row.lastDate else { continue }
            for off in offsets {
                guard let fire = cal.date(byAdding: .day, value: GroupRoster.cycleDays - off, to: last),
                      var comps = cal.dateComponents([.year, .month, .day], from: fire) as DateComponents? else { continue }
                comps.hour = hour
                comps.minute = 0
                guard let when = cal.date(from: comps), when > now else { continue }

                let content = UNMutableNotificationContent()
                content.title = off == 0 ? "添乘到期：\(row.person.name)" : "添乘提醒：\(row.person.name)"
                content.body = body(for: row, offset: off)
                content.sound = .default
                content.badge = NSNumber(value: rows.filter { $0.level == .overdue || $0.level == .near }.count)

                let trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: false)
                let id = "coverage.\(row.person.empId).\(off)"
                center.add(UNNotificationRequest(identifier: id, content: content, trigger: trigger))
                counter += 1
            }
        }
        #if DEBUG
        print("CoverageNotify: 已排 \(counter) 条提醒")
        #endif
    }

    private static func body(for row: CoverRow, offset: Int) -> String {
        let last = row.lastText
        switch offset {
        case 0:
            return "上次 \(last)，已满 \(GroupRoster.cycleDays) 天，该安排一次添乘了。"
        case 7:
            return "上次 \(last)，还有 7 天到期（\(GroupRoster.cycleDays) 天一轮）。"
        default:
            return "上次 \(last)，还有 \(offset) 天到期。"
        }
    }

    private static func pendingIDs() -> [String] {
        var ids: [String] = []
        for p in GroupRoster.people {
            for off in offsets { ids.append("coverage.\(p.empId).\(off)") }
        }
        return ids
    }
}
