import SwiftUI
import UIKit

// MARK: - 颜色

extension Color {
    init(hex: UInt64, alpha: Double = 1.0) {
        self.init(
            .sRGB,
            red: Double((hex >> 16) & 0xFF) / 255.0,
            green: Double((hex >> 8) & 0xFF) / 255.0,
            blue: Double(hex & 0xFF) / 255.0,
            opacity: alpha
        )
    }

    static let pageBG = Color(hex: 0xF2F4F8)
    static let cardBG = Color.white
    static let textMain = Color(hex: 0x1F2329)
    static let textSub = Color(hex: 0x8A9099)
    static let cardLine = Color(hex: 0xEDEFF2)
    static let brand = Color(hex: 0x2F6FED)
    static let brandDeep = Color(hex: 0x1E4FD6)
    static let ok = Color(hex: 0x27AE60)
    static let warn = Color(hex: 0xE67E22)
    static let bad = Color(hex: 0xE74C3C)
    static let danger = Color(hex: 0xE5484D)
}

// MARK: - 卡片

struct Card<Content: View>: View {
    private let title: String?
    @ViewBuilder private let content: () -> Content

    init(title: String? = nil, @ViewBuilder content: @escaping () -> Content) {
        self.title = title
        self.content = content
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            if let title {
                Text(title)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(Color.textSub)
            }
            content()
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.cardBG)
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
    }
}

// MARK: - 输入行

struct FieldRow: View {
    let title: String
    @Binding var text: String
    var placeholder: String = ""
    var keyboard: UIKeyboardType = .default
    var limit: Int = 0

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.system(size: 14))
                .foregroundStyle(Color.textMain)
            TextField(placeholder, text: $text)
                .font(.system(size: 15))
                .keyboardType(keyboard)
                .autocorrectionDisabled()
                .textInputAutocapitalization(.never)
                .padding(.horizontal, 10)
                .padding(.vertical, 10)
                .background(Color.pageBG)
                .clipShape(RoundedRectangle(cornerRadius: 10))
                .onChange(of: text) { newValue in
                    if limit > 0, newValue.count > limit {
                        text = String(newValue.prefix(limit))
                    }
                }
        }
    }
}

struct DateTimeRow: View {
    let title: String
    @Binding var date: Date
    @Binding var clock: String

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.system(size: 14))
                .foregroundStyle(Color.textMain)
            HStack(spacing: 8) {
                DatePicker("", selection: $date, displayedComponents: .date)
                    .labelsHidden()
                Spacer(minLength: 4)
                TextField("HHmm", text: $clock)
                    .keyboardType(.numberPad)
                    .multilineTextAlignment(.trailing)
                    .font(.system(size: 15))
                    .frame(maxWidth: 80)
                    .onChange(of: clock) { newValue in
                        let digits = newValue.filter { $0.isNumber }
                        if digits.count > 4 {
                            clock = String(digits.prefix(4))
                        } else if digits != newValue {
                            clock = digits
                        }
                    }
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(Color.pageBG)
            .clipShape(RoundedRectangle(cornerRadius: 10))
        }
    }
}

// MARK: - 按钮

struct BigButton: View {
    enum Style { case primary, secondary, ghost }

    let title: String
    var systemImage: String? = nil
    var enabled: Bool = true
    var style: Style = .primary
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 6) {
                if let systemImage {
                    Image(systemName: systemImage)
                }
                Text(title)
            }
            .font(.system(size: 16, weight: .semibold))
            .foregroundStyle(fgColor)
            .frame(maxWidth: .infinity)
            .frame(height: 46)
            .background(bgColor)
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            .overlay {
                if style == .secondary {
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .stroke(Color.cardLine, lineWidth: 1)
                }
            }
            .opacity(enabled ? 1 : 0.5)
        }
        .buttonStyle(.plain)
        .disabled(!enabled)
    }

    private var bgColor: Color {
        switch style {
        case .primary: return Color.brand
        case .secondary: return Color.cardBG
        case .ghost: return Color.brand.opacity(0.10)
        }
    }

    private var fgColor: Color {
        switch style {
        case .primary: return .white
        case .secondary: return Color.textMain
        case .ghost: return Color.brand
        }
    }
}

