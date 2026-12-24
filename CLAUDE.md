# Span — rules for Claude Code

A light airline tycoon for iPhone on the real globe, Era 3 (1946–57) first. Solo developer (Felipe). You implement; design decisions are made outside the repo and arrive as docs.

## Read before working
- `docs/development-plan.md`: current milestone, slices, framework. The task you're given names its slice (e.g. S2.2).
- `docs/software-design.md`: architecture, types, testing strategy. Follow it.
- `docs/systems-detail.md`: exact formulas, behaviours and numbers, by section number. **Master for behaviour and numbers** (once `tools/balance/` exists, expected numbers come from its fixtures in `Tests/Fixtures/`). If the task and this doc disagree, stop and ask.
- `NEXT.md`: where the last session stopped. Also run `git branch -r --no-merged origin/main`: a slice in progress has its own `NEXT.md` on its branch.
- `docs/README.md`: which doc decides what. The design docs (`docs/design/`, `docs/content/`) are read only when the task cites them.
Read only the sections the task points to (`grep -n '^#'` first).

## Design docs
- `docs/` is the master copy of every design doc; Opus maintains them (Development Plan 1.10, `docs/README.md`).
- You may append to `docs/later.md`: new loose ends go there, under the slice they wait for, never into `NEXT.md`.
- Don't edit them unless I ask. If I do, make targeted edits only: never rewrite or regenerate a whole doc, and never add a changelog to a header.
- If code you built differs from a doc, tell me; don't change the doc to match.

## Architecture (non-negotiable)
- `Packages/JBCore` is the functional core: pure Swift value types and functions.
  - Never import SwiftUI, UIKit or RealityKit there.
  - Never read the clock (`Date()`), call `random()`, or touch files or the network there. Time arrives as `FlightHours`; randomness only through the seeded RNG in `GameState`.
  - All core types: `Codable`, `Equatable`, `Sendable`.
  - JBCore must build and pass its tests on Linux (CI runs it there): Foundation only, nothing from Darwin, Objective-C-only APIs or Apple-only frameworks.
- `App/` is the thin shell: SwiftUI views, `GameStore`, the globe renderer, files, sound. Logic belongs in the core.
- Player actions are `Command`s through `Engine.apply`; time moves only through `Engine.advance`.
- Never add code that removes something the player built (routes, planes, designs, liveries, city choices) except as the direct result of a player command.
- No new third-party dependencies without asking.
- Content is data: airports, planes, parts, milestones, events and text live in JSON under `data/` and are built into `App/Resources/World/` by `tools/`. Never hand-edit built files.

## Apple account (free until the pay point in late M7)
- Signing uses Felipe's Personal Team; bundle ID `com.felipecastellanos.JustBeyond.dev`. Never change it.
- Never add an entitlement or capability that needs the paid Apple Developer Program (iCloud, Game Center, push, In-App Purchase, Sign in with Apple). Stop and ask instead.
- Never suggest deleting the app from the iPhone: the save lives in its container. Reinstall over it.
- CI never signs: builds use `CODE_SIGNING_ALLOWED=NO`.

## How to work: strict TDD
1. The issue's **test list** is approved when I give you the slice. Don't wait for another OK. Tests you add go in the PR under "Added tests".
2. Write the failing tests. Run them and show they fail for the right reason. Commit: `S<slice>: tests for <thing>`.
3. Write the least code that makes them pass. Run all core tests. Commit.
4. Refactor with tests green. Commit.
- One failing test at a time.
- **Never change a test, a fixture or an expected number to make code pass** without asking me first. Expected numbers come from `Tests/Fixtures/` (exported by `tools/export_fixtures.py`), not from the code.
- Fixing a bug starts with a failing test that reproduces it.
- Test names state the rule: `twinCannotCrossBermudaGap`.
- Use Swift Testing (`import Testing`, `@Test`, `#expect`, `#require`); parameterized tests for tables of cases. XCUITest only for the UI flows listed in the plan.

## One run per slice (Development Plan 2)
- Build every task of the slice in order, on one branch with an open PR. Push at every green. Don't stop between tasks, and don't use Plan mode unless I ask.
- Where the docs are silent, take the smallest choice that fits the principles, mark new numbers [tune], and list it in the PR under "Decided without you".
- **Stop and ask only when:** an existing test, fixture or golden number would have to change; the task and a doc disagree; the save format would change and the issue doesn't say so; you need a dependency or a paid Apple feature; a principle would break; a performance budget is missed; or the slice reaches its breaker.
- When snapshots exist (S1.9), look at them before you ask me to look.
- End the PR with a **check card**: at most five phone checks, each saying where to go, what to do and what I should see (Development Plan 4.1). Leave out what tests already prove.

## Commands
- Before every push: `scripts/check.sh` (core tests, then the app build).
- Core tests: `swift test --package-path Packages/JBCore`
- One suite: `swift test --package-path Packages/JBCore --filter <SuiteName>`
- App build: `xcodebuild build -scheme JustBeyond -destination 'generic/platform=iOS Simulator' CODE_SIGNING_ALLOWED=NO`
- App tests (once `AppTests` exists): `xcodebuild test -scheme JustBeyond -destination 'platform=iOS Simulator,name=<an installed iPhone>'`
- CI: `.github/workflows/core.yml` (Linux), `tools.yml` (Linux) and `app.yml` (macOS) run on every push to `main` and every pull request.
- Data build: `python3 tools/build_world.py && python3 -m pytest tools/tests`
- Bots (from M5): `swift run --package-path Packages/JBSimBots jb-bots --start NYC --player typical --days 40`

## Conventions
- Swift 6 language mode, strict concurrency. No force unwraps outside tests.
- Units as types (`FlightHours`, `GameYears`, `Money`, km as `Double` named `...Km`). Never mix them silently.
- IDs are stable string-backed structs; saves store them.
- Every save-format change bumps `schemaVersion`, adds a migration and a golden old-save fixture.
- Commit messages start with the slice: `S1.4: runway factor below 70% makes airport unusable`.
- Keep `main` green. Short branches, merged the same day.

## End of a session
- `scripts/check.sh` green, or exactly one failing test that is the next step.
- Update `NEXT.md`: where we stopped and the next test, in at most three lines. Loose ends go to `docs/later.md`.
- Tell me if anything you built differs from `docs/systems-detail.md`.

## Design principles to respect (from the GDD)
Skill must show · growth adds decisions, not chores · every choice costs something · show the consequence before the commitment · respond to everything · waiting comes from the world, never a meter · never destroy what the player built · no random disasters · the globe is the interface (one card at a time, three taps, one-handed).
If a task seems to break one of these, say so before coding.
