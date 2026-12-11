import Foundation
import UIKit
import Vision

/// 手机本地识别照片上的时间（不联网）。识别不到返回 nil，由界面提示手填。
enum PhotoOCR {

    /// 返回 (日期, "HH:mm")。
    static func timeFrom(_ data: Data) -> (date: Date, clock: String)? {
        guard let image = UIImage(data: data), let cg = image.cgImage else { return nil }

        let request = VNRecognizeTextRequest()
        request.recognitionLevel = .accurate
        request.usesLanguageCorrection = false
        request.recognitionLanguages = ["zh-Hans", "en-US"]

        let handler = VNImageRequestHandler(cgImage: cg, options: [:])
        do {
            try handler.perform([request])
        } catch {
            return nil
        }

        let lines = (request.results ?? []).compactMap { $0.topCandidates(1).first?.string }
        for line in lines {
            if let hit = parse(line) { return hit }
        }
        // 有时日期与时间被识别成两行，拼起来再试一次
        for i in 0..<max(0, lines.count - 1) {
            if let hit = parse(lines[i] + " " + lines[i + 1]) { return hit }
        }
        return nil
    }

    /// 从一段文字里抓 yyyy-MM-dd + HH:mm。
    static func parse(_ text: String) -> (date: Date, clock: String)? {
        let normalized = normalize(text)

        let datePattern = #"(\d{4})\s*[-/.年]\s*(\d{1,2})\s*[-/.月]\s*(\d{1,2})"#
        let clockPattern = #"(\d{1,2})\s*[:：]\s*(\d{2})"#

        guard let dateMatch = firstMatch(datePattern, in: normalized),
              let clockMatch = firstMatch(clockPattern, in: normalized) else { return nil }

        let y = Int(dateMatch[1]) ?? 0
        let m = Int(dateMatch[2]) ?? 0
        let d = Int(dateMatch[3]) ?? 0
        let hh = Int(clockMatch[1]) ?? 0
        let mm = Int(clockMatch[2]) ?? 0

        guard (2000...2100).contains(y), (1...12).contains(m), (1...31).contains(d),
              (0...23).contains(hh), (0...59).contains(mm) else { return nil }

        var comps = DateComponents()
        comps.year = y; comps.month = m; comps.day = d
        comps.hour = hh; comps.minute = mm
        guard let date = Calendar.current.date(from: comps) else { return nil }

        return (date, String(format: "%02d:%02d", hh, mm))
    }

    // MARK: - 私有
    private static func firstMatch(_ pattern: String, in text: String) -> [String]? {
        guard let regex = try? NSRegularExpression(pattern: pattern) else { return nil }
        let ns = text as NSString
        guard let m = regex.firstMatch(in: text, range: NSRange(location: 0, length: ns.length)) else {
            return nil
        }
        var out: [String] = []
        for i in 1..<m.numberOfRanges {
            let r = m.range(at: i)
            out.append(r.location == NSNotFound ? "" : ns.substring(with: r))
        }
        return out
    }

    /// 全角数字/冒号 → 半角，方便正则。
    private static func normalize(_ text: String) -> String {
        var out = ""
        for scalar in text.unicodeScalars {
            switch scalar.value {
            case 0xFF10...0xFF19:                       // ０-９
                out.append(Character(UnicodeScalar(scalar.value - 0xFF10 + 0x30)!))
            case 0xFF1A:                                // ：
                out.append(":")
            case 0x3000:                                // 全角空格
                out.append(" ")
            default:
                out.unicodeScalars.append(scalar)
            }
        }
        return out
    }
}
