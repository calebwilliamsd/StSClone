# Validation

## December 3, 2026 — campaign economy preview

- Verified 180 combat checks, 43 card checks, 76 run checks with the economy probes, and 22 save checks. All 10,000 structural map checks passed after merging the three identical pre-boss rest nodes into one. The sample contains 8,623 distinct route layouts and 7,732 room layouts. The prior version-4 seed-106 victory reproduced at 17 HP, including an exact journal round-trip. The scene test resumed a partially claimed version-5 reward with the same inventory and offers. Independent review checked v4 compatibility, second-click blocking and restore paths.
- At 900×700 in the native game, took the potion and then the card from the same reward and returned directly to the map. Discarding Spark Vial lowered the potion counter from one to zero. In the merchant, selecting Mark the Seam and canceling removal kept 114 gold and 10 cards. Buying the 110-gold Kettle Plate left 4 gold and one relic, and the offer disappeared. These were isolated graphical tests driven through the normal UI.
- In a native Kilnward fight, Ember Tonic raised HP from 48 to 56 and Wardglass raised Block from 0 to 10. Each button disappeared after use. The standalone Windows package launched at 900×700. In its Carillon showcase, selecting Hanging Weight highlighted the animated model and forecast 15 HP. Clicking the model applied that damage, spent 2 Energy and showed the impact number.

| Market policy and economy | Wins on seeds 200–247 | Wins on seeds 400–447 | Cards bought across both sets | Relics bought across both sets |
|---|---:|---:|---:|---:|
| Version 4, cards first | 7/48 | 9/48 | 137 | 0 |
| Version 5, cards first | 10/48 | 14/48 | 152 | 0 |
| Version 5, relics and supplies first | 16/48 | 17/48 | 20 | 71 |

The economy probes use the ordinary Bellkeeper starter deck on Pilgrim and the same route and combat heuristics. Both v5 policies take offered potions when there is space. The third policy also prioritizes merchant relics, potions and removal. All campaigns terminated and restored exactly from their journals. From the 384-run version-5 matrix, scored market play won 10/48 on Pilgrim, 7/48 on Dry lantern, 1/48 on Honed edges and 2/48 on Empty purse. On the last two oaths, the version-4 market policy had won 5/48 and 4/48. These results motivate checking late-run pressure with more adaptive policies and human play. They do not measure player preferences.

## December 3, 2026 — three-act Windows preview

- Exported a standalone x86-64 Windows executable with the game pack embedded and the Godot license notices alongside it. The export and packaged headless launch returned zero. Inspected the route map at 1440×900 and 900×700 and opened Run History at 900×700. In the packaged combat demo, Furnace Cantor's opening Scorch reduced HP from 64 to 60 and left three stacks. The next intent showed 8×2. Hollow Crown's Siphon left one Energy on turn two. Clicking Hollow Crown's model with Bell Hammer targeted dealt the forecast seven HP and spent one Energy. Both later bosses had distinct native models and region lighting. The Carillon recording remains `dist/Bellwrought-3D-Polish.mp4`.
- The native suites passed 174 combat checks, 43 card checks, 61 run checks with all probe options, and 22 save checks. The screen test recovered an exact active fight and oath history from backups after deliberate journal and ledger damage. It verified that the first post-recovery write retained the good backup, and that a terminal history write failure preserves the result and error until a successful retry. An independent review found these recovery gaps and confirmed the fixes.
- All 10,000 tested map seeds reproduced and passed structural checks. The sample produced 9,822 distinct route layouts and 7,732 distinct room layouts. The campaign's three region seeds use the same checked generator. The JavaScript comparison fixture also passed its 19 scenarios, 192 fights and nine adapter checks.

| Tideworks policy on seeds 100–123 | Act wins | Mean combat turns | Mean HP entering Carillon | Cards bought |
|---|---:|---:|---:|---:|
| Fight route, scored card choice | 15/24 | 4.24 | 59.5/64 | 10 |
| Market route, scored card choice | 18/24 | 4.56 | 61.8/64 | 22 |
| Fight route, first legal card | 10/24 | 4.50 | 55.5/64 | 10 |

The matched policies had each won 24 of 24 before the Tideworks adjustments. On the eight-seed three-act probe in the final preview, the market policy with the standard Bellkeeper deck won seed 106 through all 24 rooms and finished with 17 HP. All eight runs reached a terminal outcome and replayed exactly.

| Campaign oath | Fight-route wins | Market-route wins | Market-route defeats by act |
|---|---:|---:|---:|
| Pilgrim | 2/48 | 7/48 | 10 / 19 / 12 |
| Dry lantern | 1/48 | 6/48 | 12 / 22 / 8 |
| Honed edges | 0/48 | 5/48 | 20 / 18 / 5 |
| Empty purse | 0/48 | 4/48 | 20 / 18 / 6 |

