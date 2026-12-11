import Foundation
import UIKit
import ImageIO

/// 读照片的拍摄时间（今日水印相机等相机拍的照片都带 EXIF DateTimeOriginal）。
/// 不用 Vision：之前 Vision 在设备上会崩，这条路径只读文件头，稳定且瞬间返回。
enum PhotoOCR {

    /// 返回 (日期, "HH:mm")。
    static func timeFrom(_ data: Data) -> (date: Date, clock: String)? {
        guard let src = CGImageSourceCreateWithData(data as CFData, nil) else { return nil }
        guard let props = CGImageSourceCopyPropertiesAtIndex(src, 0, nil) as? [CFString: Any] else {
            return nil
        }

        // 1) EXIF DateTimeOriginal / DateTimeDigitized
        if let exif = props[kCGImagePropertyExifDictionary] as? [CFString: Any] {
            for key in [kCGImagePropertyExifDateTimeOriginal, kCGImagePropertyExifDateTimeDigitized] {
                if let s = exif[key] as? String, let hit = parse(s) { return hit }
            }
        }
        // 2) TIFF DateTime
        if let tiff = props[kCGImagePropertyTIFFDictionary] as? [CFString: Any],
           let s = tiff[kCGImagePropertyTIFFDateTime] as? String, let hit = parse(s) {
            return hit
        }
        return nil
    }

    /// 解析 "2026:11:15 00:14:12"
    static func parse(_ text: String) -> (date: Date, clock: String)? {
        let t = text.trimmingCharacters(in: .whitespacesAndNewlines)
        let fmts = ["yyyy:MM:dd HH:mm:ss", "yyyy-MM-dd HH:mm:ss", "yyyy:MM:dd HH:mm", "yyyy-MM-dd HH:mm"]
        let df = DateFormatter()
        df.locale = Locale(identifier: "en_US_POSIX")
        for f in fmts {
            df.dateFormat = f
            if let d = df.date(from: t) {
                let cf = DateFormatter()
                cf.dateFormat = "HH:mm"
                return (d, cf.string(from: d))
            }
        }
        return nil
    }
}
