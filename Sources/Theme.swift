import SwiftUI

enum Palette {
    static let ink = Color(hex: 0x0B0A0B)
    static let ink2 = Color(hex: 0x151113)
    static let soft = Color(hex: 0x1D191A)
    static let soft2 = Color(hex: 0x261F21)
    static let bone = Color(hex: 0xEDE6DA)
    static let muted = Color(hex: 0xB7ADA2)
    static let red = Color(hex: 0xC3182A)
    static let redDeep = Color(hex: 0x8E0F1D)
    static let gold = Color(hex: 0xF2C14E)
    static let green = Color(hex: 0x3DDC97)
    static let blue = Color(hex: 0x5AA9FF)
    static let line = Color.white.opacity(0.09)
}

extension Color {
    init(hex: UInt32, alpha: Double = 1) {
        self.init(
            .sRGB,
            red: Double((hex >> 16) & 0xFF) / 255.0,
            green: Double((hex >> 8) & 0xFF) / 255.0,
            blue: Double(hex & 0xFF) / 255.0,
            opacity: alpha
        )
    }
}

struct AppBackground: View {
    var body: some View {
        ZStack {
            LinearGradient(colors: [Palette.ink, Palette.ink2, Color(hex: 0x1A0B0D)], startPoint: .top, endPoint: .bottom)
            Circle()
                .fill(Palette.red.opacity(0.28))
                .frame(width: 320, height: 320)
                .blur(radius: 110)
                .offset(x: 140, y: -280)
            Circle()
                .fill(Color(hex: 0x5A0A12).opacity(0.4))
                .frame(width: 300, height: 300)
                .blur(radius: 120)
                .offset(x: -150, y: 320)
        }
        .ignoresSafeArea()
    }
}

struct Card<Content: View>: View {
    var padding: CGFloat = 16
    var border: Color = Palette.line
    @ViewBuilder var content: () -> Content

    var body: some View {
        content()
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .fill(LinearGradient(colors: [Palette.soft.opacity(0.96), Palette.ink2.opacity(0.96)], startPoint: .topLeading, endPoint: .bottomTrailing))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .stroke(border, lineWidth: 1)
            )
    }
}

struct BigButton: View {
    let title: String
    var subtitle: String? = nil
    var systemImage: String? = nil
    var style: Style = .primary
    var disabled: Bool = false
    let action: () -> Void

    enum Style { case primary, bone, dark, redOutline, gold }

    var body: some View {
        Button(action: action) {
            HStack(spacing: 10) {
                if let systemImage {
                    Image(systemName: systemImage)
                        .font(.system(size: 17, weight: .heavy))
                }
                VStack(alignment: .leading, spacing: 1) {
                    Text(title)
                        .font(.system(size: 17, weight: .heavy, design: .rounded))
                    if let subtitle {
                        Text(subtitle)
                            .font(.system(size: 12, weight: .semibold))
                            .opacity(0.82)
                    }
                }
                Spacer(minLength: 0)
                Image(systemName: "chevron.left")
                    .font(.system(size: 13, weight: .heavy))
                    .opacity(0.75)
            }
            .foregroundColor(foreground)
            .padding(.horizontal, 16)
            .padding(.vertical, 13)
            .frame(maxWidth: .infinity)
            .background(background, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .stroke(borderColor, lineWidth: style == .dark ? 1.5 : 0)
            )
            .opacity(disabled ? 0.45 : 1)
        }
        .buttonStyle(.plain)
        .disabled(disabled)
    }

    private var foreground: Color {
        switch style {
        case .primary, .redOutline: return Palette.bone
        case .bone: return Palette.ink
        case .dark: return Palette.bone
        case .gold: return Palette.ink
        }
    }

    private var background: AnyShapeStyle {
        switch style {
        case .primary: return AnyShapeStyle(LinearGradient(colors: [Palette.red, Palette.redDeep], startPoint: .topLeading, endPoint: .bottomTrailing))
        case .bone: return AnyShapeStyle(Palette.bone)
        case .dark: return AnyShapeStyle(Palette.soft)
        case .redOutline: return AnyShapeStyle(Palette.soft)
        case .gold: return AnyShapeStyle(LinearGradient(colors: [Palette.gold, Color(hex: 0xD9A63A)], startPoint: .topLeading, endPoint: .bottomTrailing))
        }
    }

    private var borderColor: Color {
        switch style {
        case .redOutline: return Palette.red.opacity(0.6)
        case .dark: return Palette.line
        default: return .clear
        }
    }
}

struct Tag: View {
    let text: String
    var color: Color = Palette.red

    var body: some View {
        Text(text)
            .font(.system(size: 11.5, weight: .heavy, design: .rounded))
            .foregroundColor(Palette.bone)
            .padding(.horizontal, 9)
            .padding(.vertical, 4)
            .background(color.opacity(0.22), in: Capsule())
            .overlay(Capsule().stroke(color.opacity(0.55), lineWidth: 1))
    }
}

struct SectionTitle: View {
    let title: String
    var subtitle: String? = nil
    var icon: String? = nil

    var body: some View {
        HStack(alignment: .top, spacing: 9) {
            if let icon {
                Image(systemName: icon)
                    .font(.system(size: 15, weight: .heavy))
                    .foregroundColor(Palette.red)
                    .frame(width: 30, height: 30)
                    .background(Palette.red.opacity(0.16), in: RoundedRectangle(cornerRadius: 9, style: .continuous))
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(size: 17, weight: .heavy, design: .rounded))
                    .foregroundColor(Palette.bone)
                if let subtitle {
                    Text(subtitle)
                        .font(.system(size: 12.5, weight: .semibold))
                        .foregroundColor(Palette.muted)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            Spacer(minLength: 0)
        }
    }
}

struct FlowLayout: Layout {
    var spacing: CGFloat = 8

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let width = proposal.width ?? 300
        var x: CGFloat = 0
        var y: CGFloat = 0
        var rowHeight: CGFloat = 0
        var maxX: CGFloat = 0
        for view in subviews {
            let size = view.sizeThatFits(.unspecified)
            if x + size.width > width && x > 0 {
                x = 0
                y += rowHeight + spacing
                rowHeight = 0
            }
            x += size.width + spacing
            rowHeight = max(rowHeight, size.height)
            maxX = max(maxX, x)
        }
        return CGSize(width: width, height: y + rowHeight)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var x = bounds.minX
        var y = bounds.minY
        var rowHeight: CGFloat = 0
        for view in subviews {
            let size = view.sizeThatFits(.unspecified)
            if x + size.width > bounds.maxX && x > bounds.minX {
                x = bounds.minX
                y += rowHeight + spacing
                rowHeight = 0
            }
            view.place(at: CGPoint(x: x, y: y), proposal: ProposedViewSize(size))
            x += size.width + spacing
            rowHeight = max(rowHeight, size.height)
        }
    }
}
