import SwiftUI

/// The title card shown between levels.
struct LevelCardView: View {
    let card: LevelCard
    @State private var reveal = false

    var body: some View {
        ZStack {
            LinearGradient(colors: [.bTeal, .bTealDeep, .black], startPoint: .top, endPoint: .bottom)
                .ignoresSafeArea()
            VStack(spacing: 14) {
                Text("LEVEL \(card.number)")
                    .font(.system(size: 13, weight: .heavy))
                    .tracking(5)
                    .foregroundStyle(Color.gold)
                    .opacity(reveal ? 1 : 0)
                Text(card.title)
                    .font(.system(size: 44, weight: .bold, design: .serif))
                    .foregroundStyle(.white)
                    .scaleEffect(reveal ? 1 : 0.85)
                    .opacity(reveal ? 1 : 0)
                Rectangle()
                    .fill(LinearGradient(colors: [.clear, .gold, .clear], startPoint: .leading, endPoint: .trailing))
                    .frame(width: reveal ? 180 : 0, height: 1)
                Text(card.subtitle)
                    .font(.system(size: 15, weight: .regular, design: .serif))
                    .italic()
                    .foregroundStyle(.white.opacity(0.7))
                    .multilineTextAlignment(.center)
                    .opacity(reveal ? 1 : 0)
                HStack(spacing: 8) {
                    ForEach(1...4, id: \.self) { i in
                        Capsule()
                            .fill(i <= card.number ? Color.gold : .white.opacity(0.2))
                            .frame(width: i == card.number ? 22 : 8, height: 8)
                    }
                }
                .padding(.top, 10)
                .opacity(reveal ? 1 : 0)
            }
            .padding(30)
        }
        .onAppear {
            withAnimation(.spring(response: 0.7, dampingFraction: 0.8).delay(0.1)) { reveal = true }
        }
    }
}

/// Falling confetti for a win.
struct ConfettiView: View {
    struct Piece {
        let x: Double
        let delay: Double
        let speed: Double
        let spin: Double
        let size: Double
        let color: Color
        let sway: Double
    }

    @State private var start = Date.now
    @State private var pieces: [Piece] = ConfettiView.makePieces()

    static func makePieces() -> [Piece] {
        (0..<120).map { _ in
        Piece(
            x: Double.random(in: 0...1),
            delay: Double.random(in: 0...1.2),
            speed: Double.random(in: 180...360),
            spin: Double.random(in: 2...8),
            size: Double.random(in: 6...11),
            color: [Color.gold, .imsgBlue, .imsgGreen, .imsgRed, .imsgOrange, .white].randomElement() ?? .gold,
            sway: Double.random(in: 10...40)
        )
        }
    }

    var body: some View {
        TimelineView(.animation) { context in
            let t = context.date.timeIntervalSince(start)
            Canvas { gc, size in
                for p in pieces {
                    let life = t - p.delay
                    guard life > 0 else { continue }
                    let y = -20 + life * p.speed
                    guard y < size.height + 20 else { continue }
                    let x = p.x * size.width + sin(life * 2 + p.x * 10) * p.sway
                    var ctx = gc
                    ctx.translateBy(x: x, y: y)
                    ctx.rotate(by: .radians(life * p.spin))
                    let rect = CGRect(x: -p.size / 2, y: -p.size / 4, width: p.size, height: p.size / 2)
                    ctx.opacity = max(0, min(1, 5 - life))
                    ctx.fill(Path(roundedRect: rect, cornerRadius: 1.5), with: .color(p.color))
                }
            }
        }
        .onAppear { start = .now }
    }
}
