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
    static let textMain = Color(hex: 0x111827)
    static let textSub = Color(hex: 0x6B7280)
    static let textHint = Color(hex: 0x9CA3AF)
    static let textLabel = Color(hex: 0x374151)
    static let cardLine = Color(hex: 0xE5E7EB)
    static let inputBG = Color(hex: 0xFAFAFB)
    static let brand = Color(hex: 0x2F6BFF)
    static let brandSoft = Color(hex: 0xEEF3FF)
    static let brandDeep = Color(hex: 0x1E4FD6)
    static let ok = Color(hex: 0x059669)
    static let okText = Color(hex: 0x047857)
    static let okBg = Color(hex: 0xE8F5EE)
    static let warn = Color(hex: 0xF59E0B)
    static let warnText = Color(hex: 0x92400E)
    static let warnBg = Color(hex: 0xFEF3C7)
    static let barBg = Color(hex: 0xFFF7E6)
    static let bad = Color(hex: 0xE74C3C)
    static let danger = Color(hex: 0xE5484D)
}

// MARK: - 卡片

struct Card<Content: View>: View {
    private let title: String?
    private let accent: Color
    @ViewBuilder private let content: () -> Content

    init(title: String? = nil, accent: Color = .brand, @ViewBuilder content: @escaping () -> Content) {
        self.title = title
        self.accent = accent
        self.content = content
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            if let title {
                HStack(spacing: 6) {
                    Circle()
                        .fill(accent)
                        .frame(width: 7, height: 7)
                    Text(title)
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(accent)
                }
            }
            content()
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.cardBG)
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        .shadow(color: Color(hex: 0x101828).opacity(0.06), radius: 1, x: 0, y: 1)
    }
}

// MARK: - 输入行

struct FieldRow: View {
    let title: String
    @Binding var text: String
    var placeholder: String = ""
    var keyboard: UIKeyboardType = .default
    var limit: Int = 0

    private var labelWidth: CGFloat {
        min(120, 60 + CGFloat(max(0, title.count - 4)) * 13)
    }

    var body: some View {
        HStack(spacing: 8) {
            Text(title)
                .font(.system(size: 13))
                .foregroundStyle(Color.textLabel)
                .lineLimit(1)
                .minimumScaleFactor(0.75)
                .frame(width: labelWidth, alignment: .trailing)

            LimitedTextField(text: $text, placeholder: placeholder,
                             keyboard: keyboard, limit: limit)
                .padding(.horizontal, 10)
                .frame(height: 38)
                .background(Color.inputBG)
                .clipShape(RoundedRectangle(cornerRadius: 9))
                .overlay(
                    RoundedRectangle(cornerRadius: 9).stroke(Color.cardLine, lineWidth: 1)
                )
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
            HStack(spacing: 5) {
                if let systemImage {
                    Image(systemName: systemImage)
                        .font(.system(size: 13, weight: .semibold))
                }
                Text(title)
            }
            .font(.system(size: 14, weight: .semibold))
            .foregroundStyle(fgColor)
            .frame(maxWidth: .infinity)
            .frame(height: 46)
            .background(bgColor)
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            .opacity(enabled ? 1 : 0.5)
        }
        .buttonStyle(.plain)
        .disabled(!enabled)
    }

    private var bgColor: Color {
        switch style {
        case .primary: return Color.brand
        case .secondary: return Color.brandSoft
        case .ghost: return Color(hex: 0xF3F4F6)
        }
    }

    private var fgColor: Color {
        switch style {
        case .primary: return .white
        case .secondary: return Color.brand
        case .ghost: return Color.textMain
        }
    }
}

// MARK: - 收起键盘

@MainActor
func hideKeyboard() {
    UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder),
                                    to: nil, from: nil, for: nil)
}

// MARK: - 状态条

struct StatusBanner: View {
    let state: String
    let message: String

