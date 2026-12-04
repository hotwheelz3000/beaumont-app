import SwiftUI

extension Color {
    /// "#34c759" or "34c759".
    init(hex: String) {
        let clean = hex.trimmingCharacters(in: CharacterSet(charactersIn: "#"))
        var value: UInt64 = 0
        Scanner(string: clean).scanHexInt64(&value)
        self.init(
            red: Double((value >> 16) & 0xff) / 255,
            green: Double((value >> 8) & 0xff) / 255,
            blue: Double(value & 0xff) / 255
        )
    }

    static let imsgGray = Color(hex: "#e9e9eb")
    static let imsgBlue = Color(hex: "#007aff")
    static let imsgGreen = Color(hex: "#34c759")
    static let imsgOrange = Color(hex: "#ff9500")
    static let imsgRed = Color(hex: "#ff3b30")
    static let label2 = Color(hex: "#8e8e93")
    static let ink = Color(hex: "#1c1c1e")
    static let gold = Color(hex: "#f2c76e")
    static let goldDeep = Color(hex: "#c48e34")
    static let bTeal = Color(hex: "#08343a")
    static let bTealDeep = Color(hex: "#03161e")
}

extension TagTone {
    var color: Color {
        switch self {
        case .good: .imsgGreen
        case .bad: .imsgRed
        case .info: .imsgBlue
        }
    }
}

/// Lays tags out left to right, wrapping to new rows.
struct FlowLayout: Layout {
    var spacing: CGFloat = 4

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let maxWidth = proposal.width ?? .infinity
        var x: CGFloat = 0
        var y: CGFloat = 0
        var rowHeight: CGFloat = 0
        var widest: CGFloat = 0
        for view in subviews {
            let size = view.sizeThatFits(.unspecified)
            if x > 0 && x + size.width > maxWidth {
                y += rowHeight + spacing
                x = 0
                rowHeight = 0
            }
            x += size.width + spacing
            rowHeight = max(rowHeight, size.height)
            widest = max(widest, x - spacing)
        }
        return CGSize(width: proposal.width ?? widest, height: y + rowHeight)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var x = bounds.minX
        var y = bounds.minY
        var rowHeight: CGFloat = 0
        for view in subviews {
            let size = view.sizeThatFits(.unspecified)
            if x > bounds.minX && x + size.width > bounds.maxX {
                y += rowHeight + spacing
                x = bounds.minX
                rowHeight = 0
            }
            view.place(at: CGPoint(x: x, y: y), proposal: ProposedViewSize(size))
            x += size.width + spacing
            rowHeight = max(rowHeight, size.height)
        }
    }
}

/// An iMessage bubble: a continuous rounded rectangle with an optional curled tail.
struct BubbleShape: Shape {
    var incoming: Bool
    var tail: Bool

    func path(in r: CGRect) -> Path {
        let body = Path(roundedRect: r, cornerRadius: min(18, r.height / 2), style: .continuous)
        guard tail else { return body }
        let x = r.minX
        let y = r.maxY
        var t = Path()
        t.move(to: CGPoint(x: x + 2, y: y - 16))
        t.addCurve(to: CGPoint(x: x - 6, y: y),
                   control1: CGPoint(x: x + 2, y: y - 6),
                   control2: CGPoint(x: x - 2, y: y - 1))
        t.addCurve(to: CGPoint(x: x + 16, y: y - 5),
                   control1: CGPoint(x: x + 3, y: y + 1),
                   control2: CGPoint(x: x + 11, y: y - 1))
        t.addLine(to: CGPoint(x: x + 16, y: y - 16))
        t.closeSubpath()
        if !incoming {
            t = t.applying(CGAffineTransform(a: -1, b: 0, c: 0, d: 1, tx: 2 * r.minX + r.width, ty: 0))
        }
        return body.union(t)
    }
}

/// Horizontal shake, driven by a counter that goes up once per shake.
struct ShakeEffect: GeometryEffect {
    var animatableData: CGFloat

    func effectValue(size: CGSize) -> ProjectionTransform {
        let progress = animatableData - animatableData.rounded(.down)
        let dx = sin(progress * .pi * 6) * 9 * (1 - progress)
        return ProjectionTransform(CGAffineTransform(translationX: dx, y: 0))
    }
}

/// Buttons that squish slightly when pressed.
struct PressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .opacity(configuration.isPressed ? 0.85 : 1)
            .animation(.spring(response: 0.25, dampingFraction: 0.7), value: configuration.isPressed)
    }
}

/// A round avatar with a character's initials.
struct Avatar: View {
    let info: CharacterInfo
    var size: CGFloat = 26

    var body: some View {
        Text(info.initials)
            .font(.system(size: size * 0.36, weight: .semibold, design: .rounded))
            .foregroundStyle(.white)
            .frame(width: size, height: size)
            .background(
                Circle().fill(
                    LinearGradient(colors: [Color(hex: info.color).opacity(0.85), Color(hex: info.color)],
                                   startPoint: .top, endPoint: .bottom)
                )
            )
    }
}
