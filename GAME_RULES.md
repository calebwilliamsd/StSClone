# Combat rules and reference

The native Godot simulation in `godot/scripts/combat_rules.gd` is authoritative for current gameplay. The restored JavaScript combat engine is a comparison fixture. The native queue copies a played card's finite effects in printed order, drains them synchronously, then moves the resolving card; end-turn enemies act left to right after Poison and Block timing. Accepted commands cannot enter while a queue is resolving. These are explicit implemented timing rules, not a claim that all future relic, potion, automatic-play or extra-turn trigger priorities have been verified.

The first original item interactions use that same queue. Copper Latch grants 1 Energy once per combat after a played card moves to Exhaust. Spark Vial consumes its potion slot, then resolves +2 Energy before drawing one card. These timings are design choices for Bellwrought, not reference-game parity claims.

## Drowned Carillon and Bellkeeper cards

The demonstration Carillon cycles through Brace (12 Block), Double Toll (13 damage twice), a standard attack (11 damage), and a gain of 2 Strength. The campaign version raises those values to 14 Block, 17 damage twice, 13 damage, and 3 Strength, then adds a three-hit attack for 7 base damage per hit. Depleting its guard changes Double Toll to recovery. At the enemy turn boundary, the engine checks the guard before clearing Block, ticks Poison, then executes the surviving intent. Poison bypasses Block and can kill the boss. Breaking its guard requires removing Block. Weak adjusts each hit. The visible attack amount accounts for player Vulnerable expiring before the enemy phase.

Wedge Strike checks for Block when its attack resolves. Castoff Mantle counts cards already in Exhaust and adds Dexterity once. Verdigris Poultice caps healing at maximum HP. Spare Ratchet draws after the opening hand. Kettle Plate grants 8 Block after the first Power enters the powers pile and receives no Dexterity bonus.

## Campaign progression

The Tideworks leads to Kilnward and then the Mute Belfry. Each region generates its own eight-floor map from the run seed. HP, gold, deck changes, relics, and held potions carry across both crossings. The first two bosses award 35 gold and a choice of up to 24 HP or a new relic. When the relic pool is exhausted, the cache offers 35 more gold. Defeating Hollow Crown ends the campaign in victory.

Scorch removes HP through Block at turn start, then loses one stack. Furnace Cantor opens by applying four stacks and follows with an attack for 8 damage per hit across two hits. Hollow Crown opens with Siphon, which takes 2 Energy from the next turn only. If several enemies apply Siphon, the largest drain applies. Energy floors at zero.

Pilgrim starts with 99 gold and can heal up to 14 HP at a rest site. The next three oaths are cumulative. Dry lantern reduces rest-site healing by 4 HP, Honed edges adds 1 base damage per enemy attack hit, and Empty purse reduces starting gold by 24. Completing the full campaign unlocks the next oath in local run history.

The proposed mechanical pin is Slay the Spire (PC Steam) V2.3.4, build 10180494, with base difficulty as the combat benchmark. Original enemy moves, card values, content and balance are provisional. [Steam build history](https://charts.game/games/646570-slay-the-spire/builds)

| Rule | Intended behavior | Evidence |
|---|---|---|
| Start and hand | Reset to 3 energy, draw up to 5 with a 10-card hand limit. Draw stops at the cap. Temporary creation overflows to discard. | Numerical start, creation and draw scenarios. [Mechanics](https://slaythespire.wiki.gg/wiki/Mechanics) |
| Piles | Once the draw stack empties during a draw, shuffle discard back. A currently resolving card is outside all piles. Exhausted cards and active powers no longer cycle. Retain keeps an unplayed card in hand. Ethereal exhausts at end of turn. | Reshuffle, Retain, Ethereal and power scenarios. [Mechanics](https://slaythespire.wiki.gg/wiki/Mechanics) |
| Attack damage | Add Strength to each hit. Weak multiplies outgoing attack damage by 0.75, Vulnerable multiplies incoming attacks by 1.5. Floor once and apply Block before HP. | Combined 7 + 2, Weak and Vulnerable, 4 Block yields 6 HP lost. [Weak and Vulnerable](https://slaythespire.wiki.gg/wiki/Debuffs) |
| Block and poison | Dexterity affects card Block. Block clears at the beginning of its owner's next turn. Poison removes HP through Block before an enemy can act and loses one stack each tick. | Card Block, Block clearing, Poison damage and enemy action checks. [Block](https://slaythespire.wiki.gg/wiki/Keywords) · [Poison](https://slaythespire.wiki.gg/wiki/Poison) |
| Single-target and area actions | Enemy turns proceed left to right. Each hit resolves separately and living targets remain valid. Intent and attack forecasts use the resolution math. | Area, Weak intent, lethal attrition and compound damage checks. [Mechanics](https://slaythespire.wiki.gg/wiki/Mechanics) |
| Duration and terminal ordering | The checkpoint decrements Weak and Vulnerable at the end of the affected actor's turn. Lethal self-loss stops an effect queue. Victory is evaluated after a played card finishes, with player defeat taking precedence when both sides fall. | Timing and terminal-order scenarios. Same-turn status application, reference exceptions and trigger precedence require direct reference observation before claiming parity. |
| Map floors | Research baseline for later phases: normal combat on 1, treasure on 9, rest on 15 and boss on 16. Boss chest is separate in Acts 1 and 2. | Research only. [Map Generation](https://slaythespire.wiki.gg/wiki/Map_Generation) |

The foundation executes finite ordered effect lists. Accepted commands are recorded and can be replayed with the same options. Only the shuffle advances the current RNG stream. A single fixed-effect attack preview can dry-run a state copy because the visible damage is independent of any hidden draw in the effect list. Future cards whose outcomes depend on a hidden draw need a separate preview contract. Implement relic and potion hooks, automatic plays, cost changes, extra turns and configurable trigger order before introducing recursive effects. Finite fixture effect lists do not establish recursion protection for trigger chains.
