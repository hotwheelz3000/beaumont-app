import Foundation
import Observation
import UIKit

struct ChatItem: Identifiable, Equatable {
    enum Kind: Equatable {
        case incoming(character: String, text: String, title: String?, chaos: Bool)
        case outgoing(text: String, time: String)
        case system(String)
        case date(String)
    }
    let id = UUID()
    let kind: Kind
}

struct EndSummary: Equatable {
    let total: Int
    let grade: String
    let lines: [(String, String)]
    static func == (a: EndSummary, b: EndSummary) -> Bool {
        a.total == b.total && a.grade == b.grade && a.lines.map(\.0) == b.lines.map(\.0) && a.lines.map(\.1) == b.lines.map(\.1)
    }
}

struct LostSummary: Equatable {
    let day: Int
    let reason: String
    let stats: String
}

/// What the tray under the chat shows.
enum Panel: Equatable {
    case none
    case difficulty
    case saveBanner(day: Int, level: Int)
    case promo(Promo)
    case choices(label: String, choices: [Choice], allowSkip: Bool)
    case button(label: String, title: String)
    case end(EndSummary)
    case lost(LostSummary)
}

/// A full-screen title card shown between levels.
struct LevelCard: Equatable {
    let number: Int
    let title: String
    let subtitle: String
}

/// Runs the game as one async story, the same way the web version chains its promises.
@MainActor
@Observable
final class GameEngine {
    private(set) var items: [ChatItem] = []
    private(set) var typing: String?
    private(set) var panel: Panel = .none
    private(set) var s = GameState.empty
    private(set) var active = false

    // Effects the views react to.
    private(set) var shakeCount = 0
    private(set) var levelCard: LevelCard?
    private(set) var confetti = false
    private(set) var lostFade = false

    let data = GameData.shared

    @ObservationIgnored private var waiter: CheckedContinuation<Int, Never>?
    @ObservationIgnored private var lostReason = ""
    private var light: UIImpactFeedbackGenerator { UIImpactFeedbackGenerator(style: .light) }
    private var heavy: UIImpactFeedbackGenerator { UIImpactFeedbackGenerator(style: .heavy) }
    private var notify: UINotificationFeedbackGenerator { UINotificationFeedbackGenerator() }

    private var diff: Difficulty { data.difficulty(s.diff) }

    // MARK: Player input

    /// Called by the tray's buttons. -1 means "Handle it quietly".
    func answer(_ index: Int) {
        guard let w = waiter else { return }
        waiter = nil
        light.impactOccurred()
        panel = .none
        w.resume(returning: index)
    }

    private func show(_ p: Panel) async -> Int {
        await withCheckedContinuation { c in
            waiter = c
            panel = p
        }
    }

    private func wait(_ ms: Int) async {
        try? await Task.sleep(for: .milliseconds(ms))
    }

    // MARK: Chat helpers

    private func say(_ character: String, _ text: String) async {
        typing = character
        await wait(700 + Int.random(in: 0..<600))
        typing = nil
        items.append(ChatItem(kind: .incoming(character: character, text: text, title: nil, chaos: false)))
        light.impactOccurred(intensity: 0.5)
    }

    private func reply(_ ch: Choice) async {
        await wait(400)
        let time = Date.now.formatted(date: .omitted, time: .shortened)
        items.append(ChatItem(kind: .outgoing(text: ch.emoji + " " + ch.t, time: time)))
    }

    private func system(_ text: String) { items.append(ChatItem(kind: .system(text))) }
    private func date(_ text: String) { items.append(ChatItem(kind: .date(text))) }
    private func save() { SaveStore.save(s) }

    // MARK: Main loop

