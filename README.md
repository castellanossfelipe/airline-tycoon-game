# Span

A light airline tycoon set across six of aviation's most important eras. Build an airline on a real globe. Customize your aircraft to reach the next destination.

The game starts in **Era 3 (1946–57)**, the years when commercial aviation began expanding across oceans. Six eras are planned, covering the history of aviation from 1919 to today.

- **A real globe:** Explore routes and airports on an interactive 3D globe.
- **Aircraft customization:** Modify wings, engines, fuel capacity, and cabins to suit different routes.
- **Real-world constraints:** Distance, weather, runway length, and geography all affect flight planning.
- **Steady progression:** Expand your airline and unlock new aircraft and customization options without having to manage endless chores.
- **A relaxed experience:** No energy systems, paid skips, or penalties for taking time away. Flights continue while you're offline.
- **A focus on aviation:** No combat or destruction of aircraft and infrastructure.

## Status

Early development. Currently working on Milestone 1, the range puzzle over the North Atlantic, in grey-box art. You can design and buy planes, draw routes on the globe and open the ones they can fly. Earnings are still a placeholder, and it is not yet a complete game.

[![core](https://github.com/castellanossfelipe/airline-tycoon-game/actions/workflows/core.yml/badge.svg)](https://github.com/castellanossfelipe/airline-tycoon-game/actions/workflows/core.yml) [![app](https://github.com/castellanossfelipe/airline-tycoon-game/actions/workflows/app.yml/badge.svg)](https://github.com/castellanossfelipe/airline-tycoon-game/actions/workflows/app.yml)

## How it's built

- **Swift 6 and SwiftUI:** The iPhone app uses SwiftUI, with the game simulation running separately in a Swift package called `JBCore`.
- **Deterministic simulation:** The core has no dependency on clocks, randomness, or external I/O. Given the same inputs, it always produces the same results, including when calculating progress made while the player is away.
- **Testing:** More than 600 automated tests cover the core mechanics and run on Linux CI on every push, with a Python reference model used to check expected results.
- **Data-driven content:** Airports, aircraft, parts, and events are stored as JSON and generated using Python scripts.
- **Documentation:** Design notes and development plans are in [`docs/`](docs/); architecture decisions are recorded in [`docs/adr/`](docs/adr/).

## How I work

I'm the sole designer and developer. I wrote Span's game design and system rules, and used Anthropic's Claude to consolidate them into [`docs/`](docs/) before any code was written. Implementation is done with a Claude project alongside Claude Code, following a strict test-driven workflow for a solo developer that's set out in [`CLAUDE.md`](CLAUDE.md): for each slice, Claude Code writes a test list, which I approve or modify before any code is written, and CI runs on every change before it merges.

## Run it

You'll need a recent version of Xcode with the iOS 18+ SDK.

```bash
git clone https://github.com/castellanossfelipe/airline-tycoon-game.git
open airline-tycoon-game/JustBeyond.xcodeproj
```

Select an iPhone simulator and press Run.

To install on a physical iPhone, sign in to Xcode with an Apple Account and select your Personal Team under Signing. Free developer builds expire after 7 days and need to be rebuilt. Reinstalling the app preserves your save; deleting it does not.

Run the core tests:

```bash
swift test --package-path Packages/JBCore
```

Run the full project checks:

```bash
scripts/check.sh
```

## License

Source-available, not open source. Licensed under the [PolyForm Strict License 1.0.0](LICENSE). You may read, run, and study the code for noncommercial purposes, but redistribution and derivative works are not permitted.

Copyright © 2026 Felipe Castellanos Suárez.
