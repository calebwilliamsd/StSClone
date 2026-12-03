# Project progress

Bellwrought is a provisional internal title. Work in `C:\Games\StSClone`. The authoritative requirements are in [MASTER_SPEC.md](MASTER_SPEC.md). The native Godot 4.7.2 project is under `godot/`; the restored JavaScript checkpoint remains as a comparison fixture. Git is on `main`.

| Requirement | Status and evidence |
|---|---|
| Phase 1: deterministic combat, seeded RNG, explicit action queue, basic enemies/cards, known outcomes | Verified for the implemented foundation. Native headless suite passes 135 checks, including 48 seeded replays, queue ordering and JS shuffle parity. Native scene launched and received real mouse and keyboard input at 1440×900 and 900×700. See [VALIDATION.md](VALIDATION.md). Numerical rules are pinned in [GAME_RULES.md](GAME_RULES.md); unimplemented trigger interactions are not claimed as reference parity. |
| Phase 2: one character, about 30 cards, several enemies and relics, a boss, graphical combat and multiple strategies | Combat slice verified. One character, 30 card definitions (28 deck cards, one generated attack, one status), five enemies across four encounters, three relics, one potion, and the original Drowned Carillon boss. Native play covered both responses to Double Toll. Two prepared decks beat the boss on each of eight seeds. Card art, additional sprites, audio, and human assessments of enjoyment and balance remain pending. |
| Phase 2V: mandatory native 3D combat demonstration | Verified for the Carillon demonstration. Independent review found no visual or interaction blocker on the inspected Windows scenes. The original 3D models, vaulted arena, shadowed lighting, five animation states, and per-hit effects are integrated with readable card and intent panels. The measured replay held the 60 FPS cap through victory at 900×700, 1440×900 and 1920×1080 on the tested PC. |
| Phase 3: complete branching first act, rooms, rewards, economy and pacing | The Tideworks has eight floors and all seven room types. In matched tests, scored card choice won 15 of 24 fight-route runs compared with 10 of 24 for first-legal play. A market route with scored card choice won 18 of 24. Reference pacing and human playtests remain open. |
| Phase 4: three acts, saves, progression and difficulty framework | Playable from the Tideworks through Kilnward and the Mute Belfry, with original native 3D models for the late enemies and bosses. Both region crossings preserve the character's inventory and HP. Autosaves recover active fights and valid backups. Run history records results and unlocks four cumulative difficulty settings. Full runs won at every implemented difficulty in the scored market policy. Kilnward has the most defeats in the default-difficulty sample. |
| Phase 5: four characters and all final content counts, 20 difficulty levels and optional endgame | The preview has one character, 30 cards, three bosses and four difficulty settings. Additional characters, the remaining content counts and the optional endgame are scheduled here. |
| Phase 6: finished assets, animation, audio, settings/accessibility and Windows packaging | The standalone Windows preview uses the native 3D renderer. Both new boss models and their mechanics were inspected in the package. Each release encounter still requires finished models, animation, lighting, shadows, environmental depth and effects. Production art, audio, settings and wider performance checks remain open. |
| Phase 7: full validation, 10,000 map checks and representative complete runs when feasible, human playtests | All 10,000 structural map checks passed. A 384-run campaign matrix covered both routes at every implemented difficulty with exact replays. Human playtests and the release-scale automated matrix remain open. |

## Next task

Check route, shop and reward decisions in a full human playthrough before setting production balance targets. Furnace Cantor caused most Kilnward defeats. A lighter follow-up attack reduced boss defeats on both tested seed sets. Check why spending on potions and removal helped some earlier fights but yielded fewer final wins in the sampled market policy. Preserve the reviewed Carillon encounter and use its visual acceptance requirements as the standard for later assets.

## Known limits

- The two native engine and JavaScript reference implementations are separate; parity is checked for selected mechanics and one exact shuffle, not every seed and interaction.
- The earlier 2D boss illustration is concept art. The original procedural models, materials and motions run in a dedicated Godot 3D scene. Production art refinement and audio remain open.
- Campaign save version 4 restores compatible runs by replaying their decision journals. Rule or content changes that alter replay outcomes require a new campaign version or an explicit migration.
- The automated routes favor particular room types and buy the first affordable card. Human enjoyment, route preferences and deck diversity require player evidence.
- Direct observation of the pinned reference game's same-turn status and trigger exceptions remains outstanding; [GAME_RULES.md](GAME_RULES.md) records assumptions.