    func play() async {
        while !Task.isCancelled {
            items = []
            typing = nil
            confetti = false
            lostFade = false
            var resumed = false
            if let saved = SaveStore.load(), !saved.dead {
                s = saved
                active = true
                if await show(.saveBanner(day: saved.day, level: saved.level)) == 0 {
                    resumed = true
                } else {
                    SaveStore.clear()
                    active = false
                }
            } else {
                active = false
            }
            if !resumed {
                let pick = await show(.difficulty)
                s = GameState.new(data.difficulties[max(0, min(pick, data.difficulties.count - 1))], data: data)
                active = true
                save()
            }

            if await runGame(resumed: resumed) {
                SaveStore.clear()
                let summary = finalScore()
                system(summary.total > 160 ? "The Beaumont stands. Thirty rooms. Twelve people. No rent."
                    : summary.total > 100 ? "It wasn't easy. It was never going to be easy. But it's standing."
                    : "The building took some hits. So did the team. They're still there.")
                notify.notificationOccurred(.success)
                confetti = true
                _ = await show(.end(summary))
            } else {
                SaveStore.clear()
                notify.notificationOccurred(.error)
                lostFade = true
                system("The building is quiet now. It was a fight worth fighting.")
                _ = await show(.lost(LostSummary(
                    day: s.day, reason: lostReason,
                    stats: "Budget: \(formatMoney(s.money)) · Rep: \(s.rep) · Chaos: \(s.chaos)")))
            }
        }
    }

    /// Returns true when the game is won, false when it is lost.
    private func runGame(resumed: Bool) async -> Bool {
        if resumed {
            system("— Resumed —")
        } else {
            await showLevelCard()
            _ = await show(.promo(data.promos[0].randomElement() ?? data.promos[0][0]))
        }
        while true {
            if s.level >= 4 { return await runLevel4() }
            let list = s.levels[s.level - 1]
            if s.scenario >= list.count {
                // Level up. Level 4 (All Chaos) now follows Level 3.
                s.level += 1
                s.scenario = 0
                s.usedChaos = []
                save()
                notify.notificationOccurred(.success)
                await showLevelCard()
                if s.level <= 3 {
                    date("— Level \(s.level) —")
                    let pool = data.promos[s.level - 1]
                    _ = await show(.promo(pool.randomElement() ?? pool[0]))
                }
                continue
            }
            let sc = data.scenarios[s.level - 1][list[s.scenario]]
            if await runScenario(sc) == false { return false }
        }
    }

    private func showLevelCard() async {
        let subtitles = [
            "The deed is signed. Thirty rooms are yours.",
            "The building is being lived in now.",
            "The whole country is watching.",
            "Nine crises. No breaks. No warm-up.",
        ]
        levelCard = LevelCard(number: s.level, title: levelName(s.level), subtitle: subtitles[min(s.level, 4) - 1])
        await wait(2200)
        levelCard = nil
        await wait(400)
    }

    // MARK: Scenarios

    private func runScenario(_ sc: Scenario) async -> Bool {
        date(sc.day)
        for m in sc.msgs { await say(m.character, m.t) }
        let i = await show(.choices(label: sc.prompt, choices: sc.choices, allowSkip: false))
        let ch = sc.choices[max(0, min(i, sc.choices.count - 1))]
        await reply(ch)
        apply(ch)
        if isOver() { return false }
        await wait(500)
        system(ch.result)
        await wait(600)
        for f in sc.follow { await say(f.character, ch.good == true ? f.good : f.bad) }

        // The cafe and delivery now pay into the budget every turn.
        let income = (s.cafeOpen ? s.cafeIncome : 0) + (s.deliveryOn ? s.deliveryIncome : 0)
        if income > 0 {
            s.money += income
            system("☕ Cafe\(s.deliveryOn ? " & delivery" : "") brought in +\(formatMoney(income))")
        }
        await wait(400)

        for _ in 0..<diff.cpp {
            if diff.key == "easy" && Double.random(in: 0..<1) < diff.skipChance { continue }
            if await triggerChaos(.normal) == false { return false }
            await wait(600)
        }
        if diff.key == "hard" {
            s.chaos = min(50, s.chaos + 2)
        } else if diff.key == "medium" {
            s.chaos = min(50, s.chaos + 1)
        }
        await chaosPassive()
        if isOver() { return false }
        s.scenario += 1
        s.day += 1
        save()
        return true
    }

