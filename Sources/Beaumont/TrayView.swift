import SwiftUI

/// The tray under the chat: choices, menus, story cards and end cards.
struct TrayView: View {
    let engine: GameEngine
    let maxHeight: CGFloat
    @State private var contentHeight: CGFloat = 0

    var body: some View {
        let isEmpty = engine.panel == .none
        ScrollView {
            content
                .padding(.horizontal, 12)
                .padding(.top, 10)
                .padding(.bottom, 12)
                .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { contentHeight = $0 }
        }
        .scrollBounceBehavior(.basedOnSize)
        .scrollIndicators(.hidden)
        .frame(height: isEmpty ? 0 : min(contentHeight, maxHeight))
        .background(
            Rectangle()
                .fill(.regularMaterial)
                .shadow(color: .black.opacity(0.08), radius: 10, y: -4)
                .ignoresSafeArea(edges: .bottom)
        )
        .overlay(alignment: .top) { if !isEmpty { Divider() } }
        .animation(.spring(response: 0.4, dampingFraction: 0.85), value: engine.panel)
        .animation(.spring(response: 0.4, dampingFraction: 0.85), value: contentHeight)
    }

    @ViewBuilder
    private var content: some View {
        switch engine.panel {
        case .none:
            Color.clear.frame(height: 0)
        case .difficulty:
            DifficultyMenu(engine: engine)
        case let .saveBanner(day, level):
            SaveBanner(day: day, level: level, engine: engine)
        case let .promo(p):
            PromoCard(promo: p) { engine.answer(0) }
        case let .choices(label, choices, allowSkip):
            ChoiceList(label: label, choices: choices, allowSkip: allowSkip, engine: engine)
                .id(label + (choices.first?.t ?? ""))
        case let .button(label, title):
            VStack(alignment: .leading, spacing: 8) {
                TrayLabel(label)
                PrimaryButton(title: title) { engine.answer(0) }
            }
        case let .end(summary):
            EndCard(summary: summary) { engine.answer(0) }
        case let .lost(summary):
            LostCard(summary: summary) { engine.answer(0) }
        }
    }
}

private struct TrayLabel: View {
    let text: String
    init(_ text: String) { self.text = text }
    var body: some View {
        Text(text)
            .font(.system(size: 13, weight: .semibold))
            .foregroundStyle(Color(hex: "#3c3c43"))
            .frame(maxWidth: .infinity, alignment: .leading)
    }
}

private struct PrimaryButton: View {
    let title: String
    var tint: Color = .imsgBlue
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 13)
                .background(
                    RoundedRectangle(cornerRadius: 13, style: .continuous)
                        .fill(LinearGradient(colors: [tint.opacity(0.85), tint], startPoint: .top, endPoint: .bottom))
                )
                .shadow(color: tint.opacity(0.35), radius: 8, y: 4)
        }
        .buttonStyle(PressStyle())
    }
}

// MARK: Choices

private struct ChoiceList: View {
    let label: String
    let choices: [Choice]
    let allowSkip: Bool
    let engine: GameEngine
    @State private var shown = false

    var body: some View {
        VStack(alignment: .leading, spacing: 7) {
            TrayLabel(label)
            ForEach(Array(choices.enumerated()), id: \.offset) { i, ch in
                Button { engine.answer(i) } label: {
                    VStack(alignment: .leading, spacing: 6) {
                        HStack(alignment: .top, spacing: 8) {
                            Text(ch.emoji).font(.system(size: 16))
                            Text(ch.t)
                                .font(.system(size: 14.5, weight: .medium))
                                .foregroundStyle(Color.ink)
                                .multilineTextAlignment(.leading)
                                .frame(maxWidth: .infinity, alignment: .leading)
                        }
                        let tags = ch.tags
                        if !tags.isEmpty {
                            FlowLayout(spacing: 4) {
                                ForEach(tags, id: \.self) { tag in
                                    Text(tag.text)
                                        .font(.system(size: 11, weight: .bold, design: .rounded))
                                        .foregroundStyle(tag.tone.color)
                                        .padding(.horizontal, 7)
                                        .padding(.vertical, 2)
                                        .background(Capsule().fill(tag.tone.color.opacity(0.13)))
                                }
                            }
                            .padding(.leading, 26)
                        }
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 11)
                    .background(
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .fill(.white)
                            .shadow(color: .black.opacity(0.08), radius: 4, y: 2)
                    )
                }
                .buttonStyle(PressStyle())
                .opacity(shown ? 1 : 0)
                .offset(y: shown ? 0 : 14)
                .animation(.spring(response: 0.45, dampingFraction: 0.8).delay(Double(i) * 0.05), value: shown)
            }
            if allowSkip {
                Button { engine.answer(-1) } label: {
                    HStack(spacing: 6) {
                        Text("→ Handle it quietly")
                        Text("+2 chaos")
                            .font(.system(size: 10, weight: .bold, design: .rounded))
                            .foregroundStyle(Color.imsgRed)
                    }
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(Color.label2)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 9)
                }
                .buttonStyle(PressStyle())
                .opacity(shown ? 1 : 0)
                .animation(.easeOut(duration: 0.3).delay(0.2), value: shown)
            }
        }
        .onAppear { shown = true }
    }
}

