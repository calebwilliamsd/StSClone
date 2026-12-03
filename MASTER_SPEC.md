# MASTER SPEC — ORIGINAL ROGUELIKE DECKBUILDER

## 1\. Objective and execution priorities

Build a complete, commercially polished Windows PC roguelike deckbuilder that reproduces the mechanics, progression, strategic depth, pacing, replayability and satisfying combat of Slay the Spire as closely as possible, with an original identity. Use Slay the Spire 1 as the primary mechanical and structural reference and Slay the Spire 2 as the reference for presentation, animation, interface quality and game feel. Use original or appropriately licensed characters, names, illustrations, enemies, environments, audio, branding and code. Do not copy proprietary assets or source code without authorization.

Act as the autonomous lead developer and designer. Inspect the existing project and environment, select an appropriate native engine (prefer Godot unless another choice is justified), install dependencies where authorized, and use available terminal, graphical and development tools. Make routine decisions independently. Deliver a working game, not just a plan. Preserve existing user work and do not modify unrelated files or bypass permissions.

**Priority order:** mechanical correctness and playable builds; enjoyable combat and meaningful decisions; strategic depth, balance and exceptional synergies; art, readability, responsiveness and audio; full content scope and release polish. These determine development order, not permission to silently drop requirements. Make one excellent character and act before expanding. Avoid unrelated crafting, currencies, permanent statistical grinding or features that dilute the core loop.

Research reference mechanics through reliable documentation, lawful gameplay observation and developer materials before implementing major systems. Keep a compact fidelity matrix: reference behavior/version, intended behavior, testable criteria, verification and justified deviations. Do not silently simplify complex mechanics. If reference information is unavailable, document the assumption rather than claiming verified parity.

The game should evoke anticipation at rewards, tension before elites, satisfaction from improving a deck, relief after narrow survival, surprise at synergies, pride after victory and exhilaration from rare overpowered runs. Actual playtesting, not code volume or confident self-evaluation, is the measure of success.

\### Execution efficiency and reference accuracy



Establish verified numerical reference rules before implementing the corresponding systems. Pin the reference game version and document intentional deviations.



Produce a playable graphical combat loop as early as practical alongside the deterministic engine. Maintain immediate access to a working build throughout development.



Automated gameplay agents must make decisions using only information legitimately available to human players. Do not allow hidden future draws, encounter outcomes, or random-number state to distort balance conclusions.



Use targeted tests and small simulation batches during routine development. Reserve expensive comprehensive validation for substantial changes, milestone acceptance, and release.



Prioritize fixing observable gameplay deficiencies over expanding content, rewriting architecture, or producing additional documentation.



When several approaches satisfy the requirements, prefer the simplest implementation that preserves mechanical fidelity, extensibility, performance, and gameplay quality.



Evaluate progress through concrete improvements to the playable game rather than subjective numerical scores. Do not spend development resources attempting to prove perfection.



## 2\. Core mechanics, map and run economy

### Combat

Implement turn-based card combat with HP, block, energy, hand/draw/discard/exhaust piles, attacks, skills, powers, curses, statuses, rarities, upgrades, relics, consumable potions, multiple enemies, target selection and visible enemy intentions. Separate persistent deck changes from temporary combat cards. The player must understand legal actions, costs, targets and effects.

Match the primary reference's fundamental rules except where an intentional original mechanic requires a documented deviation. Verify numerical rules and effect ordering before coding; record them and create known-outcome tests for:

* Starting energy and draw, maximum hand size, reshuffling, discard, retention and energy reset.
* Damage formulas and rounding, block timing, strength/dexterity equivalents, vulnerability, weakness, poison, other damage-over-time effects, duration and stacking.
* Turn boundaries, enemy action order and intentions, targeting, multi-hit and area damage, simultaneous triggers, enemy death and victory/defeat timing.
* Card legality, variable costs, cost reductions, copying/creation, exhaustion, upgrades, automatic plays, extra turns, temporary/permanent changes, relic and potion activation.
* Reward rarity and pools, relic/potion distributions, shop prices, encounter selection, map placement, act transitions and difficulty modifiers.

Use an explicit deterministic action queue or event system with documented trigger priorities. UI previews and actual resolution must use the same rules. Test resulting game states, including modified damage into block, simultaneous triggers, draw into reshuffle, full hands, copied cards, death mid-attack, exhaust chains and energy refunds. Use reusable effects and explicit extensions for unusual mechanics instead of fragile global exceptions.

