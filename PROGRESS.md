# Project progress

Bellwrought is a provisional internal title. Work in `C:\Games\StSClone`. The authoritative requirements are in [MASTER_SPEC.md](MASTER_SPEC.md). The native Godot 4.7.2 project is under `godot/`; the restored JavaScript checkpoint remains as a comparison fixture. Git is on `main`.

| Requirement | Status and evidence |
|---|---|
| Phase 1: deterministic combat, seeded RNG, explicit action queue, basic enemies/cards, known outcomes | Verified for the implemented foundation. Native headless suite passes 135 checks, including 48 seeded replays, queue ordering and JS shuffle parity. Native scene launched and received real mouse and keyboard input at 1440×900 and 900×700. See [VALIDATION.md](VALIDATION.md). Numerical rules are pinned in [GAME_RULES.md](GAME_RULES.md); unimplemented trigger interactions are not claimed as reference parity. |
| Phase 2: one character, about 30 cards, several enemies and relics, a boss, graphical combat and multiple strategies | Combat slice verified. One character, 30 card definitions (28 deck cards, one generated attack, one status), five enemies across four encounters, three relics, one potion, and the original Drowned Carillon boss. Native play covered both responses to Double Toll. Two prepared decks beat the boss on each of eight seeds. Card art, additional sprites, audio, and human assessments of enjoyment and balance remain pending. |
| Phase 3: complete branching first act, rooms, rewards, economy and pacing | Not started. Map placement, rewards and economy need source verification and implementation. |
| Phase 4: three acts, saves, progression and difficulty framework | Not started. |
| Phase 5: four characters and all final content counts, 20 difficulty levels and optional endgame | Not started. |
| Phase 6: finished assets, animation, audio, settings/accessibility and Windows packaging | Not started. The current Godot project runs via the installed editor, not a packaged executable. |
| Phase 7: full validation, 10,000 map checks and representative complete runs when feasible, human playtests | Not started. Current samples are isolated development fights, not complete runs. |

## Next task

Build the first playable act. Establish a seeded route graph with validated reachability and visible room types. Connect combat to persistent HP, deck and items, then add post-fight rewards and the remaining room types. Tune the economy from whole-act attempts. Preserve the combat lab for focused tests.

## Known limits

- The two native engine and JavaScript reference implementations are separate; parity is checked for selected mechanics and one exact shuffle, not every seed and interaction.
- The native UI remains a combat lab. At 900×700 it is operable, but card text is small. The boss has an original sprite and adjustable impact feedback. Other enemies use text panels.
- Prepared deck trials and the JavaScript fixtures measure isolated fights. Reward availability, route decisions, economy, and human enjoyment require different evidence.
- Direct observation of the pinned reference game's same-turn status and trigger exceptions remains outstanding; [GAME_RULES.md](GAME_RULES.md) records assumptions.
