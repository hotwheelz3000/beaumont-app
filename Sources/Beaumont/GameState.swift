import Foundation

/// Everything about a run that is saved between launches.
struct GameState: Codable, Equatable {
    var diff: String
    var startMoney: Int
    var money: Int
    var rep: Int
    var chaos: Int

    var cafeOpen = false
    var cafeIncome = 0
    var cafeShifts: [Int] = []
    var deliveryOn = false
    var deliveryIncome = 0

    var lobby = 5
    var f1 = 0
    var f2 = 0
    var f3 = 0

    var level = 1
    var scenario = 0
    var day = 1
    /// Scenario indices chosen for levels 1-3, in story order.
    var levels: [[Int]]

    var usedChaos: Set<String> = []
    var lastChaos: String?
    var chaosCount = 0
    var l4Count = 0
    var dead = false
    var warn15 = false
    var warn25 = false
    var warn35 = false

    static let empty = GameState(diff: "medium", startMoney: 0, money: 0, rep: 0, chaos: 0, levels: [])

    static func new(_ d: Difficulty, data: GameData) -> GameState {
        // Level 1 always opens with the deed scene; every level keeps story order.
        func pick(_ level: Int, keepFirst: Bool) -> [Int] {
            let count = data.scenarios[level].count
            if keepFirst {
                return [0] + Array((1..<count).shuffled().prefix(2)).sorted()
            }
            return Array((0..<count).shuffled().prefix(3)).sorted()
        }
        return GameState(
            diff: d.key, startMoney: d.money, money: d.money, rep: 60, chaos: d.chaosStart,
            levels: [pick(0, keepFirst: true), pick(1, keepFirst: false), pick(2, keepFirst: false)]
        )
    }
}

/// The saved run lives in a JSON file in the app's Documents folder.
enum SaveStore {
    private static var url: URL {
        URL.documentsDirectory.appending(path: "beaumont_save.json")
    }

    static func load() -> GameState? {
        guard let raw = try? Data(contentsOf: url) else { return nil }
        return try? JSONDecoder().decode(GameState.self, from: raw)
    }

    static func save(_ state: GameState) {
        guard let raw = try? JSONEncoder().encode(state) else { return }
        try? raw.write(to: url, options: .atomic)
    }

    static func clear() {
        try? FileManager.default.removeItem(at: url)
    }
}