Allow earned, player-controlled infinite combos. Detect automatic non-progressing recursion and prevent software hangs without imposing arbitrary caps on legitimate scaling. Distinguish repeatable player decisions from an infinite execution bug.

### Map and progression

Every standard run has three complete acts, each ending in one major boss drawn from its act's pool. Recreate the vertical floor-by-floor branching map with multiple starts, merging/diverging routes, visible room types and boss. Players can inspect the whole current act before choosing a path. Display visited/current rooms and legal next nodes. Include normal combat, elites, mystery events, treasure, shops, rest sites, bosses, rewards, act transitions and an optional post-three-act endgame challenge.

Generate seeded maps using verified reference floor counts, connectivity and placement constraints. Every selectable node must be reachable and lead to the boss. Prevent illegal edges, isolated nodes and invalid room placement. Verify route diversity as well as structural validity.

Preserve the loop: combat → reward choice (including skip) → route choice → encounter → deck improvement → increasing challenge → boss. Implement gold, card/relic/potion rewards, potion capacity, shops with competing purchases and card removal, healing/upgrades at rest sites, consequential events and boss rewards. HP, deck, relics, potions, gold and run state must persist correctly between encounters and acts. Include death, victory and run statistics.

Benchmark pacing and economy against the reference: floors per act, combat duration/turns, reward frequency, relic acquisition, deck size progression, merchant purchasing power, healing, elite risk, damage and enemy HP progression, boss difficulty and total run time. Clearly distinguish measured reference values from proposed targets. Balance whole runs, not individual rooms in isolation; early fights should not be tedious and late fights should not rely on inflated HP.

## 3\. Characters, content and strategic depth

### Final content targets

|Content|Minimum|
|-|-:|
|Mechanically distinct playable characters|4|
|Unique cards per character|75|
|Neutral cards|30|
|Unique relics|150|
|Potions|35|
|Normal enemy types|40|
|Elite encounters|15|
|Major bosses|9 (3 per act)|
|Narrative events|50|
|Escalating difficulty levels|20|

Also include character-specific starting decks/relics, unlocks, achievements, run history, statistics and the optional endgame challenge. These are final release targets, not first-milestone requirements. Cosmetic renames, upgrades, recolors and trivial variants do not count as unique content. Do not silently reduce scope; report unmet requirements.

Each character must have an original visual identity, signature mechanics, distinctive animations, starting deck/relic, meaningful weaknesses and several viable strategies. Suggested concepts (replace if testing reveals better designs):

* **Revenant:** strength, self-damage, healing, exhaustion and risky offense.
* **Phantom:** poison, rapid attacks, combos, card draw and resource efficiency.
* **Artificer:** constructs, persistent mechanisms, energy manipulation and scaling.
* **Oracle:** stance switching, delayed effects, prediction and explosive combos.

Start with approximately 30 highly polished cards for one character. Design interconnected synergy networks, not isolated predetermined archetypes. Include standalone efficient cards, enablers, payoffs, scaling, defense, resource engines, emergency tools and rare run-defining discoveries. Analyze major connections among cards, relics and character mechanics; hybrid decks should emerge naturally. Cards should be useful across multiple strategies and vary in value with deck, route, health and upcoming boss. Do not require several specific rares for a mechanic to function. Reject redundant cards, universally dominant/inferior options, trivial number changes and complexity without meaningful depth. Provide readable card text, consistent keywords, upgrade previews and distinct art.

Every major choice should involve opportunity cost. Card rewards should pit immediate strength against future scaling, attack against defense, consistency against ceiling, synergy against coverage, and taking against skipping. Card removal and deck size must matter; draw and energy must be valuable. Common cards remain relevant; rare cards excite without always being optimal. Players adapt to available rewards rather than forcing builds. Routes trade immediate survival against long-term strength: healing, upgrades, elites, gold, rewards and boss preparation. Merchants and events offer attractive competing choices.

Enemies need recognizable behaviors, silhouettes and accurately communicated intentions. Encounters should test immediate damage, sustained scaling, defense, multi-target damage, status management, resource efficiency and deck consistency in different proportions. Bosses must be memorable mechanical and visual milestones, not merely larger HP pools. No one strategy should solve every encounter equally well. Conceal intentions only as part of an explicit mechanic.

## 4\. Balance, difficulty and power fantasy

Balance for enjoyable variation, skill expression and strategic diversity, not equal numerical power. Skilled decision-making should generally outperform weak play across comparable seeds. Some runs should be difficult, some competitive and rare runs absurdly powerful. The challenge is discovering and assembling exceptional combinations, not preventing them.

