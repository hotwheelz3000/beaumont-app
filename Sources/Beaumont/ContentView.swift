import SwiftUI

struct ContentView: View {
    @State private var engine = GameEngine()

    var body: some View {
        GeometryReader { geo in
            VStack(spacing: 0) {
                HeaderView()
                StatsBar(engine: engine)
                ChatView(engine: engine)
                TrayView(engine: engine, maxHeight: geo.size.height * 0.44)
            }
            .modifier(ShakeEffect(animatableData: CGFloat(engine.shakeCount)))
            .animation(.linear(duration: 0.45), value: engine.shakeCount)
        }
        .background(Color.white)
        .overlay {
            if engine.lostFade {
                RadialGradient(colors: [.clear, Color.imsgRed.opacity(0.35)], center: .center, startRadius: 120, endRadius: 600)
                    .ignoresSafeArea()
                    .allowsHitTesting(false)
                    .transition(.opacity)
            }
        }
        .overlay {
            if engine.confetti {
                ConfettiView().ignoresSafeArea().allowsHitTesting(false)
            }
        }
        .overlay {
            if let card = engine.levelCard {
                LevelCardView(card: card)
                    .transition(.opacity.combined(with: .scale(scale: 1.06)))
            }
        }
        .animation(.easeInOut(duration: 0.5), value: engine.levelCard)
        .animation(.easeInOut(duration: 0.8), value: engine.lostFade)
        .preferredColorScheme(.light)
        .task { await engine.play() }
    }
}

// MARK: Header

struct HeaderView: View {
    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: "chevron.left")
                .font(.system(size: 19, weight: .semibold))
                .foregroundStyle(Color.imsgBlue)
                .frame(width: 44, alignment: .leading)
            Spacer(minLength: 0)
            VStack(spacing: 3) {
                ZStack(alignment: .bottomTrailing) {
                    Text("BHG")
                        .font(.system(size: 13, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                        .frame(width: 40, height: 40)
                        .background(Circle().fill(LinearGradient(colors: [.imsgGreen, .imsgBlue], startPoint: .topLeading, endPoint: .bottomTrailing)))
                        .shadow(color: .imsgBlue.opacity(0.25), radius: 4, y: 2)
                    Circle().fill(Color.imsgGreen)
                        .frame(width: 11, height: 11)
                        .overlay(Circle().stroke(.white, lineWidth: 2))
                }
                HStack(spacing: 2) {
                    Text("Beaumont Housekeeping GC")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(.black)
                    Image(systemName: "chevron.right")
                        .font(.system(size: 8, weight: .bold))
                        .foregroundStyle(Color.label2)
                }
                Text("12 members · iMessage")
                    .font(.system(size: 10))
                    .foregroundStyle(Color.label2)
            }
            Spacer(minLength: 0)
            HStack(spacing: 16) {
                Image(systemName: "video")
                Image(systemName: "phone")
            }
            .font(.system(size: 17))
            .foregroundStyle(Color.imsgBlue)
            .frame(width: 44, alignment: .trailing)
        }
        .padding(.horizontal, 14)
        .padding(.top, 4)
        .padding(.bottom, 8)
        .background(.ultraThinMaterial)
        .overlay(alignment: .bottom) { Divider() }
    }
}

// MARK: Stats

struct StatsBar: View {
    let engine: GameEngine

    var body: some View {
        let s = engine.s
        let active = engine.active
        let d = engine.data.difficulty(s.diff)
        VStack(spacing: 5) {
            HStack(spacing: 8) {
                Text(active ? levelName(s.level) : "Beaumont GC")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(.white)
                    .contentTransition(.opacity)
                if active {
                    Text(d.label.uppercased())
                        .font(.system(size: 9, weight: .heavy))
                        .tracking(0.6)
                        .foregroundStyle(.white)
                        .padding(.horizontal, 7)
                        .padding(.vertical, 2)
                        .background(Capsule().fill(Color(hex: d.color)))
                }
                Spacer()
                HStack(spacing: 5) {
                    ForEach(1...4, id: \.self) { i in
                        Capsule()
                            .fill(i == s.level && active ? Color.imsgGreen : i < s.level && active ? Color.white.opacity(0.5) : Color.white.opacity(0.18))
                            .frame(width: i == s.level && active ? 16 : 6, height: 6)
                    }
                }
                .animation(.spring(response: 0.4, dampingFraction: 0.7), value: s.level)
            }
            HStack(spacing: 5) {
                StatPill(label: "Budget", value: s.money, text: formatMoney(s.money), higherIsBetter: true, active: active,
                         color: s.money > 15000 ? .imsgGreen : s.money > 5000 ? .imsgOrange : .imsgRed)
                StatPill(label: "Rep", value: s.rep, text: "\(s.rep)", higherIsBetter: true, active: active,
                         color: s.rep > 60 ? .imsgGreen : s.rep > 30 ? .imsgOrange : .imsgRed)
                StatPill(label: "Chaos", value: s.chaos, text: "\(s.chaos)", higherIsBetter: false, active: active,
                         color: s.chaos < 15 ? .imsgGreen : s.chaos < 25 ? .imsgOrange : .imsgRed)
                StatPill(label: "Staff", value: 12, text: "12", higherIsBetter: true, active: true, color: .white)
            }
            ChaosMeter(chaos: active ? s.chaos : 0)
            HStack(spacing: 5) {
                Text("CAFE")
                    .font(.system(size: 9, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.4))
                Text(active && s.cafeOpen ? formatMoney(s.cafeIncome) + "/turn" : "Closed")
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.75))
                    .contentTransition(.numericText())
                Spacer()
                if active && s.cafeOpen {
                    ForEach(s.cafeShifts, id: \.self) { i in
                        if engine.data.shifts.indices.contains(i) {
                            Chip(text: engine.data.shifts[i].label)
                        }
                    }
                }
                if active && s.deliveryOn { Chip(text: "📦 Delivery") }
            }
            HStack(spacing: 5) {
                FloorPill(label: "Lobby", value: active ? s.lobby : nil)
                FloorPill(label: "Floor 1", value: active ? s.f1 : nil)
                FloorPill(label: "Floor 2", value: active ? s.f2 : nil)
                FloorPill(label: "Floor 3", value: active ? s.f3 : nil)
            }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 7)
        .background(
            LinearGradient(colors: [Color(hex: "#232326"), Color(hex: "#141416")], startPoint: .top, endPoint: .bottom)
        )
        .animation(.snappy, value: s)
    }
}

