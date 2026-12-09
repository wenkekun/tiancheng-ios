import UIKit
import SwiftUI

extension Color {
    init(hex: UInt32) {
        self.init(
            .sRGB,
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255,
            opacity: 1
        )
    }

    static let brand = Color(hex: 0x2F6FED)
    static let brandDeep = Color(hex: 0x1E4FD6)
    static let pageBG = Color(hex: 0xEEF2F7)
    static let cardLine = Color(hex: 0xE3E9F2)
    static let textMain = Color(hex: 0x1B2430)
    static let textSub = Color(hex: 0x6E7A8A)
}

struct Card<Content: View>: View {
    var title: String? = nil
    @ViewBuilder var content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if let title {
                Text(title)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(Color.textSub)
            }
            content
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(Color.white)
                .shadow(color: Color.black.opacity(0.05), radius: 10, x: 0, y: 4)
        )
    }
}

struct FieldRow: View {
    let title: String
    @Binding var text: String
    var placeholder: String = ""
    var keyboard: UIKeyboardType = .default
    var limit: Int? = nil
    var hint: String? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 8) {
                Text(title)
                    .font(.system(size: 14))
                    .foregroundStyle(Color.textMain)
                Spacer(minLength: 8)
                TextField(placeholder, text: $text)
                    .multilineTextAlignment(.trailing)
                    .keyboardType(keyboard)
                    .font(.system(size: 15))
                    .onChange(of: text) { newValue in
                        if let limit, newValue.count > limit {
                            text = String(newValue.prefix(limit))
                        }
                    }
            }
            if let hint {
                Text(hint).font(.system(size: 11)).foregroundStyle(Color.textSub)
            }
            Divider().overlay(Color.cardLine)
        }
    }
}

struct DateTimeRow: View {
    let title: String
    @Binding var date: Date
    @Binding var clock: Date
    var lockDate: Bool = false

    var body: some View {
        HStack(spacing: 8) {
            Text(title).font(.system(size: 14)).foregroundStyle(Color.textMain)
            Spacer(minLength: 8)
            if !lockDate {
                DatePicker("", selection: $date, displayedComponents: [.date])
                    .labelsHidden()
                    .environment(\.locale, Locale(identifier: "zh_CN"))
            }
            DatePicker("", selection: $clock, displayedComponents: [.hourAndMinute])
                .labelsHidden()
                .environment(\.locale, Locale(identifier: "zh_CN"))
        }
        .padding(.vertical, 2)
        Divider().overlay(Color.cardLine)
    }
}

struct BigButton: View {
    let title: String
    var systemImage: String? = nil
    var style: Style = .primary
    var enabled: Bool = true
    let action: () -> Void

    enum Style { case primary, secondary, ghost }

    var body: some View {
        Button(action: action) {
            HStack(spacing: 6) {
                if let systemImage { Image(systemName: systemImage) }
                Text(title)
            }
            .font(.system(size: 16, weight: .semibold))
            .frame(maxWidth: .infinity)
            .padding(.vertical, 13)
            .background(background)
            .foregroundStyle(foreground)
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .stroke(style == .secondary ? Color.cardLine : Color.clear, lineWidth: 1)
            )
            .opacity(enabled ? 1 : 0.45)
        }
        .disabled(!enabled)
    }

    private var background: Color {
        switch style {
        case .primary: return .brand
        case .secondary: return .white
        case .ghost: return Color.brand.opacity(0.08)
        }
    }

    private var foreground: Color {
        switch style {
        case .primary: return .white
        case .secondary, .ghost: return .brandDeep
        }
    }
}

struct StatusBanner: View {
    let state: String
    let message: String

    var body: some View {
        if message.isEmpty { EmptyView() } else {
            HStack(alignment: .top, spacing: 8) {
                Circle()
                    .fill(color)
                    .frame(width: 8, height: 8)
                    .padding(.top, 6)
                Text(message)
                    .font(.system(size: 13))
                    .foregroundStyle(Color.textMain)
                    .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 0)
            }
            .padding(12)
            .background(color.opacity(0.08))
            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
        }
    }

    private var color: Color {
        switch state {
        case "error": return .red
        case "done": return .green
        case "running": return .orange
        default: return .brand
        }
    }
}

struct Chip: View {
    let text: String
    let selected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(text)
                .font(.system(size: 13))
                .padding(.horizontal, 12)
                .padding(.vertical, 7)
                .background(selected ? Color.brand : Color.white)
                .foregroundStyle(selected ? Color.white : Color.textMain)
                .overlay(
                    RoundedRectangle(cornerRadius: 9, style: .continuous)
                        .stroke(selected ? Color.brand : Color.cardLine, lineWidth: 1)
                )
                .clipShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
        }
        .buttonStyle(.plain)
    }
}