Support infinite/near-infinite combos, energy and draw engines, massive burst damage, exponential scaling, powerful defensive engines, exhaustion chains, status manipulation and unexpected relic interactions. Evaluate accessibility, consistency, opportunity cost and strategic impact before nerfing combinations. Distinguish exciting earned power from trivial dominant strategies, software hangs and genuine defects. Do not flatten exciting outliers to optimize averages.

Implement 20 cumulative difficulty levels comparable to Ascension, modifying encounter pressure, elites, bosses, healing, resources, reward efficiency and deck consistency. Use meaningful constraints, not numerical inflation alone. Document and verify each level. Persistent unlocks expand possibilities rather than grant mandatory permanent power.

### Intelligent balance testing

Use the actual gameplay engine in headless simulations. Implement a legal-action baseline, sensible heuristic policies (including aggressive, defensive and adaptive approaches) and stronger synergy-aware or search/planning policies where feasible. Policies should reason about lethal damage, incoming damage, block, scaling, draw, energy, synergy, deck consistency, card rewards/skip/removal, potions, elite risk, healing, routes, shops and boss preparation. Verify stronger policies generally outperform weaker ones on matched seeds. Random play is not evidence of human difficulty.

Start with small targeted batches; target at least 10,000 complete runs across representative characters, difficulties, seeds and strategies for release when computationally feasible. A complete run ends in victory or defeat. Record game version, policy, seed, sample count, runtime, outcomes and excluded/stalled runs. Use fixed benchmark seeds, separate unseen evaluation seeds and matched comparisons before/after changes. Report actual coverage and limitations.

Track win rates, deaths by floor/act/encounter, combat turns, damage taken, reward offer-conditioned card selection, skip/removal rates, relic performance, deck size/composition, archetype and hybrid diversity, healing and gold economy, energy efficiency, boss/elite difficulty, damage/block/cards played and energy generated per turn, scaling, boss defeat speed and frequency of extreme builds/infinites. Examine distributions as well as averages. Treat winning-deck correlations as diagnostic signals, not causation; control for seed, deck and opportunity where practical.

Investigate dominant strategies, ignored cards/relics, insufficient resources, unfair encounter pressure, obvious choices and extraordinary combos that are too common or inaccessible. Use targeted changes and baseline comparisons; preserve interesting strengths and weaknesses. Never optimize exclusively for bots or equate bot win rates with human performance. Do not invent reference statistics or simulation results.

## 5\. Visual direction, interface, animation and audio

### Mandatory 3D combat architecture

The final Windows game must stage combat in a genuine 3D environment. Render stylized fantasy geometry with a perspective camera, animated 3D models for the player and enemies, dynamic lights, cast shadows and visible depth across foreground, arena and background. Combat needs authored or procedural animation with clear poses and timing, plus responsive effects for attacks, defense, impacts and defeat. Card art, the HUD, menus and the branching map may remain 2D. The overall presentation must meet the standard of a native fantasy game and must not resemble a browser-based Flash game.

Separate the 3D scene, cameras, animation, lighting and effects from the deterministic combat model. Accepted actions and combat events drive presentation. Animation timing, effects and visual randomness must never alter gameplay outcomes or prevent valid input. Keep static images and temporary geometry to early gameplay development. Final combat requires coherent production models, materials and animation.

### Required 3D combat demonstration before content expansion

Before substantially expanding cards, encounters, rooms or acts, demonstrate one visually polished, playable native 3D encounter with an animated player and enemy. Show idle motion, a clearly staged attack, a defensive animation, a readable damage reaction and a death animation. Demonstrate smooth card selection and play, target indication and cancellation, and visible, synchronized impacts. Inspect the real build at representative sizes, exercise the complete fight and capture validation for animation, lighting, depth, shadows and responsiveness. The gate requires art direction and polish together with working code. A graybox, a 2D sprite demo, or a headless test alone does not satisfy it.

Create a cohesive original illustrated fantasy aesthetic with the craftsmanship and readability of the presentation reference. Use hand-painted atmospheric environments, stylized proportions, expressive characters, distinctive monster silhouettes, rich lighting/color, strong contrast, fantasy interface details, illustrated cards and consistent iconography. Give each act, character, elite and boss a recognizable visual identity.

