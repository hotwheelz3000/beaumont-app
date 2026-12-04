# Beaumont

A native SwiftUI port of **Beaumont Housekeeping GC**, the iMessage-style hotel / social housing management game. Twelve housekeepers win the Grand Beaumont in a lawsuit and turn it into free housing. You run it through the group chat.

## How it plays

- Pick a difficulty (Easy, Medium, Hard). It sets your starting budget, how fast chaos grows and how many chaos events hit each turn.
- **Levels 1–3:** three story scenes per level, always in story order. Each scene ends with a choice that moves Budget, Rep, Chaos, the floor ratings, the Lobby and the cafe.
- After every scene, the cafe and delivery pay their income into the budget, then chaos events hit. "Handle it quietly" skips an event for +2 chaos.
- **Level 4, All Chaos:** nine crises in a row.
- You lose if the budget falls below -$3,000, Rep hits 0, or Chaos reaches 40.
- The final score counts budget (against your starting budget), rep, low chaos, floors, lobby, cafe and delivery.

Your run saves after every scene, and you can continue it next time you open the app.

## Code

- `Sources/Beaumont/Resources/GameData.json`: every character, scenario, chaos event and story card.
- `GameEngine.swift`: the game loop.
- `ChatView.swift`, `TrayView.swift`, `ContentView.swift`, `Overlays.swift`: the interface.
- `Resources/AppIcon.png`: the app icon.

Every push builds an unsigned IPA on GitHub Actions. Builds of `main` are published as the `latest` release.