    private func apply(_ ch: Choice) {
        if let m = ch.money { s.money += m }
        if let m2 = ch.money2 { s.money += m2 }
        if let r = ch.rep { s.rep = max(0, min(100, s.rep + r)) }
        if let c = ch.chaos { s.chaos = max(0, jsRound(Double(s.chaos) + Double(c) * diff.cm)) }
        if let v = ch.f1 { s.f1 = min(10, s.f1 + v) }
        if let v = ch.f2 { s.f2 = min(10, s.f2 + v) }
        if let v = ch.f3 { s.f3 = min(10, s.f3 + v) }
        if let v = ch.lobby { s.lobby = min(10, s.lobby + v) }
        if let o = ch.cafeOpen { s.cafeOpen = o }
        if let inc = ch.cafeIncome {
            s.cafeIncome = inc
            if ch.cafeOpen == nil { s.cafeOpen = true }
        }
        if let sh = ch.cafeShifts { s.cafeShifts = sh }
        if ch.delivOn == true { s.deliveryOn = true }
        if let di = ch.delivIncome { s.deliveryIncome = di }
    }

    // MARK: Chaos

    private enum ChaosKind: Equatable {
        case normal, cascade, crisis(Int)
    }

    private var chaosPool: [ChaosEvent] {
        s.level >= 4 ? data.chaos.flatMap { $0 } : data.chaos[min(max(s.level, 1), 3) - 1]
    }

    /// Returns false if the game was lost.
    private func triggerChaos(_ kind: ChaosKind) async -> Bool {
        var pool = chaosPool.filter { !s.usedChaos.contains($0.title) }
        if pool.isEmpty {
            let last = s.lastChaos
            s.usedChaos = []
            pool = chaosPool.filter { $0.title != last }
        }
        guard let ev = pool.randomElement() else { return true }
        s.usedChaos.insert(ev.title)
        s.lastChaos = ev.title
        s.chaosCount += 1

        await wait(500)
        switch kind {
        case .crisis(let n):
            date("💥 CRISIS \(n) OF 9")
        case .cascade:
            date("⚡ CHAOS CASCADE")
        case .normal:
            let icon = s.chaos >= 35 ? "💀" : s.chaos >= 25 ? "🔴" : s.chaos >= 15 ? "⚠️" : "⚡"
            date(icon + " CHAOS EVENT")
        }
        typing = ev.character
        await wait(800)
        typing = nil
        items.append(ChatItem(kind: .incoming(character: ev.character, text: ev.msg, title: ev.title, chaos: true)))
        heavy.impactOccurred()
        shakeCount += 1

        var label = "How do you respond?"
        if case .crisis(let n) = kind { label = "Crisis \(n) of 9 — how do you respond?" }
        let i = await show(.choices(label: label, choices: ev.choices, allowSkip: true))

        guard ev.choices.indices.contains(i) else {
            // "Handle it quietly" now costs a little chaos.
            s.chaos += 2
            system("Handled quietly. +2 chaos.")
            return !isOver()
        }
        let ch = ev.choices[i]
        await reply(ch)
        let before = s.chaos
        apply(ch)
        await wait(400)
        system(ch.result)
        await wait(700)
        if kind == .normal && s.chaos > before && s.chaos >= 20 && Double.random(in: 0..<1) < 0.3 {
            system("⚡ The chaos isn't done.")
            await wait(700)
            if await triggerChaos(.cascade) == false { return false }
        }
        return !isOver()
    }