Establish a concise visual style guide (palette, linework, lighting, proportions, composition, typography, icons, animation). Make representative combat, map and card mockups early. Validate a small asset set together before producing hundreds of assets; maintain consistent character designs across sprites, portraits, card art and animations. Use available authorized creation tools or licensed assets; track provenance. Development placeholders are permitted, release placeholders are not. No generic emoji, programmer rectangles, inconsistent stock images or unauthorized proprietary art/audio. If adequate asset tools are unavailable, report the limitation instead of declaring production art complete.

### Interface and game feel

The combat screen must clearly show HP, block, energy, hand, piles, relics, potions, enemy HP/intentions and active statuses. Show legal actions, costs, targets, projected damage where knowable and reasons a card is unplayable. Provide readable keyword/relic/potion tooltips, card enlargement, deck/pile inspection, upgrade previews and visible effect activations.

Implement smooth drag-and-drop and click-to-play, targeting arrows, safe cancellation, hand fanning/repositioning, hover transitions, animated draw/discard/exhaust, impact feedback, damage numbers, particles, tasteful screen shake, distinctive character/enemy attacks, reward reveals and map transitions. Make animations fast or adjustable without sacrificing clarity. Never allow rapid legitimate input to duplicate actions or corrupt state. Avoid unnecessary input delays. Support keyboard shortcuts, fullscreen/windowed mode, resolution settings, accessible UI scaling, animation speed and independent music/SFX controls. Ensure large hands, long descriptions and many statuses remain readable at multiple resolutions.

Target stable 60 FPS at 1080p on available target hardware. Measure frame times, loading and responsiveness. Inspect actual rendered combat, map, reward, shop, rest, event, deck and end-of-run screens. Test real mouse interactions, cancellation, targeting, repeated input and resizing. Do not judge visual quality solely from source code.

Provide original/licensed music for acts and bosses, environmental ambience, card play/draw sounds, offensive/defensive effects, enemy attacks, relic triggers, rewards and victory/defeat feedback. Mix for impact and clarity, avoid tiring repetition and persist independent volume settings.

## 6\. Technical architecture and milestone gates

Use a maintainable data-driven architecture separating authoritative gameplay simulation from UI/rendering, content, generation, saves, animations and audio. Use the same engine for graphical gameplay, regression tests, headless simulations and deterministic replays. Define cards, relics, potions, enemies, encounters and events in validated structured data where appropriate. Prefer simple reusable effects, not premature abstractions or duplicate rules.

Use independent seeded gameplay RNG streams where useful; rendering/audio must never change gameplay randomness. Record version, seed, character, difficulty, decisions, random outcomes and state transitions to reproduce compatible runs. Implement deterministic replay, combat logs, content validation and debugging commands to load any card, relic, potion, enemy, boss, act, difficulty or reproducible state without replaying an entire run.

Implement autosave/continue, versioned validated saves with safe writes, crash recovery where practical, run history, statistics, persistent unlocks and settings. Restore state and RNG exactly, test saves across major transitions and within combat where supported, and prevent silent corruption.

Work on the highest-priority incomplete milestone. Maintain a continuously playable build once the first slice exists. Test, balance and integrate visuals incrementally rather than postponing them until release.

|Phase|Deliverable and acceptance gate|
|-|-|
|1. Foundation|Deterministic combat engine, RNG, action queue, basic enemies/cards; numerical scenario tests and invariants pass.|
|2. Combat slice|One character, \~30 polished cards, several enemies/relics and a boss; graphical combat with targeting, tooltips and feedback; demonstrate multiple strategies in playtests.|
|2V. Mandatory 3D demonstration|One visually polished native 3D encounter with animated player and enemy, idle/attack/defense/hit/death motion, dynamic lighting and shadows, depth, impactful effects, and smooth card play. All other gameplay systems remain functional. This gate blocks substantial content expansion.|
|3. First act|Complete branching act with all room types, rewards, shop, economy, elites, rest sites and boss; valid maps and full-act playtests, reference pacing comparison. Resume expansion after Phase 2V.|
|4. Three acts|Complete runs with the first character, distinct native 3D region and boss encounters, saves, progression and difficulty framework. Verify cross-act state and combat recovery, run balance and the packaged Windows preview.|
|5. Content expansion|Four characters and all final content counts, difficulty levels and optional endgame; distinct mechanics, multiple viable strategies and verified interactions.|
|6. Production polish|Cohesive finished 3D environments, animated 3D character and enemy models, lighting/shadows, polished combat effects, audio, settings, accessibility and Windows packaging. Verify usability and performance and finish all placeholder assets.|
|7. Release validation|Broad tests, simulations, playtests, independent review, regression fixes and verified packaged build; report evidence and outstanding gaps.|