// MARK: - 状态条

struct StatusBanner: View {
    let state: String
    let message: String

    var body: some View {
        HStack(spacing: 8) {
            Circle()
                .fill(color)
                .frame(width: 8, height: 8)
            Text(text)
                .font(.system(size: 13))
                .foregroundStyle(Color.textMain)
                .lineLimit(2)
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 9)
        .background(color.opacity(0.10))
        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
    }

    private var text: String {
        switch state {
        case "running": return message.isEmpty ? "正在执行…" : message
        case "done": return message.isEmpty ? "执行完成" : message
        case "error": return message.isEmpty ? "执行出错" : message
        default: return message.isEmpty ? "空闲" : message
        }
    }

    private var color: Color {
        switch state {
        case "running": return Color.brand
        case "done": return Color.ok
        case "error": return Color.bad
        default: return Color.textSub
        }
    }
}

// MARK: - 标签

struct Chip: View {
    let text: String
    var selected: Bool = false
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(text)
                .font(.system(size: 13, weight: selected ? .semibold : .regular))
                .foregroundStyle(selected ? Color.white : Color.textMain)
                .padding(.horizontal, 10)
                .padding(.vertical, 7)
                .frame(maxWidth: .infinity)
                .background(selected ? Color.brand : Color.pageBG)
                .clipShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
        }
        .buttonStyle(.plain)
    }
}

// MARK: - 选择行 / 分段控件 / 多行文字

struct SelectRow: View {
    let title: String
    var value: String
    var placeholder: String = "请选择"
    var options: [String]
    var onPick: (String) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.system(size: 14))
                .foregroundStyle(Color.textMain)
            Menu {
                ForEach(options, id: \.self) { opt in
                    Button(opt) { onPick(opt) }
                }
            } label: {
                HStack {
                    Text(value.isEmpty ? placeholder : value)
                        .font(.system(size: 15))
                        .foregroundStyle(value.isEmpty ? Color.textSub : Color.textMain)
                    Spacer(minLength: 4)
                    Image(systemName: "chevron.down")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(Color.textSub)
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 11)
                .background(Color.pageBG)
                .clipShape(RoundedRectangle(cornerRadius: 10))
            }
        }
    }
}

struct SegmentRow: View {
    let title: String
    @Binding var value: String
    var options: [String]

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.system(size: 14))
                .foregroundStyle(Color.textMain)
            HStack(spacing: 0) {
                ForEach(options, id: \.self) { opt in
                    Button {
                        value = opt
                    } label: {
                        Text(opt)
                            .font(.system(size: 15, weight: value == opt ? .semibold : .regular))
                            .foregroundStyle(value == opt ? Color.white : Color.textMain)
                            .frame(maxWidth: .infinity)
                            .frame(height: 38)
                            .background(value == opt ? Color.brand : Color.clear)
                    }
                    .buttonStyle(.plain)
                }
            }
            .background(Color.pageBG)
            .clipShape(RoundedRectangle(cornerRadius: 10))
        }
    }
}

struct TextAreaRow: View {
    let title: String
    @Binding var text: String
    var placeholder: String = ""
    var minHeight: CGFloat = 74

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.system(size: 14))
                .foregroundStyle(Color.textMain)
            ZStack(alignment: .topLeading) {
                if text.isEmpty {
                    Text(placeholder)
                        .font(.system(size: 14))
                        .foregroundStyle(Color.textSub)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 10)
                }
                TextEditor(text: $text)
                    .font(.system(size: 14))
                    .scrollContentBackground(.hidden)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .frame(minHeight: minHeight)
            }
            .background(Color.pageBG)
            .clipShape(RoundedRectangle(cornerRadius: 10))
        }
    }
}
