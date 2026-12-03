# Project progress

Bellwrought is a provisional internal title. Work in `C:\Games\StSClone`. The authoritative requirements are in [MASTER_SPEC.md](MASTER_SPEC.md). The native Godot 4.7.2 project is under `godot/`; the restored JavaScript checkpoint remains as a comparison fixture. Git is on `main`.

| Requirement | Status and evidence |
|---|---|
| Phase 1: deterministic combat, seeded RNG, explicit action queue, basic enemies/cards, known outcomes | Verified for the implemented foundation. Native headless suite passes 135 checks, including 48 seeded replays, queue ordering and JS shuffle parity. Native scene launched and received real mouse and keyboard input at 1440×900 and 900×700. See [VALIDATION.md](VALIDATION.md). Numerical rules are pinned in [GAME_RULES.md](GAME_RULES.md); unimplemented trigger interactions are not claimed as reference parity. |
| Phase 2: one character, about 30 cards, several enemies and relics, a boss, graphical combat and multiple strategies | Combat slice verified. One character, 30 card definitions (28 deck cards, one generated attack, one status), five enemies across four encounters, three relics, one potion, and the original Drowned Carillon boss. Native play covered both responses to Double Toll. Two prepared decks beat the boss on each of eight seeds. Card art, additional sprites, audio, and human assessments of enjoyment and balance remain pending. |
| Phase 2V: mandatory native 3D combat demonstration | Verified for the Carillon demonstration. Independent review found no visual or interaction blocker on the inspected Windows scenes. The original 3D models, vaulted arena, shadowed lighting, five animation states, and per-hit effects are integrated with readable card and intent panels. The measured replay held the 60 FPS cap through victory at 900×700, 1440×900 and 1920×1080 on the tested PC. |
| Phase 3: complete branching first act, rooms, rewards, economy and pacing | Playable and under balance testing. The Tideworks has eight floors and all seven room types. Encounter selection and combat shuffles are reproducible per room, separate from the reward stream. Bell Escort adds a distinct later fight. Across 72 runs on 24 matched seeds, all three policies cleared the act, including the first-legal-card baseline. More pressure and sharper tradeoffs are needed before closing the gate. |
| Phase 4: three acts, saves, progression and difficulty framework | Not started. |
| Phase 5: four characters and all final content counts, 20 difficulty levels and optional endgame | Not started. |
| Phase 6: finished assets, animation, audio, settings/accessibility and Windows packaging | Not started. The current Godot project runs via the installed editor, not a packaged executable. |
| Phase 7: full validation, 10,000 map checks and representative complete runs when feasible, human playtests | Not started. Current evidence covers development fights and the first act. |

## Next task

Tune first-act pressure and route tradeoffs. Use the matched-seed probe as a baseline, then play full acts to compare where HP, deck choices, and purchases affect outcomes. Prioritize decisions around the last fight, the rest before the Carillon, and entering elites at low HP. Check fresh seeds after tuning and retain the Carillon's verified demonstration.

## Known limits

- The two native engine and JavaScript reference implementations are separate; parity is checked for selected mechanics and one exact shuffle, not every seed and interaction.
- The earlier 2D boss illustration is concept art. The combat renderer stages the game separately from rules and replay. Current models and motions are original procedural work, with production art refinement, audio and a packaged Windows build still pending.
- Version 2 of the run generator gives encounter selection and shuffle their own room seeds. An act started from a seed used on the previous build can draw a different sequence of fights.
- Prepared deck trials and the JavaScript fixtures measure isolated fights. Reward availability, route decisions, economy, and human enjoyment require different evidence.
- Direct observation of the pinned reference game's same-turn status and trigger exceptions remains outstanding; [GAME_RULES.md](GAME_RULES.md) records assumptions.
