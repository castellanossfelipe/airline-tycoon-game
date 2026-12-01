# Span docs

## Which doc decides what

| Doc | Decides |
| --- | --- |
| `design/gdd.md` | Vision, the ten principles, key decisions. Every changed decision is recorded here |
| `design/crossroads-spec.md` | What each Era 3 system is and why |
| `design/design-language.md` | Look, light, motion, sound |
| `systems-detail.md` | Formulas, behaviour and numbers, until `tools/balance/` is rebuilt (S2.0); then the model's fixtures are master for numbers. The Balance Sheet is a tuning view, never a source |
| `software-design.md` | How it's built |
| `development-plan.md` | What gets built when, and who builds it |
| `content/` | Airports (`airports-era3.md`), milestones and rewards (`milestones-rewards.md`): content to turn into data under `data/` |
| `research/` | Evidence and records (`era3-findings.md`, `design-thread-directions.md`). Never master for a rule |
| `adr/` | Architecture decisions |
| `later.md` | Ideas and loose ends, by the slice they wait for |

If two docs disagree, the one in this table that decides it wins; then fix the other.

## Reading

Read only the sections your task cites. `grep -n '^#' docs/<doc>.md` gives the map. Section numbers are stable: new sections are added at the end of their chapter.

## Changing

Opus keeps these docs (Development Plan 1.10). Small, targeted find-and-replace edits; never rewrite or regenerate a file. Settled changes are committed to `main` as `docs: <what changed>`; anything to review goes as a pull request from `docs/<topic>`, and merging is the OK. Date decisions ("Decided 1 Dec 2026"); mark sources [V], [U] or (verify), and numbers still to tune [tune]. No changelog in headers: git history is the log. Sonnet edits only `later.md` without asking.