private struct Chip: View {
    let text: String
    var body: some View {
        Text(text)
            .font(.system(size: 9, weight: .medium))
            .foregroundStyle(.white.opacity(0.75))
            .padding(.horizontal, 6)
            .padding(.vertical, 2)
            .background(Capsule().fill(.white.opacity(0.12)))
    }
}

/// A stat that rolls when it changes and flashes red when it moves the wrong way.
private struct StatPill: View {
    let label: String
    let value: Int
    let text: String
    let higherIsBetter: Bool
    let active: Bool
    let color: Color
    @State private var flash = false

    var body: some View {
        VStack(spacing: 1) {
            Text(label.uppercased())
                .font(.system(size: 8, weight: .semibold))
                .tracking(0.4)
                .foregroundStyle(.white.opacity(0.45))
            Text(active ? text : "—")
                .font(.system(size: 14, weight: .bold, design: .rounded))
                .monospacedDigit()
                .foregroundStyle(active ? color : .white)
                .contentTransition(.numericText(value: Double(value)))
                .lineLimit(1)
                .minimumScaleFactor(0.6)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 4)
        .background(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .fill(flash ? Color.imsgRed.opacity(0.45) : Color.white.opacity(0.08))
        )
        .scaleEffect(flash ? 1.06 : 1)
        .onChange(of: value) { old, new in
            guard active, old != new else { return }
            let worse = higherIsBetter ? new < old : new > old
            guard worse else { return }
            withAnimation(.easeOut(duration: 0.15)) { flash = true }
            Task {
                try? await Task.sleep(for: .milliseconds(450))
                withAnimation(.easeIn(duration: 0.4)) { flash = false }
            }
        }
    }
}

/// Chaos out of 40 (the losing line), green to red, glowing when high.
private struct ChaosMeter: View {
    let chaos: Int
    @State private var pulse = false

    var body: some View {
        GeometryReader { geo in
            let fraction = min(1, Double(chaos) / 40)
            ZStack(alignment: .leading) {
                Capsule().fill(.white.opacity(0.08))
                Capsule()
                    .fill(LinearGradient(colors: [.imsgGreen, .imsgOrange, .imsgRed], startPoint: .leading, endPoint: .trailing))
                    .frame(width: max(4, geo.size.width * fraction))
                    .shadow(color: chaos >= 25 ? Color.imsgRed.opacity(pulse ? 0.9 : 0.3) : .clear, radius: pulse ? 6 : 2)
                    .animation(.spring(response: 0.5, dampingFraction: 0.8), value: chaos)
            }
        }
        .frame(height: 4)
        .onAppear {
            withAnimation(.easeInOut(duration: 0.9).repeatForever(autoreverses: true)) { pulse = true }
        }
    }
}

private struct FloorPill: View {
    let label: String
    let value: Int?

    var body: some View {
        VStack(spacing: 2) {
            Text(label.uppercased())
                .font(.system(size: 8, weight: .semibold))
                .tracking(0.3)
                .foregroundStyle(.white.opacity(0.4))
            if let v = value {
                HStack(spacing: 2) {
                    ForEach(0..<5, id: \.self) { i in
                        Capsule()
                            .fill(i * 2 < v ? (v >= 7 ? Color.imsgGreen : v >= 4 ? Color.imsgOrange : Color.imsgRed) : .white.opacity(0.15))
                            .frame(height: 3)
                    }
                }
                .padding(.horizontal, 6)
                Text("\(v)/10")
                    .font(.system(size: 10, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
                    .contentTransition(.numericText(value: Double(v)))
            } else {
                Text("—")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(.white)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 4)
        .background(RoundedRectangle(cornerRadius: 7, style: .continuous).fill(.white.opacity(0.07)))
    }
}