The 384-run matrix used seeds 200–247, the ordinary starter deck and scored card choices. Every combat and final campaign snapshot replayed exactly through the native rules. The two regular Kilnward encounters averaged up to 8 net HP lost per fight. Furnace Cantor's baseline averaged 34.9 net HP lost and defeated 15 of 32 arrivals on the same seeds with the card-buying market policy. Reducing the follow-up attack from 10×2 to 8×2 lowered that to 32.6 net HP lost and 13 defeats. On seeds 400–447, that boss defeated 10 of 28 arrivals after tuning, down from 14. Full campaign wins for that policy rose from 6 to 7 on the first sample and from 6 to 9 on the second.

The market policy that also prioritized potions and removal won 5 of 48 and 4 of 48 on the two final samples. Those runs also bought fewer cards. Human balance, enjoyment and reference pacing remain unverified.

## Carillon visual gate and Tideworks pacing baseline

- Refined both combat models, vault materials and lighting, landing poses, and per-hit effects. The centered card hand and larger type distinguish card name, cost, rules, and keywords. Added health bars and separated enemy intent from targeting forecasts. Independent review of 900×700 and 1440×900 Windows renders found no Phase 2V blocker.
- At 900×700, dragged Hanging Weight onto the boss. It cost 2 Energy and dealt exactly 15 HP. Selected Hook and Brace to bring up its target ring and 4 HP forecast. Escape cleared the ring and left the boss at 93 HP. The updated full fight reached victory on turn 7 with 64 HP. The 25.1-second recording is `dist/Bellwrought-3D-Polish.mp4`.
- Measured 1,436 live frame intervals per replay on Windows with an RTX 3080, Godot 4.7.2 OpenGL, and a 60 FPS cap. The 95th percentiles were 16.68 ms at 900×700, 16.69 ms at 1440×900, and 16.68 ms at 1920×1080. None of the three captures contained a measured frame interval over 20 ms. This establishes frame pacing for the scripted demonstration on the tested machine.
- The first act now derives encounter composition and combat shuffle from the room and run seed. This removes the previous repeat pattern caused by selecting the encounter from low bits of the reward RNG. Bell Escort appeared in 12 of the 48 scored runs. Its two models and separate opening intents were also inspected in the Windows lab at 900×700. Native suites passed 168 combat, 43 card, and 38 act checks, plus the 1,025-seed map suite, route-to-reward integration, and 3D showcase.

| Policy on seeds 100–123 | Act wins | Mean combat turns | Mean HP entering the boss | Cards bought |
|---|---:|---:|---:|---:|
| Fight route, scored card choice | 24/24 | 4.19 | 62.0/64 | 10 |
| Market route, scored card choice | 24/24 | 4.40 | 62.9/64 | 22 |
| Fight route, first legal card | 24/24 | 4.74 | 58.5/64 | 10 |

The visible-information policies used the standard starting deck. All combats replayed exactly. Improvements in turn count and HP show some payoff for card choice, while every policy won every run in this sample. The market policy bought more cards and reached the boss slightly healthier. Human playtesting, first-act risk tuning, final production assets and Windows packaging remain open.

## Mandatory 3D demonstration and preserved first act

