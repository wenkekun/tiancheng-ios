import Foundation
import UIKit
import Vision

/// 手机本地识别照片上的时间（不联网）。识别不到返回 nil，由界面提示手填。
enum PhotoOCR {

    /// 返回 (日期, "HH:mm")。
    static func timeFrom(_ data: Data) -> (date: Date, clock: String)? {
        guard let raw = UIImage(data: data) else { return nil }
        // 先缩到最长边 1600，避免大图在设备上把内存/CPU 打爆
        let image = downscale(raw, maxSide: 1600)
        guard let cg = image.cgImage else { return nil }

        let orientation = CGImagePropertyOrientation(image.imageOrientation)
        let request = VNRecognizeTextRequest()
        request.recognitionLevel = .accurate
        request.usesLanguageCorrection = false
        request.recognitionLanguages = ["zh-Hans", "en-US"]

        let handler = VNImageRequestHandler(cgImage: cg, orientation: orientation, options: [:])
        do {
            try handler.perform([request])
        } catch {
            return nil
        }

        let lines = (request.results ?? []).compactMap { $0.topCandidates(1).first?.string }
        guard !lines.isEmpty else { return nil }

        // 1) 先按整段文本找（日期与时间可能在两行）
        if let hit = parse(lines.joined(separator: " ")) { return hit }

        // 2) 再按单行找
        for line in lines {
            if let hit = parse(line) { return hit }
        }
        return nil
    }

    /// 从一段文字里抓 yyyy-MM-dd + HH:mm。
    static func parse(_ text: String) -> (date: Date, clock: String)? {
        let normalized = normalize(text)

        // 日期：2026-12-10 / 2026.12.10 / 2026/12/10 / 2026年12月10日 / 20261210
        let datePatterns = [
            #"(\d{4})\s*[-/.]\s*(\d{1,2})\s*[-/.]\s*(\d{1,2})"#,
            #"(\d{4})\s*年\s*(\d{1,2})\s*月\s*(\d{1,2})\s*日?"#,
            #"(\d{4})(\d{2})(\d{2})"#,
        ]
        // 时间：17:01 / 17：01 / 17.01（水印相机偶尔用点）
        let clockPatterns = [
            #"(?<!\d)([01]?\d|2[0-3])\s*[:：]\s*([0-5]\d)(?!\d)"#,
        ]

        var dateParts: [String]? = nil
        for p in datePatterns {
            if let m = firstMatch(p, in: normalized) { dateParts = m; break }
        }
        var clockParts: [String]? = nil
        for p in clockPatterns {
            if let m = firstMatch(p, in: normalized) { clockParts = m; break }
        }
        guard let dp = dateParts, let cp = clockParts else { return nil }

        guard let y = Int(dp[1]), let m = Int(dp[2]), let d = Int(dp[3]),
              let hh = Int(cp[1]), let mm = Int(cp[2]) else { return nil }
        guard (2000...2100).contains(y), (1...12).contains(m), (1...31).contains(d),
              (0...23).contains(hh), (0...59).contains(mm) else { return nil }

        var comps = DateComponents()
        comps.year = y; comps.month = m; comps.day = d
        comps.hour = hh; comps.minute = mm
        guard let date = Calendar.current.date(from: comps) else { return nil }

        return (date, String(format: "%02d:%02d", hh, mm))
    }

    private static func downscale(_ image: UIImage, maxSide: CGFloat) -> UIImage {
        let w = image.size.width, h = image.size.height
        let side = max(w, h)
        guard side > maxSide, side > 0 else { return image }
        let scale = maxSide / side
        let size = CGSize(width: w * scale, height: h * scale)
        let fmt = UIGraphicsImageRendererFormat.default()
        fmt.scale = 1
        return UIGraphicsImageRenderer(size: size, format: fmt).image { _ in
            image.draw(in: CGRect(origin: .zero, size: size))
        }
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

private extension CGImagePropertyOrientation {
    init(_ o: UIImage.Orientation) {
        switch o {
        case .up: self = .up
        case .down: self = .down
        case .left: self = .left
        case .right: self = .right
        case .upMirrored: self = .upMirrored
        case .downMirrored: self = .downMirrored
        case .leftMirrored: self = .leftMirrored
        case .rightMirrored: self = .rightMirrored
        @unknown default: self = .up
        }
    }
}