    private func chaosPassive() async {
        // Warnings fire on crossing a threshold, and again after chaos drops back under it.
        if s.chaos >= 35 && !s.warn35 {
            s.warn35 = true; s.warn25 = true; s.warn15 = true
            system("🔴 CRITICAL — The building is destabilizing.")
            heavy.impactOccurred()
            await say("gloria", "This is not sustainable. We are losing the floor. Everyone focus — right now.")
        } else if s.chaos >= 25 && !s.warn25 {
            s.warn25 = true; s.warn15 = true
            system("🟠 HIGH CHAOS — Operations under strain.")
            await say("yuki", "Chaos is at a level I am not comfortable with. Every new problem lands harder when we are already stretched.")
        } else if s.chaos >= 15 && !s.warn15 {
            s.warn15 = true
            system("🟡 CHAOS RISING — Keep an eye on this.")
            await say("darnell", "Feels like things are getting a little… a lot. Just saying.")
        }
        if s.chaos >= 35 {
            s.money -= 200
            s.rep = max(0, s.rep - 4)
            system("Chaos drain: -$200, -4 rep")
        } else if s.chaos >= 25 {
            s.money -= 100
            s.rep = max(0, s.rep - 2)
            system("Chaos drain: -$100, -2 rep")
        } else if s.chaos >= 15 {
            s.rep = max(0, s.rep - 1)
            system("Chaos drain: -1 rep")
        }
        if s.chaos < 35 { s.warn35 = false }
        if s.chaos < 25 { s.warn25 = false }
        if s.chaos < 15 { s.warn15 = false }
    }

    // MARK: Level 4

    private func runLevel4() async -> Bool {
        if s.l4Count == 0 {
            date("— Level 4: All Chaos —")
            await say("gloria", data.level4Intros.randomElement() ?? "")
        }
        while s.l4Count < 9 {
            s.l4Count += 1
            if await triggerChaos(.crisis(s.l4Count)) == false { return false }
            await wait(500)
            save()
            if s.l4Count < 9 {
                _ = await show(.button(label: "Breathe. Next crisis incoming.", title: "Continue to Crisis \(s.l4Count + 1) of 9 →"))
            } else {
                _ = await show(.button(label: "That's all nine.", title: "See the Final Score →"))
            }
        }
        return true
    }

    // MARK: End

    private func isOver() -> Bool {
        if s.dead { return true }
        if s.money < -3000 {
            lostReason = "The operating fund ran dry. The building gave everything it had."
        } else if s.rep <= 0 {
            lostReason = "The team's reputation collapsed. Every resident deserved better."
        } else if s.chaos >= 40 {
            lostReason = "Chaos overwhelmed operations. Twelve people couldn't hold it together."
        } else {
            return false
        }
        s.dead = true
        return true
    }

    private func finalScore() -> EndSummary {
        // Budget is scored against the starting budget: 50 at break-even, ±1 per $300.
        let m = max(0, min(100, jsRound(50 + Double(s.money - s.startMoney) / 300)))
        let r = s.rep
        let c = max(0, 50 - s.chaos)
        let floorsTotal = s.f1 + s.f2 + s.f3
        let fl = jsRound(Double(floorsTotal) / 1.5)
        let lb = s.lobby * 2
        let cafe = s.cafeOpen ? 25 : 0
        let deliv = s.deliveryOn ? 10 : 0
        let total = m + r + c + fl + lb + cafe + deliv
        let grade = total > 220 ? "A+" : total > 180 ? "A" : total > 140 ? "B" : total > 100 ? "C" : "D"
        return EndSummary(total: total, grade: grade, lines: [
            ("Budget \(formatMoney(s.money))", "\(m)"),
            ("Reputation \(s.rep)", "\(r)"),
            ("Chaos \(s.chaos)", "\(c)"),
            ("Floors avg \(jsRound(Double(floorsTotal) / 3))/10", "\(fl)"),
            ("Lobby \(s.lobby)/10", "\(lb)"),
            ("Cafe \(s.cafeOpen ? "open" : "closed")", "\(cafe)"),
            ("Delivery \(s.deliveryOn ? "active" : "inactive")", "\(deliv)"),
        ])
    }
}