// MARK: Menus

private struct DifficultyMenu: View {
    let engine: GameEngine

    var body: some View {
        VStack(spacing: 8) {
            VStack(spacing: 2) {
                Text("THE GRAND BEAUMONT")
                    .font(.system(size: 20, weight: .black, design: .serif))
                    .tracking(1.5)
                    .foregroundStyle(LinearGradient(colors: [.goldDeep, Color(hex: "#8a5f1c")], startPoint: .top, endPoint: .bottom))
                Text("Thirty rooms. Twelve people. No rent.")
                    .font(.system(size: 12, weight: .medium, design: .serif))
                    .italic()
                    .foregroundStyle(Color.label2)
            }
            .padding(.bottom, 4)
            ForEach(Array(engine.data.difficulties.enumerated()), id: \.offset) { i, d in
                Button { engine.answer(i) } label: {
                    HStack(spacing: 12) {
                        RoundedRectangle(cornerRadius: 3).fill(Color(hex: d.color)).frame(width: 5)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(d.label)
                                .font(.system(size: 17, weight: .bold))
                                .foregroundStyle(Color(hex: d.color))
                            Text("\(formatMoney(d.money)) start · \(d.cpp == 2 ? "2 chaos events/turn" : "1 chaos event/turn")\(d.skipChance > 0 ? " · \(Int(d.skipChance * 100))% skip chance" : "")")
                                .font(.system(size: 12))
                                .foregroundStyle(Color.label2)
                        }
                        Spacer()
                        Image(systemName: "chevron.right")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(Color.label2.opacity(0.6))
                    }
                    .padding(12)
                    .background(
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .fill(.white)
                            .shadow(color: .black.opacity(0.08), radius: 4, y: 2)
                    )
                }
                .buttonStyle(PressStyle())
            }
            Text(BuildInfo.label)
                .font(.system(size: 10))
                .foregroundStyle(Color.label2.opacity(0.7))
                .padding(.top, 2)
        }
    }
}

private struct SaveBanner: View {
    let day: Int
    let level: Int
    let engine: GameEngine

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 10) {
                Image(systemName: "bookmark.fill")
                    .foregroundStyle(Color.goldDeep)
                VStack(alignment: .leading, spacing: 1) {
                    Text("Continue your run?")
                        .font(.system(size: 15, weight: .semibold))
                    Text("Day \(day) · \(levelName(level))")
                        .font(.system(size: 12))
                        .foregroundStyle(Color.label2)
                }
            }
            HStack(spacing: 8) {
                PrimaryButton(title: "Continue") { engine.answer(0) }
                Button { engine.answer(1) } label: {
                    Text("New Game")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(Color.ink)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 13)
                        .background(RoundedRectangle(cornerRadius: 13, style: .continuous).fill(Color.imsgGray))
                }
                .buttonStyle(PressStyle())
            }
        }
        .padding(14)
        .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(.white).shadow(color: .black.opacity(0.08), radius: 5, y: 2))
    }
}

// MARK: Cards

