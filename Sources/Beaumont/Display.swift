import Foundation

/// "$1,234" / "-$1,234", like fmtM in the web version.
func formatMoney(_ n: Int) -> String {
    let f = NumberFormatter()
    f.numberStyle = .decimal
    f.usesGroupingSeparator = true
    let body = f.string(from: NSNumber(value: abs(n))) ?? "\(abs(n))"
    return (n < 0 ? "-$" : "$") + body
}

/// JavaScript's Math.round (halves round up), so chaos math matches the original.
func jsRound(_ x: Double) -> Int {
    Int((x + 0.5).rounded(.down))
}

enum TagTone { case good, bad, info }

struct ChoiceTag: Hashable {
    let text: String
    let tone: TagTone
}

extension Choice {
    /// The stat tags shown under a choice button.
    var tags: [ChoiceTag] {
        var out: [ChoiceTag] = []
        if let m = money, m != 0 {
            let v = m + (money2 ?? 0)
            out.append(ChoiceTag(text: formatMoney(v), tone: v > 0 ? .good : .bad))
        }
        if let r = rep, r != 0 {
            out.append(ChoiceTag(text: (r > 0 ? "+" : "") + "\(r) rep", tone: r > 0 ? .good : .bad))
        }
        if let c = chaos, c != 0 {
            out.append(ChoiceTag(text: (c > 0 ? "+" : "") + "\(c) chaos", tone: c > 0 ? .bad : .good))
        }
        if cafeOpen == true { out.append(ChoiceTag(text: "☕ Cafe open", tone: .info)) }
        if delivOn == true { out.append(ChoiceTag(text: "📦 Delivery", tone: .info)) }
        let clean = (f1 ?? 0) + (f2 ?? 0) + (f3 ?? 0)
        if clean > 0 { out.append(ChoiceTag(text: "+\(clean) clean", tone: .good)) }
        if let l = lobby, l > 0 { out.append(ChoiceTag(text: "+\(l) lobby", tone: .good)) }
        return out
    }

    /// The emoji put in front of the player's reply (getChoiceEmoji in the web version).
    var emoji: String {
        let t = self.t.lowercased()
        let rules: [(String, String)] = [
            ("hire|contractor|professional|electrician|plumber|roofer|exterminator", "📞"),
            ("lawyer|legal|court|fight it|defend|injunction|appeal|retract", "⚖️"),
            ("emergency", "🚨"),
            ("rosa", "📋"),
            ("yuki", "🔍"),
            ("darnell", "🔨"),
            ("gloria", "🤝"),
            ("donat|gift", "🎁"),
            ("celebrat|party|wonderful|best day|full welcome|bow tie", "🎉"),
            ("mediat|conversation|gentle|meeting|both parties|private convers", "💬"),
            ("press conference|interview|media|journalist|statement|cameras|open the doors", "📺"),
            ("fundrais|campaign|public campaign", "📣"),
            ("grant|apply for|section 8|federal", "📝"),
            ("vote|community vote|residents vote|put it to", "🗳️"),
            ("tour|walk.through|full tour|structured", "🏨"),
            ("clean|mop|prep|panic.clean|deep.clean", "🧹"),
            ("repair|fix|patch|tarp|bucket|circuit|heater|vent hood|shelving", "🔧"),
            ("cook|chef|soup|food|cafe|menu|kitchen|shift|lunch|breakfast|all.nighter", "🍳"),
            ("note|memo|letter|respond formally|policy card|notice|bulletin|written", "✉️"),
            ("buy|replac|purchas|install|new.*mop|new.*router|storage unit", "🛒"),
            ("expand|delivery|social enterprise|renegotiat|vendor", "💼"),
            ("quiet dignity|nothing|ignore|let it pass|wait|observe|decline|see what|carry on|accept the mystery|hope", "🤐"),
            ("counteroffer|support whatever|full defense|all.nighter|non.stop|all hands|all 12|full.*protocol", "💪"),
            ("frame|lobby decor|piece of history|embrace", "🖼️"),
            ("investigate|sweep|search|look", "🔍"),
        ]
        for (pattern, e) in rules where t.range(of: pattern, options: .regularExpression) != nil {
            return e
        }
        if (money ?? 0) > 0 { return "💰" }
        if (money ?? 0) < 0 { return "💸" }
        if (rep ?? 0) > 10 { return "⭐" }
        if (chaos ?? 0) < -3 { return "✅" }
        return "💬"
    }
}

func levelName(_ level: Int) -> String {
    switch level {
    case 1: "Week One"
    case 2: "The Floors"
    case 3: "Full Operations"
    case 4: "All Chaos"
    default: "Beaumont GC"
    }
}
