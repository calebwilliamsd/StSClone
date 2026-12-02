# Validation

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