private struct PromoCard: View {
    let promo: Promo
    let action: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            VStack(alignment: .leading, spacing: 6) {
                Text(promo.badge.uppercased())
                    .font(.system(size: 10, weight: .heavy))
                    .tracking(1.5)
                    .foregroundStyle(Color.gold)
                Text(promo.title)
                    .font(.system(size: 24, weight: .bold, design: .serif))
                    .foregroundStyle(.white)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(16)
            .background(LinearGradient(colors: [.bTeal, .bTealDeep], startPoint: .topLeading, endPoint: .bottomTrailing))
            VStack(alignment: .leading, spacing: 10) {
                ForEach(Array(promo.body.components(separatedBy: "\n").filter { !$0.isEmpty }.enumerated()), id: \.offset) { _, para in
                    Text(para)
                        .font(.system(size: 14.5))
                        .foregroundStyle(Color(hex: "#3c3c43"))
                        .fixedSize(horizontal: false, vertical: true)
                }
                PrimaryButton(title: promo.cta, action: action)
                    .padding(.top, 4)
            }
            .padding(16)
        }
        .background(.white)
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        .shadow(color: .black.opacity(0.12), radius: 10, y: 4)
    }
}

private struct EndCard: View {
    let summary: EndSummary
    let action: () -> Void
    @State private var shownScore = 0
    @State private var showGrade = false

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("THE GRAND BEAUMONT — FINAL SCORE")
                .font(.system(size: 11, weight: .heavy))
                .tracking(1.2)
                .foregroundStyle(.white.opacity(0.6))
            HStack(alignment: .firstTextBaseline, spacing: 10) {
                Text("\(shownScore)")
                    .font(.system(size: 56, weight: .black, design: .rounded))
                    .foregroundStyle(LinearGradient(colors: [.gold, .goldDeep], startPoint: .top, endPoint: .bottom))
                    .contentTransition(.numericText(value: Double(shownScore)))
                Text(summary.grade)
                    .font(.system(size: 34, weight: .bold, design: .serif))
                    .foregroundStyle(.white)
                    .scaleEffect(showGrade ? 1 : 2.2)
                    .opacity(showGrade ? 1 : 0)
            }
            VStack(spacing: 5) {
                ForEach(Array(summary.lines.enumerated()), id: \.offset) { _, line in
                    HStack {
                        Text(line.0)
                        Spacer()
                        Text("+\(line.1)").monospacedDigit().fontWeight(.semibold)
                    }
                    .font(.system(size: 13))
                    .foregroundStyle(.white.opacity(0.75))
                }
            }
            PrimaryButton(title: "Play Again", tint: .imsgBlue, action: action)
                .padding(.top, 4)
        }
        .padding(18)
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(LinearGradient(colors: [.bTeal, .bTealDeep], startPoint: .topLeading, endPoint: .bottomTrailing))
        )
        .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).stroke(Color.gold.opacity(0.4), lineWidth: 1))
        .task {
            // Count the score up, then stamp the grade.
            let steps = 30
            for i in 1...steps {
                try? await Task.sleep(for: .milliseconds(35))
                withAnimation(.snappy(duration: 0.1)) { shownScore = summary.total * i / steps }
            }
            withAnimation(.spring(response: 0.35, dampingFraction: 0.55)) { showGrade = true }
            UIImpactFeedbackGenerator(style: .rigid).impactOccurred()
        }
    }
}

private struct LostCard: View {
    let summary: LostSummary
    let action: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("The Building Closed")
                .font(.system(size: 22, weight: .bold, design: .serif))
                .foregroundStyle(Color.imsgRed)
            Text("Day \(summary.day)")
                .font(.system(size: 34, weight: .black, design: .rounded))
                .foregroundStyle(.white)
            Text(summary.reason)
                .font(.system(size: 14))
                .foregroundStyle(.white.opacity(0.8))
            Text(summary.stats)
                .font(.system(size: 12))
                .foregroundStyle(.white.opacity(0.55))
            PrimaryButton(title: "Try Again", tint: .imsgRed, action: action)
                .padding(.top, 6)
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(LinearGradient(colors: [Color(hex: "#3a0000"), .ink], startPoint: .topLeading, endPoint: .bottomTrailing))
        )
    }
}