    var body: some View {
        HStack(spacing: 8) {
            Text(text)
                .font(.system(size: 12))
                .foregroundStyle(fg)
                .lineLimit(2)
            Spacer(minLength: 0)
            if state == "idle" {
                Text("连接")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(Color.brand)
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(bg)
        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
    }

    private var fg: Color {
        switch state {
        case "running": return Color.brandDeep
        case "done": return Color.okText
        case "error": return Color.bad
        default: return Color.warnText
        }
    }

    private var bg: Color {
        switch state {
        case "running": return Color.brandSoft
        case "done": return Color.okBg
        case "error": return Color(hex: 0xFDECEA)
        default: return Color.barBg
        }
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

// MARK: - 日期（yyyy-MM-dd 紧凑样式）

struct DateField: View {
    @Binding var date: Date
    var height: CGFloat = 38
    @State private var showPicker = false

    private static let fmt: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "yyyy-MM-dd"
        f.locale = Locale(identifier: "en_US_POSIX")
        return f
    }()

    var body: some View {
        Button { showPicker = true } label: {
            Text(Self.fmt.string(from: date))
                .font(.system(size: 14))
                .foregroundStyle(Color.textMain)
                .frame(maxWidth: .infinity)
                .frame(height: height)
                .background(Color.inputBG)
                .clipShape(RoundedRectangle(cornerRadius: 9))
                .overlay(
                    RoundedRectangle(cornerRadius: 9).stroke(Color.cardLine, lineWidth: 1)
                )
        }
        .buttonStyle(.plain)
        .sheet(isPresented: $showPicker) {
            NavigationStack {
                DatePicker("", selection: $date, displayedComponents: .date)
                    .datePickerStyle(.graphical)
                    .labelsHidden()
                    .padding(.horizontal, 12)
                    .navigationTitle("选日期")
                    .navigationBarTitleDisplayMode(.inline)
                    .toolbar {
                        ToolbarItem(placement: .topBarTrailing) {
                            Button("完成") { showPicker = false }
                                .font(.system(size: 15, weight: .semibold))
                        }
                    }
            }
            .presentationDetents([.medium])
        }
    }
}

// MARK: - 竖排字段（标签在上，输入框在下，用于两/三列排版）

struct FieldV: View {
    let title: String
    @Binding var text: String
    var placeholder: String = ""
    var keyboard: UIKeyboardType = .default
    var limit: Int = 0

    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(title)
                .font(.system(size: 12))
                .foregroundStyle(Color.textSub)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
            LimitedTextField(text: $text, placeholder: placeholder,
                             keyboard: keyboard, limit: limit)
                .padding(.horizontal, 10)
                .frame(height: 38)
                .background(Color.inputBG)
                .clipShape(RoundedRectangle(cornerRadius: 9))
                .overlay(
                    RoundedRectangle(cornerRadius: 9).stroke(Color.cardLine, lineWidth: 1)
                )
        }
    }
}

// MARK: - 日期 + 时间（竖排，两列）

struct DateClockV: View {
    let title: String
    @Binding var date: Date
    @Binding var clock: String

    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(title)
                .font(.system(size: 12))
                .foregroundStyle(Color.textSub)
            HStack(spacing: 8) {
                DateField(date: $date)
                ClockField(clock: $clock)
                    .frame(width: 84)
            }
        }
    }
}

// MARK: - 紧凑下拉（横排用）

struct MiniMenu: View {
    let value: String
    let options: [String]
    var width: CGFloat? = 64
    let action: (String) -> Void

    var body: some View {
        Menu {
            ForEach(options, id: \.self) { o in
                Button(o) { action(o) }
            }
        } label: {
            HStack(spacing: 4) {
                Text(value)
                    .font(.system(size: 14))
                    .foregroundStyle(Color.textMain)
                    .lineLimit(1)
                    .minimumScaleFactor(0.85)
                Spacer(minLength: 0)
                Image(systemName: "chevron.down")
                    .font(.system(size: 9, weight: .semibold))
                    .foregroundStyle(Color.textSub)
            }
            .padding(.horizontal, 9)
            .frame(maxWidth: .infinity)
            .frame(height: 38)
            .frame(width: width)
            .background(Color.inputBG)
            .clipShape(RoundedRectangle(cornerRadius: 9))
            .overlay(RoundedRectangle(cornerRadius: 9).stroke(Color.cardLine, lineWidth: 1))
        }
    }
}

// MARK: - 车次 = 种类下拉 + 号（横排）

struct TrainRow: View {
    let type: Binding<String>
    let number: Binding<String>
    var options: [String] = ["无", "C", "D", "0D", "DJ"]
    var placeholder: String = "车次号，如 96"
    var limit: Int = 6

