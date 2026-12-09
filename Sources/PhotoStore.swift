import Foundation
import UIKit
import Vision

/// 本地照片仓库：拍照/相册选的照片先存在沙盒，上传成功后删掉。
enum PhotoStore {
    static var dir: URL {
        let base = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        let d = base.appendingPathComponent("photos", isDirectory: true)
        try? FileManager.default.createDirectory(at: d, withIntermediateDirectories: true)
        return d
    }

    static func save(_ data: Data, ext: String = "jpg") throws -> String {
        let name = UUID().uuidString + "." + ext
        try data.write(to: dir.appendingPathComponent(name), options: .atomic)
        return name
    }

    static func load(_ name: String) -> Data? {
        try? Data(contentsOf: dir.appendingPathComponent(name))
    }

    static func remove(_ name: String) {
        try? FileManager.default.removeItem(at: dir.appendingPathComponent(name))
    }
}

/// 从照片里认时间：水印 / 文件名常见的 2026-12-10 12:57 之类。
enum TimeOCR {
    struct Found {
        var date: String = ""
        var clock: String = ""
        var raw: String = ""
    }

    static func recognize(_ image: UIImage) async -> Found {
        guard let cg = image.cgImage else { return Found() }
        let lines: [String] = await withCheckedContinuation { cont in
            DispatchQueue.global(qos: .userInitiated).async {
                var out: [String] = []
                let req = VNRecognizeTextRequest { request, _ in
                    for obs in (request.results as? [VNRecognizedTextObservation] ?? []) {
                        if let t = obs.topCandidates(1).first?.string { out.append(t) }
                    }
                }
                req.recognitionLevel = .accurate
                req.usesLanguageCorrection = false
                req.recognitionLanguages = ["zh-Hans", "en-US"]
                try? VNImageRequestHandler(cgImage: cg, options: [:]).perform([req])
                cont.resume(returning: out)
            }
        }
        return parse(lines.joined(separator: "\n"))
    }

    static func parse(_ text: String) -> Found {
        var found = Found(raw: text)
        if let d = firstMatch(#"(\d{4})\s*[年\-/.]\s*(\d{1,2})\s*[月\-/.]\s*(\d{1,2})"#, in: text) {
            let y = Int(d[0])!, m = Int(d[1])!, day = Int(d[2])!
            if (2000...2100).contains(y), (1...12).contains(m), (1...31).contains(day) {
                found.date = String(format: "%04d-%02d-%02d", y, m, day)
            }
        }
        if let t = firstMatch(#"([0-2]?\d)\s*[:：]\s*([0-5]\d)"#, in: text) {
            let h = Int(t[0])!, m = Int(t[1])!
            if h < 24 { found.clock = String(format: "%02d%02d", h, m) }
        }
        return found
    }

    private static func firstMatch(_ pattern: String, in text: String) -> [String]? {
        guard let re = try? NSRegularExpression(pattern: pattern) else { return nil }
        let range = NSRange(text.startIndex..<text.endIndex, in: text)
        guard let m = re.firstMatch(in: text, range: range) else { return nil }
        var out: [String] = []
        for i in 1..<m.numberOfRanges {
            if let r = Range(m.range(at: i), in: text) { out.append(String(text[r])) }
        }
        return out
    }
}