At each gate demonstrate the build, preserve a stable checkpoint and record evidence/gaps. Do not advance merely because code compiles. Subjective enjoyment requires actual playtesting and ideally human feedback; if unavailable, mark subjective acceptance provisional rather than fabricate it. Continue useful authorized technical work without waiting for routine approval; identify genuine blockers.

## 7\. Autonomous improvement and verification

Initialize or use existing Git. Inspect repository, branch, build and test status before changing files; preserve user changes.

### Usage-efficient agent and model routing

The user wants to conserve model allowance while maximizing finished game quality. Default to GPT-6.2 Sol at High reasoning (or the closest available equivalent) as the lead and primary implementer. Use Medium reasoning for bounded, routine work; reserve the strongest available reasoning model (e.g., Astra High/Extra High or Pro, where supported) for decisions that genuinely benefit from it. The following are preferred assignments, not prerequisites or claims about model availability:

| Agent / task | Preferred model and effort |
|---|---|
| Lead: milestone planning, integration, ordinary architecture and implementation | Sol High |
| Gameplay engineer: combat engine, action ordering, complex card/relic interactions | Sol High; escalate difficult core design problems |
| Gameplay worker: map generation, shops, saves, routine content, packaging | Sol Medium; High for complex cases |
| Game designer: card synergies, character identity, enemies and bosses | Sol High; stronger model for a focused design review if needed |
| Balance worker: simulation scripts, data collection, benchmark runs | Sol Medium |
| Balance reviewer: interpret difficult results, dominant strategies, economy and synergy tradeoffs | Sol High; stronger model for unresolved systemic issues |
| Art/UX worker: asset integration, UI, animation and graphical testing | Sol High; Medium for repetitive asset processing; use authorized asset tools |
| QA worker: regression tests, scenario reproduction, content validation | Sol Medium; High for difficult interactions |
| Independent reviewer: core architecture, milestone audits, difficult debugging | Sol High by default; strongest available High/Extra High when justified |

Treat roles as responsibilities, not mandatory separate agents. Keep the lead responsible for integration. Execute sequentially when efficient; normally use at most one or two concurrent workers with bounded tasks and non-overlapping files. Do not spawn every role, duplicate analyses, or use maximum reasoning for routine edits. Provide workers only the relevant requirements, interfaces, files and acceptance tests. Use deterministic local scripts, not model calls, to execute large simulation batches. Prefer targeted tests during development and reserve comprehensive runs for meaningful milestones.

Escalate narrowly for high-risk architecture decisions, unresolved reproducible defects, difficult emergent balance issues or consequential milestone audits. First collect the failing case, evidence, prior attempts and a specific question. Once resolved, return routine implementation to the default model. Do not spend scarce high-effort usage on repetitive content or documentation. Do not assume model switching, subagents, or quota visibility are supported; if unavailable, continue with the current model and separate implementation/review passes. For a useful manual escalation, record the precise issue and recommendation in PROGRESS.md without blocking unrelated work. Respect actual usage and execution limits; never invent quota or cost figures.

### Iteration loop

1. Reread relevant requirements and audit the real playable build. Identify the highest-impact deficiency or missing milestone.
2. Establish evidence, baseline, expected improvement, validation method and regression risks; implement a focused change.
3. Run targeted tests, relevant simulations and graphical playtests/inspection where applicable; compare with baseline and independently review substantial changes.
4. Fix regressions, checkpoint stable improvements in Git, update compact progress records and repeat within actual execution limits.

Every substantial iteration must yield a verified improvement, useful finding or reduced uncertainty. After three failed attempts at the same problem, investigate the root cause and reconsider the approach. Avoid rewrites without evidence, speculative optimizations, excessive documentation, redundant reviews and repeatedly running unchanged expensive tests without purpose. Prioritize actual gameplay over code volume, test count or self-reported progress. Revert or revise unacceptable regressions.

### Test and playtest requirements

Automated tests must cover every implemented card/relic/potion effect, upgrades, damage/block, energy, card movement, enemy behavior, intentions, trigger ordering, statuses, map/encounter/reward generation, shops/events, saves, seeds, difficulty, progression, victory and defeat. Assert resulting game states and numerical outcomes. Add regressions for repaired bugs where practical. Use randomized/property tests for legal actions, card conservation (accounting for intentional creation/removal), valid resources, termination of automatic resolution, map reachability, reward pools, save round-trips and replay. Test multi-effect edge cases, valid infinites, malformed content and rapid UI input. Ensure no unexplained missing cards, invalid energy, deadlocks or blocked progression.

