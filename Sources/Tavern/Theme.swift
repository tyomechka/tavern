import SwiftUI

enum TavernTheme {
    // Pure launcher pitch-black surfaces + official launcher yellow (#FCAF17) + signature mission pink (#FF9AD1)
    static let bgRoot = Color(hex: 0x0A0A0B)
    static let bgSidebar = Color.black // Pure #000000 dark sidebar menu rail
    static let bgCard = Color(hex: 0x131316)
    static let bgCardHover = Color(hex: 0x1B1B1F)
    static let bgInput = Color(hex: 0x0C0C0E)
    static let border = Color.white.opacity(0.09)
    static let borderStrong = Color.white.opacity(0.16)

    /// Signature launcher accent yellow (#FCAF17)
    static let accentYellow = Color(hex: 0xFCAF17)
    static let accentYellowHover = Color(hex: 0xFFBE3B)
    static let accentYellowDim = Color(hex: 0xFCAF17).opacity(0.16)

    /// Signature map-blip pink (#FF9AD1)
    static let accentPink = Color(hex: 0xFF9AD1)
    static let vodkaOrange = Color(hex: 0xFF6A00)

    static let textPrimary = Color.white
    static let textSecondary = Color(hex: 0xA8A8B3)
    static let textMuted = Color(hex: 0x70707C)

    static let success = Color(hex: 0x2FD673)
    static let warning = Color(hex: 0xFCAF17)
    static let danger = Color(hex: 0xFF4D4F)
}

extension Color {
    init(hex: UInt32, alpha: Double = 1.0) {
        let r = Double((hex >> 16) & 0xFF) / 255.0
        let g = Double((hex >> 8) & 0xFF) / 255.0
        let b = Double(hex & 0xFF) / 255.0
        self.init(.sRGB, red: r, green: g, blue: b, opacity: alpha)
    }
}

struct TavernCard<Content: View>: View {
    let title: String?
    let subtitle: String?
    let trailing: AnyView?
    @ViewBuilder let content: () -> Content

    init(
        title: String? = nil,
        subtitle: String? = nil,
        trailing: AnyView? = nil,
        @ViewBuilder content: @escaping () -> Content
    ) {
        self.title = title
        self.subtitle = subtitle
        self.trailing = trailing
        self.content = content
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            if title != nil || trailing != nil {
                HStack(alignment: .firstTextBaseline) {
                    VStack(alignment: .leading, spacing: 3) {
                        if let title {
                            Text(title)
                                .font(.system(size: 14, weight: .semibold))
                                .foregroundStyle(TavernTheme.textPrimary)
                        }
                        if let subtitle {
                            Text(subtitle)
                                .font(.system(size: 12))
                                .foregroundStyle(TavernTheme.textSecondary)
                        }
                    }
                    Spacer()
                    if let trailing {
                        trailing
                    }
                }
            }
            content()
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(TavernTheme.bgCard)
        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .stroke(TavernTheme.border, lineWidth: 1)
        )
    }
}

struct TavernPrimaryButtonStyle: ButtonStyle {
    var large: Bool = false
    var isDestructive: Bool = false

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: large ? 16 : 13, weight: .heavy))
            .tracking(large ? 1.4 : 0.4)
            .foregroundStyle(isDestructive ? Color.white : Color.black)
            .padding(.horizontal, large ? 32 : 16)
            .padding(.vertical, large ? 14 : 8)
            .background(
                RoundedRectangle(cornerRadius: large ? 6 : 6, style: .continuous)
                    .fill(
                        isDestructive
                        ? TavernTheme.danger.opacity(configuration.isPressed ? 0.8 : 1.0)
                        : (configuration.isPressed ? TavernTheme.accentYellow.opacity(0.84) : TavernTheme.accentYellow)
                    )
            )
            .shadow(color: large ? Color.black.opacity(0.45) : .clear, radius: 12, y: 5)
            .scaleEffect(configuration.isPressed ? 0.985 : 1.0)
            .animation(.easeOut(duration: 0.1), value: configuration.isPressed)
    }
}

struct TavernSecondaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 12.5, weight: .medium))
            .foregroundStyle(TavernTheme.textPrimary)
            .padding(.horizontal, 13)
            .padding(.vertical, 7)
            .background(
                RoundedRectangle(cornerRadius: 6, style: .continuous)
                    .fill(configuration.isPressed ? TavernTheme.bgCardHover : Color.white.opacity(0.08))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 6, style: .continuous)
                    .stroke(TavernTheme.borderStrong, lineWidth: 1)
            )
    }
}

struct StatusPill: View {
    let text: String
    let color: Color
    var icon: String? = nil

    var body: some View {
        HStack(spacing: 5) {
            if let icon {
                Image(systemName: icon)
                    .font(.system(size: 10, weight: .semibold))
            } else {
                Circle()
                    .fill(color)
                    .frame(width: 6, height: 6)
            }
            Text(text)
                .font(.system(size: 11, weight: .semibold))
        }
        .foregroundStyle(color)
        .padding(.horizontal, 9)
        .padding(.vertical, 4)
        .background(Color.black.opacity(0.55))
        .clipShape(Capsule())
        .overlay(Capsule().stroke(color.opacity(0.45), lineWidth: 1))
    }
}

struct SettingToggleRow: View {
    let title: String
    let description: String
    let badge: String?
    @Binding var isOn: Bool

    init(_ title: String, description: String, badge: String? = nil, isOn: Binding<Bool>) {
        self.title = title
        self.description = description
        self.badge = badge
        self._isOn = isOn
    }

    var body: some View {
        HStack(alignment: .center, spacing: 14) {
            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 6) {
                    Text(title)
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(TavernTheme.textPrimary)
                    if let badge {
                        Text(badge)
                            .font(.system(size: 10, weight: .semibold, design: .monospaced))
                            .foregroundStyle(TavernTheme.accentYellow)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(TavernTheme.accentYellowDim)
                            .clipShape(RoundedRectangle(cornerRadius: 4, style: .continuous))
                    }
                }
                Text(description)
                    .font(.system(size: 11.5))
                    .foregroundStyle(TavernTheme.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer()
            Toggle("", isOn: $isOn)
                .labelsHidden()
                .toggleStyle(.switch)
                .tint(TavernTheme.accentYellow)
        }
        .padding(.vertical, 4)
    }
}