- Audited the prior combat lab. Its play surface consisted of 2D controls, a painted boss image, drawn scenery and color tints. The replacement is a separate Godot 3D world with a perspective camera, generated meshes and animation pivots, directional cast shadows, colored lights and layered vault geometry. The renderer consumes accepted combat events. Animation timers and geometry stay outside deterministic rules and RNG.
- Ran the native Carillon showcase to victory on turn 7 with 64 HP. Tested idle, attack, defend, damage and death presentation through the whole fight. In Windows at 1440×900, clicking the model and dragging Hanging Weight onto it each committed one play for 15 HP and 2 Energy from fresh fights. At 900×700, selecting the card highlighted the enemy, then Escape removed the highlight without changing HP or energy.
- Independent review found that damage was initially combined by actor. The renderer now stages hits in order, including both swings of Double Toll. New input can skip pending flourish frames. Defeat poses still settle, and the rules never wait for animation.
- Recorded and inspected the full 25.1-second Windows demonstration at 1440×900. The 60 FPS video shows separate ward impacts during Double Toll and the Carillon dropping to the floor at defeat. The recording is `dist/Bellwrought-3D-Demo.mp4`. This is the video's frame rate, not a measured interactive performance result.
- After the rendering change, 168 combat checks, 43 card checks, 33 act checks and the route-to-combat-to-reward scene check passed. The map suite verified 1,025 seeds, with 1,024 distinct layouts and no unreachable rooms. A visible-information policy starting with the ordinary deck won the eight-room Tideworks on seed 42, ending with 43 HP and 115 gold. This is one act sample. The map and reward loop draw on general route and deckbuilding conventions documented by [Mega Crit](https://store.steampowered.com/app/646570/Slay_the_Spire/). The Tideworks room layout and economy are original development values.
- Production art refinement, an independent visual acceptance decision, active play frame timing, final audio and a packaged Windows build remain pending.

## Phase 2 combat slice

- Godot 4.7.2 passed 168 combat checks and 43 Bellkeeper card checks. The combat suite includes 48 earlier fights, 833 accepted decisions and exact replay. Boss tests cover partial and full guard removal, Block expiry, Poison and Weak, triggered relics, and the attack forecast when player Vulnerable expires.
- The visible-information boss probe played both prepared decks over seeds 42–49. Guard Break won 8/8 in 3–5 turns with 46–57 HP and interrupted each charged attack it faced. Iron Ward won 8/8 in 7–9 turns with 62–64 HP and allowed up to two charges. All 16 replays reproduced the final state. These prepared decks establish two working combat strategies in this encounter. The sample contains no card rewards or run economy.
- Windows input and layout were inspected at 1440×900 and 900×700. On seed 42, Guard Break forecast 12 Block removed and 1 HP damage from Wedge Strike, then changed the boss intent to Interrupted on the hit. The following turn began at 64 HP. With Iron Ward, Quiet the Room reduced the forecast from 13×2 to 9×2. Rivercoat and Kettle Plate helped reach 18 Block. Both hits resolved and the following turn began at 64 HP.
- An independent read-only review checked boss ordering, relic timing, Godot parsing, and target interaction assumptions. No concrete fault was reported. Boss art provenance is recorded in [ART_DIRECTION.md](ART_DIRECTION.md). A packaged Windows build, complete acts, and independent human playtests remain pending.

## December 2, 2026

- Restored the checkpoint files without changing the pre-existing MASTER_SPEC.md or Prompts.txt. `node lab.mjs test` passes 19 scenarios (18 focused plus one replay/invariant suite), 192 isolated fights and 9 DOM adapter checks. `node lab.mjs build` produced the browser lab.
- Installed and launched the official portable Godot 4.7.2 Windows release. The native project imports without parse errors. The foundation headless suite passed 135 checks with zero failures: 48 isolated seeded fights, 833 accepted decisions, exact seed-42 shuffle parity with the JavaScript fixture, queue/event ordering, known numerical outcomes, card identity/resource invariants and exact final-state replay.
- Visually inspected the real native scene at 1440×900 and 900×700. With real mouse and keyboard input: selected a targeted Bell Hammer, canceled with Escape, targeted Gutter Chime for exactly 7 HP, repeated the enemy click with no second action, ended the turn with Space while a button had focus (turn 2, 59/64 HP), and double-clicked a target for exactly one further 7 HP hit. Repeated target selection at 900×700 worked. This is a manual combat-lab interaction check, not a full game playtest.
- An independent Phase 1 review identified a missing explicit queue, a focused-button Space shortcut risk and possible narrow-window clipping. The queue and shortcut were repaired, and 900×700 was inspected. A second review found the implemented queue ordering sound and identified a picker-focus Space edge case, which was guarded.
- The first Phase 2 item suite passes 155 native checks with zero failures. Copper Latch triggers once after the first played card moves to Exhaust, and Spark Vial consumes its slot before queued +2 Energy and one draw. Tests cover order, invalid/reused slots without mutation, content validation and replay. Independent read-only review found no concrete defect in those paths.
- In the native window, used Spark Vial and observed energy 3→5, draw-pile 5→4 and the potion button disappear. Played Tear the Clapper, then a Copper Splinter: its forecast was 3 HP, Gutter Chime went 22→19 HP, the exhaust pile increased and Copper Latch granted 1 Energy. A second Splinter changed Gutter Chime 19→16 HP with no second relic trigger. Space while the encounter picker was open left the turn unchanged.
- No complete runs, human enjoyment tests, production art/audio or packaged Windows build were verified.

## December 1, 2026

- Executed 18 focused combat scenarios and one seeded replay and invariant suite, all passing, in a JavaScript runtime. 192 isolated encounters completed across seeds 0–191, rotating through three original enemy configurations at 64 starting HP. The visible-state policy won 192. Across 4,404 commands, card IDs remained conserved, resources stayed valid and replay reproduced each final state, including the RNG.
- All 9 DOM-adapter checks passed using an instrumented fake DOM. Coverage includes mount, target selection, cancellation, repeated target clicks, turn advancement, invalid seed handling and restart.
- Browser rendering, real-time mouse/keyboard testing, Windows launch, performance, full runs, human playtests and independent review remain pending. Uniform wins in this small encounter fixture indicate a weak balance benchmark. The policy performs no run-level decisions.
- Windows terminal and desktop tools stopped before any native launch. The reference is documented reading; observed reference gameplay pacing and economy still need measurement.