Launch the real graphical game after meaningful changes. Inspect and play full runs where tools support it. Compare combat speed, decision density/complexity, reward excitement, enemy pressure, progression, strategic flexibility, power scaling, visual quality, readability and responsiveness against observed reference gameplay. Record specific defects and reproduction steps. Provide playable builds for human feedback at major milestones when possible. Automated tests establish correctness and provide balance evidence, not proof of fun.

### Lean persistent project state

MASTER\_SPEC.md is the sole authoritative user specification. Generate and maintain concise supporting records, not redundant paperwork:

* **AGENTS.md:** short workflow, repository conventions and pointer to this spec.
* **PROGRESS.md:** requirement checklist (not started, partial, untested, verified, failed, blocked/deferred), current milestone, next task and known issues.
* **GAME\_RULES.md:** numerical rules, fidelity matrix and architecture decisions.
* **ART\_DIRECTION.md:** compact style guide and asset provenance.
* **VALIDATION.md:** actual dated tests, simulations, performance, playtests and baseline comparisons; link large generated results separately.
* **README.md:** build/launch/test/simulation commands and recovery steps. Git history serves as changelog.

Create other records only when useful. Never mark requirements verified without evidence or delete unmet requirements to inflate progress. At interruption preserve the latest working state, actual results, blockers, exact next task and commands to resume. A subsequent agent must be able to reconstruct progress from this spec, records and repository. Continue independently within available execution limits; do not claim work continues after a session ends.

## 8\. Release acceptance and deliverables

Release readiness requires evidence. A polished prototype is an intermediate milestone, not a completed game. All requirements remain in scope unless the user explicitly changes them.

### Release gates

* Packaged Windows build verified to launch on available target hardware; complete three-act runs and reliable save/continue.
* All four characters, content targets, difficulty levels, progression and optional endgame functional; multiple strategies per character and demonstrable extraordinary synergies.
* All implemented card/relic/potion effects covered by tests; relevant interaction/regression suites pass; zero known critical or game-breaking defects.
* At least 10,000 generated maps validated structurally, with no unexplained invalid maps; at least 10,000 complete automated runs across representative configurations when computationally feasible, with actual sample sizes and limitations reported.
* No unexplained deterministic replay divergences in tested scenarios; save/load regression tests across major run phases; successful complete runs demonstrated with every character and functionality verified at every difficulty.
* Cohesive original/licensed production art, animation and audio; no unfinished release placeholders; readable, responsive UI at representative resolutions; measured performance.
* All final combat encounters use genuine perspective 3D environments, animated 3D player and enemy models, dynamic lighting and cast shadows, visible environmental depth and polished effects. Verify the Phase 2V demonstration in a native Windows build and inspect representative release encounters at target resolutions.
* Reference pacing and economy, meaningful choices, strategic diversity and rare powerful builds evaluated through simulations and actual playtests; human enjoyment clearly distinguished from automated correctness.

### Quality evaluation

|Dimension|Weight|
|-|-:|
|Gameplay enjoyment|25%|
|Mechanical fidelity|20%|
|Strategic depth|15%|
|Balance and build diversity|15%|
|Visual quality|10%|
|Responsiveness and game feel|10%|
|Stability|5%|

Aspirational quality is 95/100, not a guaranteed outcome or substitute for acceptance gates. Use this rubric to organize evidence and prioritize gaps. If giving scores, identify evidence and uncertainty, distinguish measured facts from subjective judgments, and leave unverifiable items unrated. Do not invent a weighted total when evidence is insufficient. A high score never overrides a critical defect. Explain concrete shortcomings relative to the reference and whether human playtesting occurred.

Deliver the working game, launchable Windows build, complete source/data, original or licensed assets and provenance, build instructions, automated test suite, simulation tools, balance/validation evidence, concise documentation and Git history. Document remaining defects, limitations, unmet requirements and exact resumption steps if unfinished. Verify the packaged game rather than assuming editor success implies release success.

**Begin implementation immediately.** Follow the phased roadmap, use available authorized tools, test actual gameplay and fix the highest-impact deficiencies. Maintain a playable build and continue within execution limits. Do not stop merely because a prototype launches, content counts are met or tests pass. Never fabricate results, claim perfection or silently cut scope. The goal is an exceptionally enjoyable, mechanically faithful, original deckbuilder, not the most impressive completion report.

