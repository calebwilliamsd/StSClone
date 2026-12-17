# Validation

**Correction, December 10, 2026:** the relic entries from campaign version 74 to 90 gave combined clears out of the wrong total. They divided each version's clears by the campaigns played on both versions together, so win rates looked half as high as they were. The clear counts, the comparisons and the pass results were right. The totals below are now per version, and the eight most recent were recounted from the report logs.

## December 16, 2026 — Production interface and illustrated cards

- No rules, balance, cards or save version changed.
- Every screen was photographed before and after at 1440×900 with the new `tests/ui_gallery.gd`: title, how to play, library, map, rest, merchant, event, treasure, rewards, boss reward, defeat, deck, card removal, potions, records, settings, pause and a fight. The main screens were also inspected at 900×700, at 1152×720 and at the 150% interface size.
- New `test_room_layout.gd` lays out seven rooms at 108 window sizes each, 756 in all, and checks that the panel stays inside the window. It was written after the new rest site crashed the game at certain window heights: the scroll bar appeared and disappeared without end. The test crashes on that code and passes on the repair.
- At the 150% interface size the first versions hid enemy health behind the hand, ran the Settings window off the screen and cut off the map panel. All three were repaired and inspected again.
- `test_combat_display.gd` checks that every campaign card fits its frame and has its own picture. The deck check in `test_mothbinder.gd` now reads the card view that replaced the text list.
- All 36 suites pass on the finished code.
- The exported Windows game opened on the new title screen in a separate test profile. The same packaged files, loaded with the editor build of the engine, resumed a saved fight. The exported game itself was not played through by hand.
- `tests/showcase_3d.gd`, a recording script outside the test suites, still measures parts of the old fight layout and was not updated or run.
- No independent review or human playtest of this pass has been done.

## December 15, 2026 — Visual pass: models, movement, rooms and the route map

- No rules, balance, cards or save version changed.
- All 41 lab fights were photographed before and after with `tests/visual_gallery.gd` at 1440×900, and attack frames were checked on 12 fights. The route map was checked at 1440×900 and 900×700.
- `test_act_screen.gd` now checks the map guide text, that the arrow keys reach every open room without entering one, and that a number key enters the matching room.
- Campaign fights now use one row of controls and one status row, so the 3D view is 424 pixels high instead of 329 in a 1440×900 window. The fight screen was inspected at 1440×900 and 900×700.
- Campaign cards have a coloured header, a faint type emblem and a cut-stone cost. `test_combat_display.gd` confirms every card still fits its frame.
- All 31 suites pass on the finished code.
- Frame rate with the limit off on this PC at 1440×900: 253 to 529 frames per second over seven fights with up to 370,000 triangles in a frame. Opening a fight took 31 to 90 ms.
- The exported Windows game opened on the new map and resumed a saved fight with the new models and layout, run in a separate test profile.
- Not checked: other graphics cards, an independent visual review and a human playtest.

## December 15, 2026 — Difficulty rises act by act (version 133)

- Playtest at version 132 (`bench_losses.gd`, 80 seeds per character): 55% to 75% of runs ended at the first act's boss, so most runs never saw acts 2 and 3. The Sluiceheart and the Drowned Carillon alone ended about half of all runs.
- Version 133 scales enemies by act instead: 100% HP and no extra damage in act 1, 130% HP and +1 damage in act 2, 200% HP and +4 damage in act 3. The Mothbinder starts with 4 less HP (42). Older saves keep their enemies and HP.
- `test_rule_bending.gd` adds two checks (each act's toughness, and starting HP). `test_act_run.gd` and `test_mothbinder.gd` expect the new values. All 31 suites pass.
- `bench_losses.gd` on Final measure from seed 5000, 160 seeds per character, synergy bot, at version 133: Mothbinder 16.3%, Glasswright 11.3%, Starreader 8.1%, Bellkeeper 8.1%, 10.9% on average. Runs now end 25% in act 1, 37% in act 2 and 27% in act 3; about a third of runs that reach act 3 win. Tried: 105/140/175% with +0/+1/+3 (14% average, act 3 too easy) and 105/140/200% (8% average).

## December 15, 2026 — Tougher enemies (version 132)

- Version 132 raises every enemy's HP to 130% (rounded) and adds 1 to enemy attack damage on top of the Oath, capped at 12. The Mothbinder starts with 10 less HP (46) and the Starreader with 12 more (77) so the four characters land near the same win rate. The Bellkeeper stays at 64 and the Glasswright at 66. Older saves keep their enemies and starting HP.
- `test_rule_bending.gd` adds three checks: enemy HP scales with rounding and a bad percent is refused, version 132 runs pass the tougher settings while older runs do not, and starting HP per character. `test_act_run.gd`, `test_mothbinder.gd` and `test_belfry_events.gd` now expect the new attack bonus and Mothbinder HP. All 31 suites pass.
- `bench_card_pool.gd` on Final measure from seed 5000, 400 seeds, synergy bot, at version 132: Mothbinder 17.2%, Glasswright 10.2%, Starreader 4.2%, Bellkeeper 9.0%, about 10% on average. At version 131 the same bench gave 46.2% to 37.5% and above for every character. Tried and rejected: 140% HP with +2 damage (Starreader 0%, Bellkeeper 1.5%) and 120% with +1 (Mothbinder 41%).

## December 15, 2026 — Bellkeeper rule-bending cards (version 131)

- Version 131 rewrites 16 Bellkeeper cards with rule-bending effects (Twin and Refract Peals, Turncoat, swapped Block, stolen Strength, Fate, skipped moves, Autoplay). Older journals keep the old cards through `card_revisions.gd`.
- `test_rule_bending.gd` adds four Bellkeeper checks: old saves keep the old cards, Breach Plate trades Block, a Peal twins Bellows Ram's Strength steal, and a fight with the new cards replays exactly. `test_combat.gd` pins version 130 cards for its old Ratchet Step and Breach Plate checks, and `test_act_screen.gd` reads Deep Toll's new text. All 31 suites pass.
- `bench_card_pool.gd` on Final measure from seed 5000, 400 seeds, synergy bot: Bellkeeper 30.8% at version 130, 42.8% at version 131.

## December 15, 2026 — Starreader rule-bending cards (version 130)

- Version 130 rewrites 24 Starreader cards and adds Fate (an enemy loses again, at the next dawn, the HP it lost since the mark, up to a cap). Omens may now hold Mirror, Twin, Refract, Autoplay, Intent hit and Fate. Older journals keep the old cards through `card_revisions.gd`.
- `test_rule_bending.gd` adds five Starreader checks: old saves keep the old cards, Fate tracks loss after the mark, Fate strikes at dawn for its cap and clears, an Omen can twin the next turn's first card, and a fight with the new cards replays exactly. `test_combat.gd` now finds its Unseal opener among skills too. All 31 suites pass.
- `bench_card_pool.gd` on Final measure from seed 5000, 400 seeds, synergy bot: Starreader 28.8% at version 129, 37.5% at version 130.

## December 15, 2026 — Glasswright rule-bending cards (version 129)

- Version 129 rewrites 35 Glasswright cards with rule-bending effects and adds Refract (the next Attack hits every enemy). Version 128 and older journals keep the old cards through `card_revisions.gd`; `test_glass_furnace.gd` and the version 35 save check in `test_glasswright.gd` now pin version 128 cards.
- `test_rule_bending.gd` adds six Glasswright checks: old saves keep the old cards, Refract spreads one hit and only the named count, Set the Mold charges a Refract per Shard, the text reads plainly, and a fight with the new cards replays exactly. All 31 suites pass.
- `bench_card_pool.gd` on Final measure from seed 5000, 400 seeds, synergy bot: Glasswright 29.5% at version 128, 46.2% at version 129.

## December 15, 2026 — Mothbinder rule-bending cards (version 128)

- 62 Mothbinder cards change; their version 127 values are in `card_revisions.gd`. Sixteen new card effect kinds are validated, shown in card text and scored by both test bots.
- `test_rule_bending.gd` adds 28 checks. `test_mothbinder_brood.gd` now checks the version 127 cards it was written for. The card text of every card still fits its frame.
- `bench_card_pool.gd` on Final measure from seed 5000, 400 seeds, synergy bot: Mothbinder 26.2% at version 127, 69.5% at version 128. Enemy toughness is tuned once every character is reworked.

## December 15, 2026 — Kindred relics (version 127)

- The six bargains from version 90 and the twelve character relics from version 91 leave new runs, and 18 Kindred relics replace them; the starting relics stay. All twelve character relics are rule relics: Echo Clapper, Splinter Quiver, Tolling Hammer (Bellkeeper), Shardstorm Lens, Overheated Core, Mirror Kiln (Glasswright), Silk Loom, Carrion Bloom, Chrysalis Pin (Mothbinder), Candle Stub, Tallow Crown, Eclipse Glass (Starreader). The bargains are Red Ledger, Twinned Soul, Debt Collector, Glutton's Spoon, Hermit's Lantern and Sleepless Eye. A new `_on_enemy_fall` hook in `combat_rules.gd` runs the relics that act when an enemy dies.
- `_bargain_offer` now skips retired bargains, so a version 127 boss only offers the new ones.
- `test_kindred_relics.gd` adds 116 checks. All 30 suites pass.
- `bench_card_pool.gd` on Final measure from seed 5000, 400 seeds, synergy bot, version 126 to 127: Bellkeeper 32.0% to 30.8%, Glasswright 28.0% to 29.5%, Mothbinder 26.8% to 26.2%, Starreader 29.5% to 28.8%. No relic was weakened.

## December 15, 2026 — Wayside relics (version 126)

- The 24 shared relics from versions 86 to 89 leave the pools of new runs and 24 Wayside relics replace them. Twelve act between fights. Relics on merchant, event, rest and victory triggers may now use `max_hp`, `upgrade`, `potion`, `remove_basic` and `duplicate` as well as gold and healing; older relics only ever used gold and healing, so older saves play the same. `remove_basic` takes a random starting Strike or Defend and never leaves fewer than 5 cards; `duplicate` copies a random card that is not one. Six are rule relics: Steady Drip (enemy Poison wears down only on odd turns), Sapper's Ring (hits count double against Block), Pinfeather Charm (2 Block per 0-cost card), Overcharge Coil (4 damage per unspent Energy), Stoic Mask (enemy hits deal 2 less while you have no Block) and Spite Lens (Weak or Vulnerable you gain goes to every enemy too).
- Retired relics carry `retired_in` 126. The elite reward check in `test_campaign_relics.gd` now uses Trophy Hook, since Bounty Ledger has left new runs.
- `test_wayside_relics.gd` adds 85 checks. All 29 suites pass.
- `bench_card_pool.gd` on Final measure from seed 5000, 400 seeds, synergy bot, version 125 to 126: Bellkeeper 28.8% to 32.0%, Glasswright 29.5% to 28.0%, Mothbinder 28.2% to 26.8%, Starreader 29.8% to 29.5%. The planned balance pass is called off: the owner asked that no relic be weakened.

## December 15, 2026 — Lantern relics (version 125)

- The 36 shared relics from versions 80 to 85 leave the pools of new runs and 36 Lantern relics replace them. Ten are rule relics: Spillway turns healing past full into Block, Quickwater Charm wears off your Weak, Vulnerable, Poison and Scorch twice as fast, Steeping Jar adds 3 damage per turn held to Retained attacks, Spinning Top draws 2 when you play your last card (twice a turn), Dinner Gong deals 1 damage to every enemy per card played at the end of your turn, Second Shadow saves you once a fight at 1 HP with 15 Block, Cracked Loupe raises Vulnerable to 75%, Numbing Net makes poisoned enemies hit 2 softer, Ember Heart turns healing into damage to the enemy with the most HP, and Glass Knuckles adds 2 to your hits and 1 to enemy hits. Three new effect kinds: `temper_hand` (upgrade the hand for the fight), `hand_guard` (Block per card in hand) and `steal_block` (take an enemy's Block).
- Retired relics carry `retired_in` 125. The Ballast relic test now checks pools at version 124.
- `test_lantern_relics.gd` adds 151 checks: validation, pools, six turns with each relic, and known outcomes for 15 relics. All 28 suites pass.
- `bench_card_pool.gd` on Final measure from seed 5000, 400 seeds, synergy bot, version 124 to 125: Bellkeeper 28.5% to 28.8%, Glasswright 29.2% to 29.5%, Mothbinder 26.0% to 28.2%, Starreader 26.2% to 29.8%. The gap to 25% is left for one balance pass after the last relic batch.

## December 15, 2026 — Ballast relics (version 124)

- The 36 shared relics from versions 74 to 79 leave the pools of new runs and 36 Ballast relics replace them. Ten are rule relics: Ballast Keel keeps a third of your Block between turns, Mourning Veil wounds every other enemy by a fifth of a fallen enemy's maximum HP, Changeling Bead draws when you switch card types (twice a turn), Undertow Charm treats Weak enemies as Vulnerable, Fulcrum Weight adds Dexterity to attack hits, Cinder Pollen pairs Poison and Scorch, Envy Gauge gives you half of every enemy's Block, Grievance Ledger adds HP lost on the enemies' turn to your next hit (up to 15), Kiln Mouth deals 3 damage per exhausted card, and Morning Coin cuts the hand's cost on odd turns until you play a card. Two new effect kinds: `clone_last` (Signet Mold, Wax Stamp) and `redraw` (Shuffler's Glove).
- Retired relics carry `retired_in` 124. The Clockwork relic test now checks only the relics retired at version 123, and the Pearl Diver check allows a pickup relic that adds a potion slot.
- `test_ballast_relics.gd` adds 154 checks: validation, pools, six turns with each relic, and known outcomes for 15 relics. All 27 suites pass.
- `bench_card_pool.gd` on Final measure from seed 5000, 400 seeds, synergy bot, version 123 to 124: Bellkeeper 27.5% to 28.5%, Glasswright 26.0% to 29.2%, Mothbinder 25.2% to 26.0%, Starreader 27.8% to 26.2%. A first build with half-Block Ballast Keel, quarter-HP Mourning Veil and every-turn Morning Coin measured 28.8%, 29.0%, 26.2% and 26.8%, so those three were toned down. The remaining gap to 25% is left for one balance pass after the last relic batch.

## December 15, 2026 — Clockwork relics (version 123)

- The 33 oldest shared relics (introduced through version 73) leave the pools of new runs and are replaced by 34 rule-bending relics. Eight are **rule relics** with no trigger of their own: Borrowed Hour returns unspent Energy doubled two turns later, Twice-Brewed Cork makes the first potion work twice, Inverted Prism turns self-inflicted HP loss into double Block, Shepherd's Crook carries overkill to the weakest enemy, Resonance Fork repeats the 5th card each turn, Grudge Mirror reflects HP lost to an attack, Overflow Valve turns Block above 10 into damage to all, and Glass Lung gives Block for cards left in hand. The other 26 reuse the alchemy effects on fixed turns or first events: sleeping enemies, kept hands, replayed turns, delayed blasts, stolen Strength, debuffs moved onto an enemy.
- Retired relics carry `retired_in` 123, so saved runs keep their relics and rules. Rule relics use the `rule` trigger with no effects; combat builds a `rules` map and adds `borrowed`, `forkPlays` and `grudge` state only when a held relic needs it.
- `test_clockwork_relics.gd` adds 171 checks: validation, pool counts and names, old pools, six turns with each relic, and known outcomes for 13 relics. The distinct-relics check in `test_combat.gd` now keys rule relics on their rule, and the exhausted-pool event check takes the pool at the fixture's version. All 26 suites pass.
- `bench_card_pool.gd` on Final measure from seed 5000, 400 seeds, synergy bot, version 122 to 123: Bellkeeper 24.2% to 27.5%, Glasswright 21.8% to 26.0%, Mothbinder 21.8% to 25.2%, Starreader 26.8% to 27.8%. All four sit within 3 points of the 25% target. Later relic batches replace versions 74 to 91 the same way.

## December 15, 2026 — Alchemy potions (version 122)

- All 35 potions were replaced for new runs. Each new potion bends a rule of the fight instead of adding a plain number: Bottled Yesterday returns last turn's cards free, Echo Draught resolves your last card again, Lullaby Syrup makes an enemy skip its next move, Quicksilver cuts the cost of your hand, Amber Syrup keeps your hand, Credit Brandy borrows Energy from next turn, and Slow Balm, Patience Tea, Kindling Jar and Bottled Storm pay on later turns. Older saves keep the earlier potions, which carry `retired_in` 122 and leave the pools of new runs.
- Combat keeps an `alchemy` record only when a held potion needs it, so fights without these potions keep their exact state. The combat view shows that record, and a sleeping enemy shows "Asleep" as its intent.
- `test_alchemy_potions.gd` adds 161 checks: content validation, the retired pool, every potion drunk on turn 1 without breaking the fight, and known outcomes for Bottled Yesterday, Echo Draught, Lullaby Syrup, Quicksilver, Amber Syrup, Slow Balm and Mimic Wine. All 25 suites pass.
- The test bots value and use every new potion. A diagnostic of 100 Bellkeeper campaigns showed Turnabout Tonic, Rot Bloom, Shatterglass Tonic and Breaker Oil held for whole runs, so each now works without setup.
- `bench_card_pool.gd` on Final measure from seed 5000, 400 seeds, synergy bot: Bellkeeper 31.8% to 25.0%, Glasswright 26.2% to 23.0%, Mothbinder 27.2% to 23.0%, Starreader about 26% to 26.8%. The old pool's fight-long Strength, Dexterity and large heals were worth more to the bot than the new rule-bending potions. The 25% target is now close for all four; relic work comes next and will move these again.

## December 15, 2026 — Bellkeeper rework (version 121)

- Seven Bellkeeper cards were rebuilt so its exhaust, Vulnerable and Copper Splinter plans feed each other. **Recast** returns the newest exhausted card to hand, free this turn (Salvage Run, Lost Wax Casting). Split the Seam, Ring the Fault and Bring It Down deal more damage for each Vulnerable stack on the target. Singing Copper and Copper Mail make Splinters and add Vulnerable or Block each time a Splinter is played.
- `test_bellkeeper_cards.gd` still passes all 324 checks against version 120's cards through `card_revisions.gd`. `test_bell_foundry.gd` adds 14 checks for the new rules and cards, including a replay check.
- Three test helpers played older-version fights with current card values, which only showed once a Bellkeeper card changed type. `test_act_run.gd` and `test_act_screen.gd` now build those fights from the run's own version.
- `bench_card_pool.gd` on Final measure from seed 5000, 1,000 seeds: version 120 won 31.4% and version 121 wins 32.6%. A starting HP cut of 6 brought 400 seeds to 25.0%, but the Bellkeeper's 64 HP is written into about a hundred test checks, so that change is left for a separate pass.

## December 15, 2026 — Starreader rework (version 120)

- Thirteen Starreader cards were rebuilt around two new uses for the Omen queue. **Wax** raises the damage and Block of every waiting Omen (Moonwash, Winding Key, Brass Pinion, Escapement, Long Fuse, Overwind, and Clockwork Heaven at the end of each turn). **Burn** removes Omens from the front without resolving them, and a Far Omen counts as two (Kindle the Chart, Ash Ward, Wildfire Map, Burn the Chart). Ember Almanac waxes the Omens left after a burn and Pyre of Stars hits every enemy for each Omen burned, so the two plans feed each other and the Far Omen cards.
- `test_starreader.gd` still passes all 250 checks against version 119's cards through `card_revisions.gd`. `test_star_chart.gd` adds 17 checks for the new rules and cards, including a replay and save check.
- `bench_card_pool.gd` on Final measure from seed 5000, 1,000 seeds: version 119 won 26.9%; the first build of version 120 won 21.5% (400 seeds). Wax amounts and Burn payoffs were raised a little and starting HP rises from 61 to 65, for 26.0% (260 of 1,000).

## December 15, 2026 — Glasswright rework (version 119)

- Eighteen Glasswright cards were rebuilt around a third plan beside Temper/Kept Block and Heat: **Glass Shards**, free 4-damage attacks that exhaust. Polish the Bevel, Undercut, Bright Seam, Cinder Etch, Set the Mold, Sun Furnace and the Temper, Kept and Brim bonuses on Quench Seal, Afterglow and Rivet Lens make Shards. Glass Filament, Deadlight Lens, Flue Draft, Glass Umbrella and Blowback grow with each Shard played this fight. Laminate (Block per Shard) and Set the Mold (Heat per Shard) tie Shards to the Block and Heat plans, Thermal Mass turns kept Block into Heat each turn, and Refractory Shell raises the Heat cap above 6.
- `test_glasswright.gd` still passes all 260 checks against version 118's cards through `card_revisions.gd`. `test_glass_furnace.gd` adds 18 checks for the new rules and cards, including a replay and save check.
- `bench_card_pool.gd` on Final measure from seed 5000: version 118 won 28.2% (400 seeds); version 119 wins 26.4% (264 of 1,000). The synergy bot won 26.2% against the plain bot's 25.5% on the same 400 seeds. The first build won 20.8%, so the Glass Shard's damage went from 3 to 4.

## December 15, 2026 — Mothbinder rework (version 118)

- The Mothbinder's 70 non-starter cards were rebuilt around three plans that feed each other: Patterns (the order of your last cards), Plague (Poison and Spread) and Molting (Pupate, which sets a card aside to return upgraded and free). Spore Count, Threadbare, Silk Husk and Loom of Hours join the plans. Rarities are now 31 common, 27 uncommon and 15 rare.
- `test_mothbinder.gd` still passes all 243 checks against version 117's cards through `card_revisions.gd`, so saved runs replay unchanged. `test_mothbinder_brood.gd` adds 27 checks for the new rules and cards, reading tuned values from the card list.
- `bench_card_pool.gd` on Final measure, seeds 5000 to 6599: version 117 won 35.9% (1,000 seeds); version 118 wins 26.0% (416 of 1,600). The other three characters measured 25.5% to 31.8% on 400 seeds each at version 118.
- The first build won 60%. Damage, Block and Poison outside Pattern bonuses were cut by about 30%, Pattern bonuses were raised, Patterns were changed to read the last cards across turns, the two cheapest Pupate cards now wait two turns, and Moth Balm, Smothering Dust and Night Dust were trimmed. Starting HP drops from 62 to 56 from version 118.
- Grouping 1,000 bot runs by the plan with the most cards in the final deck: Molting decks won 47%, Plague 39%, Patterns 35%, and decks with no plan of three or more cards 4%. Many of the last group died before they could draft, so this overstates the gap, but drafting toward a plan clearly pays.
- The new synergy-drafting bot (`bench_card_pool.gd ... final synergy`) adds value for cards that share a plan with the deck. It won 25.6% against the plain bot's 25.8% on the same seeds. Versions that forced one plan did worse (about 42% against 48% at an earlier tuning). The bot plays one card at a time and does not plan turns ahead, so it cannot show how strong a well-sequenced deck is; a person should be able to do better.

## December 15, 2026 — Showcases for the last eight card batches

- `showcase_3d.gd -- --batch=KEY` plays any of the eight batches that had a lab deck but no showcase: Brimwork, Annealing, Rotsilk, Eclosion, Pealwork, Recasting, Alignment and Lodestar. Each uses the batch's own lab deck, its character's lab relic and Overwound Spring, 70 of 80 HP, and the Guild Hall duet on seed 1. It passes only on a victory with at least five of the batch's first eight deck cards played.
- All eight passed at 1440×900 on seed 1. The bot played 6 to 8 different batch cards in each fight and won on turns 2 to 4. Rotsilk ended with the lowest HP, 59.
- All eight were recorded at 1440×900 and 30 FPS with `--write-movie`, 10 to 15 seconds each, and saved outside the repository as `Bellwrought-Brimwork.mp4` and so on. The fights are short, so they show the cards rather than a hard battle.

## December 15, 2026 — Automatic tests on GitHub

- `tools/run_godot_tests.sh` runs all 20 Godot test suites headless and fails on any failed check, script error, non-zero exit or a suite that stalls past 15 minutes. All 20 passed here in about 3.5 minutes on Linux with Godot 4.7.2; the oath ladder suite takes the longest, about 106 seconds.
- `.github/workflows/tests.yml` runs that script and `node lab.mjs test` on every push to main and every pull request, with Godot cached between runs. The long balance probes and benches are not part of it.

## December 15, 2026 — Achievements and statistics

- The run ledger now keeps lifetime statistics for each character (runs, wins, furthest act, hardest oath won, fewest rooms in a win, Underworks wins) and 17 achievements with the date each was earned. The **Run history** button is now **Records**, which shows statistics, every achievement (earned or locked) and recent runs. A run that earns an achievement names it on the route map.
- Achievements cover reaching each act, a first full win, a win with each character and with all four, wins under oaths 5, 10, 15 and the last oath, the Underworks trial, a win with 15 or fewer cards, at full HP, or with 15 or more relics, and finishing with 500 gold. Their names are original.
- A ledger saved before this change is still valid. On loading, its statistics and achievements are filled in from the runs it still holds. A ledger with unknown achievements, impossible counts or only one of the two new parts is refused, like any other damaged ledger.
- `tests/test_achievements.gd` adds 23 checks, including a save round trip and the Records text. The act screen, act run, oath ladder, Glasswright and save suites still pass. The Records window was rendered at 1440×900 under a virtual display.
- Statistics before this change only come from the 20 runs an old ledger keeps, so lifetime counts can start lower than the true totals.

## December 15, 2026 — Campaign combat sound

- Campaign fights and the combat demo now play the vertical slice's synthesized sounds, mapped from the events of each accepted command by `battle_sounds.gd`, over the slice's ambience. Route map buttons click. Sounds go through the Music and SFX buses, so the Settings volumes apply.
- `tests/test_battle_sounds.gd` adds 12 checks: the sound and timing for each kind of event, the cap of 14 sounds on a long chain that still keeps every kind, and 20 seeded fights where all 1,371 cues name sounds that exist. The act screen, combat display, slice, settings and Mothbinder suites still pass.
- Not done: there is still no music for the acts or bosses, and no distinct sounds per character or enemy. The sounds were not listened to in this pass, because the test machine has no audio device.

## December 15, 2026 — Settings

- A Settings window on the route map and combat screen sets full screen or a window size, interface size, animation speed, reduced motion, and master, music and sound effect volumes. F11 switches full screen on the map, combat and vertical slice screens. The vertical slice reads the same settings, and its sounds now play through separate music and sound effect buses.
- Settings are saved as plain JSON apart from run saves, written to a temporary file first. A missing, damaged, oversized or hand-edited file falls back to the default for each bad value, so it never blocks the game or touches a run.
- `tests/test_settings.gd` adds 28 checks: round trip, damaged and out-of-range files, interface size limits in small windows, bus setup and muting, and the window saving and applying each change. The act screen, combat, combat display, slice, act run, save, map and Glasswright suites still pass.
- The Settings window was rendered at 1440×900 under a virtual display and read correctly. Full screen and window size were not tried on a real display in this pass, and no new Windows build was made.

## December 15, 2026 — Lodestar cards

- Campaign version 114 adds the last seven Starreader cards, completing its 75 and the character card target. They add no new rule: each mixes earlier Starreader ideas (Omens, Far Omens, Unseal, Fulfilled and Aligned).
- Built and tested in a Linux cloud sandbox with the official Godot 4.7.2 Linux build. 250 Starreader, 243 Mothbinder, 324 Bellkeeper, 41 regional event, 257 Glasswright, 654 combat, 4 display, 148 act (152 with the report), 38 campaign relic, 22 save, 161 oath, 56 Belfry event, 18 Kilnward event, 102 neutral card and 153 slice checks passed, along with the act map and campaign screen checks.
- An independent review found no rules or save defects. It found that Lamplighter, which first gave Block, Unsealed and drew on Fulfilled, was close to Counterglow and beat it when upgraded; it now pays on both Fulfilled and Aligned instead. It found that the test bot could play a Fulfilled card before an Unseal card, or Unseal the Omens an Aligned card needed; the bot now orders both, so version 113 was measured again with the new bot. It also found test gaps (the restore test never proved a condition fired, Sky Unbound with an Omen resolved earlier, upgraded bonuses). All were fixed.
- Sky Unbound and Open the Sky, Slow Meteor and Distant Storm, and Night Tally and Pale Wick were judged close but distinct; each pair differs in rarity, rider or upgrade.

| Final values | v113 | v114 |
|---|---:|---:|
| Final measure, Starreader, 40000–44199 (tuning range) | 1,187 of 4,200 (28.3%) | 1,261 of 4,200 (30.0%) |
| Final measure, Starreader, 60000–64199 | 1,146 of 4,200 (27.3%) | 1,228 of 4,200 (29.2%) |
| Pilgrim with replay and save checks, Starreader, 32600–32695 | 85 of 96 | 87 of 96 |
| Final measure with replay and save checks, Starreader, 32600–32695 | 26 of 96 | 25 of 96 |

- Every report run replayed and restored exactly. The Starreader wins fewer Final measure campaigns than the Bellkeeper and Mothbinder (about 34%), so a gain of about 2 points brings it closer to them.

## December 15, 2026 — Eclosion cards

- Campaign version 113 adds the last seven Mothbinder cards, completing its 75. They add no new rule: each mixes earlier Mothbinder ideas (Follow, Dimmed, Festering and Dust Motes).
- Built and tested in a Linux cloud sandbox with the official Godot 4.7.2 Linux build. 243 Mothbinder, 324 Bellkeeper, 41 regional event, 257 Glasswright, 219 Starreader, 654 combat, 4 display, 148 act (152 with the report), 38 campaign relic, 22 save, 161 oath, 56 Belfry event, 18 Kilnward event, 102 neutral card and 153 slice checks passed, along with the act map and campaign screen checks.
- An independent review found no rules or save defects. It found that Ash Veil was nearly a weaker Dust Shawl and Wither Lash copied Creeping Rot; both were redesigned. It found that the test bot's Poison and Dust Mote counts skipped effects inside a condition, and that the bot played Dimmed cards before the Weak cards that turn them on; both were fixed, so version 112 was measured again with the new bot. It also found test gaps (the Molting draw, the Final Molt upgrade) and a misplaced rules section. All were fixed.
- Final Molt first gave Energy, which ran off the card face; it now draws 2 and no longer Exhausts. The first values lost about 1.4 points, so Gauze Jab, Ash Veil, Pupal Shell, Wither Lash and Imago were raised.
- The test bot almost never drafts Molting or Ash Veil. That is a draft-value gap, not a rules defect.

| Final values | v112 | v113 |
|---|---:|---:|
| Final measure, Mothbinder, 40000–44199 (tuning range) | 1,439 of 4,200 (34.3%) | 1,422 of 4,200 (33.9%) |
| Final measure, Mothbinder, 60000–64199 | 1,447 of 4,200 (34.5%) | 1,393 of 4,200 (33.2%) |
| Pilgrim with replay and save checks, Mothbinder, 32400–32495 | 89 of 96 | 91 of 96 |
| Final measure with replay and save checks, Mothbinder, 32400–32495 | 33 of 96 | 36 of 96 |

- Every report run replayed and restored exactly. Seven more cards in a 66-card pool make each older card rarer, so a small drop is expected; the change stays within about one point.

## December 15, 2026 — Recasting cards

- Campaign version 112 adds the last seven Bellkeeper cards, completing its 75. They add no new rule: each mixes earlier Bellkeeper ideas (held Retain cards, Wind, Cracked, Pealing and Copper Splinters).
- Built and tested in a Linux cloud sandbox with the official Godot 4.7.2 Linux build. 324 Bellkeeper, 41 regional event, 257 Glasswright, 219 Starreader, 216 Mothbinder, 654 combat, 4 display, 148 act (152 with the report), 38 campaign relic, 22 save, 161 oath, 56 Belfry event, 18 Kilnward event, 102 neutral card and 153 slice checks passed, along with the act map and campaign screen checks.
- An independent review found no rules or save defects. It found that Opening Round was a weaker copy of Hairline Tap and Muted Clapper close to Braced Beam; Opening Round now makes a Splinter instead of applying Vulnerable, and Muted Clapper costs 0 with smaller values. It also found a stale card count in `test_combat.gd` and test gaps (a Cracked bonus beside a different Vulnerable enemy, a kill that removes the only Vulnerable enemy, Wind then a held card, Dexterity, the version 111 pool). All were fixed.
- The first values added over 3 points (1,401 against 1,537 of 4,200), too much for a character already near the top, so they were lowered. Founder's Bell and Last Change were then reworded to fit the card face, which the display check caught.
- The test bot drafts Swarf Shield and Rewind the Frame almost never. That is a draft-value gap, not a rules defect.

| Final values | v111 | v112 |
|---|---:|---:|
| Final measure, Bellkeeper, 40000–44199 (tuning range) | 1,401 of 4,200 (33.4%) | 1,470 of 4,200 (35.0%) |
| Final measure, Bellkeeper, 60000–64199 | 1,391 of 4,200 (33.1%) | 1,412 of 4,200 (33.6%) |
| Pilgrim with replay and save checks, Bellkeeper, 32200–32295 | 93 of 96 | 93 of 96 |
| Final measure with replay and save checks, Bellkeeper, 32200–32295 | 39 of 96 | 33 of 96 |

- Every report run replayed and restored exactly. The 96-seed Final rows swing by several wins between versions on their own; read the 4,200-seed rows for balance.

## December 15, 2026 — Glasswright starting HP

- Campaign version 117 gives the Glasswright 66 starting HP, up from 60. Older runs keep 60. The other characters are unchanged.
- A tally of where bot campaigns end (`tests/bench_losses.gd`, 2,100 seeds each) showed the Glasswright losing more often than the Mothbinder at nearly every boss, most of all the Saltcoil and the Kiln Matron, and a little more often in ordinary Kilnward fights. A general weakness like that suits a general fix, so the change is to starting HP rather than to particular cards.
- All suites passed, including 260 Glasswright checks, which now cover the starting HP by version, that no other character changes, and that a version 117 run restores at 66 HP.

| Final measure, Glasswright | v116 | v117 |
|---|---:|---:|
| 40000–44199 | 974 of 4,200 (23.2%) | 1,194 of 4,200 (28.4%) |
| 60000–64199 | 953 of 4,200 (22.7%) | 1,198 of 4,200 (28.5%) |

- For comparison at version 116 on 40000–44199: Starreader 1,239 (29.5%), Mothbinder 1,405 (33.5%), Bellkeeper 1,449 (34.5%). The Glasswright is now within about a point of the Starreader, and the four characters span about 6 points instead of 11.

## December 15, 2026 — The last eleven events

- Campaign version 116 adds eleven events, completing the 50: four each in the Tideworks and the Kilnward and three in the Mute Belfry. New pairings include a removal or an upgraded card's sale for a potion, maximum HP or healing, a transform that also pays out, and gold or an upgrade paid for with a curse.
- Built and tested in a Linux cloud sandbox with the official Godot 4.7.2 Linux build. 111 regional event, 56 Belfry event, 18 Kilnward event, 148 act, 654 combat, 4 display, 257 Glasswright, 250 Starreader, 324 Bellkeeper, 243 Mothbinder, 161 oath, 102 neutral card, 38 campaign relic, 22 save and 153 slice checks passed, along with the map and campaign screen checks.
- An independent review found that a heal with a maximum HP cost was shown and capped against the old maximum, which is now fixed. It also found a random upgrade that could be shown with nothing left to upgrade, and two choices too close to older ones; both choices were redone. The planner test now also gives the bot relics, a potion and an upgraded card to trade. Event text now uses American spelling throughout.

| Final values | v114 | v115 | v116 before balance | v116 |
|---|---:|---:|---:|---:|
| Final measure, Bellkeeper, 40000–44199 | 1,470 (35.0%) | 1,426 (34.0%) | 1,421 (33.8%) | 1,449 (34.5%) |
| Final measure, Mothbinder, 40000–44199 | 1,422 (33.9%) | 1,352 (32.2%) | 1,371 (32.6%) | 1,405 (33.5%) |
| Final measure, Mothbinder, 60000–64199 | 1,393 (33.2%) | 1,342 (32.0%) | | 1,384 (33.0%) |

- Wins out of 4,200. Before the balance pass, the 23 events of versions 115 and 116 made runs about 1 point harder.
- Balance pass: a tally of the bot's event choices over 4,200 runs (`tests/bench_events.gd`) showed it leaving the Assay Office, the Cracked Kiln, the Muffled Bell and the Pearl Diver untouched most of the time, so those rooms gave nothing. Their offers were raised, and four Mute Belfry choices that cost HP before the last boss were made cheaper. Version 116 now sits within half a point of version 114 on all three ranges.

## December 15, 2026 — Four more events in each region

- Campaign version 115 adds four events to each region, for 39 of 50. They reuse the existing event terms. New pairings are a relic with a curse, an HP cost together with a maximum HP cost, and gold or maximum HP paid for a chosen removal or copy.
- Built and tested in a Linux cloud sandbox with the official Godot 4.7.2 Linux build. 78 regional event, 56 Belfry event, 18 Kilnward event, 148 act, 654 combat, 4 display, 257 Glasswright, 250 Starreader, 324 Bellkeeper, 243 Mothbinder, 161 oath, 102 neutral card, 38 campaign relic, 22 save and 153 slice checks passed, along with the map and campaign screen checks.
- The seeded Silt Sieve checks in `test_act_run.gd` and `test_act_screen.gd` are pinned to version 114, so seed 42 still reaches the event they were written for.
- The first measure came out 1 to 1.5 points lower, so the healing on five choices was raised and three costs were cut.
- An independent review found that a choice costing both HP and maximum HP showed the wrong current HP, that the test bot valued a curse at only 2 points against 6 elsewhere, and that four test names claimed more than they checked. All are fixed. It also found the Alms Box, the Muffled Bell's felt and the Customs House's crates too close to older events; all three were redone.

| Final values | v114 | v115 |
|---|---:|---:|
| Final measure, Bellkeeper, 40000–44199 | 1,470 of 4,200 (35.0%) | 1,426 of 4,200 (34.0%) |
| Final measure, Mothbinder, 40000–44199 | 1,422 of 4,200 (33.9%) | 1,352 of 4,200 (32.2%) |
| Final measure, Mothbinder, 60000–64199 | 1,393 of 4,200 (33.2%) | 1,342 of 4,200 (32.0%) |

- The new events make runs about 1 to 1.5 points harder on these seeds. Each difference is about one to one and a half standard errors, but all three point the same way, so treat it as real. It is an open balance item to revisit once all 50 events are in.

## December 15, 2026 — More Tideworks and Kilnward events

- Campaign version 111 adds five events each to the Tideworks and the Kilnward, so each region rotates nine and the game has 27 of 50 events. They reuse the existing event terms; selling a relic for gold at the Ash Cartographer is the one new pairing.
- Built and tested in a Linux cloud sandbox with the official Godot 4.7.2 Linux build. 41 regional event, 257 Glasswright, 219 Starreader, 286 Bellkeeper, 216 Mothbinder, 654 combat, 4 display, 148 act (152 with the report), 38 campaign relic, 22 save, 161 oath, 56 Belfry event, 18 Kilnward event, 102 neutral card and 153 slice checks passed, along with the campaign screen checks, which now cover the Cartographer and the Apprentice's Bench.
- The fixed-room event checks in `test_act_run.gd` are pinned to version 110, so their rooms keep rolling the events they were written for.
- An independent review found two defects, both fixed: the test bot could pick the Gull Market sale without naming a card, and the event screen assumed a relic choice always gives a relic back. It also found the Gull Market, Wrecker's Lantern, Bellows Shrine, Apprentice's Bench and the Brine Font's cup cheaper than the nearest existing events; those prices were raised.

| Final values | v110 | v111 |
|---|---:|---:|
| Final measure, Bellkeeper, 40000–44199 | 1,397 of 4,200 (33.3%) | 1,403 of 4,200 (33.4%) |
| Final measure, Mothbinder, 40000–44199 | 1,464 of 4,200 (34.9%) | 1,435 of 4,200 (34.2%) |
| Final measure with replay and save checks, Bellkeeper, 32000–32095 | 34 of 96 | 31 of 96 |
| Final measure with replay and save checks, Glasswright, 32100–32195 | 17 of 96 | 28 of 96 |

- Events change win rates little, as intended. The 96-seed rows were measured before the price changes and mainly confirm that every run replays and restores exactly; read the 4,200-seed rows for balance.

## December 15, 2026 — Annealing cards

- Campaign version 110 adds the last seven Glasswright cards, completing its 75. They add a new condition, Annealed: a bonus that happens only while you hold at least that much Block, counting Block the same card gave first. It rewards stacking Block before a payoff instead of only blocking what is coming.
- Built and tested in a Linux cloud sandbox with the official Godot 4.7.2 Linux build. 257 Glasswright, 219 Starreader, 286 Bellkeeper, 216 Mothbinder, 654 combat, 4 display, 148 act (152 with the report), 38 campaign relic, 22 save, 161 oath, 56 Belfry event, 18 Kilnward event, 102 neutral card and 153 slice checks passed, along with the campaign screen checks.
- An independent review found no rules or save defects: Set Block waiting for next turn does not count, Block kept from last turn does, and previews show the bonus hit only when it will land. It found that the bot left Block from other Annealed cards and Heat-scaled Block out when deciding to hold a card back, that three upgrades met their own check from 0 Block, that draft values ignored how much Block the deck makes, and test gaps (upgraded bonuses, Set Block, a missed preview). All were fixed.
- The first values gained under 1 point (830 against 838 of 4,200, seeds 40000–44199). The thresholds fell by about a fifth and the bot now holds an Annealed card back while Block cards it can afford would reach the mark.

| Final values | v109 | v110 |
|---|---:|---:|
| Final measure, Glasswright, 40000–44199 (tuning range) | 830 of 4,200 (19.8%) | 984 of 4,200 (23.4%) |
| Final measure, Glasswright, 60000–64199 | 850 of 4,200 (20.2%) | 965 of 4,200 (23.0%) |
| Pilgrim, Glasswright, 52000–56199 | 3,494 of 4,200 (83.2%) | 3,616 of 4,200 (86.1%) |
| Final measure with replay and save checks, 31800–31895 | 19 of 96 | 19 of 96 |
| Pilgrim with replay and save checks, 31800–31895 | 79 of 96 | 77 of 96 |

- The batch gains about 3 points on both 4,200-seed ranges, bringing the Glasswright into the 23% to 34% band of the other characters. The 96-seed report swings much more; read the 4,200-seed rows. The other characters' pools are unchanged.
- Bots draft Hot Slab, Stress Crack, Annealing Oven, Lehr and Toughened Pane almost every time, and Bulwark Lens and Marver less than half the time. Judge those two in human play.

| Card | Reward offers, Final measure (31800–31895) | Drafted |
|---|---:|---:|
| Bulwark Lens | 27 | 11 |
| Hot Slab | 29 | 23 |
| Marver | 36 | 21 |
| Stress Crack | 14 | 12 |
| Annealing Oven | 16 | 16 |
| Lehr | 7 | 7 |
| Toughened Pane | 2 | 2 |

## December 15, 2026 — Alignment cards

- Campaign version 109 adds eight Starreader cards, for 68 of 75. They add a new condition, Aligned: a bonus that happens only while at least that many Omens are waiting, counting Omens the same card set first. It rewards setting several Omens in one turn instead of only waiting for them.
- Built and tested in a Linux cloud sandbox with the official Godot 4.7.2 Linux build. 219 Starreader, 286 Bellkeeper, 216 Mothbinder, 219 Glasswright, 654 combat, 4 display, 148 act, 38 campaign relic, 22 save, 161 oath, 56 Belfry event, 18 Kilnward event, 102 neutral card and 153 slice checks passed, along with the campaign screen checks.
- An independent review found no rules or save defects. It found that the bot added Omen card costs one at a time when deciding to hold an Aligned card back, that the lab badge ignored Unseal and copied Omens before an Aligned check, an "1+ Omens" plural, and test gaps (Far Omens, copied Omens, nested and largest Aligned values, Transit+ and Azimuth+ bonuses). All were fixed.
- The first values lost about 4 points (960 against 1,140 of 4,200, seeds 40000–44199). The bot now holds an Aligned card back while affordable Omen cards are in hand, the thresholds fell by one, Sextant Cut, Orrery Ward, Hung Lantern and Grand Cross were strengthened, and Zenith lost a draw so its text fits the card.

| Final values | v108 | v109 |
|---|---:|---:|
| Final measure, Starreader, 40000–44199 (tuning range) | 1,140 of 4,200 (27.1%) | 1,149 of 4,200 (27.4%) |
| Final measure, Starreader, 60000–64199 | 1,111 of 4,200 (26.5%) | 1,095 of 4,200 (26.1%) |
| Pilgrim, Starreader, 52000–56199 | 3,862 of 4,200 (92.0%) | 3,852 of 4,200 (91.7%) |
| Final measure with replay and save checks, 31600–31695 | 28 of 96 | 25 of 96 |
| Pilgrim with replay and save checks, 31600–31695 | 92 of 96 | 91 of 96 |

- The batch is about even on both 4,200-seed ranges. The Pilgrim row was measured before the last bot fix, which did not change the Final measure rows. The 96-seed report swings much more; read the 4,200-seed rows. The other characters' pools are unchanged.
- Bots draft Starwheel, Zenith, Grand Cross and Transit almost every time, and take the commons about a third of the time. Judge the commons in human play.

| Card | Reward offers, Final measure (31600–31695) | Drafted |
|---|---:|---:|
| Sextant Cut | 31 | 9 |
| Orrery Ward | 39 | 13 |
| Hung Lantern | 34 | 12 |
| Transit | 17 | 10 |
| Starwheel | 11 | 10 |
| Azimuth | 23 | 13 |
| Grand Cross | 2 | 2 |
| Zenith | 9 | 9 |

- Not done for this batch: the 3D showcase recording, card illustrations and the Windows export, because the sandbox has no display or Windows toolchain.

## December 15, 2026 — Pealwork cards

- Campaign version 108 adds eight Bellkeeper cards, for 68 of 75. They add a new condition, Pealing: a bonus that happens only if the card is at least the Nth card played this turn, counting itself. Potions do not count. It rewards playing many cheap cards, which suits the Bellkeeper's Copper Splinters.
- Fights whose starting deck has no Pealing card keep no play count, so older fights and replays keep their exact saved state. No card may create a Pealing card.
- Built and tested in a Linux cloud sandbox with the official Godot 4.7.2 Linux build. 286 Bellkeeper, 216 Mothbinder, 219 Glasswright, 176 Starreader, 654 combat, 4 display, 148 act, 38 campaign relic, 22 save, 161 oath, 56 Belfry event, 18 Kilnward event, 102 neutral card and 153 slice checks passed, along with the campaign screen checks.
- An independent review found no rules or save defects. It suggested rejecting a created Pealing card, testing the upgraded Call Change and Quarter Peal thresholds, base Plain Hunt played first and the potion step, adding up filler costs in the bot, counting Splinter powers as cheap cards, and clearer lab help text. All were done.
- The first values lost about 7 points (1,086 against 1,365 of 4,200, seeds 40000–44199). Lower thresholds and stronger cards brought that to about 1 point down. The bot played Pealing cards greedily, often first, so `tests/tactical_policy.gd` now holds a Pealing card back while enough cheaper cards fit in the Energy left, and plays a card first when it brings a waiting bonus within reach. This changes nothing for decks without Pealing cards. Round of Bells became a two-hit attack.

| Final values | v107 | v108 |
|---|---:|---:|
| Final measure, Bellkeeper, 40000–44199 (tuning range) | 1,365 of 4,200 (32.5%) | 1,397 of 4,200 (33.3%) |
| Final measure, Bellkeeper, 60000–64199 | 1,242 of 4,200 (29.6%) | 1,433 of 4,200 (34.1%) |
| Pilgrim, Bellkeeper, 52000–56199 | 4,021 of 4,200 (95.7%) | 4,038 of 4,200 (96.1%) |
| Final measure with replay and save checks, 31400–31495 | 39 of 96 | 34 of 96 |
| Pilgrim with replay and save checks, 31400–31495 | 95 of 96 | 93 of 96 |

- The fresh range gains about 4.5 points and the tuning range about 1 point. Part of the gain is the smarter bot rather than the cards, since a human already orders cards this way. The 96-seed report swings much more and goes the other way; read the 4,200-seed rows. A second fresh range (70000–74199) gave 1,267 against 1,451 before the last small bot fix. The other characters' pools are unchanged. The Bellkeeper now sits near the Mothbinder, about 34%.
- Bots draft Grandsire, Rope Sally, Change Ringer and Plain Hunt often, and rarely take Tenor Strike. Judge Tenor Strike in human play.

| Card | Reward offers, Final measure (31400–31495) | Drafted |
|---|---:|---:|
| Change Ringer | 24 | 15 |
| Rope Sally | 35 | 24 |
| Tenor Strike | 24 | 5 |
| Call Change | 15 | 7 |
| Round of Bells | 28 | 13 |
| Plain Hunt | 23 | 15 |
| Grandsire | 11 | 11 |
| Quarter Peal | 7 | 5 |

- Not done for this batch: the 3D showcase recording, card illustrations and the Windows export, because the sandbox has no display or Windows toolchain.

## December 15, 2026 — Rotsilk cards

- Campaign version 107 adds eight Mothbinder cards, for 68 of 75. They add a new condition, Festering: a bonus that happens only while any living enemy has at least that much Poison. It gives the Mothbinder's Poison cards a payoff that does not depend on Follow.
- Built and tested in a Linux cloud sandbox with the official Godot 4.7.2 Linux build. 216 Mothbinder, 219 Glasswright, 176 Starreader, 242 Bellkeeper, 654 combat, 4 display, 148 act, 38 campaign relic, 22 save, 161 oath, 56 Belfry event, 18 Kilnward event, 102 neutral card and 153 slice checks passed, along with the campaign screen checks.
- An independent review found no rules or save defects. It found that the combat lab's Festering badge ignored Poison the same card applies first, that Blight Barb+ and Rot Lure+ always met their own Festering check, that the bot did not count Poison inside a Festering bonus, and some weak test names and gaps. All were fixed: the two upgrades now apply less Poison than their threshold, and the tests cover every upgrade's bonus and check that a restored campaign fight replays a Festering bonus.
- The Mothbinder already wins the most Final measure campaigns, so the batch was tuned to stay close to even. The first values gained about 1 to 2 points; the upgrade fix trimmed that.

| Final values, fresh seeds | v106 | v107 |
|---|---:|---:|
| Final measure, Mothbinder, 60000–64199 | 1,413 of 4,200 (33.6%) | 1,464 of 4,200 (34.9%) |
| Final measure, Mothbinder, 70000–74199 | 1,415 of 4,200 (33.7%) | 1,465 of 4,200 (34.9%) |
| Final measure with replay and save checks, 31200–31295 | 28 of 96 | 40 of 96 |
| Pilgrim with replay and save checks, 31200–31295 | 88 of 96 | 91 of 96 |

- The gain is about 1 point on two fresh ranges of 4,200 seeds. The 96-seed report swings much more and should not be read as the size of the change. The other characters' pools are unchanged.
- Bots draft Blight Barb, Rot Lure, Creeping Rot and the two rares almost every time, and almost never take Puffball or Spore Quilt. Judge Puffball in human play.

| Card | Reward offers, Final measure (31200–31295) | Drafted |
|---|---:|---:|
| Blight Barb | 23 | 21 |
| Spore Quilt | 38 | 10 |
| Puffball | 39 | 1 |
| Rot Lure | 24 | 21 |
| Mildew Shroud | 23 | 14 |
| Creeping Rot | 14 | 11 |
| Bloomburst | 7 | 5 |
| Deep Rot | 10 | 10 |

- Not done for this batch: the 3D showcase recording, card illustrations and the Windows export, because the sandbox has no display or Windows toolchain.

## December 15, 2026 — Brimwork cards

- Campaign version 106 adds eight Glasswright cards, for 68 of 75. They add a new condition, Brimming: a bonus that happens only while you hold at least that much Heat, without spending it. Temper spends Heat and Cold needs none, so Brimming rewards saving Heat instead.
- Built and tested in a Linux cloud sandbox with the official Godot 4.7.2 Linux build. 219 Glasswright, 177 Mothbinder, 176 Starreader, 242 Bellkeeper, 654 combat, 4 display, 148 act, 38 campaign relic, 22 save, 161 oath, 56 Belfry event, 18 Kilnward event, 102 neutral card and 153 slice checks passed, along with the 10,000 map checks and the campaign screen checks.
- An independent review found no rules or save defects. It found that the combat lab's Brimming badge ignored Heat the same card gains first, that the card frame had no Brimming colour, and that the bot counted a Heat reader as a Heat maker. All three were fixed.
- The first values lost about 3 points (619 against 745 of 4,200, seeds 40000–44199), so the cheap cards got cheaper, the thresholds fell from 4–5 Heat to 2–4, and the bot values Brimming less. A second fresh range showed no change, so four commons and uncommons were raised once more. The table uses the final values.

| Final values, fresh seeds | v105 | v106 |
|---|---:|---:|
| Final measure, Glasswright, 60000–64199 | 767 of 4,200 (18.3%) | 850 of 4,200 (20.2%) |
| Final measure with replay and save checks, 31000–31095 | 19 of 96 | 23 of 96 |
| Pilgrim with replay and save checks, 31000–31095 | 78 of 96 | 83 of 96 |

- The gain is about 2 points on one fresh range of 4,200 seeds, near the edge of what that sample can show. The other characters' pools are unchanged.
- Bots draft Overflow and Crown Glass almost every time they see them, and never drafted Full Gather. Judge Full Gather and Banked Coals in human play.

| Card | Reward offers, Final measure (31000–31095) | Drafted |
|---|---:|---:|
| Molten Lip | 24 | 15 |
| Gathering Rod | 29 | 17 |
| Hot Punty | 35 | 7 |
| Banked Coals | 32 | 12 |
| Overflow | 15 | 14 |
| Crucible Wall | 13 | 9 |
| Crown Glass | 10 | 8 |
| Full Gather | 6 | 0 |

- Not done for this batch: the 3D showcase recording, card illustrations and the Windows export, because the sandbox has no display or Windows toolchain.

## December 11, 2026 — Mute Belfry events

- Campaign version 105 adds eight events to the third region, for 17 of 50. From this version a run sees every event in a region once before any repeats there.
- 56 Belfry event, 18 Kilnward event, 182 Glasswright, 177 Mothbinder, 176 Starreader, 242 Bellkeeper, 654 combat, 4 display, 152 act, 38 campaign relic, 22 save, 161 oath, 102 neutral card and 880 slice checks passed, along with the campaign screen checks. The act run included the Belfry replay report.
- The independent review found no save or replay faults. It tried 10,378 random choices, restored 96 full campaigns, and matched 448 campaigns at versions 104 and earlier with the previous commit.
- The review found that only about a third of Belfry event rooms have a merchant ahead, so two choices that paid in gold were usually traps. They now give a relic and a card upgrade. The bots now ignore gold when nothing ahead can take it.
- Three texts were fixed: a button that promised two upgrades when only one was possible, an offer to free a potion slot that could not help, and a relic picker that did not describe the new relic. Ten checks were added. These changes came after the review, and the suites above cover them.
- The first retest came out about a point lower with the events (1,491 wins against 1,548 of 5,600, seeds 300000–301399), so their healing was raised. The table uses the final values on fresh seeds.

| Final values, fresh seeds | v104 | v105 |
|---|---:|---:|
| Final measure, Bellkeeper, 304000–305399 | 424 of 1,400 | 426 of 1,400 |
| Final measure, Glasswright | 255 of 1,400 | 269 of 1,400 |
| Final measure, Mothbinder | 466 of 1,400 | 489 of 1,400 |
| Final measure, Starreader | 332 of 1,400 | 339 of 1,400 |
| Final measure, all four | 1,477 of 5,600 (26.4%) | 1,523 of 5,600 (27.2%) |
| Pilgrim, all four, 306000–306699 | 2,561 of 2,800 (91.5%) | 2,557 of 2,800 (91.3%) |

- Those differences are within the noise of the sample. Bots almost never take the Sleeping Ringer's relic or the Widow's pledge, so judge those two in human play.
- A further 24 seeds per character on each difficulty (30300–30323) used legal actions, reproduced every simulated combat, restored the terminal save exactly and never repeated an event in a region.
- The recording walks through all eight events with a staged Bellkeeper. [Belfry events recording](dist/Bellwrought-Belfry-Events.mp4)
- The Windows build exported cleanly and the ZIP contains the executable and both Godot notices. The packaged executable was not launched for this batch.

## December 11, 2026 — Faultline cards

- Campaign version 104 adds eight Bellkeeper cards, for 60 of 75. They apply Vulnerable, reward hitting Vulnerable enemies, or keep Vulnerable from fading.
- 242 Bellkeeper, 176 Starreader, 177 Mothbinder, 182 Glasswright, 654 combat, 4 display, 148 act, 38 campaign relic, 22 save, 161 oath, 18 Kilnward event, 102 neutral card and 880 slice checks passed, along with the campaign screen checks. The Bellkeeper suite now checks its own total too.
- The independent review found no defects in the rules. It covered 552 random fights with exact replays, plus 68 campaigns and 920 preset fights at versions 103 and earlier that matched the previous commit. It did not test mid-fight saves beyond the shipped check. It found no endless turn.
- The review found that bots played the big attacks before making the enemy Vulnerable, which undersold the batch. With that fixed, the cards proved too strong, so Hairline Tap, Split the Seam+ and Bring It Down were lowered. Two unclear texts were fixed, and twelve checks were added.

| Fresh seeds, final cards and bot | v103 | v104 |
|---|---:|---:|
| Final measure, 290000–294199 | 1,116 of 4,200 (26.6%) | 1,286 of 4,200 (30.6%) |
| Pilgrim, 290000–291399 | 1,326 of 1,400 (94.7%) | 1,342 of 1,400 (95.9%) |
| Final measure with replay and save checks, 30000–30195 | 48 of 192 | 55 of 192 |
| Pilgrim with replay and save checks, 30000–30195 | 182 of 192 | 186 of 192 |

- The last two rows used legal actions, reproduced every simulated combat and restored the terminal save exactly.
- This is the largest gain of the recent batches, at about 4 points. It leaves the Bellkeeper below the Mothbinder. Before the cards were lowered, the reviewer's preset deck beat bosses about a turn sooner than any other Bellkeeper preset, so watch Bring It Down and boss fight length in human play.

| Card | Reward offers (30000–30195) | Drafted |
|---|---:|---:|
| Hairline Tap | 217 | 33 |
| Split the Seam | 188 | 92 |
| Shore Up | 169 | 58 |
| Widen the Fault | 151 | 66 |
| Ground Shock | 137 | 131 |
| Rubble Wall | 148 | 85 |
| Bring It Down | 84 | 74 |
| Endless Tremor | 48 | 43 |

- The recording shows a seeded Mourning Harp fight with all the new effects. It uses a short deck, an upgraded Rubble Wall and Overwound Spring so that they all appear. [Faultline recording](dist/Bellwrought-Faultline-Cards.mp4)
- The Windows build exported cleanly and the ZIP contains the executable and both Godot notices. The packaged executable was not launched for this batch.

## December 11, 2026 — Long Night cards

- Campaign version 103 adds eight Starreader cards, for 60 of 75. They add Far Omens, which wait through one dawn before they resolve.
- 176 Starreader, 177 Mothbinder, 182 Glasswright, 188 Bellkeeper, 654 combat, 4 display, 148 act, 38 campaign relic, 22 save, 161 oath, 18 Kilnward event, 102 neutral card and 880 slice checks passed, along with the campaign screen checks. The Starreader suite now checks its own total too.
- The independent review found no defects in the rules, replay or saves. It covered 4,060 random fights with the new cards, 191 restored fights and 2,080 random fights at versions 60 to 102 that matched the previous commit. It found no endless turn. It did find that the Far Omen and Rechart tooltips left out part of the rules, and that the bot saw no value in upgrading Polestar. Those are fixed, and six checks were added for faults the tests would have missed.
- The recording showed that the targeting message still said "next turn" for Far Omens. That is fixed too.

| Fresh seeds, final cards | v102 | v103 |
|---|---:|---:|
| Final measure, 260000–264199 | 992 of 4,200 (23.6%) | 1,080 of 4,200 (25.7%) |
| Pilgrim, 260000–261399 | 1,246 of 1,400 (89.0%) | 1,278 of 1,400 (91.3%) |
| Final measure before the bot fix, 240000–244199 | 1,008 of 4,200 | 1,085 of 4,200 |
| Pilgrim before the bot fix, 240000–241399 | 1,264 of 1,400 | 1,284 of 1,400 |
| Final measure with replay and save checks, 29600–29695 and 29800–29895 | 55 of 192 | 49 of 192 |
| Pilgrim with replay and save checks, same seeds | 179 of 192 | 180 of 192 |

- The last two rows used legal actions, reproduced every simulated combat and restored the terminal save exactly. The first draft won 1,436 of 4,200 tuning runs against 1,016 without the cards, so the payoffs were cut before release. Human balance remains open.

| Card | Reward offers (same replayed seeds) | Drafted |
|---|---:|---:|
| Far Arrow | 274 | 104 |
| Deep Ward | 255 | 57 |
| Hasten Dawn | 251 | 131 |
| Night Map | 110 | 53 |
| Distant Storm | 120 | 108 |
| The Long Night | 103 | 40 |
| Great Year | 43 | 42 |
| Polestar | 37 | 22 |

- The recording shows a seeded fight with all the new effects. It uses a short deck, an upgraded Polestar and Overwound Spring so that they all appear. [Long Night recording](dist/Bellwrought-Long-Night-Cards.mp4)
- The Windows build exported cleanly and the ZIP contains the executable and both Godot notices. The packaged executable was not launched for this batch.

## December 11, 2026 — Dustwing cards

- Campaign version 102 adds eight Mothbinder cards, for 60 of 75. They create the existing Dust Motes or count the Motes played this fight.
- 177 Mothbinder, 182 Glasswright, 188 Bellkeeper, 654 combat, 4 display, 148 act, 38 campaign relic, 22 save, 161 oath, 18 Kilnward event, 131 Starreader, 102 neutral card and 880 slice checks passed, along with the campaign screen checks. The Mothbinder suite now checks its own total too.
- The independent review found no defects in the rules, saves or card text. It covered 700 random fights, 133 mid-fight restores and 64 campaigns at versions 92 to 101 that matched the previous commit. It found one bot mistake: bots often played the cards that count Motes before the free Motes in hand. That is fixed, and four checks were added for faults it showed the tests would miss.
- The reviewer also worked out, by arithmetic rather than play, that the new cards do not make the known unlimited turn from version 92 easier to reach or sustain. That turn is still open.

| Fresh seeds, final cards | v101 | v102 |
|---|---:|---:|
| Final measure, 230000–234199 | 1,343 of 4,200 (32.0%) | 1,440 of 4,200 (34.3%) |
| Pilgrim, 230000–231399 | 1,287 of 1,400 (91.9%) | 1,298 of 1,400 (92.7%) |
| Final measure before the bot fix, 210000–214199 | 1,373 of 4,200 | 1,443 of 4,200 |
| Pilgrim before the bot fix, 210000–211399 | 1,286 of 1,400 | 1,290 of 1,400 |
| Final measure with replay and save checks, 29000–29195 | 67 of 192 | 75 of 192 |
| Pilgrim with replay and save checks, 29000–29195 | 172 of 192 | 176 of 192 |

- The last two rows used legal actions, reproduced every simulated combat and restored the terminal save exactly. The Mothbinder was already among the strongest characters for bots and gains about 2 points, so its next batch should not add more. Human balance remains open.

| Card | Reward offers (29000–29195) | Drafted |
|---|---:|---:|
| Powdered Needle | 244 | 77 |
| Dust Shawl | 247 | 54 |
| Rising Cloud | 261 | 175 |
| Thick Dust | 123 | 66 |
| Wingbeat | 118 | 56 |
| Moth Nursery | 109 | 69 |
| Great Flight | 55 | 53 |
| Glittering Dust | 66 | 47 |

- The recording shows a seeded fight with all the new effects. It uses a short deck, an upgraded Glittering Dust and Overwound Spring so that they all appear. [Dustwing recording](dist/Bellwrought-Dustwing-Cards.mp4)
- The Windows build exported cleanly and the ZIP contains the executable and both Godot notices. The packaged executable was not launched for this batch.

## December 11, 2026 — Leadwork cards

- Campaign version 101 adds eight Glasswright cards, for 60 of 75. Set keeps Block for the next turn, and two cards turn that Block into damage.
- 182 Glasswright, 188 Bellkeeper, 654 combat, 4 display, 148 act, 38 campaign relic, 22 save, 161 oath, 18 Kilnward event, 131 Mothbinder, 131 Starreader, 102 neutral card and 880 slice checks passed, along with the campaign screen checks.
- Shatter the Pane first lost all Block. Bots never played it in 16 showcase fights, partly because the other cards reward keeping Block and partly because of the bot mistake below. It now loses only what it uses.
- The independent review found no defects in the rules, saves or card text. It checked 12,000 random fights with exact replays, 293 mid-fight restores, and 768 campaigns at versions 91 to 100 that matched the previous commit. It found one bot mistake: the combat policy counted the Block that Shatter the Pane spends twice. That is fixed, and the same slip in the midnight clock score too.
- The reviewer tried 27 deliberate faults, and 17 went unnoticed. Twelve checks now cover the most useful gaps. The Glasswright suite also checks its own total, because a script error could end a section early without a failure. The start order against boss resets and the exact card wording are still not pinned by a test.

| Fresh seeds, final cards | v100 | v101 |
|---|---:|---:|
| Final measure, 200000–204199 | 578 of 4,200 (13.8%) | 743 of 4,200 (17.7%) |
| Pilgrim, 200000–202099 | 1,624 of 2,100 (77.3%) | 1,704 of 2,100 (81.1%) |
| Final measure before the bot fix, 180000–184199 | 601 of 4,200 | 795 of 4,200 |
| Pilgrim before the bot fix, 180000–182099 | 1,621 of 2,100 | 1,769 of 2,100 |
| Final measure with replay and save checks, 28800–28995 | 26 of 192 | 27 of 192 |
| Pilgrim with replay and save checks, 28800–28995 | 143 of 192 | 162 of 192 |

- The last two rows used legal actions, reproduced every simulated combat and restored the terminal save exactly. Seeds 28800–28995 were also sampled before the bot fix, so the first two rows are the clean comparison. Human balance remains open.

| Card | Reward offers (28800–28995) | Drafted |
|---|---:|---:|
| Leaded Edge | 214 | 153 |
| Thick Pane | 214 | 99 |
| Shatter the Pane | 209 | 68 |
| Double Pane | 112 | 74 |
| Clear View | 124 | 2 |
| Lead Line | 96 | 76 |
| Great Pane | 49 | 49 |
| Rose Window | 48 | 10 |

- Bots almost never draft Clear View, so its value in campaigns is barely tested.
- The recording shows a seeded fight with all the new effects. It uses a short deck, an upgraded Rose Window and Overwound Spring so that they all appear. [Leadwork recording](dist/Bellwrought-Leadwork-Cards.mp4)
- The Windows build exported cleanly and the ZIP contains the executable and both Godot notices. The packaged executable was not launched for this batch.

## December 11, 2026 — Card balance pass

- Campaign version 100 raises four Copperwork cards (Shear Pin, Patched Hull, Melt Down, Deep Toll) and six Coldfire cards (Cold Chisel, Cold Start, Radiant Shard, Cooling Rack, Flashover, Shower of Sparks). Their effects are otherwise unchanged.
- Saves replay every fight, so a released card cannot simply be edited. `card_revisions.gd` keeps the earlier values, and runs, saves, battles and card text all use the values of the run's own version.
- 188 Bellkeeper, 654 combat, 4 display, 148 act, 38 campaign relic, 22 save, 161 oath, 18 Kilnward event, 131 Glasswright, 131 Mothbinder, 131 Starreader, 102 neutral card and 880 slice checks passed, along with the campaign screen checks.
- 768 further campaigns on seeds 28600–28795, at versions 99 and 100 and both difficulties, used legal actions, reproduced every simulated combat and restored the terminal save exactly. The first attempt reported four failures because the report expected version 100 to offer new cards. Its condition was corrected, and the rerun passed.
- An independent read-only review found no defects. It saved 784 campaigns with the previous commit, at versions 92, 95, 98 and 99, and all of them restored to identical run and combat state here. 672 were mid-fight, and their remaining commands played through. It also listed two test gaps: only one card's earlier values were pinned, and nothing tested the campaign screen's versions. Both now have checks.

| Fresh seeds from 160000, final values | v99 | v100 |
|---|---:|---:|
| Glasswright, Final measure | 500 of 4,200 (11.9%) | 580 of 4,200 (13.8%) |
| Bellkeeper, Final measure | 1,102 of 4,200 (26.2%) | 1,151 of 4,200 (27.4%) |
| Glasswright, Pilgrim | 1,569 of 2,100 (74.7%) | 1,598 of 2,100 (76.1%) |
| Bellkeeper, Pilgrim | 2,003 of 2,100 (95.4%) | 2,002 of 2,100 (95.3%) |

- The Glasswright gain on Final measure is clear. The other three changes are within noise.
- Four earlier batches were measured again on Final measure. Three are below, with 2,800 seeds from 140000. Copperwork is in the next entry. All four lowered clears a little.

| Batch | Before | After |
|---|---:|---:|
| Version 92, Glasswright Coldfire | 377 | 316 |
| Version 93, Mothbinder Long Thread | 824 | 752 |
| Version 94, Starreader Open Sky | 647 | 540 |

- Removing one card at a time (2,100 seeds from 150000) showed no single cause. Raising Hungry Brood and Unspool, or making bots draft them less, moved Mothbinder clears by at most 12 of 2,100. Mothbinder and Starreader were left alone: on those seeds at version 99 they won 664 and 494, against 245 for the Glasswright. Human balance remains open.

## December 11, 2026 — Long Watch cards

- Campaign version 99 adds eight Bellkeeper cards, for 52 of 75. Retain cards now count the turns they are held. Four cards grow with that count, and Wind speeds it up.
- 159 Bellkeeper, 654 combat, 4 display, 148 act, 38 campaign relic, 22 save, 161 oath, 18 Kilnward event, 131 Glasswright, 131 Mothbinder, 131 Starreader, 102 neutral card and 880 slice checks passed, along with the campaign screen checks.
- An independent read-only review found no rules, preview, replay or old-content defects. 2,208 fights using version 98 and older content matched the previous commit, apart from the new held count. In 3,312 fights with the new cards, every preview and replay matched, and no count survived outside the hand.
- The review also showed that the first version made bots weaker, which the usual 192-run samples had hidden. They had suggested a gain from 27 to 41 clears. Full Peal cost too much and now costs 1. Bots were also playing held cards too early, and now value waiting. Nine checks were added, most of them for gaps the review listed.
- Removing each card in turn, on 2,100 seeds, found no card that carries the batch or drags it down.

| Fresh seeds, final cards | v98 | v99 |
|---|---:|---:|
| Final measure, 120000–124199 | 903 of 4,200 (21.5%) | 1,084 of 4,200 (25.8%) |
| Pilgrim, 120000–124199 | 3,898 of 4,200 (92.8%) | 4,009 of 4,200 (95.5%) |
| Final measure with replay and save checks, 28400–28595 | 46 of 192 | 56 of 192 |
| Pilgrim with replay and save checks, 28400–28595 | 170 of 192 | 185 of 192 |

- `tests/bench_card_pool.gd` is new. It counts clears for one pool version and is fast enough for thousands of seeds. The last two rows used legal actions, reproduced every simulated combat and restored the terminal save exactly. Human balance remains open.

| Card | Reward offers (28400–28595) | Drafted |
|---|---:|---:|
| Swung Bell | 213 | 163 |
| Braced Beam | 210 | 105 |
| Check the Ropes | 219 | 58 |
| Wind the Works | 173 | 13 |
| Long Watch | 154 | 75 |
| Full Peal | 158 | 110 |
| Great Bell | 82 | 82 |
| Clockwork Heart | 83 | 30 |

- Earlier batches were measured again on seeds 120000–124199, Final measure, with the current bot:

| Batch | Before | After |
|---|---:|---:|
| Version 95, Bellkeeper Copperwork | 1,044 of 4,200 | 903 of 4,200 |
| Version 96, Glasswright Emberwork | 438 of 4,200 | 543 of 4,200 |

- This corrects the Copperwork report below. Its 384 runs showed a small gain, but the batch lowered Final measure clears by about 3 points. Version 99 is back above version 94, and the balance pass above raises four Copperwork cards.
- The recording shows a seeded fight with all the new effects. It uses a short deck, an upgraded Long Watch and Overwound Spring so that they all appear. [Long Watch recording](dist/Bellwrought-Long-Watch-Cards.mp4)
- The Windows build exported cleanly and the ZIP contains the executable and both Godot notices. The packaged executable was not launched for this batch.

## December 10, 2026 — Kept Stars cards

- Campaign version 98 adds eight Starreader cards, for 52 of 75. They add a Fulfilled condition for turns when an Omen has resolved, an attack that grows with those Omens, and a Power that gives Block for each one.
- 131 Starreader, 654 combat, 4 display, 148 act, 38 campaign relic, 22 save, 161 oath, 18 Kilnward event, 131 Glasswright, 131 Mothbinder, 105 Bellkeeper, 102 neutral card and 880 slice checks passed, along with the campaign screen checks.
- An independent read-only review found no rules, preview, replay or crash defects. 1,104 fights using version 97 and older content matched the previous commit, apart from the new count of Omens resolved. In 1,380 fights with the new cards, every damage preview and replay matched.
- The review found that Dawnkeeper, an uncommon, performed like the best rares, so its immediate Block fell from 4 to 2. It also found that bots overrated Fulfilled cards when drafting, which was corrected. Four tests were added for gaps it listed.

| Seeds | Pilgrim, v97 → v98 | Final measure, v97 → v98 |
|---|---:|---:|
| Tuning seeds, before the review changes, 26200–26395 | 164 → 168 of 192 | 32 → 35 of 192 |
| Fresh seeds, final cards, 26400–26595 | 167 → 177 of 192 | 36 → 51 of 192 |

- On the fresh seeds, clears went from 203 to 228 of 384. Every run in this table used legal actions, reproduced every simulated combat and restored the terminal save exactly.
- A larger Final measure run with the final cards on fresh seeds 27000–28195 went from 207 to 254 of 1,152 (18.0% to 22.0%). The Starreader gets stronger for the bots. Human balance remains open.

| Card | Reward offers (26400–26595) | Drafted |
|---|---:|---:|
| Morning Edge | 297 | 51 |
| Kept Promise | 283 | 51 |
| Hush Before Dawn | 268 | 123 |
| Star Reckoning | 151 | 106 |
| Dawnkeeper | 119 | 61 |
| Answered Call | 128 | 56 |
| Great Conjunction | 57 | 57 |
| Fate Kept | 53 | 44 |

- Bots drafted every Great Conjunction, though the review's test fights did not show it as an outlier.
- The recording shows a seeded fight with all the new effects. It uses a short deck, an upgraded Dawnkeeper and Overwound Spring so that they all appear. [Kept Stars recording](dist/Bellwrought-Kept-Stars-Cards.mp4)
- The Windows build exported cleanly and the ZIP contains the executable and both Godot notices. The packaged executable was not launched for this batch.

## December 10, 2026 — Duskveil cards

- Campaign version 97 adds eight Mothbinder cards, for 52 of 75. They add a Dimmed condition for a Weak enemy, a Power that gives Block after you apply Weak, and an attack that turns lost HP into Block.
- 131 Mothbinder, 654 combat, 4 display, 148 act, 38 campaign relic, 22 save, 161 oath, 18 Kilnward event, 131 Glasswright, 95 Starreader, 105 Bellkeeper, 102 neutral card and 880 slice checks passed, along with the campaign screen checks.
- In the first version bots rarely drafted three of the cards. Muffled Step, Smothering Dust and Flicker each gained 1 Block. The bot also gave Poison applied to every enemy too little value, which was corrected for both versions compared.
- An independent read-only review found no blocking bugs. 1,104 fights using version 96 and older content matched the previous commit exactly. In 920 fights with the new cards, every damage preview and replay matched.
- The review found Smothering Dust to be the strongest new card, so it went back to 4 Block. This is a precaution: the reviewer's test of a similar trim showed no clear effect. The review also found that Weak from a relic could trigger Dust Cloak. It no longer does.

| Seeds | Pilgrim, v96 → v97 | Final measure, v96 → v97 |
|---|---:|---:|
| Tuning seeds, before the review changes, 23600–23795 | 176 → 178 of 192 | 51 → 71 of 192 |
| Fresh seeds, final cards, 24000–24195 | 169 → 172 of 192 | 54 → 58 of 192 |

- On the fresh seeds, clears went from 223 to 230 of 384, which is small enough to be chance. Every run in this table used legal actions, reproduced every simulated combat and restored the terminal save exactly. Human balance remains open.
- A larger Final measure comparison with the final cards used fresh seeds 25000–26195, 1,152 runs for each version:

| Mothbinder pool | Final measure clears |
|---|---:|
| v92, before Long Thread | 321 of 1,152 (27.9%) |
| v96, with Long Thread | 297 of 1,152 (25.8%) |
| v97, with Duskveil | 377 of 1,152 (32.7%) |

- This closes the open balance item from version 93. The drop after Long Thread, reported as 52 to 34 of 192, was about 2 points here and may be chance. The rise from version 96 to 97 is larger than chance would explain. All three pools used the current bot, so these figures are not comparable with older reports.

| Card | Reward offers (24000–24195) | Drafted |
|---|---:|---:|
| Dusk Cut | 283 | 41 |
| Muffled Step | 230 | 61 |
| Lamp Snuffer | 260 | 51 |
| Smothering Dust | 123 | 113 |
| Dust Cloak | 106 | 21 |
| Flicker | 161 | 27 |
| Eclipse Wings | 65 | 62 |
| Drain the Lamp | 73 | 73 |

- Bots drafted every Drain the Lamp and nearly every Smothering Dust and Eclipse Wings, so these are worth watching in human play.
- The recording shows a seeded fight with all the new effects. It uses a short deck, an upgraded Dust Cloak and Overwound Spring so that they all appear. [Duskveil recording](dist/Bellwrought-Duskveil-Cards.mp4)
- The Windows build exported cleanly and the ZIP contains the executable and both Godot notices. The packaged executable was not launched for this batch.

## December 10, 2026 — Emberwork cards

- Campaign version 96 adds eight Glasswright cards, for 52 of 75. They add an Alight condition for a burning enemy, an attack that grows with Scorch, and a Power that stops enemy Scorch from fading.
- 131 Glasswright, 654 combat, 4 display, 148 act, 38 campaign relic, 22 save, 161 oath, 18 Kilnward event, 93 Mothbinder, 95 Starreader, 105 Bellkeeper, 102 neutral card and 880 slice checks passed, along with the campaign screen checks.
- The first version raised Pilgrim clears but lowered Final measure clears from 24 to 18 of 192. Removing each new card in turn showed no single cause: the batch added slow damage and too little Block. Slow Char gained Block, and Soot Veil became common in place of Crackling Edge.
- An independent read-only review found no rules bugs. 1,104 fights using version 95 and older content matched the previous commit exactly. In 644 fights with the new cards, every damage preview and replay matched.
- After the review, Slow Char was trimmed, Everlit Kiln and Blowback were strengthened, and Crackling Edge now checks for Scorch before it hits. The Everlit Kiln tooltip was corrected, and enemy panels mark held Scorch.
- The recording showed that Scorch burns on enemies were labelled "POISON". They now say "SCORCH". This also affected earlier Scorch cards, relics and potions. The fix adds a field to the damage event and changes no outcomes.

| Seeds | Pilgrim, v95 → v96 | Final measure, v95 → v96 |
|---|---:|---:|
| Tuning seeds, before the review changes, 22800–22995 | 140 → 159 of 192 | 23 → 33 of 192 |
| Fresh seeds, final cards, 23000–23195 | 145 → 155 of 192 | 24 → 24 of 192 |

- On the fresh seeds, clears went from 169 to 179 of 384. The difference is small enough to be chance. Every run used legal actions, reproduced every simulated combat and restored the terminal save exactly. Human balance remains open.
- The bot's value for Scorch changed in this batch, for both versions compared. Its version 95 and older results may differ slightly from earlier reports.

| Card | Reward offers (23000–23195) | Drafted |
|---|---:|---:|
| Ember Flick | 241 | 78 |
| Kiln Mitts | 203 | 56 |
| Soot Veil | 251 | 186 |
| Crackling Edge | 131 | 48 |
| Slow Char | 133 | 101 |
| Draw the Flame | 107 | 33 |
| Everlit Kiln | 82 | 22 |
| Blowback | 50 | 50 |

- Bots drafted every Blowback they were offered, so it is worth watching in human play.
- The recording shows a seeded fight with all the new effects. It uses a short deck, an upgraded Everlit Kiln and Overwound Spring so that they all appear. [Emberwork recording](dist/Bellwrought-Emberwork-Cards.mp4)
- The Windows build exported cleanly and the ZIP contains the executable and both Godot notices. The packaged executable was not launched for this batch.

## December 10, 2026 — Combat screen polish

- Card text was measured before the header had a width, so nearly every card shrank its text, and some crossed the trim at the bottom. All 414 card faces, base and upgraded, now stay above the trim. 357 use the full 16-point text, up from 1. All cards are now 174 units tall, as three of the four characters' cards already were.
- Floating labels that start together now stack instead of covering each other. A bot played eight fights quickly, with 40 labels. Overlapping frames went from 377 to 0, and no label left the view.
- Before and after screenshots were checked at 1440×900 and 900×700 for cards, and at 1440×900 for labels.
- `test_combat_display` adds 4 checks for both fixes. The 654 combat, 148 act, 22 save, 38 campaign relic, 18 Kilnward event, 161 oath, 92 Glasswright, 93 Mothbinder, 95 Starreader, 105 Bellkeeper, 102 neutral card and 880 slice checks passed, along with the campaign screen checks.
- No rules, saves or card values changed. There was no independent review or new Windows build for this change. The next build will include it.

## December 10, 2026 — Copperwork cards

- Campaign version 95 adds eight Bellkeeper cards, for 44 of 75. They add damage from Exhausted cards, an attack that counts Strength several times, a way to melt Copper Splinters into Block, and Powers that create Splinters, sharpen them and answer Block breaks.
- 105 Bellkeeper, 654 combat, 148 act, 38 campaign relic, 22 save, 161 oath, 18 Kilnward event, 92 Glasswright, 93 Mothbinder, 95 Starreader, 102 neutral card and 880 slice checks passed, along with the campaign screen checks.
- An independent read-only review found nothing serious. It compared 4,000 fights using version 94 and older content with the previous commit, and all matched. In 300 fights with the new cards, every damage preview matched and every replay was exact. It found no endless turn in the decks it tried.
- After the review, Breaker's Rhythm gained a ready line and clearer wording, the bot's value for a melted Splinter was corrected, and tests were added for upgraded cards and edge cases. No card values changed.

| Seeds | Pilgrim, v94 → v95 | Final measure, v94 → v95 |
|---|---:|---:|
| Before the review, 22400–22595 | 179 → 182 of 192 | 46 → 44 of 192 |
| After the review, fresh seeds 22600–22795 | 178 → 180 of 192 | 41 → 44 of 192 |

- On the fresh seeds, clears went from 219 to 224 of 384, which is level. Every run used legal actions, reproduced every simulated combat and restored the terminal save exactly. Human balance remains open.

| Card | Reward offers (22600–22795) | Drafted |
|---|---:|---:|
| Shear Pin | 219 | 72 |
| Patched Hull | 242 | 67 |
| Scrap Hammer | 223 | 170 |
| Filings Hopper | 225 | 83 |
| Breaker's Rhythm | 205 | 139 |
| Melt Down | 239 | 72 |
| Deep Toll | 136 | 81 |
| Honed Copper | 133 | 99 |

- The recording shows a seeded fight with all the new effects. It uses a short deck and Overwound Spring so that they all appear. [Copperwork recording](dist/Bellwrought-Copperwork-Cards.mp4)
- The Windows build exported cleanly and the ZIP contains the executable and both Godot notices. The packaged executable was not launched for this batch.

## December 10, 2026 — Open Sky cards

- Campaign version 94 adds eight Starreader cards, for 44 of 75. They add damage that grows with waiting Omens, copied Omens, a way to Unseal every Omen, and Powers that answer Unseals and repeat the first Omen each turn.
- 95 Starreader, 654 combat, 148 act, 38 campaign relic, 22 save, 161 oath, 18 Kilnward event, 92 Glasswright, 93 Mothbinder, 63 Bellkeeper, 102 neutral card and 880 slice checks passed, along with the campaign screen checks.
- An independent read-only review compared 4,000 fights using version 93 and older content with the previous commit, and all matched. Damage previews matched in 9,869 plays of the new cards. It ran before the changes below.
- The review found that the Siphon forecast ignored Second Dawn's extra Energy. That is fixed and tested.
- It also found that Open the Sky with two or three Tide Clock+ and the Bead Abacus could make a turn endless in a small deck. Open the Sky now Exhausts. The reviewer's three loop probes were rerun with the change: no deck reached the 200-card or 300-card cap, where up to 80 of 80 seeds did before. The probes cover chosen decks, not every combination.
- Other changes after the review: Open the Sky went from 6 to 8 Block (10 to 12 upgraded), Night Ledger from 5 to 6 (8 to 9), and Long Comet+'s Omen from 14 to 12 damage.

| Rules and seeds | Pilgrim, v93 → v94 | Final measure, v93 → v94 |
|---|---:|---:|
| Before the review, 22000–22195 | 174 → 175 of 192 | 41 → 35 of 192 |
| Final rules, fresh seeds 22200–22395 | 178 → 171 of 192 | 34 → 39 of 192 |

- With the final rules, clears went from 212 to 210 of 384, which is level. Every run used legal actions, reproduced every simulated combat and restored the terminal save exactly. Human balance remains open.

| Card | Reward offers (final rules, 22200–22395) | Drafted |
|---|---:|---:|
| Plumb Line | 313 | 204 |
| Long Comet | 349 | 187 |
| Night Ledger | 297 | 47 |
| Twin Dawn | 176 | 83 |
| Broken Seal | 149 | 24 |
| Open the Sky | 41 | 41 |
| Full Constellation | 68 | 68 |
| Second Dawn | 67 | 25 |

- Bots took Full Constellation and Open the Sky every time they were offered, so those are the two to watch.
- Several floating Block labels could overlap when Omens resolve together. This is fixed under "Combat screen polish".
- The recording shows a seeded fight with all the new effects. It uses a short deck with an upgraded Second Dawn, and Overwound Spring, so that they all appear. [Open Sky recording](dist/Bellwrought-Open-Sky-Cards.mp4)
- The Windows build exported cleanly and the ZIP contains the executable and both Godot notices. The packaged executable was not launched for this batch.

## December 10, 2026 — Long Thread cards

- Campaign version 93 adds eight Mothbinder cards, for 44 of 75, and a fight-only Dust Mote card. They add a count of Follows each turn, Follow after any card, a Poison burst, and Powers that pay for Follows and spread Poison.
- 93 Mothbinder, 654 combat, 148 act, 38 campaign relic, 22 save, 161 oath, 18 Kilnward event, 92 Glasswright, 61 Starreader, 63 Bellkeeper, 102 neutral card and 880 slice checks passed, along with the campaign screen checks.
- An independent read-only review found no serious rules defect. It compared 3,600 fights using version 92 and older content with the previous commit, and all matched. In 1,500 random fights with the new cards, every damage preview matched and every fight replayed exactly. It found two bot estimate errors for Hatching, a Follow label that widened the hero panel, and unclear text. All were fixed. The review came before the balance changes below.
- The review also confirmed an unlimited turn that already existed in version 92: Silk Bobbin, Bead Abacus and Scored Tablet together with several Tack Stitch+ and Cut Lacing+. The new cards make it somewhat easier to reach. It remains open.

**Balance: Final measure got harder for bots, and this is not resolved.** Wins are Mothbinder campaigns, on the same seeds for both versions.

| Rules and seeds | Pilgrim, v92 → v93 | Final measure, v92 → v93 |
|---|---:|---:|
| First draft of the cards, 20500–20695 | 171 → 164 of 192 | 55 → 41 of 192 |
| Retuned, same seeds | 171 → 173 of 192 | 55 → 45 of 192 |
| Retuned, 20700–20895 | 173 → 174 of 192 | 62 → 45 of 192 |
| Retuned, 20900–21695 | not run | 218 → 190 of 768 |
| Buffed (final), 20500–21695 | not run | 335 → 318 of 1,152 |
| Buffed (final), fresh seeds 21700–21895 | 181 → 173 of 192 | 52 → 34 of 192 |

- The buff raised Long Stitch, Gathered Silk and Hatching by 1, and Shake the Wings by 2 Block. It looked sufficient on the seeds used to choose it, but the untouched seeds still show a clear drop.
- With the retuned rules, stopping bots from drafting any of the new cards lowered Final measure wins further, from 90 to 80 of 384. That suggests the larger pool hides stronger old cards, more than the new cards being harmful. It is not proven.
- Bots average about 0.9 Follows each turn, so they undervalue cards that reward long chains. The cards were not raised further for that reason. Human balance remains open.
- The two-version reports (rows 1 to 3 and the last row) used only legal actions, reproduced every simulated combat and restored every terminal save. The 20900–21695 and 1,152-run samples counted wins only, in a scratch copy of the project.

| Card | Reward offers (final rules, 21700–21895) | Drafted |
|---|---:|---:|
| Long Stitch | 288 | 73 |
| Gathered Silk | 349 | 65 |
| Loose Thread | 322 | 82 |
| Hatching | 133 | 37 |
| Shake the Wings | 147 | 109 |
| Weaver's Count | 151 | 0 |
| Unspool | 81 | 47 |
| Hungry Brood | 73 | 49 |

- Bots never drafted Weaver's Count with the final rules, so these campaigns say nothing about its balance.
- The recording shows a seeded fight with all the new effects. It uses a short deck and Overwound Spring so that they all appear. [Long Thread recording](dist/Bellwrought-Long-Thread-Cards.mp4)
- The Windows build exported cleanly and the ZIP contains the executable and both Godot notices. The packaged executable was not launched for this batch.

## December 10, 2026 — Coldfire cards

- Campaign version 92 adds eight Glasswright cards, for 44 of 75. They add a Cold condition for holding no Heat, damage from held Heat, a way to spend all Heat at once, doubled Heat, and two Powers that react to Temper.
- 92 Glasswright, 654 combat, 148 act, 38 campaign relic, 22 save, 161 oath, 18 Kilnward event, 58 Mothbinder, 61 Starreader, 63 Bellkeeper, 102 neutral card and 880 slice checks passed, along with the campaign screen checks. The 29 new Glasswright checks cover every card, the Heat cap, stacked Powers, malformed definitions, unchanged pools for other characters, and exact restore.
- An independent read-only review found no rules defect. It compared 4,000 random fights using version 91 and older content with the previous commit, and all matched. In 6,000 random fights with the new cards, every damage preview matched the result. It found gaps in the test bot's estimates and unclear wording for Cold and Cooling Rack. Those were fixed, and the final campaigns ran after the fixes.
- Bots rarely drafted Radiant Shard or Shower of Sparks in the first run. Radiant Shard went from 5 to 6 damage and Shower of Sparks from 3 to 4, and the bots' draft value for Shower of Sparks was raised.
- With the final rules, seeds 20300–20395 and holdout 20400–20495 played 768 matched Glasswright campaigns, 384 on each version. Every run used legal actions, reproduced every simulated combat and restored the terminal save exactly.
- Clears went from 176 to 172 of 384: Pilgrim 150 → 151 of 192 and Final measure 26 → 21 of 192. That is too small a change to separate from chance. Human balance remains open.

| Card | Reward offers (both samples) | Drafted |
|---|---:|---:|
| Cold Chisel | 303 | 158 |
| Cold Start | 238 | 54 |
| Radiant Shard | 272 | 61 |
| Cooling Rack | 178 | 34 |
| Rekindle | 137 | 78 |
| Frosted Screen | 156 | 127 |
| Flashover | 86 | 85 |
| Shower of Sparks | 83 | 64 |

- Flashover is the one to watch. Bots took it almost every time, and it deals 23 damage to every enemy at 6 Heat.
- The recording shows a seeded fight with all five new event types. It uses a short deck and Overwound Spring so that they all appear. [Coldfire recording](dist/Bellwrought-Coldfire-Cards.mp4)
- The Windows build exported cleanly and the ZIP contains the executable and both Godot notices. The packaged executable was not launched for this batch.

## December 10, 2026 — Character relics

- Campaign version 91 adds three relics for each character, built on that character's own mechanic. This completes the 150-relic target.
- 654 combat checks, 148 act checks, 38 campaign relic checks, 22 save checks, 161 oath checks, 18 Kilnward event checks, 63 Glasswright, 58 Mothbinder and 61 Starreader checks, 880 slice checks and the campaign screen checks passed. New checks cover every effect, exact replay, rejected malformed definitions and refused relics of another character.
- An independent read-only review found two real problems, both fixed and tested:
  - Older break relics no longer counted a break caused by another relic in the same play. This changed 43 of 2,400 random fights on version 90 and older content, so some saved fights could have failed to restore. After the fix, the same 2,400 fights end exactly as they did before this change.
  - Furnace Roll allowed an endless turn with Tear the Clapper+, Courier's Fold+ and Bead Abacus. It now pays at most once each turn.
- The first run of the report left each new relic in very few campaigns, and two were never acquired in the main sample. A character's own relics are now four times as likely to be drawn. The tables below use the final rules.
- Seeds 20100–20147 and holdout 20200–20247 played 1,536 matched campaigns, 768 on each version. All report gates passed: every run used legal actions, reproduced every simulated combat and restored the terminal save exactly. Every relic was acquired and triggered in both samples.
- Clears went from 409 to 412 of 768 (main 209 → 214, holdout 200 → 198). Glasswright is the one to watch: it fell from 84 to 78 of 192, with a rise at Pilgrim in the main sample and a fall in the holdout. The sample is too small to separate that from chance. Human balance remains open.

| Character | Version 90 clears | Version 91 clears |
|---|---:|---:|
| Bellkeeper | 114 of 192 | 110 of 192 |
| Glasswright | 84 of 192 | 78 of 192 |
| Mothbinder | 110 of 192 | 116 of 192 |
| Starreader | 101 of 192 | 108 of 192 |

| Relic | Campaigns acquired (main + holdout) | Fights carried | Fights triggered |
|---|---:|---:|---:|
| Cracked Tongue | 14 | 66 | 23 |
| Furnace Roll | 17 | 98 | 93 |
| Cinder Apron | 23 | 139 | 136 |
| Slow Kiln | 9 | 53 | 53 |
| Annealing Fork | 19 | 80 | 76 |
| Crucible Lid | 9 | 53 | 39 |
| Silk Bobbin | 21 | 120 | 108 |
| Wing Dust | 14 | 94 | 92 |
| Twin Spool | 12 | 61 | 61 |
| Star Chart | 18 | 89 | 89 |
| Folded Almanac | 18 | 102 | 102 |
| Second Sight | 15 | 53 | 21 |

- Cracked Tongue and Second Sight trigger in well under half of the fights that carry them, because they need a deck that breaks Block or Unseals.
- The recording shows one seeded fight per character with all three relics triggering. [Character relic recording](dist/Bellwrought-Character-Relics.mp4)
- The Windows build exported cleanly and the ZIP contains the executable and both Godot notices. The packaged executable was not launched for this batch.

## December 10, 2026 — Bargain relics

- Campaign version 90 adds six relics that pair an effect with a cost, for 138 of the 150-relic target. Each act boss offers one as a third choice. The passage buttons now show each relic's full text instead of a tooltip.
- 620 combat checks, 145 act checks, 38 campaign relic checks, 22 save checks, 161 oath checks, 18 Kilnward event checks, 880 slice checks and the campaign screen checks passed. The 16 new combat checks and nine new campaign relic checks cover every effect and cost, the last-HP floor, the hand limit, combined rest penalties, exact replay and journal restore, and rejected malformed definitions. Bargains never enter an ordinary relic pool.
- An independent read-only review restored 60 full campaigns and replayed 138 fights with all six bargains exactly. It measured the passage buttons at 900×700 and 1440×900 and found that they fit. It found one real text defect, now fixed and tested: the Siphon forecast left out Overwound Spring's Energy. It also found gaps in the test bot's rest choices, which were fixed before the final runs.
- A rest site at full health with a fully upgraded deck used to have no legal action. It now offers "Move on".
- With the final rules, seeds 19900–19923 and holdout 20000–20023 played 768 matched campaigns. All report gates passed: every run used legal actions, reproduced every simulated combat and restored the terminal save exactly. Bots took a bargain whenever they had at least 60% HP and met two simple limits. Clears were 218 → 218 of 384 (main 112 → 111, holdout 106 → 107). This does not show that each bargain is balanced on its own, and human balance remains open. Debtor's Seal and Hungry Grindstone are the ones to watch, because good timing lowers their cost.

| Bargain | Campaigns acquired (main + holdout) | Fights carried |
|---|---:|---:|
| Overwound Spring | 46 | 302 |
| Bottomless Satchel | 40 | 257 |
| Glass Heart | 24 | 125 |
| Leaden Anchor | 33 | 203 |
| Debtor’s Seal | 32 | 140 |
| Hungry Grindstone | 39 | 287 |

- The recording shows three staged boss passages and a seeded fight with the four combat bargains. [Bargain relic recording](dist/Bellwrought-Bargain-Relics.mp4)
- The Windows build exported cleanly and the ZIP contains the executable and both Godot notices.

## December 10, 2026 — Abacus relics

- Campaign version 89 adds six relics that count Attacks, Skills, cards, Exhausts, upgraded cards or turns and pay out each time the count fills, for 132 of the 150-relic target.
- 604 combat checks, 144 act checks, 29 campaign relic checks, 22 save checks, 161 oath checks, 18 Kilnward event checks, 880 slice checks and the campaign screen checks passed. The 18 new combat checks cover every count and payout, repeat payouts, counting across turns, exact replay, winning and losing on Water Clock, and rejected malformed definitions.
- An independent read-only review compared 1,104 random fights before and after the change, without these relics, and found identical results. The same fights with all six relics replayed exactly. It found no serious defect. Its notes were addressed: counts stay visible when the relic list collapses, and a decided fight no longer logs payouts.
- The review found a player-driven infinite turn with Bead Abacus, Scored Tablet and a very thin, fully upgraded Glasswright deck. The specification allows earned infinites, so it stays. The review used an earlier Scored Tablet (every fourth upgraded card, draw 2). The final version (every second, draw 1) draws at the same rate.
- Scored Tablet was retuned because it triggered in only 3 of 37 fights at every fourth card and 4 of 37 at every third. The final version triggered in 13 of 50 across three samples. Upgraded cards are rare in bot decks.
- With the final rules, seeds 19600–19623, 19700–19723 and 19800–19823 played 1,152 matched campaigns. All used legal actions, reproduced every simulated combat and restored the terminal save exactly. One report gate failed and is left as recorded: in the second sample, Scored Tablet was carried in one fight and did not trigger.
- Clears rose in all three samples: 103 → 113, 97 → 108 and 101 → 108, or 301 → 329 of 576. The third sample was added to check the first two. These relics may make runs slightly easier. Nothing was weakened on bot results alone, and human balance remains open.

| Relic | Merchant offers / buys (three samples) | Fights carried / triggered | Campaigns acquired |
|---|---:|---:|---:|
| Striker’s Count | 12 / 8 | 155 / 144 | 27 |
| Knotted Cord | 9 / 4 | 57 / 35 | 12 |
| Bead Abacus | 10 / 1 | 116 / 109 | 22 |
| Ash Pips | 3 / 0 | 55 / 47 | 8 |
| Scored Tablet | 23 / 0 | 50 / 13 | 10 |
| Water Clock | 5 / 1 | 59 / 58 | 13 |

- The seeded recording pays out all six relics, three of them more than once, and wins on turn 6. [Counting relic recording](dist/Bellwrought-Abacus-Relics.mp4)
- The Windows build exported cleanly and the ZIP contains the executable and both Godot notices.

## December 10, 2026 — Breakwater relics

- Campaign version 88 adds a full-block trigger and six relics, for 126 of the 150-relic target. They trigger once per fight when Block stops all damage from the enemies' turn, and pay out on the next turn.
- 586 combat checks, 143 act checks, 29 campaign relic checks, 22 save checks, 161 oath checks, 18 Kilnward event checks, 880 slice checks and the campaign screen checks passed. The nine new combat checks cover exact effects, a 2 HP leak, a leak healed back by another relic, a turn without attacks, a second full block, winning on the trigger, dying to Poison first, and a Husk burst.
- An independent read-only review ran all six relics in 138 fights across every encounter and found no wrong trigger and no serious defect. Three low-severity notes were addressed: the text now says "the enemies' turn" instead of "a whole turn", a pending trigger is cleared when the fight ends, and the rules explain that Answering Hammer can burst a Husk against an unblocked hero.
- On seeds 19400–19423 and holdout 19500–19523, all 768 matched campaigns used legal actions, reproduced every simulated combat and restored the terminal save exactly. One report gate failed and is left as recorded: in the holdout, Breakwater Bell was carried in one fight and did not trigger. Clears went from 207 to 208 of 384 (main 99 → 103, holdout 108 → 105). Human balance remains open. Text, popup and cleanup changes were made after these runs and change no outcome.

| Relic | Merchant offers / buys (main + holdout) | Fights carried / triggered | Campaigns acquired |
|---|---:|---:|---:|
| Breakwater Bell | 0 / 0 | 73 / 49 | 11 |
| Harbor Log | 4 / 1 | 157 / 126 | 24 |
| Unbowed Crest | 3 / 2 | 88 / 58 | 16 |
| Answering Hammer | 2 / 0 | 35 / 20 | 5 |
| Opened Guard | 2 / 0 | 24 / 13 | 6 |
| Seasoned Planks | 8 / 3 | 53 / 32 | 11 |

- The seeded recording blocks the first enemy turn, triggers all six relics on turn 2 and wins on turn 3. [Full-block relic recording](dist/Bellwrought-Breakwater-Relics.mp4)
- The Windows build exported cleanly and the ZIP contains the executable and both Godot notices.

## December 10, 2026 — Satchel relics

- Campaign version 87 adds six relics that act once when taken, for 120 of the 150-relic target. All five ways of gaining a relic now use one shared rule.
- The campaign relic suite passes 29 checks, 12 of them new. They cover exact results for all six relics, a full potion belt, a fully upgraded deck, a boss cache, unchanged campaign RNG, a fight that uses the added potion slot, and exact journal restore of naturally earned relics in both v86 and v87.
- 577 combat checks, 142 act checks, 22 save checks, 161 oath checks, 18 Kilnward event checks, 880 slice checks and the campaign screen checks passed. The act checks confirm that v87 changes no map, RNG, potion pool or encounter.
- An independent read-only review played 1,000 natural campaigns with a save round trip and found no mismatch and no game defect. Its four low-severity notes were addressed: a pickup with nothing to do now says "no effect", the Short belt oath reads "Begin with two potion slots", and two tests now check what their labels claim.
- On seeds 19200–19223 and holdout 19300–19323, all 768 matched campaigns used legal actions, reproduced every simulated combat and restored the terminal save exactly. Two report gates failed and are left as recorded: in the holdout, no campaign acquired Sealed Purse or Grinder's Gift. Both were acquired and worked in the main sample. Clears went from 195 to 201 of 384 (main 97 → 102, holdout 98 → 99). Human balance remains open. The "no effect" text and oath wording were added after these runs and change no outcome.

| Relic | Merchant offers / buys (main + holdout) | Campaigns acquired | Campaigns with an effect |
|---|---:|---:|---:|
| Stout Thread | 13 / 5 | 8 | 8 |
| Sealed Purse | 7 / 0 | 5 | 5 |
| Grinder’s Gift | 2 / 1 | 2 | 2 |
| Deep Sash | 4 / 2 | 7 | 7 |
| Crate of Vials | 4 / 0 | 15 | 15 |
| Warm Ladle | 3 / 1 | 10 | 10 |

- The recording opens each relic from a staged strongbox and shows its result. [Pickup relic recording](dist/Bellwrought-Satchel-Relics.mp4)
- The Windows build exported cleanly and the ZIP contains the executable and both Godot notices.

## December 10, 2026 — Wayfarer relics

- Campaign version 86 adds six relics that give gold or healing between fights, for 114 of the 150-relic target. They fire in the campaign rules, never in combat, and the room text names each payout.
- The new campaign relic suite passes 17 checks. They cover exact payouts for all six relics, the maximum-HP limit, the hardest oath's rest penalty and upgrade cost, defeat, an elite that awards Bounty Ledger itself, note clearing, and exact journal restore of a run that earned its relic normally.
- 577 combat checks, 141 act checks, 22 save checks, 161 oath checks, 18 Kilnward event checks, 880 slice checks and the campaign screen checks passed. The act checks confirm that v86 changes no map, RNG, potion pool or encounter.
- The Kilnward event suite was already failing before this change. One check compared version 42 with the newest version instead of version 43, so later relic batches changed the Lamplighter's Cache stock it compared. It now compares against version 43, as its name says. The same failure was reproduced on commit 2610220.
- An independent read-only review found no serious defect. It replayed 120 campaigns with a save round trip after every decision and found no mismatch. Its minor findings were addressed: payout notes no longer linger on the route or next-act screens, and rest sites now say that Whetstone Kit heals.
- The first comparison used smaller payouts. Most relics fired only a few times per 192 campaigns, so Toll Purse went from 20 to 35 gold, Bounty Ledger from 25 to 40 gold, Roadside Cairn from 5 to 8 HP, Bedding Roll from 6 to 8 HP and Whetstone Kit from 6 to 10 HP.
- With the final amounts, seeds 19000–19023 and holdout 19100–19123 played 768 matched campaigns. All used legal actions, reproduced every simulated combat and restored the terminal save exactly. Two report gates failed and are left as recorded: in the holdout, Toll Purse and Bounty Ledger were acquired in two and three campaigns but never paid out. Both paid out in the main sample. Clears went from 212 to 207 of 384 (main 104 → 101, holdout 108 → 106).
- Evidence for these relics is thin. They were acquired 33 times in total, bots bought none of 33 merchant offers, and the test bot ignores Whetstone Kit when choosing at rest sites. Human balance remains open.

| Relic | Merchant offers / buys (main + holdout) | Fights carried / payouts | Campaigns acquired |
|---|---:|---:|---:|
| Toll Purse | 9 / 0 | 23 / 4 | 4 |
| Roadside Cairn | 6 / 0 | 48 / 8 | 9 |
| Bedding Roll | 2 / 0 | 11 / 3 | 2 |
| Whetstone Kit | 11 / 0 | 30 / 3 | 6 |
| Pilgrim’s Flask | 1 / 0 | 19 / 16 | 5 |
| Bounty Ledger | 4 / 0 | 20 / 1 | 7 |

- The recording uses staged rooms with all six relics held, and each payout matched its rule. [Campaign relic recording](dist/Bellwrought-Wayfarer-Relics.mp4)
- The Windows build exported cleanly and the ZIP contains the executable and both Godot notices.

## December 10, 2026 — Pocket relics and the fourth-card trigger

- Campaign version 85 adds a fourth-card-in-a-turn relic trigger and six shared relics, for 108 of the 150-relic target. Unused Pocket relics show the turn's count, such as 3/4, beside their name.
- The trigger changed twice during testing:
  - "Play the last card in your hand" never fired in seven scripted showcase fights.
  - "Play a third card" fired in all but one of the 314 fights that carried one of the relics, so it was not a real condition.
  - "Play a fourth card" fired in 258 of 317.
- All 575 combat checks passed, including 8 new checks: counts from different turns do not add up, the relics wait through three cards, the count is shown, the fourth card triggers all six with exact results against an identical relic-free fight, fights without these relics keep no count, and a Husk burst caused by Last Ember is final.
- The 140 default act checks passed, including a check that v85 changes no map, RNG, potion pool or encounter and only adds six relics. 22 save checks and 880 slice checks passed.
- An independent read-only review found one defect, now fixed. If Last Ember's damage burst a Husk and killed the hero, Quiet Tithe then healed them and the fight went on. Relic resolution now stops once the hero is dead. By reading the code, the same hole existed for Challenge Coin with Mender's Thread (v84) and Thorn Collar with Bitter Root (v83). The fix is not version-gated, so a v83 or v84 journal that relied on such a revival would replay differently.
- On seeds 18800–18823 and holdout 18900–18923, all 768 matched campaigns used legal actions, reproduced every simulated combat and restored the terminal save exactly. One report gate failed and is left as recorded: in the main sample Second Bellows was carried in only one fight and did not trigger. In the holdout it triggered in 41 of 43. Every other gate passed. Clears went from 223 to 216 of 384 (main 107 → 105, holdout 116 → 111). Human balance remains open.

| Relic | Merchant offers / buys (main + holdout) | Fights carried / triggered | Campaigns acquired |
|---|---:|---:|---:|
| Lining Pocket | 3 / 1 | 32 / 29 | 7 |
| Second Bellows | 3 / 0 | 44 / 41 | 12 |
| Open Palm | 1 / 0 | 79 / 59 | 13 |
| Empty Scabbard | 1 / 0 | 24 / 19 | 7 |
| Last Ember | 2 / 1 | 43 / 37 | 8 |
| Quiet Tithe | 2 / 0 | 95 / 73 | 15 |

- The seed 74 native showcase, starting at 70 of 80 HP against a Bell Escort with 10 opening Block, won on turn three with 70 HP after all six relics fired. [Full encounter recording](dist/Bellwrought-Pocket-Relics.mp4)
- The Windows build exported cleanly and the ZIP contains the executable and both Godot notices.

## December 10, 2026 — Rival relics and the enemy-Strength trigger

- Campaign version 84 adds a first-enemy-Strength relic trigger, a new "sap" relic effect and six shared relics, for 102 of the 150-relic target.
- All 567 combat checks passed, including 5 new checks:
  - The relics wait.
  - The Lead Talon's opening Strength triggers all six after its turn. Hush Weight removes the Talon's 2 Strength, both enemies gain 2 Weak and take 5 more damage than in an identical relic-free fight, and the hero heals 5 and gains 2 Strength and 1 Dexterity.
  - Hush Weight saps a Belfry Watchman's Vigil Strength before the Watchman attacks.
  - Validation rejects a drawing enemy-Strength relic.
- The 139 default act checks passed, including a check that v84 changes no map, RNG, potion pool or encounter and only adds six relics. 22 save checks and 880 slice checks passed, and the Rival, Ward and Keeper showcases still win.
- An independent read-only review found one timing defect, now fixed. Vigil Strength is gained at the end of the hero's turn, but its relics waited until after the Watchman's whole turn. A probe showed Hush Weight sapping only after the Watchman had already hit for 17 with the full +6. Deferred relic triggers now also resolve right after Vigils.
  - The review confirmed that every other Strength source is flushed before the command returns: Molten, grief, Rising and enemy moves.
  - Challenge Coin killing a Mourner cannot fire a relic twice.
  - Sap leaves negative Strength alone.
- On seeds 18600–18623 and holdout 18700–18723, all 768 matched campaigns used legal actions, reproduced every simulated combat and restored the terminal save exactly. Every new relic was acquired and triggered in both samples, and every report gate passed. Clears went from 198 to 210 of 384 (main 94 → 99, holdout 104 → 111), and were unchanged by the Vigil fix. Human balance remains open.

| Relic | Merchant offers / buys (main + holdout) | Fights carried / triggered | Campaigns acquired |
|---|---:|---:|---:|
| Hush Weight | 11 / 3 | 93 / 52 | 17 |
| Damping Cloth | 4 / 2 | 131 / 62 | 23 |
| Rival’s Mark | 5 / 3 | 85 / 38 | 16 |
| Steady Hand | 9 / 4 | 87 / 35 | 12 |
| Challenge Coin | 2 / 0 | 29 / 15 | 11 |
| Mender’s Thread | 1 / 0 | 32 / 16 | 10 |

- The seed 71 native showcase, starting at 70 of 80 HP against the Rookery with 10 opening Block, won on turn three with 72 HP after all six relics fired on the Lead Talon's opening Strength. [Full encounter recording](dist/Bellwrought-Rival-Relics.mp4)
- The Windows build exported cleanly and the ZIP contains the executable and both Godot notices.

## December 10, 2026 — Ward relics and the debuff trigger

- Campaign version 83 adds a first-debuff relic trigger and six shared relics, for 96 of the 150-relic target.
  - The trigger fires on the first Weak, Vulnerable, Poison or Scorch the hero gains.
  - It adds a new "cleanse" relic effect and allows the potion-only blast effect on relics.
  - The pending trigger is deferred the same way as the half-HP trigger.
- All 562 combat checks passed, including 6 new checks:
  - The relics wait for a debuff.
  - The Sexton's opening Vulnerable triggers all six after its turn. Salt Ward clears the Vulnerable, Bitter Root heals 5 against an identical relic-free fight, and the hero gains 1 Strength and 1 Dexterity. The Sexton takes 6 more damage and gains 3 Poison.
  - Starting a fight with 3 Weak triggers Salt Ward at once, leaving 1.
  - Thorn Collar killing the last enemy after its turn wins before the hero's Poison ticks.
  - Validation rejects an Energy-giving debuff relic.
- The 138 default act checks passed, including a check that v83 changes no map, RNG, potion pool or encounter and only adds six relics. 22 save checks and 880 slice checks passed, and the Ward, Brink and Mill showcases still win.
- An independent read-only review found one defect, now fixed. Thorn Collar is the first relic that deals damage. When it killed the last enemy between enemy turns, nothing declared the win until the hero's next turn began. A probe had the hero's own Poison then kill them, turning a won fight into a defeat. Every relic flush now settles the fight. The review also confirmed:
  - Every way the hero gains a debuff sets the flag, and the flag is flushed before the command returns.
  - Cleanse is not accepted on cards.
  - Combat previews are no less accurate than before.
- In the first report run, Thorn Collar was offered 8 times and never bought, and Salt Ward never triggered. I raised their campaign-bot values from 3.9 to 4.3 and from 3.4 to 3.8 respectively. After that change and the fix, on seeds 18400–18423 and holdout 18500–18523:
  - All 768 matched campaigns used legal actions, reproduced every simulated combat and restored the terminal save exactly.
  - Every new relic was acquired and triggered in both samples, and every report gate passed.
  - Clears went from 224 to 223 of 384 (main 113 → 110, holdout 111 → 113). Human balance remains open.

| Relic | Merchant offers / buys (main + holdout) | Fights carried / triggered | Campaigns acquired |
|---|---:|---:|---:|
| Salt Ward | 7 / 1 | 36 / 18 | 9 |
| Thorn Collar | 12 / 6 | 46 / 22 | 7 |
| Lead Lining | 2 / 0 | 97 / 36 | 16 |
| Spite Thorn | 4 / 0 | 84 / 33 | 13 |
| Bitter Root | 3 / 1 | 38 / 20 | 8 |
| Gall Stone | 1 / 1 | 104 / 41 | 15 |

- The seed 68 native showcase, starting at 70 of 80 HP against the Sexton, won on turn three with 71 HP after all six relics fired on the Sexton's opening Vulnerable. [Full encounter recording](dist/Bellwrought-Ward-Relics.mp4)
- The Windows build exported cleanly and the ZIP contains the executable and both Godot notices.

## December 10, 2026 — Brink relics and the half-HP trigger

- Campaign version 82 adds a first-time-at-half-HP relic trigger and six shared relics, for 90 of the 150-relic target.
  - It is noted only when an unused relic waits for it.
  - It resolves after the draining command, after an enemy's whole turn, or at combat start if the hero begins there.
  - Draw and Energy effects are rejected.
- All 556 combat checks passed, including 7 new checks:
  - The relics wait above half HP.
  - Falling to half during the enemy turn triggers all six, with more HP than an identical relic-free fight, 2 Strength and 2 Dexterity. Every living enemy gets Weak and Vulnerable, and the enemy whose hit caused it keeps both at 2.
  - Starting at 30 of 64 gives Splinted Shield's Block at once.
  - Paying Crown the Clapper's HP down to half triggers Blood Oath during the card.
  - A Tower Clock Midnight strike that halves HP resolves the relics before the card's command returns.
  - Validation rejects a drawing half-HP relic.
- The 137 default act checks passed, including a check that v82 changes no map, RNG, potion pool or encounter and only adds six relics. 22 save checks and 880 slice checks passed, and the Brink, Mill and Keeper showcases still win.
- An independent read-only review found one defect, now fixed. A Tower Clock's Midnight strike, which lands outside the action queue after a card, could leave the half-HP flag pending when the command returned. The relics would then fire late, on the next card or after the next enemy's move.
  - Every command now flushes pending relic triggers before returning, and clears them if the fight has ended.
  - The review also found that relics fired mid-way through the attacking enemy's turn shortened that enemy's new Weak and Vulnerable by one. Enemy-caused half-HP triggers now wait until that enemy's turn is complete.
  - GAME_RULES describes the timing, including that Block gained then only protects against enemies still to act.
- After the fixes, on seeds 18200–18223 and holdout 18300–18323, all 768 matched campaigns used legal actions, reproduced every simulated combat and restored the terminal save exactly, and every new relic was acquired and triggered in both samples. All report gates passed. Clears went from 216 to 214 of 384 (main 113 → 104, holdout 103 → 110). The clears were unchanged by the timing fix, and Hollow Bell gained one trigger. Human balance remains open.

| Relic | Merchant offers / buys (main + holdout) | Fights carried / triggered | Campaigns acquired |
|---|---:|---:|---:|
| Last Candle | 2 / 1 | 72 / 22 | 16 |
| Splinted Shield | 6 / 0 | 61 / 35 | 10 |
| Blood Oath | 9 / 4 | 88 / 20 | 22 |
| Hollow Bell | 6 / 0 | 84 / 21 | 13 |
| Rusted Nail | 5 / 1 | 43 / 14 | 6 |
| Tar Cloak | 11 / 4 | 106 / 21 | 15 |

- The seed 66 native showcase, starting at 44 of 80 HP against a Bell Escort with 10 opening Block, won on turn three with 42 HP after all six relics fired. [Full encounter recording](dist/Bellwrought-Brink-Relics.mp4)
- The Windows build exported cleanly and the ZIP contains the executable and both Godot notices.

## December 10, 2026 — Mill relics and the reshuffle trigger

- Campaign version 81 adds a first-reshuffle relic trigger and six shared relics that use it, for 84 of the 150-relic target. A reshuffle is noted only when an unused relic is waiting for it. The relics resolve once the draw finishes: at turn start after the normal draw, or during a card after its effects drain. No command returns with the pending flag still set.
- All 549 combat checks passed, including 4 new checks:
  - The Mill relics wait through turn one.
  - A thin six-card deck reshuffles on turn two and triggers all six. The checks cover hand size, the extra Energy, 7 Block, 1 Strength, 3 Poison on each living enemy, and 4 more HP than an identical relic-free fight.
  - A deck whose draw pile still has cards does not reshuffle.
  - A reshuffle inside Ratchet Step's draw triggers Spindle mid-turn and leaves no pending flag.
- The 136 default act checks passed, including a check that v81 changes no map, RNG, potion pool or encounter and only adds six relics. 22 save checks and 880 slice checks passed.
- An independent read-only review traced all four draw call sites and found no defects:
  - Every pending reshuffle is flushed before a command returns, so the flag cannot reach a save or the view.
  - Turnstone's Energy survives the turn-start refill.
  - A second reshuffle from Deckhand's Glove never fires a relic twice.
  - Relics fired after a winning blow are harmless.
  - Older versions never set the flag.
  - It noted that the thin-deck test's 6-card hand comes from one card drawn plus the remaining pile, which is still the correct expectation.
- On seeds 18000–18023 and holdout 18100–18123, all 768 matched campaigns used legal actions, reproduced every simulated combat and restored the terminal save exactly, and every new relic was acquired and triggered in both samples, with all report gates passing. Clears went from 198 to 203 of 384 (main 96 → 102, holdout 102 → 101). Human balance remains open.

| Relic | Merchant offers / buys (main + holdout) | Fights carried / triggered | Campaigns acquired |
|---|---:|---:|---:|
| Deckhand’s Glove | 9 / 4 | 54 / 43 | 11 |
| Turnstone | 7 / 4 | 53 / 47 | 10 |
| Millwheel | 10 / 6 | 63 / 52 | 14 |
| Spindle | 5 / 4 | 97 / 63 | 20 |
| Silt Sieve | 7 / 3 | 104 / 85 | 12 |
| Loom Shuttle | 11 / 4 | 62 / 56 | 12 |

- The seed 64 native showcase, starting at 70 of 80 HP against a Bell Escort with 10 opening Block, won on turn four with 69 HP after all six relics fired on the turn-three reshuffle. [Full encounter recording](dist/Bellwrought-Mill-Relics.mp4)
- The Windows build exported cleanly and the ZIP contains the executable and both Godot notices.

## December 10, 2026 — Keeper relics and two new relic triggers

- Campaign version 80 adds two relic triggers to the combat rules and six shared relics that use them, for 78 of the 150-relic target. **Unspent Energy** fires when a turn ends with Energy left, before Vigils, discards and enemy turns. **Enemy wound** fires after an enemy's turn if it cost the player HP, before the next enemy acts. Validation rejects draw and Energy effects for both, since they would be lost before the next turn.
- All 544 combat checks passed, including 5 new checks:
  - Ending a turn with Energy left triggers Banked Ember, Miser's Purse and Slack Tide before enemies act. The first enemy hit is partly absorbed, and the player ends with more HP than an identical fight without relics.
  - Spending every Energy on Close Shutters leaves Banked Ember unused.
  - The wound relics wait until an enemy costs HP, then fire together with more HP left than the plain fight.
  - Validation refuses a drawing or Energy-giving relic on either trigger but accepts a Block one.
- The distinct-relic check passes. The 135 default act checks passed, including a check that v80 changes no map, RNG, potion pool or encounter and only adds six relics. 22 save checks and 880 slice checks passed, and the Carillon, Keeper and Watch showcases still win.
- The tactical test policy now avoids spending its last Energy while an unspent-Energy relic is ready, weighing the relic's value against the card using only visible relic state. Without this, the bot never ended a turn with Energy left, so those relics could not be measured.
- An independent read-only review found no defects:
  - Neither trigger can run while the action queue is resolving.
  - Weak from Slack Tide applies to that enemy's attack before it expires.
  - End-of-turn Block lasts through the enemy turns.
  - The player's own Poison and Scorch do not count as a wound.
  - Old versions are unchanged because no earlier relic uses these triggers.
  - The new triggers use no randomness.
  - It noted that the tests do not isolate Slack Tide's Weak or show Shell Plate's Block absorbing a later hit.
- On seeds 17800–17823 and holdout 17900–17923, all 768 matched campaigns used legal actions, reproduced every simulated combat and restored the terminal save exactly. Every new relic was acquired and triggered in both samples, and the report gates all passed. Clears went from 182 to 198 of 384 (main 95 → 94, holdout 87 → 104). Human balance remains open.

| Relic | Merchant offers / buys (main + holdout) | Fights carried / triggered | Campaigns acquired |
|---|---:|---:|---:|
| Banked Ember | 8 / 2 | 46 / 33 | 10 |
| Miser’s Purse | 8 / 4 | 45 / 36 | 11 |
| Slack Tide | 2 / 0 | 96 / 69 | 21 |
| Grudge Knot | 11 / 1 | 10 / 9 | 6 |
| Bruise Salve | 3 / 1 | 69 / 53 | 9 |
| Shell Plate | 4 / 0 | 47 / 35 | 9 |

- The seed 62 native showcase, starting at 70 of 80 HP against a Bell Escort with 10 opening Block, won on turn four with 71 HP after all six relics fired. [Full encounter recording](dist/Bellwrought-Keeper-Relics.mp4)
- The Windows build exported cleanly and the ZIP contains the executable and both Godot notices.

## December 10, 2026 — Watch relics

- Campaign version 79 adds six shared relics for a total of 72 of the 150-relic target, using existing triggers. All 539 combat checks passed, including new checks that Watch Glass waits through turn two and draws 2 on turn three, a kill with another enemy standing triggers Ragged Banner, Hearth Brick heals back Crown the Clapper's 4 HP cost, an upgraded Latchkey triggers Patience Stone and Burnisher, and Salve Cork heals 50 to 55 after a potion. The distinct-relic check passes. The 134 default act checks passed, including a check that v79 changes no map, RNG, potion pool or encounter and only adds six relics. 22 save checks and 880 slice checks passed, and the Carillon, Watch and Weir showcases still win.
- An independent read-only review found no rule defects but judged three relics to be weaker variants of existing designs: Ragged Banner beside Gallows Chalk, Watch Glass beside Tally Wheel, and Burnisher beside Tarnished Pin and Rivet Pouch. They are kept, but the shared design space of existing triggers and effects is now thin, and later relic batches should add new triggers or effect kinds rather than more combinations.
- **The relic report gate changed again.** The per-group check now gates legality, exact replay, save restore and old pools holding no new relics, but no longer requires every current-version group to pick up a new relic; a group with none prints a note. In the main sample, Mothbinder at Final measure picked up none of the six new relics in 24 campaigns (8 clears, 10 final boss arrivals). This loosens the gate for earlier batches too, and it loses the check that each character and difficulty group separately sees new relics; only the summed per-relic check remains for that.
- On seeds 17600–17623 and holdout 17700–17723, all 768 matched campaigns used legal actions, reproduced every simulated combat and restored the terminal save exactly. **One holdout check fails:** Hearth Brick was carried into 15 holdout fights and never triggered, because those decks played no Power. The campaign policy rates it too low to buy without Powers; bots received it as forced elite, treasure or boss rewards. Every other new relic was acquired and triggered in both samples, and Hearth Brick triggered 17 times in the main sample. Clears went from 204 to 200 of 384 (main 107 → 108, holdout 97 → 92). Human balance remains open.

| Relic | Merchant offers / buys (main + holdout) | Fights carried / triggered | Campaigns acquired |
|---|---:|---:|---:|
| Ragged Banner | 4 / 1 | 57 / 24 | 15 |
| Hearth Brick | 22 / 0 | 57 / 17 | 12 |
| Patience Stone | 12 / 3 | 105 / 90 | 21 |
| Watch Glass | 1 / 0 | 159 / 154 | 27 |
| Salve Cork | 9 / 3 | 64 / 24 | 12 |
| Burnisher | 9 / 0 | 98 / 30 | 22 |

- The seed 7 Kiln Choir showcase, with Rivercoat and an upgraded Latchkey added, the hero at 70 of 80 HP and 12 enemy opening Block, won on turn three with 78 HP after all six relics fired. The lab preset matches it. [Full encounter recording](dist/Bellwrought-Watch-Relics.mp4)
- The Windows build exported cleanly and the ZIP contains the executable and both Godot notices.

## December 10, 2026 — Weir relics

- Campaign version 78 adds six shared relics for a total of 66 of the 150-relic target, using existing triggers. All 533 combat checks passed, including new checks that Weir Stone waits for turn two and then gives every living enemy 3 Poison, Molten Gasket triggers Cinder Anvil's Strength and Hymn Book's Energy, a first-Attack kill triggers Toll Rope's Energy and Barnacle's Block, and an upgraded card triggers Salvage Hook. The distinct-relic check passes. The 133 default act checks passed, including a check that v78 changes no map, RNG, potion pool or encounter and only adds six relics. 22 save checks and 880 slice checks passed, and the Carillon, Weir and Ferry showcases still win.
- An independent read-only review found no rule defects. It found that the Weir lab preset used the plain pressure deck, so Salvage Hook could never fire there; the preset now adds the upgraded Bell Hammer and 10 enemy opening Block, matching the showcase. It noted that Weir Stone is close in spirit to Soapstone and Brine Jar, and that Hymn Book and Toll Rope behave almost like a flat +1 Energy per fight.
- **The relic report gate changed in this batch.** With 66 relics, any single relic reaches a merchant shelf only a few times in 192 campaigns, so the per-relic check now requires acquisition and triggering, prints a note when a relic was never stocked, and adds a separate check that merchants stocked at least one new relic. This would retroactively pass the Lamp Oil (Lamplighter) and Lock Keeper (Ferry) shop misses recorded above; those entries are left as they were run.
- On seeds 17400–17423 and holdout 17500–17523, all 768 matched campaigns across all four characters at Pilgrim and Final measure used legal actions, reproduced every simulated combat and restored the terminal save exactly. Every new relic was acquired and triggered in both samples. No holdout merchant stocked Salvage Hook, which under the old gate would have failed; it was stocked twice in the main sample and acquired in 24 campaigns. The shop gate was evaluated from these same totals rather than a rerun. Clears went from 200 to 202 of 384 (main 106 → 109, holdout 94 → 93). Human balance remains open.

| Relic | Merchant offers / buys (main + holdout) | Fights carried / triggered | Campaigns acquired |
|---|---:|---:|---:|
| Cinder Anvil | 12 / 3 | 135 / 112 | 22 |
| Hymn Book | 9 / 2 | 110 / 110 | 21 |
| Toll Rope | 13 / 8 | 172 / 172 | 23 |
| Barnacle | 8 / 1 | 27 / 21 | 7 |
| Weir Stone | 15 / 6 | 112 / 112 | 27 |
| Salvage Hook | 2 / 0 | 138 / 65 | 24 |

- The seed 52 native showcase with 80 HP and 10 enemy opening Block beat the Bell Escort on turn three with 77 HP after all six relics fired. [Full encounter recording](dist/Bellwrought-Weir-Relics.mp4)
- The Windows build exported cleanly and the ZIP contains the executable and both Godot notices.

## December 10, 2026 — Ferry relics

- Campaign version 77 adds six shared relics for a total of 60 of the 150-relic target, using existing triggers. All 528 combat checks passed, including new checks that River Stone waits through turns one to three and then gives every living enemy 2 Weak, Rope Ladder draws 2 after a Power, Latchkey removing Block triggers Ferryman's Lantern, Lock Keeper and Oarlock, and an upgraded card triggers Eelskin. The 132 default act checks passed, including a check that v77 changes no map, RNG, potion pool or encounter and only adds six relics. 22 save checks and 880 slice checks passed, and the Carillon, Ferry and Surveyor showcases still win.
- The distinct-relic check caught the first Rope Ladder draft copying Kettle Plate, and an independent review found that the first Lock Keeper draft was Fracture Gauge with a larger draw. Rope Ladder now draws 2 and Lock Keeper now gives 1 Strength. The check was tightened to compare kinds of effect rather than exact amounts; it found two older pairs (Spare Ratchet and Salted Ledger, Sexton's Coin and Surveyor's Rope), which are listed as known exceptions because changing shipped relics would change saved runs. The review's other suggestion, a tactical bonus for Ferryman's Lantern, was added.
- On seeds 17200–17223 and holdout 17300–17323, all 768 matched campaigns across all four characters at Pilgrim and Final measure used legal actions, reproduced every simulated combat and restored the terminal save exactly. Every new relic was acquired and triggered in both samples. **One main-sample check fails:** no main-sample merchant stocked Lock Keeper, though it was stocked 4 times in the holdout and acquired in 11 campaigns through other rewards. Clears went from 213 to 205 of 384 (main 107 → 101, holdout 106 → 104). Human balance remains open.

| Relic | Merchant offers / buys (main + holdout) | Fights carried / triggered | Campaigns acquired |
|---|---:|---:|---:|
| Rope Ladder | 19 / 1 | 30 / 16 | 9 |
| River Stone | 6 / 0 | 133 / 104 | 20 |
| Ferryman’s Lantern | 24 / 4 | 110 / 93 | 27 |
| Eelskin | 17 / 0 | 61 / 16 | 19 |
| Lock Keeper | 4 / 0 | 65 / 26 | 11 |
| Oarlock | 11 / 5 | 95 / 95 | 19 |

- The seed 7 native showcase with 80 HP and 6 enemy opening Block beat the Drowned Carillon on turn seven with 79 HP after all six relics fired. [Full encounter recording](dist/Bellwrought-Ferry-Relics.mp4)
- The Windows build exported cleanly and the ZIP contains the executable and both Godot notices.

## December 10, 2026 — Distinct relic guard

- After the Surveyor review found a relic that copied another, the combat suite now checks that no two relics share both a trigger and an identical effect list. It passes for all 54 relics, and the suite now has 521 checks, all passing.

## December 10, 2026 — Surveyor relics

- Campaign version 76 adds six shared relics for a total of 54 of the 150-relic target, using existing triggers. All 520 combat checks passed, including 6 new checks: Tally Stick's Energy on turn two, Stern Lamp's 10 Block on turn three, Map Pin's Block after Molten Gasket, Latchkey removing Block so Brine Jar poisons every enemy, Surveyor's Rope healing 50 to 55 on the first kill, and Drift Glass's Energy after a potion. The 131 default act checks passed, including a check that v76 changes no map, RNG, potion pool or encounter and only adds six relics. 22 save checks and 880 slice checks passed, and the Carillon, Surveyor and Lamplighter showcases still win.
- An independent read-only review found no rule defects. It noticed that the first Drift Glass draft (draw 2 after the first potion) exactly duplicated the existing Wick Coil, so Drift Glass now gives 1 Energy instead, and its test, policy value and reports were redone. Surveyor's Rope remains close to Sexton's Coin (heal 5 rather than 4 after a kill). The reviewer also noted the Sexton showcase has one enemy, so it proves Brine Jar fires but not its Poison spread; the combat test covers the spread.
- On seeds 17000–17023 and holdout 17100–17123, all 768 matched campaigns across all four characters at Pilgrim and Final measure used legal actions, reproduced every simulated combat and restored the terminal save exactly, and every new relic was offered, carried, triggered and acquired in both samples. Clears went from 202 to 207 of 384 (main 100 → 106, holdout 102 → 101). Human balance remains open.

| Relic | Merchant offers / buys (main + holdout) | Fights carried / triggered | Campaigns acquired |
|---|---:|---:|---:|
| Map Pin | 11 / 1 | 213 / 211 | 30 |
| Tally Stick | 12 / 4 | 138 / 137 | 19 |
| Brine Jar | 11 / 3 | 83 / 25 | 16 |
| Surveyor’s Rope | 20 / 1 | 90 / 82 | 15 |
| Drift Glass | 8 / 2 | 143 / 53 | 29 |
| Stern Lamp | 14 / 2 | 52 / 52 | 10 |

- The seed 46 native showcase, starting at 70 of 80 HP against the Sexton of Glass, won on turn five with 77 HP after all six relics fired. [Full encounter recording](dist/Bellwrought-Surveyor-Relics.mp4)
- The Windows build exported cleanly and the ZIP contains the executable and both Godot notices.

## December 10, 2026 — Lamplighter relics

- Campaign version 75 adds six shared relics for a total of 48 of the 150-relic target, using existing triggers. All 514 combat checks passed, including 5 new checks: Soapstone's opening Poison on every enemy, Lamplighter's Pole's extra Energy on turn three, Oilcloth's 7-card hand on turn four, Molten Gasket triggering Wick Trimmer's Block and Lamp Oil's heal, and a kill with another enemy standing triggering Chain Link's Block and draw. The 130 default act checks passed, including a check that v75 changes no map, RNG, potion pool or encounter and only adds six relics. 22 save checks and 880 slice checks passed, and the Carillon, Lamplighter and Harbor showcases still win.
- An independent read-only review found no defects and traced each test value to the rules. Its two cleanups were applied: a redundant term was removed from the Energy test, and the Chain Link lab note now says it needs a foe left standing.
- The first 16-seed reports had three per-sample coverage misses (a Final measure group with no new relic acquired, Chain Link never in a main-sample shop, Lamp Oil never in a holdout shop), so the reports were widened to 24 seeds and three low policy values were raised slightly. On seeds 16800–16823 and holdout 16900–16923, all 768 matched campaigns used legal actions, reproduced every simulated combat and restored the terminal save exactly. Every new relic was acquired and triggered in both samples. **One holdout check still fails:** Lamp Oil was never stocked by a holdout merchant, though it was stocked twice in the main sample and acquired in 21 campaigns through other rewards. This is recorded as a coverage shortfall, not hidden. Clears went from 198 to 207 of 384 (main 94 → 103, holdout 104 → 104). Human balance remains open.

| Relic | Merchant offers / buys (main + holdout) | Fights carried / triggered | Campaigns acquired |
|---|---:|---:|---:|
| Wick Trimmer | 24 / 5 | 124 / 114 | 41 |
| Lamp Oil | 2 / 0 | 139 / 135 | 21 |
| Lamplighter’s Pole | 22 / 6 | 146 / 146 | 26 |
| Oilcloth | 18 / 0 | 60 / 47 | 14 |
| Soapstone | 6 / 1 | 120 / 120 | 30 |
| Chain Link | 10 / 6 | 125 / 71 | 21 |

- The seed 50 native showcase, starting at 70 of 80 HP against a Bell Escort with 10 opening Block, won on turn four with 70 HP after all six relics fired. [Full encounter recording](dist/Bellwrought-Lamplighter-Relics.mp4)
- The Windows build exported cleanly and the ZIP contains the executable and both Godot notices.

## December 10, 2026 — Harbor relics

- Campaign version 74 adds six shared relics for a total of 42 of the 150-relic target, using existing triggers. All 509 combat checks passed, including 6 new checks: Slate Charm waiting for turn two, then giving every living enemy 1 Weak; Harbor Bell's Strength on turn four; Latchkey removing 3 enemy Block to trigger Tallow Seal's Energy and Lantern Wick's draw; an upgraded Bell Hammer triggering Tide Quill; and Mooring Hook's Strength after a potion. The 129 default act checks passed, including a check that v74 changes no map, RNG, potion pool or encounter and only adds six relics. 22 save checks and 880 slice checks passed, and the Carillon, Harbor and Shipwright showcases still win.
- An independent read-only review found no defects. It traced every test value to the rules, confirmed that relics sharing a trigger all fire, that hand cards expose their upgrade flag to the policy, and that deck counts handle both plain and upgraded entries. It suggested matching Tallow Seal's wording to Fracture Gauge's "removes an enemy's last Block", which was done.
- All 256 matched campaigns on seeds 16600–16615 and 256 on holdout seeds 16700–16715, across all four characters at Pilgrim and Final measure, used legal actions, reproduced every simulated combat and restored the terminal save exactly. Every new relic was offered, carried, triggered and acquired. Clears fell from 147 to 140 of 256: Pilgrim from 121/128 to 113/128, mostly Glasswright and Mothbinder, and Final measure from 26/128 to 27/128. Different relic picks reshuffle later rewards, and no single relic stands out, but the drop is recorded rather than explained away. Human balance remains open.

| Relic | Merchant offers / buys (main + holdout) | Fights carried / triggered | Campaigns acquired |
|---|---:|---:|---:|
| Lantern Wick | 8 / 2 | 70 / 63 | 15 |
| Harbor Bell | 17 / 0 | 46 / 38 | 13 |
| Tallow Seal | 15 / 5 | 106 / 58 | 22 |
| Mooring Hook | 12 / 0 | 95 / 39 | 18 |
| Tide Quill | 10 / 0 | 109 / 41 | 18 |
| Slate Charm | 5 / 2 | 88 / 88 | 19 |

- The seed 46 native showcase with 80 HP beat the Sexton of Glass on turn five with 80 HP after all six relics fired. [Full encounter recording](dist/Bellwrought-Harbor-Relics.mp4)
- The Windows build exported cleanly and the ZIP contains the executable and both Godot notices.

## December 10, 2026 — Shipwright relics

- Campaign version 73 adds six shared relics for a total of 36 of the 150-relic target, using existing triggers. All 503 combat checks passed, including 5 new checks: Salted Ledger's 7-card opening hand, Keel Plank's 8 Block on turn two, Ash Circlet's 3 Scorch on every living enemy on turn three, a first-Attack kill triggering both Gallows Chalk's Strength and Rivet Pouch's Vulnerable on the surviving enemy, and Chimework Spring refunding 1 Energy after the first Power. The 128 default act checks passed, including a check that v73 changes no map, RNG, potion pool or encounter and only adds six relics. 22 save checks and 880 slice checks passed, and the Carillon, Shipwright, Tinker and Reserve Draughts showcases still win.
- An independent read-only review found no defects. It confirmed that Salted Ledger's draw follows the opening hand and respects the hand limit, that Rivet Pouch is harmless after a winning blow, that Ash Circlet resolves before turn-three Omens, that relics sharing a trigger all fire, and that every relic source filters by version. The first report run exposed a test-policy error when valuing Chimework Spring; it was fixed to read deck entries the way Ember Bead does, and the reports were rerun.
- All 256 matched campaigns on seeds 16400–16415 and 256 on holdout seeds 16500–16515, across all four characters at Pilgrim and Final measure, used legal actions, reproduced every simulated combat and restored the terminal save exactly. Every new relic was offered, carried, triggered and acquired. Clears changed from 59/64 to 60/64 (Pilgrim) and 11/64 to 13/64 (Final measure) on the main sample, and from 60/64 to 59/64 and 15/64 to 12/64 on the holdout, 145 to 144 in all. Human balance remains open.

| Relic | Merchant offers / buys (main + holdout) | Fights carried / triggered | Campaigns acquired |
|---|---:|---:|---:|
| Salted Ledger | 11 / 4 | 99 / 99 | 20 |
| Keel Plank | 17 / 3 | 93 / 93 | 28 |
| Gallows Chalk | 14 / 3 | 194 / 175 | 34 |
| Chimework Spring | 9 / 1 | 82 / 46 | 14 |
| Rivet Pouch | 11 / 8 | 108 / 108 | 25 |
| Ash Circlet | 14 / 7 | 128 / 122 | 31 |

- The seed 40 native showcase with 80 HP, Rivercoat added and 10 enemy opening Block beat the Bell Escort on turn four with 76 HP after all six relics fired. [Full encounter recording](dist/Bellwrought-Shipwright-Relics.mp4)
- The Windows build exported cleanly and the ZIP contains the executable and both Godot notices.

## December 10, 2026 — Reserve draughts complete the potion pool

- Campaign version 72 adds the last eight potions, completing the 35-potion target. All 498 combat checks passed, including 8 new checks: Pewter Draught's 14 Block, Emberwine's 2 Energy, Bellows Tonic's Strength and Block, Glassfly Venom's Poison and Weak on only the chosen enemy, Ashen Phial's Scorch and Weak on every enemy, Warden's Balm's 10 HP and Dexterity, Broken Seal stripping 15 Block from the chosen enemy, and Fog Ink's Block and 2 draws. The 127 default act checks passed, including a check that v72 changes no map, RNG, relic pool or encounter and that the pool is exactly 35. 22 save checks and 880 slice checks passed, and the Carillon, Apothecary, Elixirs and Distillates showcases still win.
- An independent read-only review found no defects. It confirmed that Broken Seal follows Seambreak Solvent's guard-break path, that every new potion has a stage tint, that both lab presets leave the earlier preset indices in place, and that every potion source uses the versioned pool.
- The potion coverage check now requires each new potion to be offered as a drop or in stock, bought or claimed, and used. The first 16-seed samples had no Glassfly Venom drop because every character replays the same room rolls. Across 41,970 rolled drop rooms on seeds 1000–2999, every potion fell between 1,155 and 1,256, so the drop spread itself is even. The review agreed the change is justified.
- All 384 matched campaigns on seeds 16200–16223 and 384 on holdout seeds 16300–16323, across all four characters at Pilgrim and Final measure, used legal actions, reproduced every simulated combat and restored the terminal save exactly. Every new potion was offered, acquired and used. Two rewards in the main sample were replaced from a full belt. Clears changed from 84/96 to 87/96 (Pilgrim) and 21/96 to 23/96 (Final measure) on the main sample, and from 88/96 to 91/96 and 20/96 to 19/96 on the holdout, 213 to 220 of 384 in all. Human balance remains open.

| Potion | Drop offers / claims | Shop offers / buys | Carried slots / uses |
|---|---:|---:|---:|
| Pewter Draught | 37 / 37 | 38 / 16 | 60 / 53 |
| Emberwine | 43 / 43 | 38 / 25 | 69 / 68 |
| Bellows Tonic | 33 / 33 | 36 / 19 | 56 / 51 |
| Glassfly Venom | 2 / 2 | 50 / 18 | 34 / 19 |
| Ashen Phial | 28 / 28 | 35 / 17 | 74 / 40 |
| Warden’s Balm | 32 / 32 | 35 / 9 | 67 / 40 |
| Broken Seal | 25 / 25 | 34 / 7 | 114 / 25 |
| Fog Ink | 28 / 28 | 38 / 18 | 45 / 45 |

- Two native showcases use all eight potions: the seed 36 Carillon fight, starting at 44 of 64 HP, uses six and wins on turn five with 48 HP. The seed 37 Kiln Choir fight uses Bellows Tonic and Ashen Phial and wins on turn two with 47 HP. [Joined recording](dist/Bellwrought-Reserve-Draughts.mp4)
- The Windows build exported cleanly and the ZIP contains the executable and both Godot notices.

## December 10, 2026 — Elixirs

- Campaign version 71 adds six potions for a total of 27 of the 35-potion target. All 490 combat checks passed, including 6 new checks: Rattling Bomb's 10 damage to both Rookery enemies, Shellwax's fixed 8 Block and 1 Dexterity, Quiet Ink's Energy and 2 draws, Bitter Nettle's 9 Poison on only the chosen enemy, Hearthsalt's 6 HP and Strength, and Cracklewine's Weak and Vulnerable on every enemy. The 126 default act checks passed, including a check that v71 changes no map, RNG, relic pool or encounter and only adds six potions. 22 save checks and 880 slice checks passed, and the Carillon, Apothecary, Distillates and Elixirs showcases still win.
- An independent read-only review found no defects in the rules, stage, saves or tests. Its note that the test policy overrated area blasts against Shell and Glaze was applied to Rattling Bomb and Thunder Jar. The reports were rerun afterwards with identical results.
- All 256 matched campaigns on seeds 16000–16015 and 256 on holdout seeds 16100–16115, across all four characters at Pilgrim and Final measure, used legal actions, reproduced every simulated combat and restored the terminal save exactly. Every new potion dropped, was stocked and used, and no reward needed a replacement. Clears changed from 58/64 to 58/64 (Pilgrim) and 16/64 to 18/64 (Final measure) on the main sample, and from 52/64 to 53/64 and 8/64 to 6/64 on the holdout, 134 to 135 in all. Human balance remains open.

| Potion | Drop offers / claims | Shop offers / buys | Carried slots / uses |
|---|---:|---:|---:|
| Rattling Bomb | 17 / 17 | 47 / 34 | 52 / 50 |
| Shellwax | 40 / 40 | 14 / 7 | 47 / 47 |
| Quiet Ink | 33 / 33 | 28 / 14 | 62 / 46 |
| Bitter Nettle | 25 / 25 | 8 / 4 | 30 / 26 |
| Hearthsalt | 21 / 21 | 21 / 9 | 41 / 28 |
| Cracklewine | 27 / 27 | 44 / 14 | 44 / 41 |

- The seed 35 native showcase, starting at 48 of 64 HP, used all six potions and beat the Carillon on turn three with 51 HP. [Full encounter recording](dist/Bellwrought-Elixirs.mp4)
- The Windows build exported cleanly and the ZIP contains the executable and both Godot notices.

## December 10, 2026 — Distillates

- Campaign version 70 adds six potions for a total of 21 of the 35-potion target. All 484 combat checks passed, including 7 new checks: Thunder Jar's 5 damage and 1 Weak on both Rookery enemies, Copper Tincture's Energy and Block, Dawnmilk's 14 HP, Leech Salve's 4 Poison on only the chosen enemy plus 3 HP, Rust Bloom's 3 Vulnerable on only the chosen enemy, Ironroot Tea's 2 Strength, and Rust Bloom refusing to resolve without a living target. The 125 default act checks passed, including a check that v70 changes no map, RNG, relic pool or encounter and only adds six potions. 22 save checks and 880 slice checks passed, and the Carillon, Apothecary, Distillates and Tinctures showcases still win.
- The showcase driver now presses the chosen enemy after a targeted potion, as a player would. Before this, a policy-chosen targeted potion in a tactical showcase stopped the run.
- An independent read-only review found no defects. It confirmed that a potion's effects resolve before victory is settled, that Thunder Jar's Weak skips enemies its blast defeats, that Leech Salve's target cannot die between its Poison and heal, and that every potion source uses the versioned pool. Its note that the Leech Salve targeting hint left out the heal was applied.
- All 256 matched campaigns on seeds 15800–15815 and 256 on holdout seeds 15900–15915, across all four characters at Pilgrim and Final measure, used legal actions, reproduced every simulated combat and restored the terminal save exactly. Every new potion dropped, was stocked and used, and no reward needed a replacement. Clears changed from 58/64 to 59/64 (Pilgrim) and 10/64 to 8/64 (Final measure) on the main sample, and from 56/64 to 57/64 and 9/64 to 13/64 on the holdout, 133 to 137 in all. Human balance remains open.

| Potion | Drop offers / claims | Shop offers / buys | Carried slots / uses |
|---|---:|---:|---:|
| Thunder Jar | 46 / 46 | 25 / 14 | 60 / 58 |
| Copper Tincture | 42 / 42 | 33 / 19 | 59 / 55 |
| Dawnmilk | 22 / 22 | 34 / 11 | 49 / 33 |
| Leech Salve | 29 / 29 | 35 / 12 | 45 / 41 |
| Rust Bloom | 21 / 21 | 32 / 12 | 69 / 33 |
| Ironroot Tea | 44 / 44 | 31 / 12 | 70 / 56 |

- The seed 32 native showcase, starting at 44 of 64 HP, used all six potions and beat the Carillon on turn three with 61 HP. [Full encounter recording](dist/Bellwrought-Distillates.mp4)
- The Windows build exported cleanly and the ZIP contains the executable and both Godot notices.

## December 10, 2026 — Tinctures

- Campaign version 69 adds six potions for a total of 15 of the 35-potion target. Area statuses are now valid potion effects and need no target. All 477 combat checks passed, including 8 new checks: Smoke Vial's 2 Weak, Tarnish Draught's 2 Vulnerable and Scorch Powder's 4 Scorch on every enemy without a target; Scorch Powder burning 4 and falling to 3; Ironwood Sap's Strength and Dexterity; Quickwick Oil's 3 draws; Brine Flask's 6 Block and 4 HP; and the view marking all three area potions untargeted. The 124 default act checks passed, including a check that v69 changes no map, RNG, relic pool or encounter and only adds six potions to the pool. 22 save checks and 880 slice checks passed, and the Carillon, Apothecary, Tinctures and Tinker relic showcases still win.
- An independent read-only review found no rule or save defects. It confirmed that drops, merchant stock and the event bottle all use the versioned pool, and that dead enemies receive nothing from area potions. Its presentation and policy notes were applied. The stage now gives the six potions bottle tints and throws the area debuff potions at every standing opponent instead of playing a defend pose. The test policy no longer drinks Quickwick Oil or Ironwood Sap in small fights. It values Tarnish Draught and Scorch Powder against a single strong enemy, counts existing Scorch correctly, and avoids area debuffs on a Reflux Smelter. The reports below were rerun after those changes.
- All 256 matched campaigns on seeds 15600–15615 and 256 on holdout seeds 15700–15715, across all four characters at Pilgrim and Final measure, used legal actions, reproduced every simulated combat and restored the terminal save exactly. Every new potion dropped, was stocked and used, and no reward needed a replacement. Clears changed from 53/64 to 51/64 (Pilgrim) and 17/64 to 16/64 (Final measure) on the main sample, and from 58/64 to 57/64 and 9/64 to 8/64 on the holdout, 137 to 132 in all. The larger pool dilutes the stronger Apothecary bottles; human balance remains open.

| Potion | Drop offers / claims | Shop offers / buys | Carried slots / uses |
|---|---:|---:|---:|
| Smoke Vial | 70 / 70 | 53 / 15 | 211 / 77 |
| Tarnish Draught | 35 / 35 | 41 / 17 | 64 / 52 |
| Ironwood Sap | 40 / 40 | 85 / 23 | 78 / 62 |
| Quickwick Oil | 70 / 70 | 51 / 17 | 93 / 87 |
| Brine Flask | 44 / 44 | 72 / 22 | 66 / 66 |
| Scorch Powder | 38 / 38 | 33 / 17 | 55 / 53 |

- The seed 28 native showcase with the Tinctures preset used all six potions and beat the Bell Escort on turn two with 64 HP. [Full encounter recording](dist/Bellwrought-Tinctures.mp4)
- The Windows build exported cleanly and the ZIP contains the executable and both Godot notices.

## December 10, 2026 — Tinker relics

- Campaign version 68 adds six shared relics for a total of 30 of the 150-relic target, with a new first-played-Attack trigger. All 469 combat checks passed, including 7 new checks: Tinder Pouch's 2 Scorch on every enemy and its 2-then-1 burn, Fog Horn waiting and then giving 10 Block on turn four, Gaffer's Glove ignoring Skills, Copper Splinter triggering Gaffer's Glove and Cinder Tongs together, and a kill with another enemy standing triggering Tattered Pennant's Block and Pilgrim's Candle's two draws. The 123 default act checks passed, including a check that v68 changes no map, RNG or encounter and only adds six relics to the pool. 22 save checks and 880 slice checks passed, and the Carillon, Tinker, Chandler and Curio relic showcases still win.
- An independent read-only review found no defects. It confirmed that every played card passes through the one play path, so the new Attack trigger matches the Skill trigger. It also confirmed that enemy Scorch already existed and ticks, settles and previews like Poison, including Husk, Mourner, Colossus and Anchorite interactions. Fog Horn's Block follows the turn's Block reset, the relic draws respect the hand limit, and every relic source filters by version.
- All 256 matched campaigns on seeds 15400–15415 and 256 on holdout seeds 15500–15515, across all four characters at Pilgrim and Final measure, used legal actions, reproduced every simulated combat and restored the terminal save exactly. Every new relic was offered, carried, triggered and acquired. Clears changed from 55/64 to 53/64 (Pilgrim) and 14/64 to 14/64 (Final measure) on the main sample, and from 57/64 to 56/64 and 13/64 to 14/64 on the holdout, 139 to 137 in all. Human balance remains open.

| Relic | Merchant offers / buys (main + holdout) | Fights carried / triggered | Campaigns acquired |
|---|---:|---:|---:|
| Gaffer’s Glove | 13 / 4 | 204 / 204 | 43 |
| Tinder Pouch | 21 / 12 | 168 / 168 | 25 |
| Fog Horn | 8 / 2 | 97 / 83 | 25 |
| Cinder Tongs | 10 / 0 | 72 / 65 | 18 |
| Tattered Pennant | 18 / 5 | 137 / 77 | 26 |
| Pilgrim’s Candle | 7 / 2 | 130 / 124 | 23 |

- The seed 27 native showcase with 80 HP and 10 enemy opening Block beat the Bell Escort on turn five with 72 HP after all six relics fired. [Full encounter recording](dist/Bellwrought-Tinker-Relics.mp4)
- The Windows build exported cleanly and the ZIP contains the executable and both Godot notices.

## December 10, 2026 — Chandler relics

- Campaign version 67 adds six shared relics for a total of 24 of the 150-relic target, with three new triggers (first played Skill, first kill by a played card, turn four) and self-only relic statuses. All 462 combat checks passed, including 9 new checks: Brass Thimble's opening Dexterity, Soot Lantern's Weak on every enemy, Mended Bellrope and Fourth Chime waiting and then healing 3 on turn three and giving 2 Energy on turn four, Ropewalk Knot ignoring Attacks and drawing 1 after the first Skill, Sexton's Coin healing 4 after a kill, and validation refusing a relic status aimed at an enemy. The 122 default act checks passed, including a check that v67 changes no map, RNG or encounter and only adds six relics to the pool. 22 save checks and 880 slice checks passed, and the Carillon, Chandler, Curio and Guild relic and Belfry Watchman showcases still win.
- An independent read-only review found no rule or save defects. It confirmed that a winning blow still triggers Sexton's Coin and the heal carries into the campaign, that Poison, dawn Omens and Clock deaths do not count, that Fourth Chime's Energy follows the turn's Energy reset, and that every relic source filters by version. Its three suggestions were applied: the Fourth Chime test now requires the fight to still be running, the test policy counts Ropewalk Knot's draw as adding to the hand, and it values Sexton's Coin kills only when the heal would restore HP. The matched reports were rerun after those policy changes with identical results.
- All 256 matched campaigns on seeds 15200–15215 and 256 on holdout seeds 15300–15315, across all four characters at Pilgrim and Final measure, used legal actions, reproduced every simulated combat and restored the terminal save exactly. Every new relic was offered, carried, triggered and acquired. Clears changed from 51/64 to 55/64 (Pilgrim) and 9/64 to 11/64 (Final measure) on the main sample, and from 53/64 to 57/64 and 11/64 to 14/64 on the holdout, 124 to 137 in all. Human balance remains open.

| Relic | Merchant offers / buys (main + holdout) | Fights carried / triggered | Campaigns acquired |
|---|---:|---:|---:|
| Ropewalk Knot | 20 / 10 | 274 / 271 | 47 |
| Sexton’s Coin | 11 / 3 | 192 / 167 | 38 |
| Fourth Chime | 9 / 1 | 186 / 149 | 32 |
| Brass Thimble | 16 / 9 | 230 / 230 | 43 |
| Soot Lantern | 9 / 7 | 250 / 250 | 54 |
| Mended Bellrope | 10 / 5 | 110 / 108 | 28 |

- The seed 23 native showcase with the Chandler relics preset beat the Drowned Carillon on turn five with 62 HP after all six relics fired. [Full encounter recording](dist/Bellwrought-Chandler-Relics.mp4)
- The Windows build exported cleanly and the ZIP contains the executable and both Godot notices.

## December 10, 2026 — Curio relics

- Campaign version 66 adds six shared relics for a total of 18 of the 150-relic target, with a new turn-two trigger and relic-only area statuses. All 453 combat checks passed, including 10 new checks: Lead Sounding's opening Block, Tarnished Pin's Vulnerable on every enemy, Tally Wheel waiting for turn two and then drawing 2 with an exact replay, Breach Wedge after a Block break, Ember Bead after the first Power only, Cork Float after the first potion only, Wick Coil and Cork Float firing together in held order, Tarnished Pin against the Reflux Smelter returning 1 Vulnerable, and validation of an unknown area status. The 121 default act checks passed, including a check that v66 changes no map, RNG or encounter and only adds the six relics to the pool. 22 save checks and 880 slice checks passed, and the Carillon, Curio relics, Guild relics and Belfry Watchman showcases still win.
- An independent read-only review confirmed that relics sharing a trigger resolve deterministically in acquisition order, that the turn-two draw follows the normal draw and Lull and respects the hand limit, that Tarnished Pin is safe with fallen or later enemies, and that every relic source filters by version so v65 and older journals cannot receive a Curio relic. It found that the showcase's relic-count check contained a literal line break that would break on a CRLF checkout; that was rewritten. It also suggested the paired-trigger and Reflux tests above, which were added.
- All 256 matched campaigns on seeds 15000–15015 and 256 on holdout seeds 15100–15115, across all four characters at Pilgrim and Final measure, used legal actions, reproduced every simulated combat and restored the terminal save exactly. Every new relic was offered by merchants, carried into fights, triggered and acquired. Clears changed from 56/64 to 50/64 (Pilgrim) and 8/64 to 8/64 (Final measure) on the main sample, and from 56/64 to 55/64 and 4/64 to 8/64 on the holdout, 124 to 121 in all. The new relics dilute the pool that holds the six Guild relics, and both samples are small; human balance remains open.

| Relic | Merchant offers / buys (main + holdout) | Fights carried / triggered | Campaigns acquired |
|---|---:|---:|---:|
| Lead Sounding | 35 / 22 | 345 / 345 | 67 |
| Tarnished Pin | 17 / 7 | 260 / 260 | 50 |
| Tally Wheel | 48 / 18 | 335 / 334 | 66 |
| Breach Wedge | 34 / 5 | 164 / 54 | 37 |
| Ember Bead | 11 / 0 | 205 / 147 | 45 |
| Cork Float | 29 / 4 | 242 / 92 | 40 |

- The seed 21 native showcase with the Curio relics preset beat the Sexton of Glass on turn five with 60 HP after all six relics fired. The recording at 1440×900 and 60 FPS shows the six relics listed in the hero panel and each trigger's feedback. [Full encounter recording](dist/Bellwrought-Curio-Relics.mp4)
- The Windows build exported cleanly and the ZIP contains the executable and both Godot notices. Saves holding the new relics were checked in the engine through the matched-campaign restores, not from the exported pack.

## December 10, 2026 — Belfry Watchman

- Campaign version 65 adds the Belfry Watchman to one fifth of Mute Belfry elite rooms, completing all 15 elite encounters. All 443 combat checks passed, including 7 Vigil checks: the panel value, 3 unspent Energy giving 6 Strength, no Energy giving none, a fallen Watchman gaining none, a real end-turn command applying the Vigil and matching the Energy left, and validation of a zero Vigil. The 120 default act checks passed, including a check that v65 changes only Mute Belfry elites. 22 save checks and 880 slice checks passed, and the Carillon, Belfry Watchman, Silent Verger and Tower Clock showcases still win.
- An independent read-only review confirmed that ending the turn is the only path to the Vigil, that it cannot fire after the fight ends, that the Energy read is the true unspent amount (nothing carries Energy over, and no card can drive it negative), that the end-turn presentation reaches the new lantern effect, and that earlier comparisons keep their pinned versions. It found no defects. It noted that the test policy's spending bonus only cancels its usual cost penalty, so the bot can still end a turn with Energy left, and that it may drink the Spark Vial and then leave the Energy unspent; both affect only the balance samples.
- The first tuning (76 HP, 12- and 14-damage attacks) cost about 3 HP more per Pilgrim fight than the elites it replaces. Matched three-act runs for the final 70-HP tuning used seeds 14800–14863 and holdout seeds 14900–14931 across all four characters, compared against the original Mute Belfry elite, the Hush Abbess, the Tower Clock or the Silent Verger in the same room with identical decks, HP and shuffle seeds.

| Oath | Sample | Matched elites | Total HP lost, original → Watchman | Total turns | Three-act clears, v64 → v65 |
|---|---|---:|---:|---:|---:|
| Pilgrim | main | 61 | 343 → 459 | 292 → 273 | 215/256 → 218/256 |
| Pilgrim | holdout | 21 | 182 → 139 | 99 → 92 | 112/128 → 113/128 |
| Final measure | main | 18 | 142 → 158 | 98 → 90 | 41/256 → 41/256 |
| Final measure | holdout | 4 | 59 → 62 | 34 → 25 | 20/128 → 20/128 |

- Two matched Final measure fights against the Watchman were lost on the main sample, against none against the originals; act clears were unchanged or higher. The Watchman is about 2 HP harder per Pilgrim fight on the main sample and 2 HP easier on the holdout. Final measure samples are small because few runs reach the third act. Human balance remains open.
- The seed 20 native showcase with the Iron Ward deck won on turn six with 53 HP after one Vigil. The recording at 1440×900 and 60 FPS shows the new rig in the watch gallery, the lantern flaring with the Strength it gained and the defeat. [Full encounter recording](dist/Bellwrought-Belfry-Watchman.mp4)
- A genuine v65 route on seed 14819 entered the Belfry Watchman and autosaved on turn two at 58 HP. The exported game pack restored that save exactly, won without leaving Energy unspent and granted the reward. The same decisions saved as version 64 restored to the original Mute Belfry elite fight. These checks used separate test save files. The ZIP contains the executable and both Godot notices.

## December 10, 2026 — Kiln Colossus

- Campaign version 64 adds the Kiln Colossus to one fifth of Kilnward elite rooms, the fourteenth of 15 elite encounters. All 436 combat checks passed, including 6 molten-core checks: the panel values, damage above half not cracking the core, reaching half giving 12 Block and 2 Strength, the core cracking only once, a killing blow skipping it, and validation of a zero core. The 119 default act checks passed, including a check that v64 changes only Kilnward elites. 22 save checks and 880 slice checks passed, and the Carillon, Kiln Colossus, Reflux Smelter and Bellows Twins showcases still win.
- An independent read-only review confirmed that the new Block absorbs the remaining hits of the same card, that the core is rebuilt exactly when a save replays its commands, that Strength gained this way triggers nothing else, and that earlier comparisons keep their pinned versions. It found no defects. A core cracked by Poison or Scorch on the enemy's turn lands after its Block reset, so that Block lasts through the player's next turn; a core cracked by an attack protects only for the rest of that turn. The test policy does not simulate the core's Block, which affects only the balance samples.
- The first tuning (84 HP, 16 Block and 3 Strength) cost 5 to 8 HP more per fight than the elites it replaces. Matched two-act runs for the final 72-HP tuning used seeds 14600–14663 and holdout seeds 14700–14723 across all four characters, compared against the original Kilnward elite, the Slagwright, the Bellows Twins or the Reflux Smelter in the same room with identical decks, HP and shuffle seeds.

| Oath | Sample | Matched elites | Total HP lost, original → Colossus | Total turns | Two-act clears, v63 → v64 |
|---|---|---:|---:|---:|---:|
| Pilgrim | main | 44 | 329 → 265 | 208 → 239 | 233/256 → 234/256 |
| Pilgrim | holdout | 30 | 238 → 191 | 154 → 158 | 88/96 → 88/96 |
| Final measure | main | 29 | 330 → 337 | 177 → 176 | 70/256 → 68/256 |
| Final measure | holdout | 18 | 202 → 207 | 114 → 118 | 18/96 → 19/96 |

- At Final measure three matched fights against the Colossus were lost against two on the main sample, and two against one on the holdout. The Colossus is about 1.5 HP easier per Pilgrim fight and even at Final measure; human balance remains open.
- The seed 18 native showcase with the Iron Ward deck won on turn six with 59 HP after the core cracked once. The recording at 1440×900 and 60 FPS shows the new rig at the kiln mouth, the molten rings flooding up its body and the defeat. [Full encounter recording](dist/Bellwrought-Kiln-Colossus.mp4)
- A genuine v64 route on seed 14602 entered the Kiln Colossus and autosaved on turn two at 25 HP. The exported game pack restored that save exactly, won after the core cracked and granted the reward. The same decisions saved as version 63 restored to the original Bellows Twins fight. These checks used separate test save files. The ZIP contains the executable and both Godot notices.

## December 10, 2026 — Drowned Anchorite

- Campaign version 63 adds the Drowned Anchorite to one fifth of Tideworks elite rooms, the thirteenth of 15 elite encounters. All 430 combat checks passed, including 6 Moorings checks: the panel values, a 15-damage hit landing in full, the next hit stopping at the 18 limit and logging 7 held back, Poison past the limit being held back, the limit resetting at the start of the player's turn, and validation of a limit under 4. The 118 default act checks passed, including a check that v63 changes only Tideworks elites. 22 save checks and 880 slice checks passed, and the Carillon, Drowned Anchorite, Barnacle Hulk and Wreck Crew showcases still win.
- An independent read-only review confirmed that every way an enemy loses HP passes through the cap, that nothing reads the damage from before the cap, that a capped hit can never kill, that the round's tally is rebuilt exactly when a save replays its commands, and that earlier comparisons keep their pinned versions. It found no defects. It noted that the test policy still awards its kill bonus, and scores Cinder Salts, Poison and Scorch, without the cap; that affects only the balance samples.
- The first tuning (80 HP, 12-damage attack, two 5-damage hits) cost about 3.5 HP less per Final measure fight than the elites it replaces, and the second (84 HP, three 5-damage hits) about 6 HP more. Matched first-act runs for the final tuning used seeds 14400–14447 and holdout seeds 14500–14539 across all four characters, compared against the Sexton of Glass, Lockwarden, Wreck Crew or Barnacle Hulk in the same room with identical decks, HP and shuffle seeds.

| Oath | Sample | Matched elites | Total HP lost, original → Anchorite | Total turns | Act clears, v62 → v63 |
|---|---|---:|---:|---:|---:|
| Pilgrim | main | 36 | 269 → 365 | 215 → 259 | 171/192 → 168/192 |
| Pilgrim | holdout | 21 | 150 → 169 | 110 → 141 | 150/160 → 149/160 |
| Final measure | main | 36 | 556 → 575 | 265 → 296 | 88/190 → 86/190 |
| Final measure | holdout | 24 | 363 → 340 | 166 → 189 | 77/158 → 75/158 |

- One matched Final measure fight was lost on each side. The Anchorite is about 1 to 3 HP harder per Pilgrim fight, even at Final measure, and takes about one more turn; human balance remains open.
- The seed 17 native showcase with the Iron Ward deck won on turn six with 64 HP after three Moorings holds. The recording at 1440×900 and 60 FPS shows the new rig at the flooded mooring, the chain flaring when damage is held back and the defeat. [Full encounter recording](dist/Bellwrought-Drowned-Anchorite.mp4)
- A genuine v63 route on seed 14403 entered the Drowned Anchorite and autosaved on turn two at 49 HP. The exported game pack restored that save exactly, won after two Moorings holds and granted the reward. The same decisions saved as version 62 restored to the original Lockwarden fight. These checks used separate test save files. The ZIP contains the executable and both Godot notices.

## December 9, 2026 — Silent Verger

- Campaign version 62 adds the Silent Verger to one quarter of Mute Belfry elite rooms, the twelfth of 15 elite encounters. All 424 combat checks passed, including 6 Censer checks: the panel value, a Skill giving 3 Block, a second Skill stacking 3 more, an Attack giving none, a fallen Verger gaining none, and validation of a zero Censer. The 117 default act checks passed, including a check that v62 changes only Mute Belfry elites. 22 save checks and 880 slice checks passed, and the Carillon, Silent Verger, Tower Clock and Reflux Smelter showcases still win.
- An independent read-only review confirmed that every Skill reaches the one play path, including upgraded and free cards and replays, that Status and Curse cards never swing the Censer, that Censer Block expires before the Verger acts, that a Skill ending the fight logs no Censer, and that relic Block-break checks run before the Censer adds Block. It found no defects; a misplaced comment was moved back above the clock function.
- Matched two-act runs used seeds 14200–14231 and holdout seeds 14300–14315 across all four characters, compared against the original Mute Belfry elite, the Hush Abbess or the Tower Clock in the same room with identical decks, HP and shuffle seeds. The first tuning (74 HP) cost about 2 HP less per Pilgrim fight; the final tuning has 78 HP.

| Oath | Sample | Matched elites | Total HP lost, original → Verger | Total turns | Three-act clears, v61 → v62 |
|---|---|---:|---:|---:|---:|
| Pilgrim | main | 31 | 239 → 187 | 144 → 146 | 112/128 → 112/128 |
| Pilgrim | holdout | 29 | 190 → 194 | 121 → 123 | 57/64 → 57/64 |
| Final measure | main | 7 | 92 → 92 | 35 → 41 | 20/128 → 19/128 |
| Final measure | holdout | 6 | 43 → 33 | 31 → 34 | 7/64 → 7/64 |

- Two holdout Pilgrim fights against the Verger were lost, against none against the originals; act clears were unchanged. Final measure samples are small because few runs reach the third act. Human balance remains open.
- The seed 16 native showcase with the Iron Ward deck won on turn five with 63 HP after five Censers. The recording at 1440×900 and 60 FPS shows the new rig in the shrouded chapel, the smoke rings rising with each Skill and the defeat. [Full encounter recording](dist/Bellwrought-Silent-Verger.mp4)
- A genuine v62 route on seed 14209 entered the Silent Verger and autosaved on turn two at 58 HP. The exported game pack restored that save exactly, won after ten Censers and granted the reward. The same decisions saved as version 61 restored to the original Tower Clock fight. These checks used separate test save files. The ZIP contains the executable and both Godot notices.

## December 9, 2026 — Reflux Smelter

- Campaign version 61 adds the Reflux Smelter to one quarter of Kilnward elite rooms, the eleventh of 15 elite encounters. All 418 combat checks passed, including 6 Reflux checks: the panel value, 3 Vulnerable returning 2, 1 Poison returning 1, Strength not being returned, a Vulnerable card returning Vulnerable in play, and validation of a zero Reflux. The 116 default act checks passed, including a check that v61 changes only Kilnward elites. 22 save checks and 880 slice checks passed, and the Carillon, Reflux Smelter, Barnacle Hulk and Bellows Twins showcases still win.
- An independent read-only review traced every way a debuff reaches an enemy (card statuses, area statuses, Poison copying, potions and omens) and found that all of them pass through the one status function that returns it, that status ticks never trigger it, that it cannot recurse or fire after the player falls, and that reflected Poison or Scorch cannot kill the player mid-turn. It found no defects in the rules, stage or routing. It noted that the test policy does not yet penalise debuff potions or omens against the Smelter, which affects only the balance samples. A returned Weak weakens the rest of the same turn, and a returned 1 Vulnerable expires before the Smelter acts.
- The first tuning (70 HP, 11-damage attack) cost 2 to 5 HP less per fight than the elites it replaces. Matched two-act runs for the final 76-HP tuning used seeds 14000–14031 and holdout seeds 14100–14115 across all four characters, compared against the original Kilnward elite, the Slagwright or the Bellows Twins in the same room with identical decks, HP and shuffle seeds.

| Oath | Sample | Matched elites | Total HP lost, original → Smelter | Total turns | Two-act clears, v60 → v61 |
|---|---|---:|---:|---:|---:|
| Pilgrim | main | 31 | 264 → 246 | 146 → 157 | 121/128 → 121/128 |
| Pilgrim | holdout | 20 | 206 → 146 | 102 → 110 | 61/64 → 61/64 |
| Final measure | main | 20 | 205 → 157 | 107 → 125 | 36/128 → 37/128 |
| Final measure | holdout | 14 | 175 → 184 | 88 → 100 | 20/64 → 18/64 |

- Three matched Final measure fights were lost on each side. The Smelter is slightly easier on average and takes longer; human balance remains open.
- The seed 14 native showcase with the Iron Ward deck won on turn six with 43 HP after three Refluxes. The recording at 1440×900 and 60 FPS shows the new rig in the glassworks, each returned debuff flying back to the Bellkeeper and the defeat. [Full encounter recording](dist/Bellwrought-Reflux-Smelter.mp4)
- A genuine v61 route on seed 14003 entered the Reflux Smelter and autosaved on turn two at 42 HP. The exported game pack restored that save exactly, won after one Reflux and granted the reward. The same decisions saved as version 60 restored to the original Bellows Twins fight. These checks used separate test save files. The ZIP contains the executable and both Godot notices.

## December 9, 2026 — Barnacle Hulk

- Campaign version 60 adds the Barnacle Hulk to one quarter of Tideworks elite rooms, the tenth of 15 elite encounters. All 412 combat checks passed, including 6 Accrete checks: the panel values, a hit under 5 damage leaving 2 Block after it lands, a hit of 5 or more leaving none, a killing light hit leaving none, Poison not accreting, and validation of a threshold below 2. The 115 default act checks passed, including a check that v60 changes only Tideworks elites. 22 save checks and 880 slice checks passed, and the Carillon, Barnacle Hulk, Tower Clock and Wreck Crew showcases still win.
- An independent read-only review confirmed that every player hit reaches the threshold after Strength, Weak and Vulnerable, that Poison, Scorch and recoil cannot accrete, that the Wreck Crew and Lockwarden comparisons keep their pinned versions, and that no unrelated code moved. It found that the test policy judged a multi-hit card by its total damage, so a 4×2 attack escaped the penalty that each hit earns. The policy now judges damage per hit; the comparison below was unchanged by that fix. The lab tooltip now says that a hit absorbed by Block still accretes. A light hit that breaks the Hulk's Block and accretes it back does not count as a Block break.
- The first tuning (64 HP) cost about half the HP of the elites it replaces, and the second (78 HP, 14-damage attack) cost 2 to 7 HP more per fight with five lost fights. Matched first-act runs for the final 72-HP tuning used seeds 13800–13847 and holdout seeds 13900–13923 across all four characters, compared against the Sexton of Glass, Lockwarden or Wreck Crew in the same room with identical decks, HP and shuffle seeds.

| Oath | Sample | Matched elites | Total HP lost, original → Hulk | Total turns | Act clears, v59 → v60 |
|---|---|---:|---:|---:|---:|
| Pilgrim | main | 60 | 592 → 464 | 344 → 383 | 181/192 → 182/192 |
| Pilgrim | holdout | 28 | 181 → 212 | 155 → 175 | 94/96 → 94/96 |
| Final measure | main | 60 | 1055 → 822 | 403 → 443 | 90/192 → 100/192 |
| Final measure | holdout | 28 | 384 → 363 | 196 → 206 | 55/96 → 57/96 |

- Three matched Final measure fights against the Hulk were lost, against two against the originals. The Hulk is about 2 to 4 HP easier per fight on the main sample and even on the holdout, and takes a little longer; human balance remains open.
- The seed 13 native showcase with the Iron Ward deck won on turn five with 60 HP after four Accretes. The recording at 1440×900 and 60 FPS shows the new rig in the ship-breaking yard, the shell flecks setting over its plate and the defeat. [Full encounter recording](dist/Bellwrought-Barnacle-Hulk.mp4)
- A genuine v60 route on seed 13804 entered the Barnacle Hulk and autosaved on turn two at 58 HP. The exported game pack restored that save exactly, won after 16 Accretes and granted the reward. The same decisions saved as version 59 restored to the original Wreck Crew fight. These checks used separate test save files. The ZIP contains the executable and both Godot notices.

## December 9, 2026 — Tower Clock

- Campaign version 59 adds the Tower Clock to one third of Mute Belfry elite rooms, the ninth of 15 elite encounters and the third elite in every region. All 406 combat checks passed, including 6 clock checks: the Clock opening at hour 0 of 12 with 14 Midnight damage shown, each card advancing the hour, the twelfth card striking Midnight at once through the card's own Block and resetting the hour, Midnight using the Clock's Strength in both forecast and damage, a lethal Midnight ending the fight in defeat, and validation of a clock without Midnight damage. The 114 default act checks passed, including a check that v59 changes only Mute Belfry elites. 22 save checks and 880 slice checks passed, and the Carillon, Tower Clock, Bellows Twins and Wreck Crew showcases still win.
- An independent read-only review confirmed that every card play and no potion advances the hour, that unplayable cards cannot, that a lethal Midnight stops the fight cleanly, that no relic or power reacts wrongly to an enemy strike during the player's turn, and the routing and comparison. It found that the test policy penalised whichever card triggered Midnight, which made it end turns at hour 11 and stall, since the strike cannot be avoided. The policy now credits Block played before the strike instead. Earlier tunings measured with the stalled policy had looked far too hard, so the Clock was retuned after the fix.
- Matched three-act runs for the final tuning (66 HP, Midnight 14) used seeds 13600–13631 and holdout seeds 13700–13715 across all four characters, compared against the original Mute Belfry elite or the Hush Abbess in the same room with identical decks, HP and shuffle seeds.

| Oath | Sample | Matched elites | Total HP lost, original → Clock | Total turns | Run clears, v58 → v59 |
|---|---|---:|---:|---:|---:|
| Pilgrim | main | 31 | 242 → 238 | 166 → 134 | 104/128 → 103/128 |
| Pilgrim | holdout | 38 | 225 → 290 | 200 → 158 | 54/64 → 54/64 |
| Final measure | main | 7 | 59 → 65 | 47 → 40 | 16/128 → 18/128 |
| Final measure | holdout | 14 | 88 → 132 | 80 → 73 | 10/64 → 9/64 |

- One matched Final measure fight against the Clock was lost, against two against the originals. The Clock is even with the elites it replaces on the main sample and costs about 2 to 3 HP more on the holdout, in fewer turns; human balance remains open.
- The seed 12 native showcase with the Iron Ward deck won on turn five with 61 HP after one Midnight absorbed by Block. The recording at 1440×900 and 60 FPS shows the new rig in the clock loft, the hands turning with each card, the Midnight peal and strike and the defeat. [Full encounter recording](dist/Bellwrought-Tower-Clock.mp4)
- A genuine v59 route on seed 13601 entered the Tower Clock and autosaved on turn two at 45 HP. The exported game pack restored that save exactly, won after one Midnight and granted the reward. The same decisions saved as version 58 restored to the original Hush Abbess fight. These checks used separate test save files. The ZIP contains the executable and both Godot notices.

## December 9, 2026 — Bellows Twins

- Campaign version 58 adds the Bellows Twins to one third of Kilnward elite rooms, the eighth of 15 elite encounters. All 400 combat checks passed, including 8 Stoke checks: both Bellows showing Stoke 6 unstruck, a strike marking only its target, only the untouched Bellows healing 6, the mark clearing on the next turn, damage absorbed entirely by Block still preventing the Stoke, enemy-phase Poison not preventing it, a Bellows killed by Poison not healing back, and validation of a zero Stoke. The 113 default act checks passed, including a check that v58 changes only Kilnward elites. 22 save checks and 880 slice checks passed, and the Carillon, Bellows Twins, Wreck Crew and Dirge Mourners showcases still win.
- An independent read-only review traced every damage path: card attacks, area attacks, Blast potions and omen strikes all count as player damage, while Poison, Scorch, bursts and enemy recoil do not. It confirmed the reset order at the start of the player's turn, that a Bellows killed by Poison cannot heal, and the routing and comparison. It found that the test policy credited a Block-strip-only card with stopping the Stoke, which the rules do not; the policy now credits only damaging cards, and a Poison-kill check was added. Neither change affects gameplay.
- The first tuning (40-HP Bellows) cost about 2 HP more per fight with four fewer Pilgrim holdout clears. Matched two-act runs for the final 38-HP tuning used seeds 13400–13431 and holdout seeds 13500–13515 across all four characters, compared against the original Kilnward elite or the Slagwright in the same room with identical decks, HP and shuffle seeds. They were measured before the policy fix.

| Oath | Sample | Matched elites | Total HP lost, original → Twins | Total turns | Two-act clears, v57 → v58 |
|---|---|---:|---:|---:|---:|
| Pilgrim | main | 50 | 372 → 429 | 236 → 249 | 119/128 → 119/128 |
| Pilgrim | holdout | 15 | 62 → 86 | 71 → 78 | 59/64 → 56/64 |
| Final measure | main | 26 | 291 → 338 | 160 → 167 | 29/128 → 28/128 |
| Final measure | holdout | 7 | 92 → 96 | 43 → 45 | 8/64 → 8/64 |

- Two matched Final measure fights against the Twins were lost, against three against the originals. The Twins cost about 1 to 2 HP more per fight; human balance remains open.
- The seed 15 native showcase with the Iron Ward deck won on turn six with 63 HP after one Stoke. The recording at 1440×900 and 60 FPS shows the two new rigs at the forge hearth, the Stoke sparks, the struck markers and both defeats. [Full encounter recording](dist/Bellwrought-Bellows-Twins.mp4)
- A genuine v58 route on seed 13403 entered the Bellows Twins and autosaved on turn two at 42 HP. The exported game pack restored that save exactly, won after two Stokes and granted the reward. The same decisions saved as version 57 restored to the original Slagwright fight. These checks used separate test save files. The ZIP contains the executable and both Godot notices.

## December 9, 2026 — Wreck Crew

- Campaign version 57 adds the Wreck Crew to one third of Tideworks elite rooms, the seventh of 15 elite encounters. All 392 combat checks passed, including 7 Muster checks: a Muster with nobody fallen naming no one, the intent naming the crewman it will raise, the raise restoring full HP with no statuses while the Captain gains Block, a raised crewman keeping its place in its pattern, only the first fallen crewman rising, the forecast naming a crewman that Poison will kill first, and the fight continuing after the Captain falls while crew stand. The 112 default act checks passed, including a check that v57 changes only Tideworks elites. 22 save checks and 880 slice checks passed, and the Carillon, Wreck Crew, Dirge Mourners and Ember Husks showcases still win.
- An independent read-only review confirmed that victory cannot slip between a death and a Muster, that a raised crewman carries no stale state, that no death-triggered reward can be farmed by killing a crewman again, and that routing and the comparison are correct. It found that new input during the enemy-phase presentation could cancel the scheduled rise and leave a living crewman lying down for the rest of the fight. The stage now stands any living rig that is still posed as dead at the start of each presentation, and the showcase checks that at least one crewman rose and none were left down.
- The first tuning (16-HP crew and a 56-HP Captain hitting for 11) cost more than twice the HP of the elites it replaces with 17 lost fights, and the second (12-HP crew, 40-HP Captain) was easier than them. Matched first-act runs for the final tuning used seeds 13200–13247 and holdout seeds 13300–13323 across all four characters, compared against the Sexton of Glass or Lockwarden fight in the same room with identical decks, HP and shuffle seeds.

| Oath | Sample | Matched elites | Total HP lost, original → Crew | Total turns | Act clears, v56 → v57 |
|---|---|---:|---:|---:|---:|
| Pilgrim | main | 78 | 631 → 558 | 410 → 441 | 184/192 → 184/192 |
| Pilgrim | holdout | 40 | 443 → 365 | 232 → 239 | 89/96 → 91/96 |
| Final measure | main | 80 | 1157 → 1286 | 516 → 589 | 98/192 → 98/192 |
| Final measure | holdout | 40 | 652 → 732 | 266 → 315 | 39/96 → 37/96 |

- No matched elite fight was lost, and every pair shared its elite reward. The Crew is about 1–2 HP easier on Pilgrim and 1.6–2 HP harder on the Final measure per fight, and takes slightly longer; human balance remains open.
- The seed 10 native showcase with the Iron Ward deck won on turn six with 60 HP after one crewman was raised. The recording at 1440×900 and 60 FPS shows the three new rigs in the flooded hold, the crewman climbing back out of the water and every defeat. [Full encounter recording](dist/Bellwrought-Wreck-Crew.mp4)
- A genuine v57 route on seed 13201 entered the Wreck Crew elite and autosaved on turn two at 60 HP. The exported game pack restored that save exactly, won after one Muster raise and granted the reward. The same decisions saved as version 56 restored to the original Lockwarden fight. These checks used separate test save files. The ZIP contains the executable and both Godot notices.

## December 9, 2026 — Dirge Mourners

- Campaign version 56 adds Dirge Mourners to one third of ordinary Mute Belfry fight rooms on displayed floors two and three. With it, all 40 ordinary enemy types are in. All 385 combat checks passed, including 7 Grief checks: each Mourner showing Grief 2, survivors gaining 2 Strength and showing it in their intents when one dies, the stronger attacks landing, Grief stacking to 4, a Poison death granting Grief before later Mourners act, the intent forecasting that Poison Grief in advance, and validation of a zero Grief. The 111 default act checks passed, including a check that v56 changes only ordinary second- and third-floor Mute Belfry fights. 22 save checks and 880 slice checks passed, and the Carillon, Dirge Mourners, Ember Husks and Lantern Wake showcases still win.
- An independent read-only review confirmed the death, Grief and Burst order, that Grief Strength persists and appears in intents, that pre-v56 saves and the Vesper Thieves and Knell Echoes comparisons are unaffected, and that no unrelated code moved. It found that intents did not include Grief from a Mourner that Poison or Scorch would kill earlier in the same enemy phase. Intents now add it, the same way the Slag Hounds pack forecast does, while the shown Strength stays the real value.
- Matched three-act runs used seeds 13000–13031 and holdout seeds 13100–13115 across all four characters, with identical decks, HP and shuffle seeds. They were measured before the forecast fix, which changes only what the test policy sees.

| Oath | Sample | Matched fights | Total HP lost, original → Mourners | Total turns | Third-act clears, v55 → v56 |
|---|---|---:|---:|---:|---:|
| Pilgrim | main | 45 | 150 → 188 | 180 → 147 | 109/128 → 109/128 |
| Pilgrim | holdout | 8 | 37 → 42 | 31 → 28 | 51/64 → 51/64 |
| Final measure | main | 18 | 76 → 76 | 80 → 71 | 26/128 → 26/128 |
| Final measure | holdout | 1 | 0 → 14 | 5 → 4 | 12/64 → 11/64 |

- No matched fight was lost. The Mourners cost under 1 HP more per fight than the fights they replace across the larger samples; human balance remains open.
- The seed 9 native showcase with the Iron Ward deck won on turn three with 56 HP after three Grief gains. The recording at 1440×900 and 60 FPS shows the three new rigs in the funeral aisle, each Grief effect and every defeat. [Full encounter recording](dist/Bellwrought-Dirge-Mourners.mp4)
- A genuine v56 route on seed 13004 entered Dirge Mourners and autosaved on turn two at 58 HP. The exported game pack restored that save exactly, won and granted the reward. The same decisions saved as version 55 restored to the original Hollow Watch fight. These checks used separate test save files. The ZIP contains the executable and both Godot notices.

## December 9, 2026 — Ember Husks

- Campaign version 55 adds Ember Husks to one third of ordinary late Kilnward fight rooms. All 378 combat checks passed, including 6 Burst checks: a dying Husk bursting for 4, Block absorbing the burst, a Husk killed by Poison still bursting, a burst that kills the player counting as defeat even when the last enemy falls, the Kiln Tender having no Burst, and validation of a zero Burst. The 110 default act checks passed, including a check that v55 changes only ordinary late Kilnward fights. 22 save checks and 880 slice checks passed, and the Carillon, Ember Husks, Reef Shellbacks and Slag Hounds showcases still win.
- An independent read-only review found that an area attack or Cinder Salts kept hitting enemies after a burst had killed the player, and that a thrown Cinder Salts could be drawn flying at the Bellkeeper when a burst followed it. Both were fixed: an attack stops once its source is dead, the Salts stop when the player is dead, and the stage skips the Bellkeeper when throwing. The policy now adds up bursts from several kills when judging whether they are lethal. The review confirmed that the burst cannot recurse, that every Husk death bursts, that relic triggers are guarded after a defeat, and that no unrelated code moved. Neither fix changes any earlier encounter, because only a burst can kill the player during their own attack.
- The first tuning (20-HP Husks bursting for 6 and a 32-HP Tender) cost 8 to 11 HP more per fight with several defeats, and the second (14 HP, Burst 5, 26-HP Tender) still cost 3 to 5 more. Matched three-act runs for the final tuning used seeds 12800–12831 and holdout seeds 12900–12915 across all four characters, with identical decks, HP and shuffle seeds.

| Oath | Sample | Matched fights | Total HP lost, original → Husks | Total turns | Second-act clears, v54 → v55 |
|---|---|---:|---:|---:|---:|
| Pilgrim | main | 20 | 67 → 127 | 77 → 69 | 117/128 → 117/128 |
| Pilgrim | holdout | 14 | 55 → 56 | 53 → 48 | 57/64 → 57/64 |
| Final measure | main | 11 | 37 → 80 | 46 → 39 | 43/128 → 43/128 |
| Final measure | holdout | 8 | 44 → 73 | 32 → 26 | 26/64 → 25/64 |

- One matched Final measure fight ended in defeat. The final tuning costs about 3 to 4 HP more per fight than the fights it replaces, in line with other late fights; human balance remains open.
- The seed 8 native showcase with the Iron Ward deck won on turn four with 60 HP after two bursts. The recording at 1440×900 and 60 FPS shows the three new rigs in the drying yard, both bursts and every defeat. [Full encounter recording](dist/Bellwrought-Ember-Husks.mp4)
- A genuine v55 route on seed 12814 entered Ember Husks and autosaved on turn two at 48 HP with one Husk down. The exported game pack restored that save exactly, won and granted the reward. The same decisions saved as version 54 restored to the original Casting Crew fight. These checks used separate test save files. The ZIP contains the executable and both Godot notices.

## December 9, 2026 — Reef Shellbacks

- Campaign version 54 adds Reef Shellbacks to one third of ordinary late Tideworks fight rooms. All 372 combat checks passed, including 6 Shell checks: a heavy hit capped at 5 with exact replay, a light hit dealing full damage, Block absorbing the capped hit, Poison bypassing the Shell, the Darter having no Shell, and validation of a zero Shell. The 109 default act checks passed, including a check that v54 changes only ordinary late Tideworks fights. 22 save checks and 880 slice checks passed, and the Carillon, Lantern Wake, Mimic Pool and Glasswright showcases still win.
- An independent read-only review found no defect. It confirmed that every player damage path, including the Cinder Salts potion, passes through the Shell; that only Poison and Scorch bypass it; that the cap applies after Strength, Weak and Vulnerable and before Glaze and Block; that the damage preview shows capped numbers; and that the policy's four damage estimates apply the cap at the same point. Two small robustness nits were fixed.
- The first tuning (a 9-damage Shellback opener and a 22-HP Darter) cost 1 to 3 HP more per fight and lowered first-act clears slightly, so both were lowered. Matched three-act runs for the final tuning used seeds 12600–12631 and holdout seeds 12700–12715 across all four characters, with identical decks, HP and shuffle seeds.

| Oath | Sample | Matched fights | Total HP lost, original → Reef | Total turns | First-act clears, v53 → v54 |
|---|---|---:|---:|---:|---:|
| Pilgrim | main | 33 | 82 → 55 | 120 → 128 | 123/128 → 123/128 |
| Pilgrim | holdout | 24 | 89 → 126 | 85 → 95 | 61/64 → 60/64 |
| Final measure | main | 27 | 115 → 109 | 97 → 113 | 59/128 → 58/128 |
| Final measure | holdout | 27 | 117 → 148 | 105 → 115 | 38/64 → 36/64 |

- No matched fight ended in defeat. The Reef Darter was killed first in almost every fight. Human balance remains open.
- The seed 7 native showcase with the Iron Ward deck won on turn four with 63 HP, with one hit capped by the Shell. The recording at 1440×900 and 60 FPS shows both new rigs on the reef shelf, the Shell impact and both defeats. [Full encounter recording](dist/Bellwrought-Reef-Shellbacks.mp4)
- A genuine v54 route on seed 12602 entered Reef Shellbacks and autosaved on turn two at 56 HP. The exported game pack restored that save exactly, won and granted the reward. The same decisions saved as version 53 restored to the original Corroded fight. These checks used separate test save files. The ZIP contains the executable and both Godot notices.

## December 9, 2026 — Lantern Wake

- Campaign version 53 adds Lantern Wake to one third of ordinary late Mute Belfry fight rooms. All 366 combat checks passed, including 5 Lull checks: a 3-card hand after Lull 2 with exact replay, Lull lasting one turn, a Lantern that Poison kills first not Lulling, Lull always leaving one card to draw, and validation of a zero Lull. The 108 default act checks passed, including a check that v53 changes only ordinary late Mute Belfry fights. 22 save checks and 880 slice checks passed, and the Carillon, Slag Hounds and Vesper Thieves showcases still win.
- An independent read-only review found no defect. It confirmed that Lull reduces only the base turn draw, never goes negative, survives replay-based save and restore, and is never pending during a player turn, and that no unrelated code moved. At its suggestion the Lantern's flame now stays enlarged, without movement, when reduced motion is on and a Lull is coming.
- Matched three-act runs used seeds 12400–12431 and holdout seeds 12500–12515 across all four characters, with identical decks, HP and shuffle seeds. Late Belfry fights are rare in these runs, so the samples are small.

| Oath | Sample | Matched fights | Total HP lost, original → Wake | Total turns | Three-act clears, v52 → v53 |
|---|---|---:|---:|---:|---:|
| Pilgrim | main | 20 | 47 → 103 | 75 → 87 | 104/128 → 104/128 |
| Pilgrim | holdout | 9 | 24 → 27 | 36 → 41 | 53/64 → 53/64 |
| Final measure | main | 6 | 34 → 31 | 19 → 28 | 17/128 → 17/128 |
| Final measure | holdout | 1 | −1 → −2 | 4 → 4 | 10/64 → 10/64 |

- No matched fight ended in defeat, and the Lull Lantern was killed first in all but one fight. Human balance remains open.
- The seed 6 native showcase with the Iron Ward deck won on turn five with 60 HP after one Lulled turn. The recording at 1440×900 and 60 FPS shows both new rigs at the wake, the haze reaching the Bellkeeper and both defeats. [Full encounter recording](dist/Bellwrought-Lantern-Wake.mp4)
- A genuine v53 route on seed 12401 entered Lantern Wake and autosaved on turn two at 53 HP. The exported game pack restored that save exactly, won and granted the reward. The same decisions saved as version 52 restored to the original Hollow Procession fight. These checks used separate test save files. The ZIP contains the executable and both Godot notices.

## December 9, 2026 — Slag Hounds

- Campaign version 52 adds Slag Hounds to one third of ordinary Kilnward rooms on displayed floors one and four. All 361 combat checks passed, including 5 Pack checks: an 8-damage bite with the full pack and exact replay, a kill shrinking the other bites before they land, a Hound killed by Poison leaving the pack before later Hounds bite, the attack oath and Vulnerable raising a bite and its forecast, and validation of a Pack bite without a step. The 107 default act checks passed, including a check that v52 changes only ordinary first- and fourth-floor Kilnward fights. 22 save checks and 880 slice checks passed, and the Carillon, Mimic Pool and Kiln Sappers showcases still win.
- An independent read-only review found no rules or routing defect, and no unrelated code moved. It confirmed that Poison and Scorch ignore Block, that nothing else changes the pack during the enemy turn, and that the attack bonus is counted once. It found two inaccuracies in the test policy's estimate of how a kill shrinks later bites, and a flare drawn on a Hound that Poison had just killed. All three were fixed. Like Pilfer and Leech, the pack flare still plays with reduced motion.
- The first tuning (13-HP Hounds biting for 3 plus 2) cost about a third of the HP of the fights it replaces. The second (19 HP, 4 plus 2) cost too much at the hardest oath. Matched three-act runs for the final tuning (17 HP) used seeds 12200–12231 and holdout seeds 12300–12315 across all four characters, with identical decks, HP and shuffle seeds.

| Oath | Sample | Matched fights | Total HP lost, original → Hounds | Total turns | Second-act clears, v51 → v52 |
|---|---|---:|---:|---:|---:|
| Pilgrim | main | 49 | 243 → 239 | 188 → 170 | 116/128 → 115/128 |
| Pilgrim | holdout | 31 | 172 → 162 | 123 → 109 | 61/64 → 61/64 |
| Final measure | main | 27 | 167 → 233 | 117 → 102 | 42/128 → 42/128 |
| Final measure | holdout | 23 | 139 → 200 | 99 → 90 | 19/64 → 19/64 |

- One matched fight in each Final measure sample ended in defeat in the Hounds run. The Ash Hound, which bites first, was killed first in most fights. Human balance remains open.
- The seed 5 native showcase with the Iron Ward deck won on turn five with 62 HP after four Pack bites. The recording at 1440×900 and 60 FPS shows the three Hound rigs at the slag run, the pack flares and every defeat. [Full encounter recording](dist/Bellwrought-Slag-Hounds.mp4)
- A genuine v52 route on seed 12201 entered Slag Hounds and autosaved on turn two at 58 HP with one Hound down, so both remaining bites showed 6. The exported game pack restored that save exactly, won and granted the reward. The same decisions saved as version 51 restored to the original Kiln Sentries fight. These checks used separate test save files. The ZIP contains the executable and both Godot notices.

## December 9, 2026 — Mimic Pool

- Campaign version 51 adds the Mimic Pool to one third of ordinary Tideworks rooms on displayed floors one and four. All 356 combat checks passed, including 7 Mimic checks: Weak when no card was played, an 8-damage strike after an Attack with exact replay, 8 Block after a Skill even when an Attack came first, Strength after a Power, the copied type resetting each turn, the attack oath and Vulnerable raising the copied attack, and validation of a malformed Mimic. The 106 default act checks passed, including a check that v51 changes only ordinary first- and fourth-floor Tideworks fights. 22 save checks and 880 slice checks passed, and the Carillon, Mothbinder, Starreader, Vesper Thieves and Brine Leeches showcases still win.
- An independent read-only review found that inserting the Mimic's card-type tracking had moved the Mothbinder Follow and Starreader Omen relic triggers under the wrong condition, so the Spindle Charm and Follow guards stopped firing outside this fight. The nesting was restored, and two new checks confirm that a Follow triggers the Spindle Charm in an ordinary fight and that an Omen triggers the Dawn Compass in the Mimic Pool. The review found no double-counted attack bonus, no card play that skips the copy, no policy state leaking between candidate cards and no stage null references.
- The first tuning (a 34-HP Mimic copying for 10 and a 26-HP Lurker) cost about 9 HP per fight against about 2 for the fights it replaces, and lowered first-act clears. Both enemies were lowered. Matched three-act runs for the final tuning used seeds 12000–12031 and holdout seeds 12100–12115 across all four characters, with identical decks, HP and shuffle seeds.

| Oath | Sample | Matched fights | Total HP lost, original → Mimic Pool | Total turns | First-act clears, v50 → v51 |
|---|---|---:|---:|---:|---:|
| Pilgrim | main | 75 | 206 → 181 | 260 → 258 | 123/128 → 126/128 |
| Pilgrim | holdout | 39 | 78 → 104 | 132 → 158 | 62/64 → 61/64 |
| Final measure | main | 79 | 311 → 285 | 290 → 285 | 71/128 → 73/128 |
| Final measure | holdout | 41 | 91 → 130 | 143 → 158 | 31/64 → 32/64 |

- No matched fight ended in defeat. Human balance remains open.
- The seed 3 native showcase with the Pressure deck won on turn three with 59 HP. The recording at 1440×900 and 60 FPS shows both new rigs at the tidal pool, the Mimic's intent changing as cards are played and both defeats. [Full encounter recording](dist/Bellwrought-Mimic-Pool.mp4)
- A genuine v51 route on seed 12001 entered the Mimic Pool and autosaved on turn two at 56 HP. The exported game pack restored that save exactly, won and granted the reward. The same decisions saved as version 50 restored to the original Corroded fight. These checks used separate test save files. The ZIP contains the executable and both Godot notices.

## December 9, 2026 — Vesper Thieves

- Campaign version 50 adds Vesper Thieves to one third of ordinary Mute Belfry rooms on displayed floors one and three. All 347 combat checks passed, including 7 Pilfer checks: no Block to take at the start, taking Block before the Brute strikes with exact replay, taking only the Block there is, defeating the Pilferer to keep Block, a Pilferer that Poison kills first, Weak not reducing Pilfer, and the Pilferer's attack turn. The 105 default act checks passed, including a check that v50 changes only ordinary first- and third-floor Mute Belfry fights. 22 save checks and 880 slice checks passed, and the Carillon, Brine Leeches and Kiln Sappers showcases still win.
- An independent read-only review found no rules, routing or policy defect. It confirmed that nothing changes the player's Block between ending the turn and the steal, that the stolen Block lasts through the player's next turn, and that the policy's incoming-damage change applies only to Pilfer. It noted that the steal was hidden by a guard pose and overlapped the Brute's hit. The steal now plays as its own beat and later hits wait for it.
- The first tuning (a 26-HP Pilferer taking 8 and a 40-HP Brute hitting for 11) cost about three times the HP of the fights it replaces, so both were lowered. Matched three-act runs for the final tuning used seeds 11800–11831 and holdout seeds 11900–11915 across all four characters, with identical decks, HP and shuffle seeds.

| Oath | Sample | Matched fights | Mean HP lost, original → Thieves | Mean turns | Block taken | Three-act clears, v49 → v50 |
|---|---|---:|---:|---:|---:|---:|
| Pilgrim | main | 45 | 2.09 → 2.76 | 4.13 → 3.78 | 246 | 111/128 → 109/128 |
| Pilgrim | holdout | 22 | 2.18 → 4.95 | 5.05 → 4.05 | 133 | 54/64 → 54/64 |
| Final measure | main | 11 | 3.82 → 4.82 | 4.36 → 4.18 | 70 | 17/128 → 17/128 |
| Final measure | holdout | 7 | 2.43 → 4.43 | 4.71 → 4.00 | 56 | 10/64 → 10/64 |

- No matched fight ended in defeat. The Pilferer was killed first in 38 of 45 main-sample Pilgrim fights. Human balance remains open.
- The seed 4 native showcase with the Iron Ward deck won on turn five with 64 HP after one Pilfer took Block. The 16.5-second recording at 1440×900 and 60 FPS shows both new rigs in the vesper nave, the stolen Block and both defeats. [Full encounter recording](dist/Bellwrought-Vesper-Thieves.mp4)
- A genuine v50 route on seed 11802 entered Vesper Thieves and autosaved on turn two at 64 HP. The exported game pack restored that save exactly, won and granted the reward. The same decisions saved as version 49 restored to the original Hollow Watch fight. These checks used separate test save files. The ZIP contains the executable and both Godot notices.

## December 9, 2026 — Kiln Sappers

- Campaign version 49 adds Kiln Sappers to one third of ordinary Kilnward rooms on displayed floors two and three. All 340 combat checks passed, including 9 fuse checks: the opening forecast, the countdown, a detonation that destroys the bomb with exact replay, Block absorbing the blast, defusing by defeating the bomb, the attack oath and Strength in the forecast, a detonation that ends the fight in victory, a lethal blast and validation. The 104 default act checks passed, including a check that v49 changes only ordinary second- and third-floor Kilnward fights. 22 save checks and 880 slice checks passed, and the Carillon, Knell Echoes, Brine Leeches, Hush Abbess and Kiln Sappers showcases still win.
- The stage previously attached any death to the preceding hit, so a self-destructing bomb would have played the death pose on the Bellkeeper. Deaths are now attached only to a hit on the dying actor; others play as their own fall. An independent read-only review traced every source of death events and found no other encounter affected. It found no rules defect. Its notes on the fuse light position and the countdown wording ("next turn" for the last tick) were fixed.
- The first tuning (32 and 22 HP, a three-turn fuse and an 18-damage blast) was far easier than the fights it replaces; a stronger second tuning was much harder. Matched two-act runs for the final tuning used seeds 11600–11631 and holdout seeds 11700–11715 across all four characters, with identical decks, HP and shuffle seeds.

| Oath | Sample | Matched fights | Mean HP lost, original → Sappers | Mean turns | Detonations | Two-act clears, v48 → v49 |
|---|---|---:|---:|---:|---:|---:|
| Pilgrim | main | 42 | 4.62 → 3.88 | 3.95 → 3.29 | 16 | 115/128 → 116/128 |
| Pilgrim | holdout | 10 | 4.10 → 5.00 | 4.30 → 3.60 | 5 | 59/64 → 59/64 |
| Final measure | main | 16 | 5.81 → 6.56 | 4.31 → 3.44 | 11 | 30/128 → 30/128 |
| Final measure | holdout | 7 | 3.86 → 4.43 | 4.29 → 3.29 | 6 | 19/64 → 19/64 |

- No matched fight ended in defeat. Human balance remains open.
- The seed 3 native showcase with the Iron Ward deck won on turn three with 60 HP. The Sapper fell first, then the bomb detonated into the Bellkeeper's Block and toppled. The 10-second recording at 1440×900 and 60 FPS shows both new rigs, the pulsing fuse, the blast and the bomb's fall. [Full encounter recording](dist/Bellwrought-Kiln-Sappers.mp4)
- A genuine v49 route on seed 11601 entered Kiln Sappers and autosaved on turn two at 46 HP. The exported game pack restored that save exactly, won on turn four and granted the reward. The same decisions saved as version 48 restored to the original Kiln Sentries fight. These checks used separate test save files. The ZIP contains the executable and both Godot notices.

## December 9, 2026 — Brine Leeches

- Campaign version 48 adds Brine Leeches to one third of ordinary Tideworks rooms on displayed floors two and three. All 331 combat checks passed, including 9 Leech checks: no heal at full HP, an unblocked heal with exact replay, full and partial Block, the maximum-HP cap, Poison before the strike, the attack oath with Vulnerable, a Leech that Poison kills first and a lethal bite. The 103 default act checks passed, including a new check that v48 changes only ordinary second- and third-floor Tideworks fights. The Patrol allocation check now compares the version that introduced the Patrol. 22 save checks and 880 slice checks passed.
- An independent read-only review found one defect: a Leech about to die to Poison still forecast a heal. The forecast now shows no heal, and a test covers it. It confirmed forecast and resolution otherwise agree, that routing leaves earlier versions and other rooms unchanged, and that the policy reads only visible intents.
- The first tuning gave the Drudge 34 HP; it was lowered to 30. Matched one-act runs used seeds 11400–11431 and holdout seeds 11500–11515 across all four characters, with identical decks, HP and shuffle seeds; no matched fight ended in defeat.

| Oath | Sample | Matched fights | Mean HP lost, original → Leeches | Mean turns | HP healed by Leeches | Act clears, v47 → v48 |
|---|---|---:|---:|---:|---:|---:|
| Pilgrim | main | 58 | 2.10 → 2.67 | 3.29 → 4.48 | 58 | 123/128 → 125/128 |
| Pilgrim | holdout | 36 | 2.39 → 3.03 | 3.33 → 4.39 | 45 | 60/64 → 60/64 |
| Final measure | main | 59 | 3.41 → 3.44 | 3.54 → 4.83 | 92 | 74/128 → 70/128 |
| Final measure | holdout | 33 | 2.91 → 4.21 | 3.33 → 4.70 | 62 | 31/64 → 31/64 |

- The Leech was killed first in 87 of 93 main-sample fights. Human balance remains open.
- The seed 3 native showcase won on turn three with 50 HP. The Leech healed 2 HP from one bite. The 11-second recording at 1440×900 and 60 FPS shows both new rigs in the salvage pit, the heal effect and both defeats. [Full encounter recording](dist/Bellwrought-Brine-Leeches.mp4)
- A genuine v48 route on seed 11402 entered Brine Leeches and autosaved on turn two at 60 HP. The exported game pack restored that save exactly, won on turn six and granted the reward. The same decisions saved as version 47 restored to the original Corroded fight. These checks used separate test save files. The ZIP contains the executable and both Godot notices.

## December 9, 2026 — The Hush Abbess

- Campaign version 47 adds the Hush Abbess to half of Mute Belfry elite rooms. All 322 combat checks passed, including 8 Requiem checks: the opening forecast, an unanswered Requiem with exact replay, silencing with 12 damage and the live progress count, Block-absorbed damage not counting, the attack oath and Weak, the per-turn reset and the 15-damage second threshold, enemy-phase Poison not counting, and validation. The 106 act run checks with comparison flags passed.
- An independent read-only review found no defect. It traced the forecast against resolution under Strength, Weak, Vulnerable, the attack oath, her Block, healing and mid-turn potion or relic damage, confirmed the silence mark is set at combat start and reset every player turn, that pre-v47 runs and other encounters never gain the key, and that the policy reads only visible intents.
- The first tuning (80 HP, 7×2) was easier than the original elite, so she was raised to 88 HP and 8×2. Matched three-act runs used seeds 11200–11231 and holdout seeds 11300–11315 across all four characters, preferring elite rooms in the Mute Belfry, with identical decks, HP and shuffle seeds.

| Oath | Sample | Matched elites | Mean HP lost, original → Abbess | Mean turns | Requiems silenced | Three-act clears, v46 → v47 |
|---|---|---:|---:|---:|---:|---:|
| Pilgrim | main | 84 | 7.13 → 5.25 | 4.74 → 5.15 | 80 | 110/128 → 112/128 |
| Pilgrim | holdout | 28 | 7.18 → 6.82 | 4.93 → 5.46 | 28 | 50/64 → 50/64 |
| Final measure | main | 23 | 10.30 → 11.09 | 5.83 → 6.00 | 10 | 20/128 → 20/128 |
| Final measure | holdout | 6 | 11.33 → 13.50 | 6.17 → 6.33 | 2 | 6/64 → 6/64 |

- Defeats in matched elites were equal (2 → 2 main Final measure, 1 → 2 holdout Pilgrim). Elite rewards matched in every shared win. The Abbess is a little easier than the original elite at the lowest oath and a little harder at the highest; human balance remains open.
- The seed 3 native showcase won on turn five with 37 HP: one Requiem silenced, one struck. The 15.8-second recording at 1440×900 and 60 FPS shows the new rig, the muffled chapel, the halo and both Requiem outcomes. [Full encounter recording](dist/Bellwrought-Hush-Abbess.mp4)
- A genuine v47 route on seed 11201 entered the Abbess and autosaved on turn two at 53 HP. The exported game pack restored that save exactly, resolved two Requiems to victory on turn five and granted the reward. The same decisions saved as version 46 restored to the original elite. These checks used separate test save files. The ZIP contains the executable and both Godot notices.

## December 8, 2026 — Knell Echoes

- Campaign version 46 adds Knell Echoes to one third of ordinary Mute Belfry rooms on displayed floors two and four. All 314 combat checks passed, including 10 Echo checks: the copied forecast, a two-hit toll copied once, the Strength fallback turn, defeating the Toller, Weak on the Shade, the attack oath, Toller Strength, a Poison death before acting, a lethal toll and validation. The 102 act run checks and 22 save checks passed. The Slagwright, Casting Crew and Carillon showcases still win.
- An independent read-only review found no defect. It traced forecasts against resolution under Weak, Vulnerable, Strength, the attack oath, multi-hit tolls, fully blocked tolls and damage-over-time deaths. It confirmed that the new state keys exist only in this encounter, that pre-v46 runs never roll it, and that the policy reads only visible intents. Its notes on two line continuations and the rules wording were fixed.
- The first tuning (a 10-damage toll and 6×2) cost about 10 HP per matched fight against 2–4 for the originals, so the Toller was lowered to 38 HP, 7 damage and 5×2. Matched three-act runs used seeds 11000–11031 and holdout seeds 11100–11115 across all four characters, with identical decks, HP and shuffle seeds; no matched fight ended in defeat.

| Oath | Matched fights | Mean turns, original → Echoes | Mean net HP lost, original → Echoes | Three-act clears, v45 → v46 |
|---|---:|---:|---:|---:|
| Pilgrim | 56 | 4.09 → 3.70 | 2.88 → 5.59 | 163/192 → 162/192 |
| Final measure | 9 | 4.67 → 4.78 | 5.00 → 4.78 | 21/192 → 21/192 |

- The Rope Toller was killed first in 44 of 65 fights. Boss arrival HP in the Mute Belfry was within 1 HP per arrival. Human balance remains open.
- The seed 3 native showcase won on turn four with 57 HP. The Shade copied one 7-damage toll, then struck for 4 after the Toller fell. The 12.9-second recording at 1440×900 and 60 FPS shows both new rigs in the rope loft, the echo rings and both defeats. [Full encounter recording](dist/Bellwrought-Knell-Echoes.mp4)
- A genuine v46 route on seed 11001 entered Knell Echoes and autosaved on turn two at 54 HP. The exported game pack (`--main-pack`) restored that save exactly, resolved three Echo strikes to victory on turn five and granted the reward. The same decisions saved as version 45 restored to the original Hollow Watch fight. These checks used separate test save files, not the player's save. The ZIP contains the executable and both Godot notices.

## December 8, 2026 — One-fight vertical slice

- `res://scenes/vertical_slice.tscn` presents one complete fight against the Drowned Carillon (campaign values) through a new full-screen battle interface. The rules are unchanged: the screen calls `CombatRules.start/dispatch/view` and only reads the results. The fight opens at 52 of 64 HP with a fixed 14-card deck, Copper Latch and Spark Vial.
- `tests/test_slice.gd` plays the fight through the screen's own `play_card`, `use_potion` and `end_turn` with the visible-state policy. After every command it checks the hand, both HP displays, Energy and the draw pile against the rules view. With `--instant`, seeds 7–12 ran 880 checks with no failures: five victories (15–41 HP left) and one defeat on seed 7. The timed windowed run on seed 10 passed 148 checks and won on turn 6 with 23 HP. Over 60 direct rules seeds at 52 HP, the policy won 58; the easier demonstration Carillon was not used because it lost 10 HP on average.
- `tests/slice_showcase.gd` drives the screen with synthetic mouse hover, drag, aim and release. The 79-second recording at 1440×900 and 60 FPS shows the boss introduction, card draws, the targeting arrow, attack and Block plays, exhaust dissolves, the shuffle, the guard break, the enemy turns, victory and the rewards screen. [Full slice recording](dist/Bellwrought-Vertical-Slice.mp4)
- Independent review found no rules or input-phase defect and confirmed the intent text against the rules. It found presentation issues, all fixed: ending the turn while a card's hits were still landing could double-count damage on the HP bars; leaving mid hit-stop could leave the game at 8% speed; restarts stacked atmosphere effects; the material cache keyed only on name; the Guard Broken banner could be skipped by fast input. A new timed check plays an attack and ends the turn on the next frame; it failed with the old code and passes now, and also confirms the time scale is restored on exit (153 timed checks pass).
- The 304 combat checks passed, and both the Carillon and Slagwright 3D showcases still won, confirming the original stage models are unchanged outside the slice.
- The exported Windows build launched with `-- --vertical-slice`, rendered the slice models, card art and hand, and logged no errors. The main menu also has a **Vertical slice** button. The ZIP contains the executable and both Godot notices.

## December 8, 2026 — The Slagwright

- Campaign version 45 adds the Slagwright to half of Kilnward elite rooms in place of the Crucible Deacon. All 304 combat checks passed, including 13 Mantle checks: shedding into Block, lethal hits, hits reduced to 0 damage, four hits against three layers, Poison, the attack oath, the aiming forecast and exact replay. The 110 act run checks, 22 save checks, 18 Kilnward event checks, 161 oath checks and the act screen suite also passed. The Lockwarden, Casting Crew and Carillon showcases still win.
- The matched two-act runs used seeds 10800–10831 and 10900–10915 across all four characters, with the route policy favoring Kilnward elites. Each pair entered the first substituted elite with an identical deck, HP, relics, potions and shuffle seed. Every run replayed and restored its terminal state exactly, and every pair that survived both fights received identical elite rewards.

| Oath | Matched elites | Mean turns, Deacon → Slagwright | Mean net HP lost, Deacon → Slagwright | Defeats | Two-act clears, v44 → v45 |
|---|---:|---:|---:|---:|---:|
| Pilgrim | 113 | 4.47 → 4.92 | 8.84 → 8.06 | 0 → 0 | 180/185 → 180/185 |
| Final measure | 61 | 5.48 → 5.92 | 13.66 → 12.44 | 6 → 7 | 44/103 → 50/103 |

- The first tuning used a 6×2 double hit. It cost only 7.24 and 10.56 net HP on the two oaths, so the double hit became 7×2. The tuned elite lasts longer and costs slightly less HP than the Deacon, with similar defeats. The policy's Scorch penalty is a heuristic, so human players may shed the Mantle more or less often. Human difficulty and reference pacing remain open.
- Independent review found that a hit reduced to 0 damage still shed Mantle without any visible hit, and that the aiming forecast showed a Slag Cast value for lethal cards. Both were fixed. A final rerun of both samples on the fixed rules produced identical results. The review also noted that the Slag Cast aiming forecast, like Gatefall, does not include Weak applied by the previewed card itself.
- The seed 3 native showcase won on turn five with 42 HP. Aiming Hanging Weight forecast one shed layer and 1 Scorch. Two hits left one layer and cut Slag Cast from 20 to 12. The 15.95-second recording at 1440×900 and 60 FPS shows the Mantle rings growing on Pour, each shed layer throwing a spark at the Bellkeeper, the ladle cast and the fall. [Full encounter recording](dist/Bellwrought-Slagwright.mp4)
- The engine ran the exported game pack (`--main-pack`) against the real save path. The existing save was backed up first and restored afterward. A genuine v45 run on seed 10800 entered the Slagwright, autosaved after the first shed with 2 Mantle and 1 Scorch, and reopened with two visible Mantle rings. It then reached the exact victory and elite reward. The archived v43 Kilnward fight and the v44 Casting Crew route, Draft and reward saves also continued exactly in the new build. The ZIP contains the executable and both Godot notices.

## December 8, 2026 — Casting Crew

- Campaign version 44 adds the Casting Crew to ordinary Kilnward rooms on displayed floors four and six. All 291 combat checks, 102 act run checks, 22 save checks, 18 Kilnward event checks and the act screen suite passed on the final code. Earlier in the same change, the class, neutral, oath and 10,000-seed map suites also passed.
- An independent read-only review found no concrete defect. It confirmed that the Hot Rivet and Draw Draft forecasts match resolution under Strength, Weak, Vulnerable, Block and lethal hits. It also confirmed that runs before version 44 never roll the crew, that the policy reads only visible intents, and that the 3D presentation does not touch rules or RNG. Two low-severity notes remain: Draw Draft would give useless Block to an ally placed after the Skimmer in a future encounter, and the policy's Scorch estimate skips the lethal-hit check.
- The matched two-act runs used seeds 10600–10631 and 10700–10715 across all four characters. In matched fights with identical decks, HP and shuffle seeds, the crew replaced Kiln Choir or the Kiln Sentries. No matched fight ended in defeat in either version. These figures come from the matrix logged earlier in this change. The rules code did not change afterward.

| Oath | Matched fights | Mean turns, original → crew | Mean net HP lost, original → crew | Kilnward clears, v43 → v44 |
|---|---:|---:|---:|---:|
| Pilgrim | 52 | 3.58 → 3.50 | 3.69 → 4.06 | 181/184 → 180/184 |
| Final measure | 25 | 3.88 → 3.68 | 5.68 → 7.16 | 58/108 → 57/108 |

- Boss arrivals were identical between versions. The Slag Driver was usually killed first (60 of 64 first kills in the main and holdout samples combined). Human balance and reference pacing remain open.
- The seed 3 native showcase won on turn six with 40 HP. Close Shutters cut Hot Rivet's Scorch forecast from 3 to 2, and the next Draw Draft spent the remaining Scorch for 3 Block on each enemy. The 14.53-second recording at 1440×900 and 60 FPS shows both rigs, the shared ward and both defeats. The two floating "+3 Block" labels overlap slightly over the Skimmer. [Full encounter recording](dist/Bellwrought-Casting-Crew.mp4)
- The engine ran the exported Windows game pack (`--main-pack`) against the real save path, after backing up and then restoring the existing save. An archived v43 ordinary Kilnward fight restored exactly and kept its original encounter. Seed 85 entered the crew from a genuine route and autosaved with 2 Scorch. The resumed fight forecast and resolved a 2-Scorch, 6-Block draft, reached its exact victory and granted the expected reward. Launching the executable directly with `--headless --script` hung and was stopped. The ZIP contains the executable and both Godot notices.

## December 8, 2026 — Kilnward events

- All 18 Kilnward event checks passed. They cover exact card and potion slots, disabled and invalid payments, capped recovery, copying an existing upgrade and the finished impression's combat effects. The native event screens and pickers fit at 900×700. The act screen, combat, save, oath, class, neutral and 10,000-seed map suites passed, along with all 39 prior combat showcases.
- Independent review restored 24 authentic v42 saves from `f2fec78` and reproduced 2,352 archived streams. Across 14,008 paired combat and shuffle assignments, the 12,856 combat rewards and 1,752 shop offers matched. Of 2,672 paired event offers, only 650 of 872 eligible Kilnward rooms changed. The paired runs entered Kilnward with identical Tideworks decisions and inventory.
- The 768 two-act runs used seeds 10400–10431 and 10500–10515 across all four characters. The same policy favored visible Kilnward event rooms in both versions. Every run replayed and restored its terminal state exactly. Pilgrim reached the Kilnward boss on 181 runs per version, and Final measure reached it on 105. All seven new choices were used. The upgraded-card sale remained rare at 5 of 141 Auction visits.

| Oath | Kilnward clears, v42 → v43 | Mean HP entering the Kilnward boss | Net HP gained from Kilnward events | Net gold from Kilnward events |
|---|---:|---:|---:|---:|
| Pilgrim | 180/181 → 180/181 | 57.82 → 56.33 | 1,061 → 68 | 65 → −3,217 |
| Final measure | 70/108 → 59/108 | 45.36 → 41.02 | 1,469 → 842 | −2,640 → −4,716 |

- The initial v43 pass cleared Final measure on 50 of 108 runs. Adding a paid soak at the Trough and recovery to the Auction sale lifted it to 59. Across 523 v43 event visits, 376 were to the new events. On Pilgrim, events added a net 60 cards and 49 relics. On Final measure they added a net 37 cards and 44 relics. Human balance and reference pacing remain open.
- The shipped Windows executable's embedded game pack exercised all seven choices from genuine saves, plus a separate upgraded-card copy and the archived Ash Collector. Each state and journal matched its expected replay and reopened in the standalone executable. The ZIP contains the verified executable and both Godot notices.
- The 12.58-second native recording at 1440×900 and 60 FPS starts at the seed 10429 Imprint Press. It carries Hookline+ into the Furnace Cantor fight, where the card grants 7 Block, returns Wedge Strike and triggers 4 more Block from Engraver’s Lens. [Native event-to-combat recording](dist/Bellwrought-Kilnward-Events.mp4)

## December 8, 2026 — The Lockwarden

- All 280 combat checks passed. Ten cover Gatefall and the HP seals, including multihit ordering, a hit that breaks both seals, enemy Block, Weak, oath bonuses, tick damage and lethal Scorch. The native replay includes canceling an aimed card, comparing the live 14-damage intent with the targeted 8-damage forecast, and breaking the second seal on impact.
- Independent archival checks captured 24 authentic v41 saves from `1b413d8`, including pending routes, active Sexton fights, events and completed campaigns for all four characters. All 24 restored in v42 and reproduced their continuations. The 2,304 archived streams matched. Among 14,008 paired combat and shuffle assignments, the Lockwarden replaced the Sexton in 297 of 593 eligible Tideworks elite rooms. The 12,856 reward rolls, 1,752 shop offers and 2,672 event offers matched between versions.
- The main and holdout samples used seeds 10000–10031 and 10100–10115 across all four characters and two oaths. The same policy favored visible elite rooms in both versions. All 768 Act I runs replayed each fight and restored their terminal journals and state exactly. The table compares the first substituted elite per run with matching decks, potion belts, relics, HP and shuffle seeds. All 180 matched elite pairs survived both fights and granted identical reward offers, including 5,523 gold and 180 relics in each version.

| Oath | Matched elite pairs | Mean turns, Sexton → Lockwarden | Mean net HP lost, Sexton → Lockwarden | Potions used, Sexton → Lockwarden | Act clears, v41 → v42 |
|---|---:|---:|---:|---:|---:|
| Pilgrim | 96 | 5.31 → 5.18 | 8.17 → 9.63 | 54 → 54 | 180/192 → 181/192 |
| Final measure | 84 | 6.75 → 6.85 | 15.20 → 16.38 | 35 → 34 | 109/192 → 104/192 |

- On Final measure the Lockwarden cost more HP in the main sample and less in the holdout. Both versions reached the boss on 190 of 192 runs on that oath and 192 of 192 on Pilgrim. Human difficulty and reference pacing remain open.
- The seed 3 native showcase won on turn five with 39 HP. The 14.72-second recording shows the original shadow-casting rig at idle, the portcullis strike and defensive pose, the hit reaction, both seal bursts and the fall. The 1440×900 recording uses 60 FPS. Native timing passes at 900×700 and 1920×1080 measured 16.67 ms median frame intervals on the tested PC. The 900×700 reduced-motion pass verified that the seals and intent reflect the rules without the particle bursts. [Full encounter recording](dist/Bellwrought-Lockwarden.mp4)
- The Windows executable’s embedded game pack entered the new fight from seed 44, saved after the first seal broke and resumed with one visible seal. Completing the resumed fight awarded 27 gold, Wick Coil and the expected three-card offer. The active save and reward save matched exact replay and reopened in the standalone executable. An archived v41 Sexton reopened with its original rig. The ZIP contains the verified executable and both Godot notices.
- All 38 prior combat showcases passed. The combat, act screen, save, oath, neutral, class and 10,000-seed map suites also passed.

## December 8, 2026 — Tideworks events

- Campaign version 41 adds the Silt Sieve, the Floodglass Bench and the Lamplighter’s Cache. The 136 campaign checks passed, including exact deck-slot edits, rejected payments, save replay and the Silt Knot curse. An independent run drew Silt Knot in the following Sexton fight and verified that trying to play it left combat state unchanged. The native act screen passed the 900×700 tests for the card picker, cancellation, autosave and freeing a Cache potion slot.
- Independent review restored all 20 authentic v40 saves from `edc302d` and reproduced 2,256 archived streams, including 5,317 event offers. Across 14,008 paired v40 and v41 combat and shuffle assignments, the map, encounters, drafts, drops, shops and campaign RNG matched.
- The two matched cohorts used seeds 9800–9831 and 9900–9915 across all four characters on Pilgrim and Final measure. The same policy favored visible event rooms in both versions to exercise the new choices. All 768 runs replayed each fight and restored the final Act I journal and state exactly. Every run reached the boss. Human balance and reference pacing remain open.

| Oath | Act clears, v40 → v41 | Mean HP entering the boss | Mean gold at Act I end | Upgraded cards at Act I end |
|---|---:|---:|---:|---:|
| Pilgrim | 172/192 → 185/192 | 59.55 → 59.23 | 93.05 → 77.41 | 86 → 148 |
| Final measure | 102/192 → 109/192 | 55.09 → 54.63 | 123.14 → 105.21 | 73 → 137 |

- Across 625 v41 event visits, 476 were to the new events. The policy removed 109 cards, took Silt Knot 10 times, upgraded 176 cards at the Bench, and bought 116 potions or took 24 relics at the Cache. It chose healing on 4 of 180 Bench visits after tuning the price from 24 to 18 gold and the maximum recovery from 10 to 12 HP. This policy still strongly favored the upgrade.
- The Windows executable's embedded game pack exercised the three new events, a full-belt purchase and an archived Ferryman offer. Each save matched the expected state and journal and reopened in the standalone executable. The ZIP contains the verified executable and both Godot notices. The 12.25-second native recording at 1440×900 and 60 FPS shows the Bench’s current and upgraded card effects, then Bitter Oil+ applying 5 Poison to the Drowned Carillon. All 38 prior 3D showcases passed. [Event recording](dist/Bellwrought-Tideworks-Events.mp4)
- The combat, save, act screen, oath, neutral and class suites passed, along with the 10,000-seed map suite.

## December 8, 2026 — Tideglass Patrol

- Version 40 adds the Tideglass Crawler and Silt Lantern, bringing the roster to 15 ordinary enemy types. All 270 combat checks passed, including 10 for Ward timing, partial or full Block removal, Undertow's cap, potion and relic interactions, damage modifiers and killing either enemy first. Seven independent mechanic checks also passed.
- All 21 authentic v39 saves from `7082191` and 3,648 archived encounter streams matched exactly, covering 44,376 assignments. Across 18,680 paired v39 and v40 combat rooms, Patrol replaced 444 eligible ordinary fights on displayed Tideworks floors four and six. The map, boss rolls, shuffle seeds and other encounter assignments matched. The same seed 63 route reaches Corroded Beadle in v39 and Tideglass Patrol in v40.
- The 512 matched Tideworks runs across all four characters replayed every combat and restored each terminal save exactly. All 128 runs per version and oath reached the boss. On Pilgrim, the Patrol appeared in 47 fights and averaged 3.89 turns and 2.91 net HP lost per fight. On Final measure it appeared in 59 and averaged 4.29 turns and 5.27 net HP lost. The policy won all 106 Patrol fights. Human balance and reference pacing remain open.

| Oath, seeds 9500–9531 | Act clears, v39 → v40 | Mean turns per ordinary fight | Mean net HP lost per ordinary fight | Mean HP entering boss |
|---|---:|---:|---:|---:|
| Pilgrim | 120/128 → 119/128 | 3.31 → 3.36 | 2.66 → 2.59 | 58.51 → 58.70 |
| Final measure | 60/128 → 62/128 | 3.44 → 3.52 | 3.61 → 3.71 | 51.51 → 51.27 |

- The native seed 3 Guard Break showcase won on turn seven with 38 HP. It shows the two original shadow-casting rigs, Fen Ward, the 11 → 9 → 6 Undertow forecast, the unboosted and fully charged sweeps, and both fall animations. The 17.97-second capture at 1440×900 and 60 FPS kept the intent, hand and combat log visible during targeting. All 38 instant showcases passed. Patrol passed the 900×700, 1440×900, 1920×1080 and reduced-motion checks.
- The shipped executable's embedded game pack entered the Patrol from the seed 63 route and used Seambreak Solvent through the scene's button signals. The target lost 7 Block and its forecast fell from 11 to 6. Both saves matched the expected replays and reopened in the executable. An archived v39 fight also reopened. The executable's own recording showed the resumed 3D scene, and the ZIP contains the checked executable and both Godot notices.
- The campaign, combat, save, act screen, oath, neutral, class and 10,000-seed map suites passed.

## December 7, 2026 — Apothecary potions

- Campaign version 39 adds six potions, for nine total. All 260 rules checks passed, including 12 new checks for rejected targets, exact previews, charged guard interruption, Glaze, flat blast damage, Weak, Poison, Strength, Dexterity, belt limits and victory from a potion. The Wick Coil draw follows the potion effects. The targeted command records its enemy index, and untargeted commands retain their existing shape.
- Independent review restored 21 authentic v38 saves from `4d47340` exactly, including a potion triggering Wick Coil. All 1,664 older offer streams matched. In 512 paired v38 and v39 streams, the potion identities changed while drop occurrence, non-potion stock, reward cards, belt capacity and campaign RNG matched.
- The two matched cohorts ran 512 campaigns across all four characters. Every combat replay and terminal save matched exactly. Across both cohorts, Pilgrim clears dropped from 115/128 to 106/128. Final measure stayed at 29/128. The new potions were used 656 times. The policy considered potion rewards before skipping a card and recorded three belt replacements in the second cohort. Human balance and potion conservation remain open.

| Seeds and oath | Clears, v38 → v39 | Final boss arrivals, v38 → v39 |
|---|---:|---:|
| 9000–9015 · Pilgrim | 58 → 53 | 59 → 57 |
| 9000–9015 · Final measure | 14 → 13 | 25 → 26 |
| 9100–9115 · Pilgrim | 57 → 53 | 60 → 58 |
| 9100–9115 · Final measure | 15 → 16 | 27 → 26 |

| Potion | Reward claims / offers | Merchant purchases / offers | Uses / carried slots across fights |
|---|---:|---:|---:|
| Brassleaf Cordial | 71/71 | 37/93 | 108/108 |
| Cinder Salts | 74/74 | 47/113 | 112/133 |
| Glassroot Tonic | 85/85 | 37/85 | 122/126 |
| Hush Extract | 84/84 | 30/61 | 114/194 |
| Seambreak Solvent | 91/91 | 27/72 | 88/250 |
| Verdigris Oil | 71/71 | 41/71 | 112/112 |

- The Drowned Carillon showcase on seed 3 used all six bottles and won on turn four with 58 HP. Escape cancelled targeting and kept the potion. Seambreak Solvent stripped the remaining 5 Block and interrupted Double Toll. Cinder Salts then dealt its fixed 7 damage while the Carillon was Vulnerable. The native 1440×900, 60 FPS recording shows target selection, thrown flasks, animated attacks and defense, impact lighting and the Carillon's fall.
- Desktop input bought Hush Extract for 35 gold and applied 2 Weak only to Ash Mendicant at 900×700. The forecast changed from 7 to 5 damage. On a separate two-slot belt, discarding Seambreak Solvent freed the slot for Glassroot Tonic and kept the card reward pending. The merchant, active and partially claimed reward saves matched exact replays and reopened in the Windows package. The ZIP includes the executable and both Godot notices.
- All 37 instant native showcases passed. Apothecary also passed at 900×700, 1440×900 and 1920×1080, plus the timed and reduced-motion checks. The campaign, combat, save, act screen, oath, neutral, class and 10,000-seed map suites passed.

## December 7, 2026 — Guild relics

- Campaign version 38 adds six shared relics for a total of 12. All 248 combat checks passed, including 15 new checks for card move order, the draw cap, a fully absorbed hit, direct Block removal, Poison, a simultaneous wipe and Strength before dawn Omens. Elite wins, treasure claims, passage cache choices and merchant purchases placed the new relics in the campaign inventory.
- Independent verification restored 24 authentic v37 snapshots from `d533d92` exactly and matched all 1,600 archived offer streams. The stream sample included 512 v37 streams and 1,088 earlier streams. In 384 paired v37 and v38 offer streams with eligible relics in both pools, the non-relic offers, prices and RNG matched. The expanded pool can still provide a relic after the old pool would have run out.
- All 256 matched campaigns on seeds 8600–8615 used legal actions, reproduced every simulated combat and restored the terminal save exactly. Pilgrim clears rose from 55/64 to 57/64 and Final measure clears from 13/64 to 15/64. The adaptive shopper priced Retain, upgrades and held potions when comparing purchases. These samples used heuristic policies. Human balance remains open.

| Character | Pilgrim clears, v37 → v38 | Final measure clears, v37 → v38 |
|---|---:|---:|
| Bellkeeper | 15 → 14 | 3 → 3 |
| Glasswright | 11 → 13 | 1 → 1 |
| Mothbinder | 15 → 15 | 4 → 6 |
| Starreader | 14 → 15 | 5 → 5 |

| Relic | Merchant purchases / offers | Fights triggered / carried | Campaigns acquired |
|---|---:|---:|---:|
| Engraver’s Lens | 1/17 | 84/211 | 36 |
| Fracture Gauge | 5/23 | 104/261 | 44 |
| Night Glass | 7/18 | 172/209 | 45 |
| Rout Standard | 9/27 | 126/217 | 38 |
| Third Bell | 14/22 | 266/270 | 47 |
| Wick Coil | 5/20 | 46/149 | 27 |

- The native Kiln Choir fight on seed 3 activated all six relics once and won on turn three with 61 HP. The 11.70-second capture shows lit 3D models, target selection, ward and hit effects, and both enemy death animations at 1440×900 and 60 FPS. The relic panel kept all six names and spent states visible in the sampled capture frames. All 36 instant showcases and the 900×700 timed and reduced-motion Guild showcase passed.
- Desktop input bought Third Bell for 110 gold in Kilnward. The 900×700 fight resumed on turn two, gained 1 Strength on turn three and saved the spent relic. Both saves matched the expected replays and reopened in the final Windows executable. A v37 active Starreader run also reopened. The ZIP contains the verified executable and both Godot notices.
- The campaign, combat, save, live act screen, oath, neutral, character and 10,000-seed map suites passed. The matched campaign comparisons used the actual engine and visible-state policies. Reference pacing, human playtests, final content counts, production assets and audio remain open.

## December 7, 2026 — Astral Vigil Starreader cards

- Campaign version 37 adds six draftable Starreader cards, bringing the class pool from 28 to 34. All 61 Starreader checks and 11 independent edge checks passed. Far Seal resolved the last queued Omen and respected Rechart and saved targets. Vigil Mantle used two Block per Omen up to six bonus Block. Astral Vigil applied Dexterity per copy after the first natural Omen each turn.
- All 17 archived v36 saves from `2d96c5a` restored exactly, including the active Silken Rhythm and Spindle Charm continuation. All 512 v36-gated streams matched the archive. The 384 v37 streams from the other three classes matched in full. Starreader streams kept starter decks, neutral offers, non-card stock and RNG draw counts.
- Raising Far Seal from 5 to 6 Block, and from 8 to 9 upgraded, changed its draft rate from 2/26 to 8/26 on the original seeds. Pilgrim clears there were 42/48 in v36 and 47/48 in both v37 passes. Final measure clears were 9/48 in v36, 11/48 in the pilot and 10/48 with the tuning.
- On 192 fresh matched campaigns, all combats and terminal saves replayed exactly. Pilgrim clears rose from 43/48 to 45/48, and Final measure clears went from 9/48 to 11/48. All six new cards were drafted. Human balance remains open.

| Oath and seeds | Clears, v36 → v37 | Final boss arrivals, v36 → v37 | New cards drafted / bought |
|---|---:|---:|---:|
| Pilgrim 8200–8223 | 22 → 23 | 23 → 24 | 74 / 6 |
| Pilgrim 8300–8323 | 21 → 22 | 22 → 23 | 68 / 4 |
| Final measure 8200–8223 | 6 → 4 | 8 → 11 | 41 / 0 |
| Final measure 8300–8323 | 3 → 7 | 7 → 8 | 31 / 0 |

| New card | Drafts / reward offers | Purchases / merchant offers |
|---|---:|---:|
| Vigil Mantle | 37/113 | 0/4 |
| Parallax Edge | 41/105 | 5/11 |
| Pale Wick | 65/99 | 2/4 |
| Far Seal | 30/43 | 1/11 |
| Ecliptic Sweep | 26/54 | 0/9 |
| Astral Vigil | 15/17 | 2/8 |

- The native Campaign Carillon showcase on seed 6810 won on turn 5 with 61 HP. Vigil Mantle turned two queued Omens into 4 bonus Block. Far Seal gave 1 Energy immediately and left Parallax Edge queued. Parallax resolved at dawn and Astral Vigil supplied 4 Block. The 17.92-second recording shows the lit arena, Omen release, guard and defeated model at 1440×900 and 60 FPS. All 35 instant showcase replays passed.
- The Windows package drafted Far Seal and bought Astral Vigil for 90 gold. The compact Saltcoil fight added 6 Block, dealt 6 HP damage from the last Omen and kept one queued. The Kiln Sentries fight gained 6 Block from Shelter Star and 4 more from Astral Vigil at dawn. All four saves matched exact replays and reopened in the final executable. The ZIP contains that executable and both Godot notices.
- The combat, campaign, save, neutral, four character, oath and 10,000-seed map suites passed. The graphical act screen and reduced-motion showcase passed at 900×700. The Omen release and Block captions briefly overlapped in one dawn animation.

## December 7, 2026 — Silken Rhythm Mothbinder cards

- Campaign version 36 adds six draftable Mothbinder cards, bringing the class pool from 28 to 34. All 58 Mothbinder checks and 10 independent boundary checks passed. Spore Relay copied Poison from the chosen enemy without reducing its stacks and skipped defeated recipients. Each Silken Rhythm granted Block once per turn, after Spindle Charm. Tests covered conditional targeting, preview isolation, Dexterity, a charged guard break and exact active replay.
- All 17 archived v35 saves from `33d40e0` restored exactly, including an active Kiln Reserve continuation. All 512 v35-gated offer streams matched the archive. The 384 v36 streams from the other three characters matched in full. Mothbinder streams kept starter decks, neutral offers, non-card shop stock and RNG draw counts.
- Raising Gossamer Guard's base and upgraded Block by one changed its drafts from 5/92 to 24/93 on the original seeds. Final measure clears there moved from 10/48 in v35 to 9/48 in the pilot and 11/48 with the tuning. Pilgrim on those seeds moved from 42/48 to 41/48 in both v36 versions.
- The final holdout used 192 matched runs and all combat and terminal saves replayed exactly. Pilgrim clears rose from 44/48 to 45/48. Final measure clears fell from 13/48 to 6/48. The two seed samples showed different results at the highest oath. Human balance remains open.

| Oath and seeds | Clears, v35 → v36 | Final boss arrivals, v35 → v36 | New cards drafted / bought |
|---|---:|---:|---:|
| Pilgrim 7600–7623 | 23 → 24 | 23 → 24 | 55 / 4 |
| Pilgrim 7700–7723 | 21 → 21 | 22 → 23 | 44 / 9 |
| Final measure 7600–7623 | 5 → 3 | 9 → 7 | 30 / 1 |
| Final measure 7700–7723 | 8 → 3 | 12 → 8 | 31 / 1 |

| New card | Drafts / reward offers | Purchases / merchant offers |
|---|---:|---:|
| Darning Lunge | 19/106 | 0/11 |
| Gossamer Guard | 26/83 | 1/6 |
| Spore Relay | 28/32 | 5/8 |
| Soft Landing | 68/109 | 9/12 |
| Widowcut | 10/47 | 0/12 |
| Silken Rhythm | 9/11 | 0/7 |

- The native Kiln Choir showcase on seed 79 won on turn 2 with 60 HP. Spore Relay copied 2 Poison to the Ash Mendicant and kept the Vent Canticle's 2 Poison. Tack Stitch, Spore Relay and Darning Lunge activated the planned sequence. Rhythm gave 3 Block once after multiple Follows on turn one and gave 3 again on turn two. Inspected footage shows the native arena, targeting, combat effects and both defeated models. The recording runs for 11.65 seconds at 1440×900 and 60 FPS. All 34 instant showcases passed.
- The Windows build drafted Spore Relay, bought Silken Rhythm for 90 gold and loaded both fights. The compact Rookery fight ended the Relay action with both enemies at 2 Poison. Hollow Procession went from 12 to 15 Block after Night Dust triggered Spindle Charm and Silken Rhythm. The four states matched their exact replay fixtures. The ZIP contains the tested executable and both Godot notices.
- The combat, campaign, save, neutral, four character, oath and 10,000-seed map suites passed. The graphical act screen and reduced-motion showcase passed at 900×700.

## December 7, 2026 — Kiln Reserve Glasswright cards

- Campaign version 35 adds six cards, bringing the Glasswright pool from 28 to 34 draftable cards. All 63 Glasswright checks and 20 independent edge checks passed. Heat Sink kept its banked Heat. Waterline spent up to 3 Heat, drew at the 2-Heat threshold after granting Block and handled an empty draw. Kiln Reserve stacked and respected the Heat cap, opening damage and draw order.
- All 17 archived v34 saves from `416a25f` restored exactly, including Ash Ledger and Tempered Bearing continuations. All 512 live v34 offer streams matched their archived equivalents. In paired v35 streams the starter decks, neutral slots, draw counts and non-card shop stock matched. All 384 streams from the other three classes matched in full.
- In the pilot, Prism Quake was drafted in all 59 appearances. Tuning reduced its untempered area damage and raised the base Block on Heat Sink and Waterline. The final holdout used 192 matched runs at 7000–7023 and 7100–7123. Every combat replayed and every terminal state restored exactly. The policy took Prism Quake in all 41 holdout offers. It recorded fewer clears on Pilgrim and Final measure, and human balance remains open.

| Oath and seeds | Clears, v34 → v35 | Final boss arrivals, v34 → v35 | New cards drafted / bought |
|---|---:|---:|---:|
| Pilgrim 7000–7023 | 22 → 20 | 23 → 21 | 49 / 4 |
| Pilgrim 7100–7123 | 23 → 20 | 24 → 20 | 52 / 2 |
| Final measure 7000–7023 | 5 → 5 | 7 → 6 | 35 / 0 |
| Final measure 7100–7123 | 8 → 1 | 10 → 3 | 30 / 0 |

| New card | Drafts / reward offers | Purchases / merchant offers |
|---|---:|---:|
| Heat Sink | 23/85 | 0/9 |
| Waterline | 16/56 | 1/11 |
| Kiln Reserve | 27/30 | 3/9 |
| Running Bead | 16/78 | 0/7 |
| Bellows Pin | 43/63 | 1/6 |
| Prism Quake | 41/41 | 1/2 |

- A recheck at the pilot seeds, 6800–6823 and 6900–6923, compared the final tuning to both the pilot and v34. Pilgrim clears were 39/48 on both v34 and final v35, with 37/48 in the initial v35 pilot. Final measure clears were 7/48 on v34 and the pilot and 8/48 on final v35. The holdout decline and the original-seed recheck differed, and the policy still favored Prism Quake. This warrants further balance testing.
- The native 3D Carillon demo on seed 3 won on turn 7 with 34 HP. Heat Sink gave 9 Block and kept 3 Heat. Waterline converted that Heat into 6 additional Block and drew one card. Kiln Reserve restored Heat before the next two draws, and a later Temper spent 2 regenerated Heat. The 20.2-second recording shows the lit arena, defense and damage feedback, and the defeated Carillon at 1440×900 and 60 FPS. All 33 instant combat showcases passed.
- The Windows build drafted Heat Sink, entered the Sexton fight and gained 8 Block while holding 2 Heat. The merchant charged 65 gold for Waterline. A resumed 900×700 Hollow Crown fight spent 3 Heat to gain 11 Block and draw a card. The resulting saves replayed exactly. A cold resume showed a black stage briefly before the arena rendered. The ZIP contains the tested executable and both Godot notices.
- Combat, campaign, saves, neutral cards, all four characters, the oath ladder, and 10,000 act maps passed. The graphical act screen suite and reduced-motion Kiln Reserve showcase passed at 900×700.

## December 7, 2026 — Cinderwork Bellkeeper cards

- Campaign version 34 added six draftable Bellkeeper cards, bringing the class pool from 26 to 32. All 63 Bellkeeper checks and 11 independent edge checks passed. Bellows Ram paid back Energy on exact ordinary or charged guard breaks. Ash Ledger kept the exhausted Basic's UID and upgrade and moved it before the draw could reshuffle. Tempered Bearing fired once per copy per turn after the played card moved to Exhaust. Cinder Maul counted earlier Exhausts and used its freshly gained Block for damage.
- All 17 archived v33 saves from `efa0a53` restored exactly, including an active Last Light play at empty draw. Across 512 paired offer streams, all 384 streams from the other classes matched. In 128 Bellkeeper streams, the neutral slots, draw counts, shop non-card stock and starter decks matched. Bellkeeper class offers changed in 126 normal reward samples and all 128 elite and merchant samples.
- The visible-state campaign policy completed 192 Bellkeeper runs on 6400–6423 and 6500–6523. All combat actions replayed and every final state restored exactly. Pilgrim clears were 45/48 in both versions. Final measure clears rose from 7/48 to 12/48. The two versions each reached the final boss 14 times on Final measure. These are results for one policy and two seed cohorts. Human balance remains open.

| Oath and seeds | Clears, v33 → v34 | Final boss arrivals, v33 → v34 | New cards drafted / bought |
|---|---:|---:|---:|
| Pilgrim 6400–6423 | 21 → 22 | 22 → 24 | 80 / 8 |
| Pilgrim 6500–6523 | 24 → 23 | 24 → 23 | 71 / 9 |
| Final measure 6400–6423 | 2 → 5 | 4 → 6 | 51 / 0 |
| Final measure 6500–6523 | 5 → 7 | 10 → 8 | 38 / 2 |

| New card | Drafts / reward offers | Purchases / merchant offers |
|---|---:|---:|
| Breach Plate | 21/70 | 0/9 |
| Bellows Ram | 32/73 | 0/5 |
| Ash Ledger | 45/81 | 4/11 |
| Tempered Bearing | 44/47 | 4/12 |
| Cinder Maul | 59/65 | 4/9 |
| Spare Casting | 39/60 | 7/11 |

- The native 3D Carillon demo on seed 642 won on turn 6 with 37 HP. Breach Plate and Bellows Ram removed all 14 Block and interrupted Double Toll. The Energy refund and draw followed the hit. Cinder Maul forecast 11 damage with two Exhausts and 10 without them. The recording shows the lit arena, guard reactions, hit effects, and the defeated Carillon at 1440×900 and 60 FPS. The graphical 900×700 reduced-motion run passed, along with all 32 instant combat showcases.
- In the Windows export, Ash Ledger was drafted from a Tideworks reward. The build reopened the Rookery fight at 900×700, exhausted the discarded Close Shutters, increased Block from 6 to 11 and drew one card. A second Windows save bought Spare Casting for 45 gold in Kilnward. Both saves and the intermediate route state replayed exactly. The ZIP contains the tested executable and both Godot notices.
- The combat, campaign, save, neutral, four character, oath, 10,000-seed map and 900×700 graphical act screen suites passed.

## December 7, 2026 — Last Light neutral cards

- Version 33 completes the thirty-card neutral pool. All 102 neutral card checks passed. Last Light dealt 7 damage with one card left in draw and 13 with an empty pile. Its Retain preserved the card UID and forecasts matched resolution. Packframe checked the pile before drawing or reshuffling, reached its six-point cap, and applied Dexterity once. The new active combat replay restored exactly.
- Seventeen authentic v32 snapshots from `eaca597` restored exactly. The captures cover active combat, elite rewards, stocked merchants and completed campaigns for all four characters. An additional Bellkeeper save retained a Reprise Strike action that returned Tear the Clapper with UID 12. Across 512 paired offer streams, class choices, prices, normal rewards, slot counts and RNG matched. Last Light cards appeared in 120 elite slots and 104 merchant slots in the offer probe.
- The campaign matrix used the same visible-state policies at Pilgrim and Final measure for seeds 6000–6015 and 6100–6115. All 512 campaigns completed with exact combat replays and final snapshot restores. Each row below contains 32 runs per version. Pilgrim clears moved from 116/128 to 113/128, and Final measure clears from 27/128 to 23/128. The changed third slot can alter drafting, shopping and eventually routes. The comparison measures the result with this policy and sample.

| Character and oath | Clears, v32 → v33 | Final-boss arrivals, v32 → v33 | New cards drafted / bought |
|---|---:|---:|---:|
| Bellkeeper, Pilgrim | 29 → 31 | 30 → 31 | 5 / 8 |
| Bellkeeper, Final measure | 3 → 2 | 7 → 7 | 1 / 2 |
| Glasswright, Pilgrim | 29 → 28 | 29 → 29 | 3 / 4 |
| Glasswright, Final measure | 6 → 6 | 9 → 9 | 1 / 0 |
| Mothbinder, Pilgrim | 27 → 26 | 27 → 27 | 0 / 4 |
| Mothbinder, Final measure | 11 → 9 | 16 → 15 | 0 / 0 |
| Starreader, Pilgrim | 31 → 28 | 31 → 28 | 2 / 6 |
| Starreader, Final measure | 7 → 6 | 12 → 12 | 0 / 0 |

All six new cards were acquired, with 12 elite drafts and 24 purchases. Packframe was drafted on five of eight offers and bought on seven of eleven. Last Light was drafted on two of seven offers and bought on one of four. Fallow Ward was bought in all eleven merchant appearances, while the policy drafted Rivet Burst on three of nine offers and passed on it in all thirteen merchant appearances. The table below records the earlier cards retested. Human balance remains open.

| Existing neutral card | Elite drafts / offers, v32 → v33 | Merchant buys / offers, v32 → v33 |
|---|---:|---:|
| Sparksplitter | 8/8 → 10/10 | 6/13 → 4/18 |
| Fuse Coil | 4/7 → 1/1 | 5/12 → 4/13 |
| Stormmark | 0/15 → 0/9 | 0/14 → 0/17 |
| Courier's Fold | 2/12 → 0/2 | 0/8 → 0/8 |
| Reprise Strike | 4/5 → 4/6 | 9/20 → 5/17 |
| Nightwatch Standard | 4/12 → 6/12 | 0/25 → 0/9 |

- The native Carillon showcase on seed 134 won on turn 6 with 61 HP. Packframe gained 9 Block with eight cards in draw, before drawing one. After Hanging Weight broke the guard, Spark Vial emptied the draw pile and changed Last Light's live forecast from 8 to 14 HP damage. The hit and combat log matched. Inspected frames show the lit arena, guard break, target highlight, impact and defeated model. The recording is 19.6 seconds at 1440×900 and 60 FPS. The 900×700 reduced-motion run and all 31 instant showcases passed.
- The standalone Windows executable ran both isolated QA saves. The elite reward added Last Light to the deck, and the next Kiln Sentries fight accepted it against the Cinder Porter for 7 HP damage. The merchant removed Packframe from stock, added it to the deck and charged 45 gold. Both resulting saves and the intermediate route state restored exactly. The first combat briefly showed a black stage while the native arena loaded. The packaged ZIP contains the verified executable and both Godot notices.
- The combat, run save, four character, campaign, oath and 10,000-seed act map suites passed. The graphical act screen suite passed at 900×700. Independent review passed fourteen extra boundary checks covering draw-pile bonus limits, targeted action rejection, malformed content and play order across a reshuffle.

## December 6, 2026 — Second Watch neutral cards

- Version 32 adds six neutral cards in the shared elite and merchant slots. Tests covered the newest matching discard, an upgraded card returning with its original UID, an empty eligible discard and a full hand. Nightwatch Standard's base and upgraded triggers passed, including the cap, Dexterity and exact campaign replays. Camp Beacon kept its recorded behavior.
- Seventeen authentic v31 snapshots from `6890497` restored exactly. The four characters each had active combat, pending elite reward, stocked merchant and completed campaign captures. An additional Bellkeeper capture repeated a Sparksplitter action that spent 2 extra Energy for +8 damage. Across 512 paired offer streams, the two class choices, prices, normal rewards, slot counts and RNG matched. Second Watch appeared in 144 elite and 104 merchant slots.
- The first 512 campaigns saw picks for three of six new cards. The final tuning raised Inkknife and Reprise Strike's damage and Briar Screen and Shelter Roll's Block. The `test_act_run.gd -- --second-watch-matrix` comparison used fresh seeds 5800–5815 and 5900–5915, the same visible-state policy and 512 complete campaigns. Every fight replayed and every campaign journal restored. The headless matrix took 105.9 seconds. Each row counts 32 campaigns per version.

| Character and oath | Clears, v31 → v32 | Final-boss arrivals, v31 → v32 | New cards drafted / bought |
|---|---:|---:|---:|
| Bellkeeper · Pilgrim | 31 → 30 | 31 → 31 | 4 / 8 |
| Glasswright · Pilgrim | 28 → 30 | 31 → 30 | 2 / 14 |
| Mothbinder · Pilgrim | 28 → 28 | 29 → 29 | 1 / 8 |
| Starreader · Pilgrim | 30 → 28 | 31 → 31 | 1 / 5 |
| Bellkeeper · Final measure | 4 → 4 | 7 → 7 | 1 / 0 |
| Glasswright · Final measure | 4 → 5 | 8 → 8 | 1 / 0 |
| Mothbinder · Final measure | 10 → 9 | 14 → 14 | 0 / 0 |
| Starreader · Final measure | 7 → 6 | 14 → 13 | 1 / 0 |

- Every new card was acquired at least once across the fresh cohorts. The policy drafted 11 new cards and bought 35. Reprise Strike was drafted 6 of 11 times and bought 9 of 11 times. Inkknife was bought 15 of 21 times. Total neutral drafts rose from 64 to 71 and buys from 109 to 114. Class drafts fell from 2,089 to 2,074, and class buys rose from 83 to 91. Pilgrim and Final measure each recorded one fewer victory.

| Existing neutral card | Elite drafts / offers, v31 → v32 | Merchant buys / offers, v31 → v32 |
|---|---:|---:|
| Sparksplitter | 4 / 4 → 0 / 0 | 8 / 35 → 6 / 21 |
| Fuse Coil | 0 / 0 → 3 / 5 | 13 / 24 → 13 / 21 |
| Stormmark | 0 / 11 → 0 / 0 | 0 / 27 → 0 / 9 |
| Courier's Fold | 4 / 12 → 0 / 2 | 0 / 14 → 0 / 26 |

- The tracked counts show differences in exposure as well as selection. Stormmark and Courier's Fold remain candidates for human draft testing. Nightwatch Standard was drafted twice in four elite offers and went unsold in seventeen shop offers.
- In isolated Windows saves, the seed-86 Bellkeeper drafted Shelter Roll, then gained 7 Block, drew two cards and Exhausted it in the next Rookery fight. The seed-5401 Bellkeeper bought Reprise Strike for 65 gold and had 82 left. Both exported-game autosaves restored exactly. The cold Rookery showed its combat panels briefly before the arena rendered.
- The 1440×900 recording `dist/Bellwrought-Second-Watch.mp4` shows Hookline return Inkknife for a second hit and Reprise Strike return Hookline. Nightwatch grants 2 Block before the turn-two draw, with Shelter Roll in Exhaust. The Carillon falls on turn six at 47 Bellkeeper HP. The 900×700 reduced-motion replay reached the same result. The verified Windows ZIP includes the executable and both Godot notices.
- Passed 86 neutral, 233 combat, 22 save, 43 Bellkeeper, 44 Glasswright, 41 Mothbinder, 44 Starreader, 116 campaign and 161 oath checks, the native route tests, all 30 scripted showcases and 10,000 map checks. Production art and audio remain open.

## December 6, 2026 — Stormbreak neutral cards

- Version 31 adds six neutral cards in the existing elite and merchant slots. Tests covered Sparksplitter at zero, one and two extra Energy, with excess Energy left available. The upgraded burst forecast 20 damage after 4 enemy Block against each Vulnerable target. Both hits matched the forecast and the save replayed exactly. The new group effects also covered Weak, defeated enemies, separate hits and chosen-target damage after a group attack.
- Seventeen authentic version-30 snapshots from `ad7fa21` restored exactly. They covered all four characters, upgraded Coal Mark, Passage Wedge and an active Camp Beacon whose next turn granted 4 Block. In 512 matched offer streams, starters, normal rewards, the first two class slots, prices, total slot counts and RNG matched. New cards reached 216 elite and 176 merchant third slots.
- The `test_act_run.gd -- --stormbreak-matrix` comparison used the same visible-state policy for 512 campaigns on seeds 5400–5415 and 5500–5515. Each row counts 32 campaigns per version. Every campaign finished and restored its journal and state exactly. The headless matrix took 110.5 seconds on the test machine.

| Character and oath | Clears, v30 → v31 | Final-boss arrivals, v30 → v31 | New cards drafted / bought |
|---|---:|---:|---:|
| Bellkeeper · Pilgrim | 30 → 28 | 31 → 31 | 6 / 10 |
| Glasswright · Pilgrim | 28 → 28 | 29 → 29 | 3 / 11 |
| Mothbinder · Pilgrim | 27 → 30 | 29 → 30 | 3 / 11 |
| Starreader · Pilgrim | 30 → 30 | 31 → 31 | 2 / 9 |
| Bellkeeper · Final measure | 3 → 3 | 5 → 4 | 3 / 0 |
| Glasswright · Final measure | 6 → 4 | 13 → 13 | 4 / 1 |
| Mothbinder · Final measure | 14 → 12 | 17 → 16 | 4 / 2 |
| Starreader · Final measure | 8 → 8 | 14 → 14 | 4 / 0 |

- Across the two oaths, the policy took 29 new elite cards and bought 44. Total neutral drafts went from 52 to 54 and neutral purchases from 71 to 79. Class drafts went from 2,114 to 2,110 and class card buys from 75 to 83. Sparksplitter was drafted on 9 of 10 offers, and Fuse Coil was bought on 20 of 33 merchant offers. Stormmark was unpicked across 4 elite and 25 shop offers. The highest oath recorded four fewer clears, with the reduction concentrated in Glasswright and Mothbinder. Human draft preferences, group-fight pacing and highest-oath balance remain open.
- The packaged seed-86 Bellkeeper drafted Forked Gust after an elite, then clicked the Gutter Chime in the 3D Rookery. The selected enemy lost 9 HP, and the other lost 4. Another isolated save bought Cloudbrace for 45 gold and upgraded it at the Belfry rest site. Both exported-game autosaves restored exactly. The cold Rookery instance briefly showed its combat panels before the arena's first rendered frame.
- The 1440×900 recording `dist/Bellwrought-Stormbreak.mp4` shows both Kiln Choir members become Vulnerable and Weak, then take two Splinter Arc hits each. Sparksplitter turns 2 extra Energy into 8 more base damage per enemy. The Bellkeeper wins on turn one with 64 HP, and both defeat poses finish in the scene. The 900×700 reduced-motion replay reached the same result. The Windows ZIP contains the verified executable and both Godot notices.
- Passed 72 neutral, 233 combat, 22 save, 43 Bellkeeper, 44 Glasswright, 41 Mothbinder, 44 Starreader, 116 campaign and 161 oath checks, the native route regressions, all 29 showcases and 10,000 map checks. Production art and audio remain open.

## December 6, 2026 — Lamplight neutral cards

- Version 30 expands the neutral pool from six to twelve cards in the same elite and merchant slots. Camp Beacon grants Block after start-of-turn Poison and Scorch, before the draw or Omens. Tested its flat fallback, the capped bonus from cards that survived Retain, separate stacked grants with Dexterity, a lethal Scorch tick and exact active save restoration. Crossing Toll counted a Passage Wedge in Exhaust before dealing damage. Coal Mark+ dealt nine on hit and applied a three-point Scorch tick.
- Sixteen authentic v29 saves from `38e6fa8` restored exactly. The four characters each had active combat, pending elite reward, stocked merchant and completed campaign captures. The active continuations included original neutral cards. Across 512 paired offer streams, normal rewards, the first two elite and merchant picks, class card prices and RNG agreed. New cards appeared in 256 elite slots and 256 merchant slots.
- Compared 512 three-act campaigns on seeds 5200–5215 and 5300–5315 at Pilgrim and Final measure with the same visible-state policy. All fights replayed exactly. All campaigns ended legally and restored the same state and journal. The headless matrix took 97.5 seconds on the test PC. Each row counts 32 campaigns per version.

| Character and oath | Clears, v29 → v30 | Final-boss arrivals, v29 → v30 | New cards drafted / bought |
|---|---:|---:|---:|
| Bellkeeper · Pilgrim | 32 → 31 | 32 → 31 | 6 / 13 |
| Glasswright · Pilgrim | 26 → 28 | 28 → 28 | 3 / 7 |
| Mothbinder · Pilgrim | 28 → 28 | 29 → 29 | 1 / 6 |
| Starreader · Pilgrim | 30 → 30 | 32 → 32 | 4 / 5 |
| Bellkeeper · Final measure | 2 → 2 | 9 → 9 | 3 / 0 |
| Glasswright · Final measure | 4 → 5 | 8 → 8 | 2 / 1 |
| Mothbinder · Final measure | 10 → 12 | 16 → 16 | 2 / 1 |
| Starreader · Final measure | 8 → 9 | 15 → 15 | 2 / 0 |

- Neutral drafts across both versions fell from 68 to 55, and neutral buys from 124 to 104. The v30 policy took 23 Lamplight cards from elites and bought 33. Coal Mark led the new elite picks with 11 of 19 offers. Camp Beacon was drafted 6 of 16 times and bought 3 of 33 times. Courier's Fold went unpicked in 14 elite offers and 36 merchant offers. Human preferences and the value of retaining a defensive card for a later turn remain open. Reproduce the comparison with `test_act_run.gd -- --lamplight-matrix`.
- In the packaged Windows preview, the seed-53 Bellkeeper drafted Anchor Pin, held it through turn one of Kiln Choir, then clicked the Vent Canticle model for the forecast 8 damage. Another isolated copy bought Passage Wedge for 45 gold and upgraded it at the following rest site. Both saved states replayed exactly. The cold Kiln Choir instance briefly showed a blank arena before its first rendered frame.
- In `dist/Bellwrought-Lamplight.mp4`, Camp Beacon and two held cards give six Block before the draw on turn two. The turn-opening pulse, attacks, guard break and Carillon defeat resolved in the native 3D arena. The 1440×900, 60 FPS recording ends on turn five with 64 Bellkeeper HP. The 900×700 reduced-motion replay reached the same result. The Windows ZIP includes the boot-tested executable and both Godot notices.
- Passed 57 neutral card, 233 combat, 22 save, 43 Bellkeeper, 44 Glasswright, 41 Mothbinder, 44 Starreader, 116 campaign and 161 oath checks, the native route checks, all 28 scripted showcases and 10,000 map checks. Production art and audio remain open.

## December 6, 2026 — Wayfarer neutral cards

- Version 29 adds six cards that all four characters can use. The third elite reward and merchant card slots are neutral. An independent comparison of 512 paired offer streams verified identical normal rewards, first two elite and merchant slots, class prices and RNG state. Sixteen authentic v28 snapshots from `cb69780` restored exactly, covering active combat, pending elite rewards, stocked merchants and campaign victories for every character. Next commands agreed for captures including Quench, Follow and Unseal. Ownership checks also covered foreign class cards and combat-only cards.
- In an initial 512-campaign comparison, the adaptive policy never chose Waypost Lantern or Bulwark Lash. Waypost Lantern's base Block increased from 4 to 6. Bulwark Lash's base damage increased from 5 to 8. The revised cards were both drafted and bought on two fresh cohorts, seeds 5000–5015 and 5100–5115. The final `test_act_run.gd -- --wayfarer-matrix` comparison completed in 105.2 seconds. All 512 campaigns and their combats replayed exactly and all terminal snapshots restored. Each row counts 32 campaigns per version.

| Character and oath | Clears, v28 → v29 | Final-boss arrivals, v28 → v29 | Neutral drafts / offers | Neutral buys / offers |
|---|---:|---:|---:|---:|
| Bellkeeper · Pilgrim | 31 → 30 | 32 → 31 | 17 / 30 | 27 / 60 |
| Glasswright · Pilgrim | 26 → 26 | 30 → 31 | 7 / 9 | 26 / 60 |
| Mothbinder · Pilgrim | 29 → 28 | 29 → 29 | 8 / 13 | 23 / 57 |
| Starreader · Pilgrim | 31 → 31 | 31 → 31 | 9 / 13 | 27 / 63 |
| Bellkeeper · Final measure | 6 → 6 | 9 → 9 | 6 / 12 | 2 / 30 |
| Glasswright · Final measure | 5 → 4 | 11 → 12 | 1 / 4 | 4 / 30 |
| Mothbinder · Final measure | 12 → 9 | 14 → 12 | 4 / 10 | 3 / 38 |
| Starreader · Final measure | 4 → 2 | 13 → 12 | 4 / 7 | 2 / 40 |

- All six cards were drafted and five sold under the fixed visible-state policy. Waypost Lantern was drafted 9 of 16 times and bought 2 of 53 times. Bulwark Lash was drafted 4 of 7 times and bought 23 of 70 times. Trail Rations was drafted 2 of 23 times and went unsold in 70 offers. Signal Fire was drafted on all 17 elite offers. The expanded pools recorded two fewer Pilgrim clears and six fewer Final measure clears. Human draft preferences and the highest-oath balance remain open.
- In the packaged Windows build, the seed-53 Bellkeeper drafted Ridge Line from an elite and played it in the next Kiln Choir fight. Both enemies lost 5 HP and one card was drawn. In a separate isolated copy, the merchant sold Bulwark Lash for 65 gold and the next rest site upgraded it. Both autosaves restored, including the Ridge Line combat command and Bulwark Lash+. One cold battle briefly showed a blank arena before its models rendered.
- In `dist/Bellwrought-Wayfarer.mp4`, Waypost Lantern and Hook and Brace build 10 Block. Bulwark Lash forecasts and deals 13 damage with that guard, compared with 8 at zero Block. Signal Fire shows target selection and Vulnerable. The Carillon fell on turn six with 39 Bellkeeper HP. The replay also passed with reduced motion. The Windows ZIP includes the boot-tested executable and both Godot notices.
- Passed 42 neutral card, 233 combat, 22 save, 43 Bellkeeper, 44 Glasswright, 41 Mothbinder, 44 Starreader, 116 campaign and 161 oath checks, the native route regression, all 27 scripted showcases and 10,000 map checks. Production art and audio remain open.

## December 6, 2026 — Glasswright Crucible

- Campaign version 28 adds six Glasswright cards, bringing each playable character to thirty card definitions. Glasswright rewards and merchants have twenty-eight eligible cards. Quench Basin gained base Block when cold, spent both Heat when starting at two, and left three Heat after converting three from the cap of six. The upgrade spent four. Dexterity applied separately to each Block effect. The checks also covered banked Heat, full-cost Temper and Sun Furnace's enemy-turn Scorch tick.
- Two development comparisons found fewer clears with the first versions of the six cards. Tuning lowered Sun Furnace's cost, strengthened the common Heat enablers and made Prism Edge and Throughdraft more rewarding to Temper. The final v27 and v28 comparison used 192 complete campaigns at two oaths on fresh matched seeds with the same visible-state policy. All campaigns and combat replays restored exactly. The headless matrix and trial took 40.2 seconds on the test PC. Each table cell counts twenty-four campaigns per version.

| Oath and seeds | Campaign clears, v27 → v28 | Final-boss arrivals, v27 → v28 |
|---|---:|---:|
| Pilgrim, 4600–4623 | 17 → 22 | 20 → 23 |
| Pilgrim, 4700–4723 | 17 → 19 | 20 → 22 |
| Final measure, 4600–4623 | 3 → 3 | 5 → 8 |
| Final measure, 4700–4723 | 5 → 2 | 9 → 8 |

- The policy selected Flue Draft on 78 of 124 offers, Cinder Etch on 64 of 116, Quench Basin on 34 of 88, Prism Edge on 47 of 60, Throughdraft on 38 of 59, and Sun Furnace on 20 of 30. Pilgrim cleared seven more campaigns across the two cohorts. Final measure cleared three fewer despite two more final-boss arrivals. Human draft preferences and highest-oath balance remain open.
- On Final measure, seed 3301 cleared the Underworks on turn five with 10 HP. Its deck included Flue Draft, Cinder Etch and Prism Edge. The active trial and completed result restored exactly. The older seed 400 trial remains pinned to its v27 reward pool and cleared on Pilgrim with 53 HP. Reproduce the new campaign cohorts and trial with `test_act_run.gd -- --crucible-matrix`.
- Four Glasswright v27 snapshots created from `d69d19e` restored exactly, including an active Kilnward fight at 2 Heat, a pending Mute Belfry reward, a stocked merchant and a completed campaign. The active save repeated its next Temper exactly. Ten control snapshots for the other characters restored, and their runs reproduced with only the version changed. Sampled new cards reached 32 of 64 rewards and 36 of 64 merchants with the same RNG consumption.
- In `dist/Bellwrought-Crucible.mp4`, the Glasswright spends its starting 2 Heat to reach 10 Block, banks 2 Heat for the next turn, then uses Throughdraft to pay its full Temper cost. The 1440×900, 60 FPS recording ends with the Carillon falling in the native arena on turn six at 44 HP. Throughdraft and its upgrade fit their effect and keyword text in the 900×700 and 1440×900 layouts.
- The isolated Windows preview offered Quench Basin on seed 45. The draft brought the deck to eleven cards, and relaunch preserved the choice. In the next 3D Rookery fight, the drafted card spent 2 Heat and 1 Energy for 10 Block. The ZIP contains the boot-tested executable and both Godot notices. Passed 233 combat, 22 save, 43 Bellkeeper, 44 Glasswright, 41 Mothbinder, 44 Starreader, 95 campaign, and 161 oath checks, the earlier Glasswright campaign probes, the native campaign screen checks, all twenty-six scripted showcases, and 10,000 map checks. Production art and audio remain open.

## December 6, 2026 — Starreader Skyturn

- Version 27 adds eight Starreader cards for thirty unique definitions and twenty-eight eligible rewards. Rechart moved the newest of three Omens to the front without changing targets or the other two positions. An empty or one-entry queue left Rechart's base Block available. Overtake Dawn Unsealed Vulnerable before its hit, producing the forecast 18 damage. Falling Arc still granted its scheduled Block after the selected enemy fell. These actions and their saved combat state replayed exactly.
- Compared 192 three-act campaigns at Pilgrim and Final measure using the same adaptive policy on matched seeds. Each cell below counts 24 campaigns per version. All runs ended legally and restored exactly. Across the 96 v27 campaigns, every new card was drafted at least once. The policy chose Borrowed Noon on 41 of 48 offers and Rechart on 3 of 45. These counts describe the policy's choices. Human draft preferences and highest-oath balance remain open.

| Oath and seeds | Campaign clears, v26 → v27 | Final-boss arrivals, v26 → v27 |
|---|---:|---:|
| Pilgrim, 4000–4023 | 20 → 20 | 21 → 21 |
| Pilgrim, 4100–4123 | 18 → 21 | 22 → 22 |
| Final measure, 4000–4023 | 2 → 6 | 5 → 7 |
| Final measure, 4100–4123 | 1 → 2 | 5 → 8 |

- On Final measure, seed 2800 cleared the Underworks on turn six with 12 HP. The deck included Rechart and two Surveyor's Cut. Its active and completed trials restored exactly. Reproduce the comparison and trial with `test_act_run.gd -- --skyturn-matrix`.
- Four archived Starreader snapshots from `3641b52` matched active combat, pending reward, stocked merchant, and completed campaign. The active Hollow Crown save reproduced Siphon draining 1 Energy and then released its original Block and damage Omens in order. Nine control runs for the other characters matched when only the campaign version changed. The prior definitions and starter deck matched. In sampled v27 rooms, the additions reached 46 of 64 rewards and 43 of 64 merchants while preserving RNG consumption.
- The standalone Windows preview offered Rechart after the first fight on seed 53. Drafting it brought the deck to eleven cards. Relaunch preserved the choice and its card text. At 900×700 the base and upgraded card faces fit, the Omen queue and both potion controls stayed reachable, and the arena kept its dimensions through reorder and release.
- In `dist/Bellwrought-Skyturn.mp4`, the Starreader schedules a draw and 2 Energy against the Hollow Crown, moves the Energy first, and uses Counterglow to release it immediately. The Siphon forecast changes from 4 to 2 Energy and the next turn agrees. The native 1440×900 fight ends on turn eight at 32 HP. Passed 95 campaign checks, 44 Starreader checks, all 25 scripted showcases, the compact route check, the combat, save, other character and oath suites, and 10,000 map checks. Production art and audio remain open.

## December 6, 2026 — Mothbinder Sporeweave

- Version 26 adds twelve Mothbinder cards, bringing the pool to thirty unique definitions and twenty-eight eligible rewards. The starter keeps its ten cards. Earlier versions retain their original card pools. Briar Piercer uses the selected enemy's current Poison as a capped damage bonus, then resolves a normal hit. A separate 900×700 target check covered an unpoisoned enemy alongside a poisoned enemy, Weak, Block, and an invalid target. The forecast and the resolved hit agreed, and Poison tick and decay kept their normal timing.
- In the first 192-run comparison, the expanded pool produced fewer clears at both oaths. The draft policy chose the two-Energy version of Fan Lash whenever it appeared. Tuning made Fan Lash a one-Energy group attack with less damage, increased several cheaper enablers' standalone values, and reduced Foil Wings' Block. The two fresh cohorts below compare the tuned pool against v25 on matched seeds using the same policy. Each cell counts 24 campaigns per version. Every run ended legally and recovered exactly.

| Oath and seeds | Campaign clears, v25 → v26 | Final-boss arrivals, v25 → v26 |
|---|---:|---:|
| Pilgrim, 3800–3823 | 21 → 22 | 22 → 24 |
| Pilgrim, 3900–3923 | 24 → 24 | 24 → 24 |
| Final measure, 3800–3823 | 8 → 7 | 15 → 12 |
| Final measure, 3900–3923 | 6 → 4 | 11 → 10 |

- Across the 96 v26 runs in those cohorts, the policy made 393 new-card reward picks and picked every addition at least once. It took Briar Piercer on 28 of 57 offers, Sporefall on 38 of 51, and Fan Lash on 43 of 51. It still took Last Cocoon on all 30 offers. Final measure clears fell by three across 48 matched runs, leaving high-oath balance and human draft preferences open. Seed 3200 won the Underworks on Final measure at 29 HP on turn ten with five new cards in the deck, including Briar Piercer. The active and completed saves restored exactly. Reproduce the comparison and trial with `test_act_run.gd -- --sporeweave-matrix`.
- Four archived v25 Mothbinder snapshots from `7234f0b` reproduced the active fight, pending card reward, merchant stock, and completed campaign. The active save replayed its next Follow command. The pending reward and merchant retained their next accepted choices. Nine archived control runs for the other characters matched when the campaign version alone changed. The original card definitions, starter decks and reward RNG stream matched.
- In the standalone Windows preview, seed 46's reward offered Briar Piercer. Selecting it increased the deck to eleven cards, and relaunch preserved the pick and the remaining potion offer in the isolated profile. The native 1440×900 recording `dist/Bellwrought-Sporeweave.mp4` shows the Mothbinder use Crossweave, Follow with Tack Stitch and interrupt Double Toll. Briar Piercer dealt the forecast 14 HP with 12 Poison, compared with 8 HP against the same target state with zero Poison. The Carillon fell on turn four with the Mothbinder at 62 HP.
- Passed 95 campaign checks in the Sporeweave matrix, 41 Mothbinder checks, the combat, save, other character and oath suites, all 24 showcase sequences, the compact native route check and 10,000 map checks. Production art and audio remain open.

## December 6, 2026 — Complete twenty-oath ladder

- Version 25 adds Dwindling wages, Hollow cache, Flaked start and Final measure. The event bargain pays 30 gold for 6 HP. The Tideworks strongbox gives 25 gold and preserves the subsequent RNG stream. Rust Flake replaces one elite opening draw without changing the deck or the order of the other cards. In boss encounters, the fourth played card lands before each living enemy gains 4 Block. A potion leaves the count unchanged. The fifth card can spend the new Block, and the next turn resets the count.
- Ran 1,280 matched three-act campaigns across all twenty oaths and all four characters. Each cell below counts 32 campaigns. All 321 oath checks passed. All four characters cleared Final measure across the two cohorts. Final measure clears across the sixteen seeds per character were Bellkeeper 1, Glasswright 3, Mothbinder 9 and Starreader 1. Some neighboring settings traded clears in either direction with this fixed policy. Rising toll reduced clears from 16 to 10 in the first cohort and from 11 to 6 in the holdout.

| Oath | Clears on seeds 3400–3407 | Clears on seeds 3500–3507 | Final-boss arrivals in the holdout |
|---|---:|---:|---:|
| Pilgrim | 25 | 25 | 29 |
| Dry lantern | 25 | 25 | 28 |
| Honed edges | 19 | 19 | 26 |
| Empty purse | 23 | 22 | 27 |
| Short belt | 23 | 22 | 27 |
| Thin offerings | 19 | 19 | 23 |
| Costly removal | 21 | 19 | 24 |
| Alarm bells | 19 | 20 | 23 |
| Fading passage | 15 | 17 | 22 |
| Watchful elites | 15 | 17 | 21 |
| Fewer draughts | 15 | 16 | 19 |
| Heavy draw | 16 | 12 | 13 |
| Narrow bargain | 17 | 11 | 15 |
| Frayed refuge | 16 | 11 | 15 |
| Spent supplies | 16 | 11 | 15 |
| Rising toll | 10 | 6 | 8 |
| Dwindling wages | 10 | 6 | 8 |
| Hollow cache | 9 | 8 | 8 |
| Flaked start | 10 | 8 | 9 |
| Final measure | 8 | 6 | 8 |

- All four characters cleared the Underworks on Final measure with exact active and completed save recovery. Bellkeeper finished at 10 HP on seed 3415, Glasswright at 41 HP on seed 3000, Mothbinder at 6 HP on seed 3200, and Starreader at 24 HP on seed 2800. Reproduce the targeted checks, Underworks wins and 1,280 campaigns with `test_oath_ladder.gd -- --full-ladder`.
- Nineteen v24 snapshots generated from `6eff755` restored exactly. The active Last Witness fight kept its spent potion allowance and matched the next recorded End Turn through the turn-four Strength gain. One hundred twenty-eight matched pairs at the sixteen older settings reproduced their journals and terminal states apart from version. The qualifying archive unlocked Dwindling wages only and preserved all eighteen history rows. The defeat and two-act victory control stayed at Rising toll. Both ledgers kept schema 1.
- The standalone Windows build showed all twenty oath choices and the archived history in an isolated profile. Dwindling wages became selectable and the three later oaths stayed locked. A second fixture used three full campaign wins to unlock Final measure and a fourth at that setting to verify the cap. The packaged Sexton of Glass fight resumed on turn one with Rust Flake and 1 Weak. On turn two, Rust Flake was in Exhaust and the next ordinary card entered the hand.
- The 1440×900 native Saltcoil recording `dist/Bellwrought-Final-Measure.mp4` shows the four-card opening, potion allowance, fourth-card Block, turn-four Strength and the boss collapse. Iron Ward won on turn ten with 44 HP. The 23 scripted encounters, campaign and save suites, all four character suites and 10,000 map checks passed. Human balance and production art remain open.

## December 6, 2026 — Sixteen-oath ladder

- Version 24 adds Narrow bargain, Frayed refuge, Spent supplies and Rising toll. A successful purchase or removal spends the merchant's allowance. A failed action preserves gold, stock and the journal. A rest-site upgrade from 5 HP leaves 1 HP. Boss fights keep unused potions in their slots after the allowance is spent. On turn four, surviving enemies gain 2 Strength once and their displayed intents reflect it. When lethal Scorch ends the fight at the start of turn four, the HUD shows the terminal result without an applied-toll message.
- Compared 640 matched three-act campaigns across all four characters and five settings. Each table cell counts 64 runs. Each character won at every included setting in both cohorts. The same policy could make repeated purchases when the merchant allowed them. The number of paid actions fell from 167 to 100 in the first cohort and from 121 to 67 in the holdout at Narrow bargain. Its first cohort gained two clears and its holdout lost three. Rising toll had the largest drop in both cohorts.

| Oath | Clears on seeds 3200–3215 | Clears on seeds 3300–3315 | Final-boss arrivals in the holdout |
|---|---:|---:|---:|
| Heavy draw | 33 | 23 | 34 |
| Narrow bargain | 35 | 20 | 29 |
| Frayed refuge | 36 | 19 | 29 |
| Spent supplies | 34 | 19 | 28 |
| Rising toll | 22 | 15 | 26 |

- All four characters cleared the Underworks on Rising toll on turn nine. Bellkeeper finished at 60 HP on seed 3200. Glasswright finished at 32 HP on seed 3000, Mothbinder at 37 HP on seed 2801, and Starreader at 21 HP on seed 2901. The active turn-four saves and completed results restored exactly. Reproduce the targeted checks and comparison with `test_oath_ladder.gd -- --bargain-matrix`.
- Fifteen v23 saves generated from `5e624e2` restored exactly in v24, including the actual next action and an immediate End Turn in the active Heavy draw Last Witness fight. Ninety-six matched pairs on the earlier settings reproduced the same journals and terminal state apart from version. The full Heavy draw victory earned Narrow bargain. The defeat and two-act victory control stayed at Heavy draw. Both kept their schema and complete saved history.
- The standalone Windows build showed all sixteen choices and the 14 archived runs in an isolated profile. At the merchant, buying Ember Tonic spent 35 gold and disabled the remaining stock, including the affordable Spark Vial. Relaunch restored the spent bargain, 55 gold and the held potion. The potion then restored 5 HP in the next native 3D fight. At 900×700 an independent check confirmed that spending the boss potion allowance keeps the arena in the same position and size.
- The native 1440×900 recording `dist/Bellwrought-Rising-Toll.mp4` shows the four-card opening, the spent potion allowance, the Strength increase on turn four and the Saltcoil's collapse. Iron Ward won on turn nine with 45 HP. All 152 oath checks and 22 scripted showcase sequences passed, alongside the campaign, combat, save and character suites and 10,000 map checks. Human balance and production polish remain open.

## December 6, 2026 — Twelve-oath ladder

- Version 23 adds Fading passage, Watchful elites, Fewer draughts and Heavy draw. Both passage rewards cap healing at 19 HP from Fading passage onward. The Underworks gate still offers up to 18 HP. In the elite fixture, Weak reduced Bell Hammer from 7 damage to 5 and expired after the opening turn. Fewer draughts preserved elite drops and potion types with the original room rolls. Heavy draw reduced the initial boss deal to four cards, preserved the shuffle and still let Spare Ratchet draw an extra card.
- Completed 640 matched three-act campaigns across all four characters and five oaths. Each table cell counts 64 runs. All four characters won on every tested oath in both cohorts. Fewer draughts reduced claimed potions from 193 to 147 in the holdout. Watchful elites left the holdout clear count steady at 40. From Fewer draughts to Heavy draw, clears fell by one in each cohort while final-boss arrivals rose by three. Those results are for the fixed adaptive policy and the listed seeds.

| Oath | Clears on seeds 3000–3015 | Clears on seeds 3100–3115 | Final-boss arrivals in the holdout |
|---|---:|---:|---:|
| Alarm bells | 39 | 45 | 50 |
| Fading passage | 35 | 40 | 49 |
| Watchful elites | 34 | 40 | 48 |
| Fewer draughts | 32 | 36 | 41 |
| Heavy draw | 31 | 35 | 44 |

- All four characters cleared the Underworks on Heavy draw, with exact active and completed save recovery. The Bellkeeper used seed 2800 and finished at 54 HP. The Glasswright and Mothbinder used seed 2801 and finished at 35 and 47 HP. The Starreader used seed 2901 and finished at 24 HP. Reproduce the targeted checks and campaign comparisons with `test_oath_ladder.gd -- --passage-matrix`.
- Eleven v22 saves generated from `010103f` restored exactly in v23. The active Alarm bells save retained both pending Omens and its Verdict evidence, and matched the recorded next action and an immediate End Turn. Sixty-four pairs on the earlier eight oaths reproduced journals and terminal state apart from version. The previous full Alarm bells win unlocked only Fading passage while preserving all ten history rows. The nine-row history containing the defeat and two-act Alarm bells victory stayed at seven. Both ledgers retained schema 1.
- The standalone Windows build displayed all twelve choices and the archived run history in an isolated profile. Selecting Fading passage showed the healing rule and Watchful elites unlock message, then started with 75 gold and two potion slots. The Rookery rendered in the first capture after entry, and Close Shutters gave 6 Block. The compact route suite also passed at 900×700. The Windows ZIP includes the boot-tested executable and both Godot notices.
- The native 1440×900, 60 FPS recording `dist/Bellwrought-Heavy-Draw.mp4` shows the Saltcoil and Tide Anchor with 6 opening Block, two potion slots, a four-card opening hand, a normal second deal, and the boss collapse. Iron Ward won on turn nine with 54 HP. All 108 oath checks and 21 showcase sequences passed, alongside the campaign, combat, save and character suites and 10,000 map checks. Human balance and production polish remain open.

## December 6, 2026 — Eight-oath ladder

- Version 22 adds Short belt, Thin offerings, Costly removal and Alarm bells. In a standalone Windows copy using an isolated profile, the original six history entries carried forward. The full Empty purse win unlocked Short belt, and the remaining three settings stayed locked. The Short belt run showed 75 gold, two empty potion slots and the next unlock. Close Shutters gave 6 Block in its native Rookery fight. The fresh profile briefly showed a blank arena before it rendered. The compact native route test also passed at 900×700.
- Completed 640 matched three-act runs across all four characters and five settings, from Empty purse through Alarm bells. Each table cell counts 64 runs. The legal actions, combats and terminal saves replayed exactly. Every character won on every tested setting. The adaptive policy claimed six fewer potions under Short belt in the holdout. Thin offerings produced the largest drop in held-out clears. Costly removal reduced the total number of removals by one in each cohort, with the same campaign clear counts.

| Oath | Clears on seeds 2800–2815 | Clears on seeds 2900–2915 | Final-boss arrivals in the holdout |
|---|---:|---:|---:|
| Empty purse | 40 | 44 | 46 |
| Short belt | 39 | 42 | 44 |
| Thin offerings | 36 | 30 | 38 |
| Costly removal | 36 | 30 | 38 |
| Alarm bells | 30 | 27 | 34 |

- All four characters cleared the Underworks on Alarm bells with six opening Block on the Still Engine and a two-slot belt. The winning seeds were 2800 for Bellkeeper and Mothbinder, 2801 for Glasswright, and 2901 for Starreader. The native recording `dist/Bellwrought-Alarm-Bells.mp4` shows the Saltcoil and Tide Anchor each starting with 6 Block, the first hit spending four of the Anchor's Block, and Iron Ward winning on turn ten with 56 HP.
- Seven archived v21 saves from `62fe1c8` restored exactly, including both the recorded action and an immediate End Turn in the active Empty purse Last Witness fight with two pending Omens. Thirty-two matched pairs on the older settings reproduced their states and journals apart from version. A history with only defeat and partial victory at Empty purse stayed at the same unlock. The raw history format stays schema 1.
- Passed 66 oath checks with `test_oath_ladder.gd -- --matrix`, 233 combat checks, 10,000 map seeds, save and native route suites, all four character suites and all 20 showcase sequences. An independent check across 512 seeds and all four characters confirmed that Thin offerings preserves later reward and merchant rolls. The Windows archive includes the boot-tested executable and both Godot notices. Human balance testing remains open.

## December 5, 2026 — The Last Witness

- Version 21 previews the Last Witness and Verdict on Mute Belfry seeds 47 and 85. Seeds 42 and 44 retain the Hollow Crown and Mourning Harp. In the Windows demo an unanswered opening Verdict dealt 23 HP. Hook and Brace lit the Attack pan and narrowed the intent to the missing Skill. Close Shutters lit the second pan. The Witness then gained 14 Block while the player stayed at full HP. The native 1440×900 recording `dist/Bellwrought-Last-Witness.mp4` shows the tribunal, both Verdict outcomes, impacts and the final collapse. Iron Ward won on turn 14 with 33 HP.
- Compared 768 three-act campaigns across all four characters and two oaths. The 96 paired arrivals that switched to the Last Witness matched decks, HP and journals up to the final fight. Unchanged routes reproduced their journals and terminal states apart from version. The three-way pool also moves some seeds between the Crown and Harp. Overall campaign clears were 151 → 150 in the development cohort and 136 → 124 in the holdout, out of 192 per version in each cohort.

| Seed cohort | Boss replaced | Matched arrivals | Old → Last Witness clears | Net HP lost per fight |
|---|---|---:|---:|---:|
| 2600–2623 | Hollow Crown | 19 | 18 → 16 | 30.7 → 27.7 |
| 2600–2623 | Mourning Harp | 8 | 6 → 6 | 41.4 → 34.4 |
| 2700–2723 | Hollow Crown | 24 | 21 → 18 | 32.3 → 30.3 |
| 2700–2723 | Mourning Harp | 45 | 36 → 32 | 24.0 → 31.8 |

- In the holdout, campaigns that switched from the Harp to the Witness lost four clears. Those that switched from the Harp to the Crown lost five. Starreader on Honed Edges dropped from 12 to 8 full clears. Human playtesting and final-act balance remain open. Reproduce the comparisons and the twelve Underworks runs with `test_act_run.gd -- --last-witness`.
- Independently restored v20 active Crown and Harp saves from `72ccd87` and verified the next enemy turn in both. The completed 88-decision v20 campaign restored exactly. Both saved routes enter the Witness in v21 with the original combat seeds, opening piles and shuffle state. An active v21 save restored the partial Verdict evidence exactly. Each character defeated the Still Engine after all three final bosses in twelve v21 runs. The four Witness routes used seed 47.
- Passed 233 combat checks, 100 act and rotation checks, 12 v21 Underworks checks, the character, save and native route suites, 10,000 map seeds and all 19 showcase sequences. The native 900×700 test confirmed the compact intent and both static guard lights in reduced motion. The Windows ZIP includes the boot-tested executable and both Godot notices. At 1080p with a 60 FPS cap, 2,242 intervals had a 16.66 ms median, 16.75 ms p95 and 33.59 ms p99. Eighty-nine intervals exceeded 20 ms.

## December 5, 2026 — The Dross Saint

- Version 20 previews the Dross Saint and Spill on Kilnward seeds 46 and 88. Seeds 106 and 47 retain the Furnace Cantor and Kiln Matron. In the Windows demo, Spill visibly added two Dross cards before the normal draws. Playing both added 6 Block and exhausted both. Copper Latch refunded 1 Energy for the first copy and the second cost 1. The native 1440×900 recording `dist/Bellwrought-Dross-Saint.mp4` shows the scoop releasing molten fragments, one Dross being exhausted, the ordinary attack and defense, impacts and the final collapse. Iron Ward won on turn nine with 39 HP.
- Compared 768 two-act campaigns across all four characters and two oaths. The 108 paired arrivals that switched to the Dross Saint matched decks, HP and journals up to the boss. Unchanged routes replayed exactly apart from version. The new pool also switches some seeds between the original bosses. Overall two-act clears were 169 → 170 in the development cohort and 158 → 157 in the holdout, out of 192 per version in each cohort.

| Seed cohort | Boss replaced | Matched arrivals | Old → Dross Saint clears | Net HP lost per fight |
|---|---|---:|---:|---:|
| 2400–2423 | Furnace Cantor | 41 | 38 → 40 | 25.0 → 22.6 |
| 2400–2423 | Kiln Matron | 8 | 7 → 8 | 17.5 → 19.6 |
| 2500–2523 | Furnace Cantor | 22 | 21 → 20 | 20.8 → 16.3 |
| 2500–2523 | Kiln Matron | 37 | 35 → 32 | 19.5 → 27.5 |

- The first tuning sample cleared every Dross Saint arrival. The final version gained 12 HP and slightly stronger attacks before the fresh cohort. Exhausting Dross trades a play today against future draws. Human balance testing remains open. Reproduce both final cohorts with `test_act_run.gd -- --dross-saint`.
- Independently restored two archived v19 active Kilnward boss saves from `2dca526`, including Scorch, Glaze and pending Omens. Both rooms retain their shuffle seeds when selecting the Dross Saint in v20. A completed 90-decision v19 campaign restored exactly. An active v20 save restored the Dross card in hand and its exhausted counterpart exactly. All four characters finished the Underworks after the Dross Saint on seeds 46 or 88, with exact combat and terminal saves.
- Passed 227 combat checks, 96 act checks, all four character suites, save and native route suites, 10,000 map seeds and all 18 showcase sequences. Native checks at 900×700 verified that the Dross cards fit, announce Exhaust and can be played directly. An independent stage check verified scoop emission and cancellation with reduced motion. The Windows ZIP contains the boot-tested executable and both Godot notices. At 1080p with a 60 FPS cap, 1,643 measured intervals had a 16.66 ms median, 16.74 ms p95 and 36.06 ms p99. Sixty-two intervals exceeded 20 ms.

## December 5, 2026 — The Saltcoil

- In version 19, seeds 43 and 45 preview the Saltcoil and Tide Anchor before the first draft. Seeds 47 and 41 retain the Carillon and Sluiceheart. Mouse testing in the Windows build hit the 3D Anchor without damaging the Saltcoil. A powered Sounding dealt 8 HP through 10 Block. The hit preview and Poison label exposed a height issue, which was corrected and verified at 1440×900 and 900×700. The native recording `dist/Bellwrought-Saltcoil.mp4` shows the linked strike, both enemies' defense and hit reactions, the Anchor defeat and the final collapse. Iron Ward won on turn nine with 50 HP.
- Compared 768 first-act runs over four characters and two oaths. HP, decks and journals matched up to the boss on changed routes. Unchanged encounters reproduced the exact journal and terminal state apart from version. The three-way pool also switches some new seeds between the two original bosses. Overall clears went from 164 to 170 in the development cohort and 170 to 176 in the holdout, out of 192 per version in each cohort.

| Seed cohort | Boss replaced | Matched arrivals | Old → Saltcoil clears | Net HP lost per fight |
|---|---|---:|---:|---:|
| 2100–2123 | Carillon | 56 | 47 → 54 | 28.3 → 20.3 |
| 2100–2123 | Sluiceheart | 32 | 30 → 32 | 22.2 → 21.7 |
| 2300–2323 | Carillon | 24 | 19 → 24 | 35.3 → 16.8 |
| 2300–2323 | Sluiceheart | 24 | 23 → 24 | 27.8 → 20.9 |

- The Saltcoil gained 10 HP during development before the second cohort. It still cleared more often and cost less HP in matched automated runs. Human playtesting remains open. Reproduce both cohorts with `test_act_run.gd -- --saltcoil`.
- Independent archive checks restored two active v18 Tideworks fights from `a3332cb`, including the Carillon's pending Omen and the Sluiceheart's pending Omens and Backpressure. A completed 88-decision v18 campaign restored exactly. Under v19, the same two boss rooms select the Saltcoil with unchanged shuffle seeds. An active Saltcoil save restored both enemies and the linked strike exactly. All four characters cleared the Saltcoil and the Still Engine in full v19 seed-43 campaigns, with exact combat and terminal save replays.
- Passed 218 combat checks, 94 act checks, the save and route suites, all four character suites, 10,000 map seeds and all 17 showcase sequences. The Windows ZIP contains the boot-tested executable and both Godot notices. At 1080p with a 60 FPS cap, 1,464 measured intervals had a 16.66 ms median, 16.90 ms p95 and 40.46 ms p99. Fifty-seven intervals exceeded 20 ms.

## December 5, 2026 — The Mourning Harp

- The v18 Mute Belfry map previews the Mourning Harp and Aftertone on seed 43. Seed 42 still selects Hollow Crown. In the standalone Windows demo, Close Shutters kept the forecast at 22 because four cards remained. Clicking the 3D Harp with Hook and Brace dealt 4 HP, brought Block to 10 and lowered the forecast to 19. Ending the turn counted three cards and cost 9 HP. The 1440×900 recording `dist/Bellwrought-Mourning-Harp.mp4` shows the chantry, idle motion, attack and defense, Aftertone wave, damage reactions and collapse. Iron Ward won on turn 11 with 14 HP.
- Compared 768 three-act campaigns on Pilgrim and Honed Edges, including 156 pairs that reached a different final boss. The paired approaches matched in HP, deck and prior journal. The shared encounter policies used visible hand, inventory and intent. Seeds that kept the Crown preserved the prior run state apart from its version and replayed the same journal. The Harp cost less HP on average in both cohorts. In the second cohort, Glasswright cleared once more on each oath and Starreader cleared twice less on Honed Edges.

| Seed cohort | Matched boss arrivals | Mean entry HP | Crown → Harp matched clears | Overall campaign clears per version | Turns per win | Net HP lost per fight |
|---|---:|---:|---:|---:|---:|---:|
| 1900–1923 | 90 | 55.9 | 83 → 81 | 144 → 142 of 192 | 9.0 → 8.9 | 31.4 → 27.2 |
| 2000–2023 | 66 | 56.5 | 59 → 62 | 134 → 137 of 192 | 9.5 → 9.5 | 28.8 → 20.7 |

- All four characters defeated the Still Engine after each final boss in eight full v18 campaigns. All eight terminal saves restored exactly. The Harp route used seed 43 for Bellkeeper, Mothbinder and Starreader and seed 106 for Glasswright. The Crown route used seed 42 for Bellkeeper and Starreader and seed 402 for Glasswright and Mothbinder. Reproduce the matrix and Underworks samples with `test_act_run.gd -- --belfry-bosses`.
- Independent verification restored both the active and completed v17 Crown saves from Git checkpoint `20161a2`, including 86 and 88 campaign decisions respectively. The active save had eight combat commands and one pending Omen. The v18 branch from the same room uses the same combat seed and enters the Harp fight. An active v18 save also restored the exact combat after resolving Aftertone. The Windows ZIP was checked against the boot-tested executable and contains both Godot notices.
- Passed 212 combat checks, 101 act checks, the four character suites, save and native route suites, all 16 showcase sequences and 10,000 map seeds. Numerical scenarios cover the damage cap, card creation, pre-cleanup Retain and Ethereal, Weak and the oath attack bonus. The native replay reached victory at 900×700 and 1920×1080. At 1080p with a 60 FPS cap, 1,793 measured intervals had a 16.67 ms median, 16.93 ms p95 and 32.03 ms p99. Sixty-nine intervals exceeded 20 ms. Frame-time spikes, human playtesting and wider hardware measurements remain open.

## December 5, 2026 — The Kiln Matron

- The v17 Kilnward map shows its seeded boss and the Glaze hint before drafting. Seed 47 selects the Matron, while seed 43 still selects Furnace Cantor. In the standalone Windows preview, Refire raised three visible plates. Hanging Weight previewed 10 HP with 5 absorbed. Clicking the 3D model delivered the forecast and left two plates. In the seed-59 recording, three Copper Splinters clear all three layers and the same heavy strike lands for its full 15 HP. The native `dist/Bellwrought-Kiln-Matron.mp4` recording includes Refire, impact, defense, attack and defeat poses. Iron Ward wins on turn nine with 63 HP.
- Completed 768 paired two-act runs across all four characters and two oaths. The paired entrants had identical deck choices, prior journals and HP. The shared decks carried 478 added Attacks, 549 Skills and 110 Powers. The generic draft policy kept its decisions fixed to isolate the encounter. Across the 157 switched boss arrivals, Furnace Cantor won 10 fights and the Matron won 13. The Matron fight generally lasted longer and cost less HP. The Starreader's Honed Edges cohort fell from seven to five clears in the fresh holdout. All runs, encounters and terminal saves replayed exactly.

| Seed cohort | Matched boss arrivals | Entry HP | Cantor → Matron clears | Turns per win | Net HP lost per fight |
|---|---:|---:|---:|---:|---:|
| 1600–1623 | 83 | 52.7 | 77 → 77 | 8.2 → 9.8 | 25.2 → 17.5 |
| 1800–1823 holdout | 74 | 51.1 | 70 → 67 | 7.6 → 9.7 | 25.5 → 18.7 |

- Independent verification restored a Furnace Cantor save from `ee928bd` exactly, including 57 campaign decisions, seven accepted combat commands and one pending Omen. The same room in a v17 run selects the Matron with the original shuffle seed. A v17 active save restored two Glaze layers, the matching two visible plates and the full combat state. The Windows archive contains the boot-tested executable and both Godot notices.
- All four characters defeated the Matron and Still Engine in complete v17 campaigns on seed 47. The trial results restored exactly. Passed 206 combat and 90 act-run checks, the character, save and native route suites, and 10,000 map seeds. All 15 showcase scripts reached their enemy defeat poses.
- The live replay also passed at 900×700. At 1920×1080 with a 60 FPS cap, 1,687 measured frame intervals had a 16.66 ms median, 17.09 ms p95 and 34.89 ms p99. Sixty-five frames exceeded 20 ms. Frame-time spikes and human playtests remain open.

## December 5, 2026 — The Sluiceheart

- Version 16 names the seeded Tideworks boss at the top of the route before the first card reward. Seed 42 shows the Sluiceheart, and seed 43 shows the Carillon. In the packaged 3D fight, Close Shutters left Backpressure at 12. Escape canceled targeting without spending Energy or raising pressure. Clicking the Sluiceheart with Hook and Brace updated the forecast to 16, and the ensuing wave dealt 6 HP through 10 Block. The full native recording `dist/Bellwrought-Sluiceheart.mp4` shows the reservoir, valve, idle and combat poses, wave and defeat. Iron Ward won on turn nine with 42 HP.
- Completed 1,536 paired first-act runs across four characters, Pilgrim and Honed Edges. In 432 pairs, the new boss replaced the Carillon. Each pair used the same drafts, arrival HP and journal before the boss result. The draft policy used neither boss identity when choosing cards so the test isolates the fight. The decks carried 718 added Attacks, 943 added Skills and 157 added Powers across those arrivals. Seeds that kept the Carillon reproduced their original journals and state apart from the version field. All combats and campaign journals replayed exactly.

| Seed cohort | Boss arrivals | Mean entry HP | Carillon wins → Sluiceheart wins | Turns per win | Net HP lost per fight |
|---|---:|---:|---:|---:|---:|
| 200–247 | 232 | 56.4 | 188 → 202 | 8.1 → 10.0 | 34.3 → 28.7 |
| 1400–1447 holdout | 200 | 58.1 | 166 → 178 | 7.6 → 9.6 | 33.5 → 27.9 |

- In the holdout, the Starreader went from 48 Carillon wins to 41 Sluiceheart wins out of 50 arrivals. Three prepared Starreader decks each won 12 of 12 isolated Honed Edges fights. Mean exit HP was 22.3 with Daybreak, 43.8 with Stillwater and 42.1 with Meridian. This gives two defensive lines to compare in later human drafts. The fixed campaign policy still needs a fresh matchup check after further content changes.
- Independent verification restored a `310a11d` v15 Carillon fight exactly, including all 28 journal decisions, five active commands and a pending Omen. Entering the same boss room with v16 and the same earlier decisions selects the Sluiceheart with the original shuffle seed. A v16 active Sluiceheart save restored one charge and its 16-damage forecast exactly. All four characters beat and restored the Still Engine under v16. Passed 200 combat checks, 88 act-run checks, the character and save suites, native act screen checks and 10,000 map checks. All 14 showcase scripts reached victory and enemy defeat poses. The archive contains the boot-tested Windows executable and the Godot license notices.
- The native replay also passed at 900×700. At 1920×1080 with a 60 FPS cap, the 1,421 sampled frame intervals had a 16.66 ms median, 16.77 ms p95 and 31.65 ms p99. Fifty-five exceeded 20 ms. Frame-time spikes, human playtesting and production audio remain open.

## December 5, 2026 — The Shrouded Duet

- The v15 encounter adds two original animated 3D enemies and a layered weaving loft. Thread Ward applies after the Knellbearer acts. The intent names the recipient, and the ward changes to self-defense when the Knellbearer is defeated or will fall to Poison first. Tests cover both target priorities, the 11-Block transfer, shield absorption and exact combat replay.
- Completed 768 matched v14/v15 campaigns across all four characters and two oaths. All campaigns and fights replayed exactly, and every pair had matching earlier boss entries. Across both cohorts, campaign wins held at 238 of 384 and Crown arrivals at 275 of 384. Mean Crown entry HP went from 56.0 to 55.8. The Duet appeared in 47 of 724 v15 normal Belfry fights, averaging 4.9 turns and 5.0 net HP lost with zero defeats in those fights. The visible combat policy accounts for linked Block when estimating Omen damage.

| Seed cohort | Crown arrivals v14 → v15 | Campaign wins v14 → v15 | Duet fights | Duet net HP lost per fight |
|---|---:|---:|---:|---:|
| 1000–1023 | 137 → 137 / 192 | 118 → 119 / 192 | 25 | 5.88 |
| 1200–1223 holdout | 138 → 138 / 192 | 120 → 119 / 192 | 22 | 3.91 |

- Independently restored an archived v14 journal from `3fe9b25` on seed 609. The original late room remains a live Watch fight on turn two with one pending Omen after 81 campaign decisions. Entering the same room from the same decisions in v15 selects the Duet with an identical combat seed.
- In the standalone Windows build, Close Shutters absorbed 6 of the opening 11 damage. Thread Ward then delivered 11 Block to the Knellbearer. Wedge Strike forecast 2 HP through that guard and 5 HP against the unguarded Veilwright. Clicking the Knellbearer model delivered the forecast hit and removed its Block. The native recording `dist/Bellwrought-Shrouded-Duet.mp4` includes idle, attacks, the cast and guard poses, damage reactions, and both defeats. Guard Break finished on turn six with 44 HP. A 900×700 native replay also passed. A card layout audit found overflow on ten of 187 base and upgraded faces before the change and zero afterward.
- Two live Duet replays at 1920×1080 with a 60 FPS cap measured a median 16.66 ms and p95 of 16.72 and 16.90 ms. The p99 reached 24.09 and 25.61 ms. A same-build Carillon comparison reached 29.11 ms at p99, so frame-time spikes recur in both encounters on this PC.
- Passed 195 combat, 30 Starreader, 43 Bellkeeper, 33 Glasswright, 28 Mothbinder and 22 save checks, the native act screen checks, all 10,000 map checks and the 71 core act-run checks. All 13 scripted showcases reached victory and enemy defeat poses. Each character defeated the Still Engine and restored the result under v15. The Windows ZIP contains the boot-tested executable and both Godot notices. Human playtesting, production art and audio remain open.

## December 4, 2026 — Starreader Meridian rewards

- Audited 67 v13 Hollow Crown fights from the Honed Edges and Empty Purse holdouts. Average entry HP was 53.3 in 21 wins and 41.7 in 46 defeats. The basic draft policy took no Mirror Matches or Tide Clocks into the Crown. A second policy gave those cards priority from Act II, which raised defensive Unseal turns from four to eleven while campaign wins changed from 21 to 19. All actions replayed exactly. This isolates a draft-policy limitation as well as a weakness in those two cards' availability under the tested policy.
- Version 14 adds Crownward, Vesper Edge, Hold the Hour and True Meridian. The same visible-information policy completed 480 matched campaigns with exact combat and journal replay. Across all groups campaign wins rose from 81 to 112 and Crown arrivals from 132 to 151. The wider pool increased Pilgrim Tideworks defeats from one to six on the holdout. The two prepared Starreader decks still beat the Carillon 8/8, and the v14 Starreader defeated the Still Engine at 22 HP on seed 42.

| Oath and seeds | Crown arrivals v13 → v14 | Campaign wins v13 → v14 |
|---|---:|---:|
| Honed Edges, 200–247 | 20 → 25 / 48 | 10 → 19 / 48 |
| Empty Purse, 200–247 | 20 → 21 / 48 | 11 → 15 / 48 |
| Pilgrim, 1000–1047 holdout | 42 → 39 / 48 | 32 → 36 / 48 |
| Honed Edges, 1000–1047 holdout | 24 → 34 / 48 | 14 → 21 / 48 |
| Empty Purse, 1000–1047 holdout | 26 → 32 / 48 | 14 → 21 / 48 |

- In the standalone Windows playtest, Crownward and True Meridian left 1 Energy in reserve. They resolved to 3 Energy and 3 Strength after Siphon. Vesper Edge forecast and dealt 7 HP by clicking the 3D Crown model. Escape canceled targeting with no spend. Hold the Hour dropped the attack from 16 to 12 and provided 9 Block with Vesper Edge. The final HUD includes queued Energy in the forecast and keeps the hand in view by scrolling the hero panel as needed. The complete native recording `dist/Bellwrought-Meridian-Hollow-Crown.mp4` wins on turn five at 48 HP. The 900×700 live replay also passed. The exported ZIP contains the tested executable and Godot notices.
- Independent verification restored a version 13 save created with `75c5e8c` field for field, including a drafted reward and an active later fight. The original 16 reward IDs stayed identical. In 42 paired campaign runs, the other three characters produced identical decisions and state between versions apart from the version field. All four won and restored the optional trial on current-version seeds. Passed 30 Starreader, 189 combat, 43 Bellkeeper, 33 Glasswright, 28 Mothbinder, 22 save and 89 act-run checks, the act screen tests and 10,000 map checks. Human balance and production art and audio remain open.
- The Mute Belfry baseline covers 192 v14 campaigns across all four characters, Pilgrim and Honed Edges, seeds 1000–1023. The Watch averaged 4.1 net HP lost in 153 fights. The Procession averaged 2.9 in 173 fights. Neither lineup caused a defeat in this sample. Character-level costs and Crown entry HP are recorded in `dist/qa-meridian-belfry-baseline.log`.

## December 4, 2026 — Starreader Ringfall starter

- Audited 192 version 12 hard-oath campaigns across 1,784 fights. Of 4,051 resolved targeted damage Omens, 188 reached a defeated target. The Rookery and Bell Escort accounted for 76 of those missed hits. All 192 runs reached the Carillon. Drafted Ringfall appeared in 74 decks at that point, Starlit Levee in 73, Shatter Dawn in two and Mirror Match in zero. Unseal resolved 34 Omens across the campaign sample and supplied Block that absorbed damage on ten turns. The Carillon and Furnace Cantor had the most end-turn HP lost while a Block Omen was queued. This measures exposure to the delay together with encounter volume. It does not establish that the queued Block could have been released legally on those turns.
- Version 13 swaps the fourth Star Cut for Ringfall. The same visible-information policy completed 672 matched campaigns with exact combat and journal replay. The two hard oaths recorded 17 and 30 additional Carillon clears across their three cohorts. Across all seven cohorts, campaign wins rose from 76 to 100. Both prepared Starreader decks still beat the Carillon on all eight seeds. The v13 Starreader defeated the Still Engine at 21 HP on seed 400.

| Oath and seeds | Carillon wins v12 → v13 | Campaign wins v12 → v13 |
|---|---:|---:|
| Honed Edges, 200–247 | 31 → 37 / 48 | 5 → 10 / 48 |
| Empty Purse, 200–247 | 24 → 41 / 48 | 8 → 11 / 48 |
| Honed Edges, 400–447 | 36 → 39 / 48 | 12 → 15 / 48 |
| Empty Purse, 400–447 | 35 → 39 / 48 | 9 → 12 / 48 |
| Pilgrim, 600–647 holdout | 38 → 45 / 48 | 23 → 31 / 48 |
| Honed Edges, 600–647 holdout | 36 → 44 / 48 | 9 → 9 / 48 |
| Empty Purse, 600–647 holdout | 35 → 44 / 48 | 10 → 12 / 48 |

- All 46 final-act defeats on the two v13 hard-oath holdouts occurred at the Hollow Crown. Average entry HP was 41.7 for those defeats and 53.3 for the 21 wins. Shatter Dawn appeared in six of these 67 boss decks. Mirror Match and Tide Clock appeared in zero. These are results from one draft and combat policy. Human balance remains pending.
- The standalone 1440×900 Windows preview showed Ringfall hitting both Rookery enemies for 3 HP immediately and refunding 1 Energy through Dawn Compass. It dealt another 5 HP to each enemy on turn two, with the Omen removed from the HUD. The native `dist/Bellwrought-Ringfall-Rookery.mp4` recording shows Ringfall and Shelter Star resolving at dawn, plus both enemy defeat animations on turn four at 52 HP. The packaged executable launched and matched the executable archived in the ZIP by SHA256.
- Independent verification restored an active save produced by commit `8ce9aa7` field for field, including its original starter, pending Shelter Star Omen and spent Dawn Compass. Passed 24 Starreader, 189 combat, 43 Bellkeeper, 33 Glasswright, 28 Mothbinder, 22 save and 93 act-run checks, the act screen suite and all 10,000 map checks. All eleven showcase scripts still ended in victory and reached enemy defeat poses.

## December 4, 2026 — playable Starreader preview

- The fourth character has 18 cards with upgrades, a ten-card starter, Dawn Compass, and an original shadow-casting 3D rig. Passed 21 Starreader, 189 combat, 43 Bellkeeper, 33 Glasswright, 28 Mothbinder, 22 save and 77 act-run checks, plus native scene recovery and 10,000 seeded maps. Starreader checks cover first-Omen refund, exact previews, oldest-first release after the turn reset, Unseal's saved target, fallen targets, the Siphon interaction, active autosave recovery, and the defeat pose.
- In the standalone Windows build at 900×700, Eclipse Hook dealt the forecast 2 HP and queued an Omen. Dawn Compass refunded the Energy. Shelter Star queued Block behind it. On turn two, the first Omen removed 14 Block and interrupted Double Toll, then the second granted 6 Block. Later, Shatter Dawn forecast and dealt 11 HP by Unsealing Dawn Needle. Reviewed all 36 base and upgraded card faces and a ten-card Stillwater hand at 900×700. Independent review also restored a genuine v11 active Mothbinder save from `d85055b` field for field after Follow with Spindle Charm spent.
- The native 1440×900 recordings are `dist/Bellwrought-Starreader-Daybreak.mp4` and `dist/Bellwrought-Starreader-Stillwater.mp4`. Daybreak interrupts the turn-two charge and wins at 31 HP on turn 6 of seed 42. Stillwater faces the charge with Weak and Block and wins at 60 HP on turn 9 of seed 46. Both show the animated armillary, Omen effects, targeting and the Carillon's defeat. Earlier showcase sequences still finish in victory.

| Prepared Carillon deck on seeds 42–49 | Wins | Double Toll interruptions | Omens unsealed | Total Block |
|---|---:|---:|---:|---:|
| Daybreak | 8/8 | 8 | 12 | 120 |
| Stillwater | 8/8 | 8 | 15 | 733 |

| Campaign from the standard starter | Wins on seeds 200–223 | Wins on seeds 400–423 |
|---|---:|---:|
| Pilgrim | 10/24 | 16/24 |
| Honed Edges | 2/24 | 6/24 |

All 16 boss fights and 96 three-act campaigns replayed exactly. The Starreader defeated the optional Still Engine on seeds 400, 401 and 410. Seed 400 finished at 21 HP and restored exactly. The prior 672-run Mothbinder comparison reproduced all published results. Across the two Starreader Honed Edges groups, 16 defeats occurred in the Tideworks, ten in Kilnward and 14 in the Mute Belfry. Draft and hard-oath balance remain open, along with human playtests.

## December 4, 2026 — Mothbinder Tideworks starter

- All 192 hard-oath baseline runs on seeds 200–247 and 400–447 reached the Carillon. Seventy lost to it. Uninterrupted Double Toll turns accounted for 4,429 of 8,435 HP damage at the boss. Silk Screen was available at some point in only 116 of those 310 uninterrupted charge turns.
- Tested five alternatives to the original starter on the first 24 seeds of both hard oaths. The revised ten-card starter replaces one Nick with Pinwheel and one Fold the Wings with Silk Screen. The same visible-information policy completed all 672 matched v10 and v11 campaigns with exact combat and journal replay. Seeds 600–647 were held out from Mothbinder tuning. Both versions reached the Carillon in all cohorts.

| Oath and seeds | Carillon wins v10 → v11 | Campaign wins v10 → v11 |
|---|---:|---:|
| Honed Edges, 200–247 | 28/48 → 34/48 | 20/48 → 25/48 |
| Empty Purse, 200–247 | 35/48 → 36/48 | 23/48 → 28/48 |
| Honed Edges, 400–447 | 29/48 → 35/48 | 19/48 → 26/48 |
| Empty Purse, 400–447 | 30/48 → 36/48 | 21/48 → 30/48 |
| Pilgrim, 600–647 | 34/48 → 38/48 | 30/48 → 36/48 |
| Honed Edges, 600–647 | 28/48 → 32/48 | 17/48 → 24/48 |
| Empty Purse, 600–647 | 28/48 → 34/48 | 16/48 → 23/48 |

In 192 isolated group fights on seeds 600–647, both versions won all fights. The revised starter raised mean exit HP from 57.3 to 59.5 in Rookery and from 33.1 to 35.2 in Bell Escort. Follow activations rose from 122 to 186 and from 145 to 210, respectively. These are policy results. Human timing, drafts and difficulty still need player evidence.

- At 900×700 in the Windows preview, opened the deck viewer and verified grouped counts, duplicate cards and full effects. In Bell Escort with the revised Mothbinder starter, Nick readied Pinwheel, the Beadle dropped from 32 to 24 HP and the Chime from 22 to 14 HP, and Spindle Charm refunded the Energy. Both Silk Screens appeared in the following hand. The native 1440×900 recording `dist/Bellwrought-Tideworks.mp4` shows the revised starter defeating the escort on Honed Edges on turn 4 at 49 HP.
- Passed 28 Mothbinder, 189 combat, 43 Bellkeeper, 33 Glasswright, 22 save and 87 run checks, the route-screen recovery suite and 10,000 seeded maps. The original Mothbinder probe reproduced its Silksteel, Nightspore, campaign and Underworks results. A v10 active save generated from `d326f23` restored field for field after six combat commands, with the Attack Follow state and Spindle Charm spent. Independent review confirmed that duplicate deck entries and upgrades display separately where appropriate.

## December 4, 2026 — playable Mothbinder preview

- The third playable character has 18 cards and upgrades, a ten-card starter, Spindle Charm and an original 3D rig. Passed 22 Mothbinder checks, 189 combat checks, 33 Glasswright checks, 43 Bellkeeper card checks, 22 save checks, 77 run checks with the Mothbinder probe and all 10,000 structural map checks. The new checks cover Follow timing, preview, the one-use refund, Poison through Block, the campaign's class rewards, active autosave recovery and the Mothbinder's defeat pose. Independent checks exercised conditional-only targets, replay and active save round-trips for versions 4–9. The previous v8–v9 Hollow Crown probe reproduced its published results in all 576 runs.
- In the packaged Windows lab at 900×700, Nick dealt the forecast 6 HP and readied Silk Screen. Silk Screen gave 9 Block and refunded 1 Energy with Spindle Charm, then the next turn cleared the Follow indicator. On the charged turn, Nick removed 6 Block and Hammer Knot forecast the last 8 Block and 15 HP. The boss went from 102 to 87 HP and its intent changed to Interrupted. Fixed selected-card tooltip overlap so the forecast stays visible during targeting. All 36 base and upgraded card faces fit, including a ten-card Nightspore hand with the scrollbar at 900×700.
- The 1440×900 native recordings are `dist/Bellwrought-Mothbinder-Silksteel.mp4` and `dist/Bellwrought-Mothbinder-Nightspore.mp4`. On seed 42, Silksteel won on turn 5 with 49 HP after interrupting Double Toll. Nightspore won on turn 8 with 30 HP using Poison and defensive skills through the charge. The recordings show the mantle, Follow and Poison effects, defense and both boss defeats.

| Prepared deck against Carillon, seeds 42–49 | Wins | Double Toll interruptions | Total Poison damage |
|---|---:|---:|---:|
| Silksteel | 7/8 | 7 | 0 |
| Nightspore | 8/8 | 5 | 406 |

| Campaign from the standard starter | Wins on seeds 200–223 | Wins on seeds 400–423 |
|---|---:|---:|
| Pilgrim | 13/24 | 18/24 |
| Honed Edges | 9/24 | 7/24 |

The visible-information policy finished and replayed all 16 prepared fights and all 96 campaigns. The Mothbinder also won the optional Still Engine on Pilgrim using seeds 200, 401 and 402. Seed 401 finished at 61 HP and restored the terminal trial exactly. On Honed Edges, 19 of 48 runs fell in the Tideworks, seven in Kilnward and six in the Mute Belfry. Human playtests are needed to assess draft choices and difficulty.

## December 4, 2026 — Hollow Crown reserve

- Replayed the hard-oath Forgework holdout. The 18 Crown defeats took 541 of 1,126 HP damage on turns that started with 1 Energy. Those turns made up 55 of 190 played turns. Siphon and Heat resolved as specified. The Crown still escalates from 9 × 3 to 11 × 3 and 13 × 3 on the two hardest oaths.
- Campaign version 9 gives players a choice on Crown Siphon turns. Holding one Energy starts the next turn at 2. Spending it starts the next turn at 1. The preview uses the combat rule to show the outcome before ending the turn. The staged 3D cast and log show how much Energy was drained. Passed 189 combat, 33 Glasswright, 43 Bellkeeper, 22 save and 81 act-run checks, plus 10,000 seeded maps and native scene recovery. Independent review restored a version 8 Hollow Crown save from `8340d05` after the opening Siphon, with turn 2 at 1 Energy and the active fight and campaign matching field for field.
- In the shipped Windows executable at 900×700, played a 2-Energy Slagbloom and held the last Energy. The forecast and turn-two HUD both showed 2 Energy. On restarting, Quench Seal and tempered Slagbloom spent all three Energy to deal the forecast 24 HP. The intent updated to 1 Energy, and the next turn began at 1. The event log reported the actual drain for both outcomes. The 1440×900 native recording exercises both outcomes and shows Flashforge defeating the Crown on turn 7 at 27 HP. See `dist/Bellwrought-Hollow-Crown.mp4`.

The matched v8 and v9 comparison ran 576 campaigns through the same visible-information route, draft and combat policy. The policy considers saving the last Energy when the intent offers a reserve. All campaigns ended legally and replayed exactly. Boss arrival HP matched per seed. Each group had 48 runs per version, with seeds 600–647 held out from the Forgework probe.

| Character, oath and seeds | Crown defeats / arrivals v8 → v9 | Campaign wins v8 → v9 |
|---|---:|---:|
| Glasswright, Honed Edges, 400–447 | 9/26 → 5/26 | 17 → 21 |
| Glasswright, Empty Purse, 400–447 | 9/25 → 4/25 | 16 → 21 |
| Glasswright, Honed Edges, 600–647 | 8/32 → 3/32 | 24 → 29 |
| Glasswright, Empty Purse, 600–647 | 7/31 → 3/31 | 24 → 28 |
| Bellkeeper, Honed Edges, 400–447 | 2/34 → 3/34 | 32 → 31 |
| Bellkeeper, Empty Purse, 400–447 | 2/36 → 3/36 | 34 → 33 |

The option improved the Glasswright results on both samples. The Bellkeeper lost one additional run per oath. Human assessments of the spend-versus-reserve choice and late-game difficulty remain open.

## December 4, 2026 — Forgework preview

- Added six Glasswright rewards for 24 total cards. Passed 33 Glasswright, 184 combat, 43 Bellkeeper, 22 save and 81 act-run checks, plus 10,000 structural map checks and native scene recovery. The new tests verify exact Block removal and forecasts, Double Toll with partial and full guard removal, and the new cards' Heat and HP effects. Independent review restored a version 7 Glasswright save from `e52a0e0` after a reward and three active combat commands. Both the run and active fight state matched field for field.
- Launched the standalone Windows executable. At 1440×900, selected Undercut in the seed-42 Forgework demo and clicked the native Carillon model. The forecast matched the 14 Block removed, the boss stayed at 108 HP and its intent changed to Interrupted. The next turn began at 60 Glasswright HP. Inspected the 1440×900, 60 FPS `dist/Bellwrought-Forgework.mp4` recording through the Carillon's falling animation and victory on turn 6 with 49 HP. Previous Carillon, Flashforge and Underworks showcase replays still reach victory.

The matched v7 and v8 probes used the same visible-information route, reward and combat policy. All 576 campaigns terminated and replayed exactly. Each group below had 48 runs per version, all of which reached the Carillon. The probes compare the full reward pools on matching seeds. A larger pool can change which older cards appear among the offers.

| Oath and seeds | Carillon wins v7 → v8 | Double Toll interruptions v7 → v8 | Campaign wins v7 → v8 |
|---|---:|---:|---:|
| Pilgrim, 200–247 | 33 → 42 | 12 → 27 | 28 → 33 |
| Pilgrim, 400–447 | 38 → 40 | 14 → 21 | 31 → 36 |
| Honed Edges, 200–247 | 22 → 34 | 13 → 27 | 10 → 21 |
| Honed Edges, 400–447 | 26 → 30 | 11 → 21 | 18 → 17 |
| Empty Purse, 200–247 | 20 → 35 | 12 → 24 | 9 → 22 |
| Empty Purse, 400–447 | 29 → 28 | 14 → 18 | 22 → 16 |

Across the six groups, 39 copies of Undercut reached the Carillon. The counts include rewards and merchant purchases made before the boss. The holdout sets include two late-run regressions. On seeds 400–447, all runners who entered the Mute Belfry reached Hollow Crown on both oaths. On Honed Edges, it defeated 3 of 21 v7 arrivals and 9 of 26 v8 arrivals. On Empty Purse it defeated 3 of 25 v7 arrivals and 9 of 25 v8 arrivals. Mean Hollow Crown entry HP on Empty Purse rose from 55.0 to 57.4. These runs identify where the outcomes diverged. Draft decisions, low-energy turns and human balance still need testing.

## December 3, 2026 — playable Glasswright preview

- Passed 21 Glasswright checks, 184 combat checks, 43 Bellkeeper card checks, 22 save checks, 10,000 map checks and the native scene regressions. The new checks cover the Heat cap, turn and encounter transitions, exact Temper timing, insufficient Heat, target forecasts, upgraded cards, card and relic ownership, and save recovery. An independent review checked the rules and saved-character paths. The version-6 snapshot captured from commit `4be3c3f` restored its active Underworks fight field for field. The version-4 and version-5 campaign regressions still pass.
- At 900×700 in the standalone Windows preview, choosing Glasswright changed the new run to 60 HP, one relic and the ten Glasswright starter cards. In the combat demo, the model used the cyan Heat display and showed 2 Heat at the start. A ready Kiln Tap forecast 10 HP. Clicking the Carillon dealt two 5 HP hits, dropped Heat to 0 and spent one Energy. The scene regression also reached the Glasswright's 3D defeat pose after restoring a fight. The 11.73-second 1440×900 recording shows the original rig, Temper rings, attack and hit effects, and the Carillon defeat. Flashforge won on turn 4 with 47 HP. The revised Bright Seam card shows all four effect lines inside the frame. The recording is 60 FPS and is stored at `dist/Bellwrought-Glasswright.mp4`.

| Glasswright from the standard starter deck | Wins on seeds 200–247 | Wins on seeds 400–447 |
|---|---:|---:|
| Pilgrim | 28/48 | 31/48 |
| Honed edges | 10/48 | 18/48 |

All 192 adaptive-policy campaigns terminated and restored exactly. On the separate holdout, seed 400 finished Pilgrim with 43 HP and Honed edges with 35 HP. The Pilgrim run also entered and defeated the Still Engine at 34 HP and restored its completed trial. In prepared fights against the campaign Carillon on seeds 42–49, Heatshield won 5/8 and Flashforge won 8/8. Those deck presets measure isolated fights. Human balance and enjoyment remain open.

## December 3, 2026 — Underworks preview and hard-oath probes

- Seed 106 reached the trial gate at 32 HP. The standard campaign ending, the gate, the active trial and both terminal trial results restored exactly. Entering carried the same deck and inventory forward and raised HP to 50. Playing the trial to victory ended at 34 HP in room 25. Losing it recorded a campaign victory and trial defeat in run history. Active and terminal snapshots generated by the archived version-4 and version-5 checkpoints also restored field for field. Their seed-106 victories finished at 17 and 32 HP. An independent review found no blocker in the trial, save and history paths.
- At 900×700 in the native campaign fixture, used Hush Cloth and Close Shutters to reach 14 Block. Return Stroke changed to Braced, then reduced the Engine from 136 to 122 HP while the Bellkeeper stayed at 50 HP. In the standalone Windows export, taking Return Stroke unbraced changed the Bellkeeper from 64 to 40 HP as forecast. Checked both new and original showcase playback. The original Carillon sequence won on turn 7 with 64 HP. The 20.27-second Underworks recording at 1440×900 and 60 FPS shows the 3D machine, its moving flywheel, attack, ward, recoil, stagger and defeat. The scripted showcase won on turn 7 with 51 HP. The capture frame rate describes the video. See `dist/Bellwrought-Underworks.mp4`.
- Passed 184 combat checks, 43 card checks, 22 save checks, the screen recovery regression and all 10,000 map checks. The two hard-oath packs passed 75 run checks each. Every campaign in the 576-run matrix terminated and restored exactly. The stronger policy receives the same public combat view, map and current offers as the player. It estimates one action at a time and has no access to draw order or RNG state.

| Oath and visible policy | Wins on seeds 200–247 | Wins on seeds 400–447 |
|---|---:|---:|
| Honed edges, market baseline | 1/48 | 4/48 |
| Honed edges, market with tactical combat | 4/48 | 8/48 |
| Honed edges, adaptive route, deck and combat | 28/48 | 32/48 |
| Empty purse, market baseline | 2/48 | 4/48 |
| Empty purse, market with tactical combat | 4/48 | 7/48 |
| Empty purse, adaptive route, deck and combat | 28/48 | 34/48 |

The holdout market baseline lost 17 of 31 Furnace Cantor arrivals on Honed edges. The adaptive policy lost 6 of 40 there and reached Hollow Crown 34 times, up from 12. The paired comparisons show how much the old market policy understated achievable results at the highest oaths. Human difficulty, enjoyment and reference pacing remain open.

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
- Version 138 relic refit, `bench_card_pool.gd` on Final measure from seed 5000, 400 seeds, synergy bot, version 137 then 138: Bellkeeper 23.8% to 26.8%, Glasswright 24.0% to 25.8%, Mothbinder 30.3% to 33.5%, Starreader 26.8% to 34.5%. The 21 replaced relics did little or nothing before, so every character gains; relics are not weakened to lower win rates (owner's request).
- Version 139 full heal between acts, Final measure from seed 5000, 400 seeds, plain bot, 138 then 139: Bellkeeper 23.8% to 63.3%, Glasswright 26.3% to 52.5%, Mothbinder 29.8% to 42.8%, Starreader 33.8% to 62.5%.
- Version 140 enemy traits and tougher enemies, tuned on Pilgrim only (owner's request), from seed 5000, 400 seeds, plain bot, 139 then 140: Bellkeeper 94.8% to 32.0%, Glasswright 72.8% to 22.5%, Mothbinder 70.3% to 21.3%, Starreader 84.3% to 26.0%. Enemy HP is 135%, 190% and 255% by act, with 2, 3 and 6 more damage per hit. The bot does not read traits, so a careful player should do somewhat better.

## The long climb, December 16, 2026 (version 142)

- Difficulty after the final tables, synergy bot, 180 runs per character. Pilgrim from seed 7000: Bellkeeper 42%, Glasswright 26%, Mothbinder 25%, Starreader 29%. Final measure from seed 9000: 14%, 16%, 16% and 21%. The owner's target for Final measure is about 10%. Closing the gap with these tables would push Pilgrim below about 25%, so it was left there.
- Pace on Pilgrim, median turns: fights 3 in every act, elites 4, bosses 6, 7 and 6. The longest boss fight took 21 turns. In version 141 the act 2 boss had a median of 9 turns and a longest fight of 36.
- Act 3 fights and bosses still cost the bot a median of 0 HP. It either has a working deck by then or dies, so act 3 may feel easy with a strong deck.
- `test_long_climb.gd` checks 1,500 maps, gifts, relic choices, merchants, boss cards and journal replay. `test_long_climb_screen.gd` plays the same choices on the real screen. `test_climb_cards.gd` checks X cards with every character's mechanic, the extra turn, the curses and the new events.
- Older suites that depend on eight-room acts now run on version 141, which new runs no longer use.
- Screens were inspected in the running game at 1440×900 and 1152×648: map, gift, merchant, elite reward, the three new events and fights holding the new cards. No person has played version 142 yet.
- An independent read-only review ran 160 random campaigns and 900 random fights on version 142 with no soft lock and no replay difference. It found four faults, all fixed, with known-outcome checks in `test_climb_cards.gd` for the rules side: a curse could kill the player after a won fight, Pruning Knife left stale card removals at the merchant, the Orrery button was enabled for an X card with no Energy for it, and two relics promised to spare cards in older runs. The screens were not part of the review.
- Full run of 62 suites after those fixes: 60 passed. The other two were a mistake in a new check and a guide check that expected keywords no current card uses. Both were corrected and passed when run again.
- December 17: version 142 was combined with the interface polish from GitHub. All 65 suites pass on the result. The merchant, elite reward, gift, map, boss cards and fights were inspected at 1440×900 and 1152×648. Merchant tiles now narrow so that seven share a row and Leave stays in view.