    var body: some View {
        HStack(spacing: 8) {
            Text("车次")
                .font(.system(size: 13))
                .foregroundStyle(Color.textLabel)
                .frame(width: 62, alignment: .trailing)

            MiniMenu(value: type.wrappedValue, options: options, width: 60) { type.wrappedValue = $0 }

            LimitedTextField(text: number, placeholder: placeholder,
                        keyboard: .numbersAndPunctuation, limit: limit)
                .padding(.horizontal, 10)
                .frame(height: 38)
                .background(Color.inputBG)
                .clipShape(RoundedRectangle(cornerRadius: 9))
                .overlay(RoundedRectangle(cornerRadius: 9).stroke(Color.cardLine, lineWidth: 1))
        }
    }
}

// MARK: - 线别 + 区间（横排）

struct LineRow: View {
    let line: Binding<String>
    let lines: [String]
    let a: Binding<String>
    let b: Binding<String>

    var body: some View {
        HStack(spacing: 8) {
            Text("线别")
                .font(.system(size: 13))
                .foregroundStyle(Color.textLabel)
                .frame(width: 62, alignment: .trailing)

            MiniMenu(value: line.wrappedValue, options: lines, width: 92) { line.wrappedValue = $0 }

            smallField(a, "起点")
            smallField(b, "终点")
        }
    }

    private func smallField(_ text: Binding<String>, _ ph: String) -> some View {
        LimitedTextField(text: text, placeholder: ph, limit: 6)
            .padding(.horizontal, 8)
            .frame(maxWidth: .infinity)
            .frame(height: 38)
            .background(Color.inputBG)
            .clipShape(RoundedRectangle(cornerRadius: 9))
            .overlay(RoundedRectangle(cornerRadius: 9).stroke(Color.cardLine, lineWidth: 1))
    }
}

// MARK: - 竖排下拉（标签在上）

struct SegmentV: View {
    let title: String
    let value: Binding<String>
    let options: [String]

    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(title)
                .font(.system(size: 12))
                .foregroundStyle(Color.textSub)
                .lineLimit(1)
            MiniMenu(value: value.wrappedValue, options: options, width: nil) { value.wrappedValue = $0 }
        }
    }
}

// MARK: - 受字数上限约束的输入框（兼容中文输入法组字）

struct LimitedTextField: UIViewRepresentable {
    @Binding var text: String
    var placeholder: String = ""
    var keyboard: UIKeyboardType = .default
    /// 0 表示不限
    var limit: Int = 0

    func makeUIView(context: Context) -> UITextField {
        let tf = UITextField()
        tf.delegate = context.coordinator
        tf.font = .systemFont(ofSize: 14)
        tf.textColor = UIColor(Color.textMain)
        tf.keyboardType = keyboard
        tf.autocorrectionType = .no
        tf.autocapitalizationType = .none
        tf.borderStyle = .none
        tf.backgroundColor = .clear
        tf.setContentHuggingPriority(.defaultLow, for: .horizontal)
        tf.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        tf.addTarget(context.coordinator, action: #selector(Coordinator.editingChanged(_:)), for: .editingChanged)
        context.coordinator.applyPlaceholder(tf, placeholder)
        return tf
    }

    func updateUIView(_ uiView: UITextField, context: Context) {
        if uiView.text != text { uiView.text = text }
        context.coordinator.applyPlaceholder(uiView, placeholder)
    }

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    final class Coordinator: NSObject, UITextFieldDelegate {
        var parent: LimitedTextField
        init(_ parent: LimitedTextField) { self.parent = parent }

        func applyPlaceholder(_ tf: UITextField, _ text: String) {
            tf.attributedPlaceholder = NSAttributedString(
                string: text,
                attributes: [.foregroundColor: UIColor(Color.textHint),
                             .font: UIFont.systemFont(ofSize: 14)]
            )
        }

        @objc func editingChanged(_ tf: UITextField) {
            // 拼音组字过程中不要碰 text，否则输入法会被打断
            if tf.markedTextRange != nil { return }
            var value = tf.text ?? ""
            if parent.limit > 0, value.count > parent.limit {
                value = String(value.prefix(parent.limit))
                tf.text = value
            }
            if parent.text != value { parent.text = value }
        }

        func textField(_ textField: UITextField,
                       shouldChangeCharactersIn range: NSRange,
                       replacementString string: String) -> Bool {
            // 正在用输入法组字时一律放行
            if textField.markedTextRange != nil { return true }
            guard parent.limit > 0, let current = textField.text,
                  let r = Range(range, in: current) else { return true }
            let next = current.replacingCharacters(in: r, with: string)
            return next.count <= parent.limit
        }

        func textFieldDidEndEditing(_ textField: UITextField) {
            if parent.text != (textField.text ?? "") { parent.text = textField.text ?? "" }
        }
    }
}
