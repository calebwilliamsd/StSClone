# Project progress

Bellwrought is a provisional internal title. Work in `C:\Games\StSClone`. The authoritative requirements are in [MASTER_SPEC.md](MASTER_SPEC.md). The native Godot 4.7.2 project is under `godot/`; the restored JavaScript checkpoint remains as a comparison fixture. Git is on `main`.

| Requirement | Status and evidence |
|---|---|
| Phase 1: deterministic combat, seeded RNG, explicit action queue, basic enemies/cards, known outcomes | Verified for the implemented foundation. Native headless suite passes 135 checks, including 48 seeded replays, queue ordering and JS shuffle parity. Native scene launched and received real mouse and keyboard input at 1440×900 and 900×700. See [VALIDATION.md](VALIDATION.md). Numerical rules are pinned in [GAME_RULES.md](GAME_RULES.md); unimplemented trigger interactions are not claimed as reference parity. |
| Phase 2: one character, about 30 polished cards, several enemies/relics and a boss, graphical combat and multiple strategies | Partial. Fourteen development card definitions, four enemy definitions in three encounter configurations, one original relic, one consumable potion and a native diagnostic combat screen. No boss, production art/audio, run-level strategies or human playtests yet. |
| Phase 3: complete branching first act, rooms, rewards, economy and pacing | Not started. Map placement, rewards and economy need source verification and implementation. |
| Phase 4: three acts, saves, progression and difficulty framework | Not started. |
| Phase 5: four characters and all final content counts, 20 difficulty levels and optional endgame | Not started. |
| Phase 6: finished assets, animation, audio, settings/accessibility and Windows packaging | Not started. The current Godot project runs via the installed editor, not a packaged executable. |
| Phase 7: full validation, 10,000 map checks and representative complete runs when feasible, human playtests | Not started. Current samples are isolated development fights, not complete runs. |

## Next task

Continue Phase 2 with a first boss that has a distinct telegraphed multi-turn mechanic, plus an original boss silhouette and combat feedback. Add known-outcome tests and playtest the boss in the native scene. Then expand toward 30 polished Bellkeeper cards and several relics with interconnected choices. Preserve the passing foundation suite and repeat real graphical inspection after meaningful changes.

## Known limits

- The two native engine and JavaScript reference implementations are separate; parity is checked for selected mechanics and one exact shuffle, not every seed and interaction.
- The native UI is a diagnostic slice. At 900×700 it remains operable, but text is small and the enemy panels lack production silhouettes and impact feedback.
- Current isolated fixtures are easy for the visible-state heuristic (192 wins in 192 JavaScript fights). This says little about full-run balance or human enjoyment.
- Direct observation of the pinned reference game's same-turn status and trigger exceptions remains outstanding; [GAME_RULES.md](GAME_RULES.md) records assumptions.
