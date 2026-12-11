import Foundation
import UIKit
import Vision
import ImageIO

/// 识别「今日水印相机」等水印上的日期与时间（本机完成，不联网）。
/// 关键点：用 ImageIO 生成缩略图（线程安全、不碰 UIScreen），再交给 Vision；
/// 之前用 UIGraphicsImageRenderer 在后台线程缩图会触发 UIKit 主线程断言而闪退。
enum PhotoOCR {

    /// 返回水印上的 (日期, "HH:mm")；优先水印，其次 EXIF 拍摄时间。
    static func timeFrom(_ data: Data) -> (date: Date, clock: String)? {
        if let t = watermarkTime(data) { return t }
        return exifTime(data)
    }

    // MARK: - 水印文字

    private static func watermarkTime(_ data: Data) -> (date: Date, clock: String)? {
        guard let src = CGImageSourceCreateWithData(data as CFData, nil) else { return nil }
        let opts: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceThumbnailMaxPixelSize: 2000,
        ]
        guard let cg = CGImageSourceCreateThumbnailAtIndex(src, 0, opts as CFDictionary) else {
            return nil
        }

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

        let obs = (request.results ?? []).compactMap { o -> (String, CGRect)? in
            guard let t = o.topCandidates(1).first?.string else { return nil }
            return (t, o.boundingBox)
        }
        guard !obs.isEmpty else { return nil }

        // 不做区域限制：整张图的文字都参与，用「日期块与时间块的空间距离最近」配对
        var dates: [(Int, Int, Int, CGRect)] = []
        var times: [(Int, Int, CGRect)] = []
        for (text, box) in obs {
            let norm = normalize(text)
            if let m = firstMatch(#"(\d{4})\s*[-/.]\s*(\d{1,2})\s*[-/.]\s*(\d{1,2})"#, in: norm),
               let y = Int(m[0]), let mo = Int(m[1]), let da = Int(m[2]),
               (2000...2100).contains(y) {
                dates.append((y, mo, da, box))
            } else if let m = firstMatch(#"(\d{4})\s*年\s*(\d{1,2})\s*月\s*(\d{1,2})"#, in: norm),
                      let y = Int(m[0]), let mo = Int(m[1]), let da = Int(m[2]) {
                dates.append((y, mo, da, box))
            }
            if let m = firstMatch(#"(?<!\d)([01]?\d|2[0-3])\s*[:：]\s*([0-5]\d)(?!\d)"#, in: norm),
               let hh = Int(m[0]), let mm = Int(m[1]) {
                times.append((hh, mm, box))
            }
        }

        if let d = dates.first {
            var bestT: (Int, Int, CGRect)? = nil
            var bestD = Double.greatestFiniteMagnitude
            for t in times {
                let dx = t.2.midX - d.3.midX, dy = t.2.midY - d.3.midY
                let dist = dx * dx + dy * dy
                if dist < bestD { bestD = dist; bestT = t }
            }
            if let t = bestT {
                var comps = DateComponents()
                comps.year = d.0; comps.month = d.1; comps.day = d.2
                comps.hour = t.0; comps.minute = t.1
                if let date = Calendar.current.date(from: comps) {
                    return (date, String(format: "%02d:%02d", t.0, t.1))
                }
            }
        }

        // 同一行没凑齐时，把整段文字拼起来再试
        let joined = obs.map { $0.0 }.joined(separator: " ")
        return parse(joined)
    }

    // MARK: - EXIF 兜底

    private static func exifTime(_ data: Data) -> (date: Date, clock: String)? {
        guard let src = CGImageSourceCreateWithData(data as CFData, nil),
              let props = CGImageSourceCopyPropertiesAtIndex(src, 0, nil) as? [CFString: Any] else {
            return nil
        }
        if let exif = props[kCGImagePropertyExifDictionary] as? [CFString: Any] {
            for key in [kCGImagePropertyExifDateTimeOriginal, kCGImagePropertyExifDateTimeDigitized] {
                if let s = exif[key] as? String, let hit = exifParse(s) { return hit }
            }
        }
        if let tiff = props[kCGImagePropertyTIFFDictionary] as? [CFString: Any],
           let s = tiff[kCGImagePropertyTIFFDateTime] as? String, let hit = exifParse(s) {
            return hit
        }
        return nil
    }

    private static func exifParse(_ text: String) -> (date: Date, clock: String)? {
        let t = text.trimmingCharacters(in: .whitespacesAndNewlines)
        let df = DateFormatter()
        df.locale = Locale(identifier: "en_US_POSIX")
        for f in ["yyyy:MM:dd HH:mm:ss", "yyyy-MM-dd HH:mm:ss", "yyyy:MM:dd HH:mm", "yyyy-MM-dd HH:mm"] {
            df.dateFormat = f
            if let d = df.date(from: t) {
                let cf = DateFormatter()
                cf.dateFormat = "HH:mm"
                return (d, cf.string(from: d))
            }
        }
        return nil
    }

    // MARK: - 文本 → 日期/时间

    static func parse(_ text: String) -> (date: Date, clock: String)? {
        let normalized = normalize(text)

        let datePatterns = [
            #"(\d{4})\s*[-/.]\s*(\d{1,2})\s*[-/.]\s*(\d{1,2})"#,
            #"(\d{4})\s*年\s*(\d{1,2})\s*月\s*(\d{1,2})\s*日?"#,
            #"(\d{4})(\d{2})(\d{2})"#,
        ]
        let clockPatterns = [
            #"(?<!\d)([01]?\d|2[0-3])\s*[:：]\s*([0-5]\d)(?!\d)"#,
        ]

        var dp: [String]? = nil
        for p in datePatterns { if let m = firstMatch(p, in: normalized) { dp = m; break } }
        var cp: [String]? = nil
        for p in clockPatterns { if let m = firstMatch(p, in: normalized) { cp = m; break } }
        guard let d = dp, let c = cp else { return nil }

        guard let y = Int(d[1]), let mo = Int(d[2]), let da = Int(d[3]),
              let hh = Int(c[1]), let mm = Int(c[2]) else { return nil }
        guard (2000...2100).contains(y), (1...12).contains(mo), (1...31).contains(da),
              (0...23).contains(hh), (0...59).contains(mm) else { return nil }

        var comps = DateComponents()
        comps.year = y; comps.month = mo; comps.day = da
        comps.hour = hh; comps.minute = mm
        guard let date = Calendar.current.date(from: comps) else { return nil }
        return (date, String(format: "%02d:%02d", hh, mm))
    }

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

    private static func normalize(_ text: String) -> String {
        var out = ""
        for scalar in text.unicodeScalars {
            switch scalar.value {
            case 0xFF10...0xFF19:
                out.append(Character(UnicodeScalar(scalar.value - 0xFF10 + 0x30)!))
            case 0xFF1A:
                out.append(":")
            case 0x3000:
                out.append(" ")
            default:
                out.unicodeScalars.append(scalar)
            }
        }
        return out
    }
}
