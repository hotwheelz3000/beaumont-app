import Foundation

// Game content, loaded from Resources/GameData.json (ported 1:1 from beaumont.html).

struct CharacterInfo: Codable, Equatable {
    let name: String
    let initials: String
    let color: String
}

struct Difficulty: Codable, Equatable {
    let key: String
    let label: String
    let money: Int
    let chaosStart: Int
    let cm: Double          // chaos multiplier
    let color: String
    let skipChance: Double  // easy: chance a chaos event is skipped
    let cpp: Int            // chaos events per turn
}

struct Shift: Codable, Equatable {
    let label: String
    let time: String
    let chef: String
}

struct Choice: Codable, Equatable {
    let t: String
    let money: Int?
    let money2: Int?
    let rep: Int?
    let chaos: Int?
    let f1: Int?
    let f2: Int?
    let f3: Int?
    let lobby: Int?
    let cafeOpen: Bool?
    let cafeIncome: Int?
    let cafeShifts: [Int]?
    let delivOn: Bool?
    let delivIncome: Int?
    let good: Bool?
    let result: String
}

struct Line: Codable, Equatable {
    let character: String
    let t: String
}

struct FollowUp: Codable, Equatable {
    let character: String
    let good: String
    let bad: String
}

struct Scenario: Codable, Equatable {
    let day: String
    let msgs: [Line]
    let prompt: String
    let choices: [Choice]
    let follow: [FollowUp]
}

struct ChaosEvent: Codable, Equatable {
    let title: String
    let msg: String
    let character: String
    let choices: [Choice]
}

struct Promo: Codable, Equatable {
    let title: String
    let badge: String
    let body: String
    let cta: String
}

struct GameData: Codable {
    let characters: [String: CharacterInfo]
    let smsCharacters: [String]
    let difficulties: [Difficulty]
    let shifts: [Shift]
    let chaos: [[ChaosEvent]]      // levels 1-3
    let scenarios: [[Scenario]]    // levels 1-3
    let promos: [[Promo]]          // levels 1-3
    let level4Intros: [String]

    static let shared: GameData = {
        guard let url = Bundle.module.url(forResource: "GameData", withExtension: "json"),
              let raw = try? Data(contentsOf: url) else {
            fatalError("GameData.json missing from the app bundle")
        }
        do {
            return try JSONDecoder().decode(GameData.self, from: raw)
        } catch {
            fatalError("GameData.json is invalid: \(error)")
        }
    }()

    func character(_ key: String) -> CharacterInfo {
        characters[key] ?? CharacterInfo(name: key.capitalized, initials: String(key.prefix(2)).uppercased(), color: "#8e8e93")
    }

    func difficulty(_ key: String) -> Difficulty {
        difficulties.first { $0.key == key } ?? difficulties[min(1, difficulties.count - 1)]
    }
}
