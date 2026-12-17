# Combat rules and reference

The native Godot simulation in `godot/scripts/combat_rules.gd` is authoritative for current gameplay. The restored JavaScript combat engine is a comparison fixture. The native queue copies a played card's finite effects in printed order, drains them synchronously, then moves the resolving card; end-turn enemies act left to right after Poison and Block timing. Accepted commands cannot enter while a queue is resolving. These are explicit implemented timing rules, not a claim that all future relic, potion, automatic-play or extra-turn trigger priorities have been verified.

The first original item interactions use that same queue. Copper Latch grants 1 Energy once per combat after a played card moves to Exhaust. Spark Vial consumes its potion slot, then resolves +2 Energy before drawing one card. These timings are design choices for Bellwrought, not reference-game parity claims.

## Drowned Carillon and Bellkeeper cards

The demonstration Carillon cycles through Brace (12 Block), Double Toll (13 damage twice), a standard attack (11 damage), and a gain of 2 Strength. The campaign version raises those values to 14 Block, 17 damage twice, 13 damage, and 3 Strength, then adds a three-hit attack for 7 base damage per hit. Depleting its guard changes Double Toll to recovery. At the enemy turn boundary, the engine checks the guard before clearing Block, ticks Poison, then executes the surviving intent. Poison bypasses Block and can kill the boss. Breaking its guard requires removing Block. Weak adjusts each hit. The visible attack amount accounts for player Vulnerable expiring before the enemy phase.

Wedge Strike checks for Block when its attack resolves. Castoff Mantle counts cards already in Exhaust and adds Dexterity once. Verdigris Poultice caps healing at maximum HP. Spare Ratchet draws after the opening hand. Kettle Plate grants 8 Block after the first Power enters the powers pile and receives no Dexterity bonus.

Campaign version 34 adds six Cinderwork cards to Bellkeeper rewards and merchant stock, for 32 draftable Bellkeeper cards. Each costs 1 Energy.

| Cinderwork card | Rarity | Base effect |
|---|---|---|
| Breach Plate | Common | Remove up to 7 Block from the selected enemy, then gain 5 Block. |
| Bellows Ram | Uncommon | Deal 8 damage. If the hit removes the target's last Block, gain 1 Energy and draw 1. |
| Ash Ledger | Common | Gain 5 Block, Exhaust the newest Bell Hammer or Close Shutters in discard, then draw 1. |
| Tempered Bearing | Rare | Gain 4 Block. While the Power is in play, gain 1 Strength on the first played card that moves to Exhaust each turn. |
| Cinder Maul | Uncommon | Gain 3 Block plus 1 per exhausted card. Then deal 5 damage plus 1 per two of your Block, up to 5 bonus damage. |
| Spare Casting | Common | Gain 4 Block and add two Copper Splinters to hand. Retain. Exhaust. |

Bellows Ram checks the target's Block immediately before the play and after the hit. Ordinary shields and charged guards both qualify, including when the last Block absorbs the full hit. Ash Ledger moves the existing Basic card instance, keeping its UID and upgrade, before the draw can reshuffle. Cinder Maul counts it for Block and uses the new Block in its own damage calculation.

Tempered Bearing grants Strength after the triggering card's effects finish and the card moves to Exhaust. Copper Latch resolves first when it is ready. Each copy of the Power can trigger once per turn after entering play. Ash Ledger's discard removal and end-turn Ethereal cards feed the Exhaust pile without setting off played-card effects.

## Campaign progression

The Tideworks leads to Kilnward and then the Mute Belfry. Each region generates its own eight-floor map from the run seed. HP, gold, deck changes, relics, and held potions carry across both crossings. The first two bosses award 35 gold and a choice between healing and a new relic. Healing restores up to 24 HP on Pilgrim. When the relic pool is exhausted, the cache offers 35 more gold. Defeating the final boss opens the optional Underworks gate.

Scorch removes HP through Block at turn start, then loses one stack. Furnace Cantor opens by applying four stacks and follows with an attack for 8 damage per hit across two hits. Hollow Crown opens with Siphon, which affects the next turn only. In campaign version 9 and in the updated demo, ending a Crown Siphon turn with at least 1 Energy cuts the drain from 2 to 1, so the player starts the next turn with 2 Energy. Spending the full turn's Energy leaves 1 for the next turn. Any further unused Energy expires. The intent forecasts the result from the current Energy. Versions 4–8 use the original flat drain, and other Siphon enemies keep their existing moves. If several enemies apply Siphon, the largest drain applies.

Pilgrim starts with 99 gold, three potion slots and a rest-site heal of up to 14 HP. Oaths are cumulative. A full campaign victory on the highest unlocked oath unlocks the next. Retained full victories at the earlier caps earn Short belt after Empty purse, Fading passage after Alarm bells, Narrow bargain after Heavy draw, and Dwindling wages after Rising toll.

| Oath | Added rule |
|---|---|
| 0 · Pilgrim | Standard campaign. |
| 1 · Dry lantern | Rest-site healing drops by 4 HP. |
| 2 · Honed edges | Enemy attacks add 1 base damage per hit. |
| 3 · Empty purse | Starting gold drops by 24. |
| 4 · Short belt | Potion capacity drops to two slots. |
| 5 · Thin offerings | Normal fights offer two cards. Elite rewards keep three. |
| 6 · Costly removal | Merchants add 15 gold to removal prices. The first costs 60 and subsequent removals rise by 10 as usual. |
| 7 · Alarm bells | Each enemy in an elite or boss fight starts with 6 Block. The Still Engine is included. The opening Block uses the normal expiry rule. |
| 8 · Fading passage | The two act crossings offer up to 19 HP of healing. |
| 9 · Watchful elites | The player begins elite fights with 1 Weak. It expires at the end of the first player turn. |
| 10 · Fewer draughts | Normal fights offer potions on 25% of room rolls. Elites offer potions on 55%. |
| 11 · Heavy draw | The opening deal in boss fights, including the Still Engine, draws 4 cards. Combat-start relics trigger afterward. Later turns draw 5 as usual. |
| 12 · Narrow bargain | Each merchant visit allows one paid action. Choose a card, potion, relic or removal. |
| 13 · Frayed refuge | A rest-site upgrade costs 4 HP and requires at least 5 HP. Resting uses the existing heal amount. |
| 14 · Spent supplies | Use at most one potion per boss fight, including the Still Engine. An unused potion stays in its slot. |
| 15 · Rising toll | Each living enemy in a boss fight, including the Still Engine, gains 2 Strength at the start of the fourth player turn, before pending Omens resolve. |
| 16 · Dwindling wages | The event bargain pays 30 gold for 6 HP in each act. The healing offer is separate. |
| 17 · Hollow cache | The Tideworks strongbox contains 25 gold. Later acts keep their seeded strongbox relics. |
| 18 · Flaked start | An Unplayable, Ethereal Rust Flake replaces one ordinary card in the opening deal against elites. Combat-start relic draws still resolve afterward. |
| 19 · Final measure | In boss fights, including the Still Engine, each living enemy gains 4 Block after the fourth played card and its relic effects resolve. Only card plays advance the count, which resets each player turn. |

Version 25 completes the ladder with oaths 16–19. Versions 22–24 support eight, twelve and sixteen settings respectively. Earlier versions keep the original four options. Thin offerings uses the original reward rolls and hides the third normal-fight offer. Fewer draughts skips normal potion drops from rolls 25 through 34 using the existing room seed and potion type roll. Hollow cache consumes the original relic-selection roll when one is available. Flaked start places Rust Flake on top after the ordinary deck shuffle.

Starting in campaign version 5, all paths meet at one rest site before the boss. Each normal fight rolls three distinct reward cards at 63% common, 30% uncommon and 7% rare per slot. Elites use 50%, 35% and 15%. If the chosen tier is exhausted, the remaining eligible cards form the pool. Bell Hammer and Close Shutters stay in the starter deck pool. The base chance of a potion offer is 35% in normal combat and 55% in elite fights, determined from a separate room seed. Gold and elite relics are awarded immediately. The offered card and potion can be claimed independently before returning to the route.

Each merchant offers three cards priced at 45, 65 or 90 gold by rarity, two potions priced at 35 or 40 gold, and an unowned relic for 110 gold if one is available. Removal costs 45 gold plus 10 per earlier removal in the same campaign. It works on a unique or duplicate card, once per merchant, while at least two cards remain. Wardglass grants 10 Block, Ember Tonic restores up to 8 HP, and Spark Vial grants 2 Energy and draws one card. From campaign version 122 the merchant sells the alchemy potions instead, whose effects are in each potion's description. The three-slot belt supports discarding potions between fights. Campaign version 4 uses the original reward tables, shop stock, removal and route map to keep old journals reproducible.

The two reward types, potion inventory and rare discoveries draw on behavior described by the reference developer. The prices, percentages and level sizes above are Bellwrought tuning values. [Mega Crit's Dealer patch notes](https://steamcommunity.com/games/646570/announcements/detail/1616144864288305862) · [Mega Crit's gameplay patch notes](https://store.steampowered.com/oldnews/?appgroupname=Slay+the+Spire&appids=646570&enddate=1641024000&feed=steam_community_announcements)

## The Kiln Colossus

Starting in version 64, one fifth of Kilnward elite rooms roll the Kiln Colossus, checked before the Reflux Smelter, Bellows Twins and Slagwright rolls. The Colossus has 72 HP and cycles an 11-damage attack, two 5-damage hits, 8 Block and a 13-damage attack.

The Colossus has a molten core. The first time any damage brings it to half its HP or less without killing it, it at once gains 12 Block and 2 Strength. The core cracks only once. A blow that kills it outright skips the core. The panel shows the core and whether it is spent. The encounter uses the same seeded elite reward table.

## The Reflux Smelter

Starting in version 61, one quarter of Kilnward elite rooms roll the Reflux Smelter, checked before the Bellows Twins and Slagwright rolls. The Smelter has 76 HP and cycles a 13-damage attack, 12 Block, two 6-damage hits and 2 Strength.

The Smelter has Reflux 2. Whenever it gains Weak, Vulnerable, Poison or Scorch from any source, you gain the same status, up to 2 of it, at once. Buffs such as Strength are not returned. The panel shows the Reflux value. The encounter uses the same seeded elite reward table.

## The Bellows Twins

Starting in version 58, one third of Kilnward elite rooms roll the Bellows Twins, checked before the Slagwright split. The Ember Bellows and Ash Bellows have 38 HP each. The Ember Bellows cycles an 8-damage attack, 7 Block and two 4-damage hits; the Ash Bellows runs the same moves in a staggered order.

Each Bellows has Stoke 6. Any damage you deal it during your turn, including damage that only removes Block, marks it struck. At the start of its own turn, after Poison and Scorch, a Bellows that was not struck heals up to 6 HP. Poison and Scorch ticking in the enemy phase do not count. The mark clears at the start of your next turn. Each panel shows the Stoke and whether it has been struck this turn. The encounter uses the same seeded elite reward table.

## The Slagwright

Starting in version 45, half of Kilnward elite rooms roll the Slagwright in place of the Crucible Deacon. It has 72 HP and cycles Pour Mantle, two 7-damage hits and Slag Cast. Both elites use the same seeded elite reward table. Earlier saves keep their elite.

Pour Mantle grants 6 Block and sets the Mantle to 3. Each hit from a player attack that deals at least 1 damage before Block and leaves the Slagwright standing sheds one Mantle and gives the player 1 Scorch, including hits absorbed by Block. A lethal hit sheds nothing. Poison, Scorch and potion damage do not shed. Slag Cast deals 8 damage plus 4 for each remaining Mantle before modifiers, then spends the Mantle. The intent and the aiming forecast show the Mantle shed, the Scorch gained and the resulting Slag Cast.

## The Belfry Watchman

Starting in version 65, one fifth of Mute Belfry elite rooms roll the Belfry Watchman, checked before the Silent Verger, Tower Clock and Hush Abbess rolls. The Watchman has 70 HP and cycles an 11-damage attack, 10 Block, three 4-damage hits and a 13-damage attack.

The Watchman has Vigil 2. When you end your turn, it gains 2 Strength for each Energy you left unspent, before Retain, Ethereal and its own move resolve. Spending all your Energy gives it nothing. The panel shows the Vigil value. The encounter uses the same seeded elite reward table.

## The Silent Verger

Starting in version 62, one quarter of Mute Belfry elite rooms roll the Silent Verger, checked before the Tower Clock and Hush Abbess rolls. The Verger has 78 HP and cycles a 13-damage attack, three 4-damage hits, 10 Block and 2 Strength.

The Verger has Censer 3. Whenever you play a Skill, after the card resolves, it gains 3 Block. Attacks and Powers do not swing the censer. The panel shows the Censer value. The encounter uses the same seeded elite reward table.

## The Tower Clock

Starting in version 59, one third of Mute Belfry elite rooms roll the Tower Clock, checked before the Hush Abbess split. The Belfry Clock has 66 HP and cycles an 8-damage attack, 10 Block and two 5-damage hits.

The Clock keeps an hour from 0 to 12. Every card you play advances it by one after the card resolves; potions do not. When it reaches 12 it strikes Midnight at once for 14 damage, during your turn, then starts again from 0. Midnight is an attack, so the Clock's Strength and Weak and your Vulnerable change it, and Block absorbs it. A Midnight that brings you to 0 HP is a defeat. The panel shows the hour and the Midnight damage. The encounter uses the same seeded elite reward table.

## The Hush Abbess

Starting in version 47, half of Mute Belfry elite rooms roll the Hush Abbess in place of the original elite. She has 88 HP and cycles a 16-damage Requiem, two 8-damage hits, 12 Block, a 20-damage Requiem and 2 Strength. Both elites use the same seeded elite reward table. Earlier saves keep their elite.

Requiem is silenced when the Abbess loses at least 12 HP (15 for the second Requiem) during the player's turn. Damage absorbed by her Block does not count, and Poison or Scorch that ticks in the enemy phase does not count. A silenced Requiem deals no damage. Otherwise it strikes as an attack, with Strength, Weak, Vulnerable and the attack oath applied. The intent shows the damage dealt so far against the threshold.

## Dirge Mourners

Starting in version 56, one third of ordinary Mute Belfry fight rooms on displayed floors two and three roll Dirge Mourners, checked before the other Mute Belfry rules. The Hollow, Veiled and Ashen Mourners have 18 HP each. Their staggered cycles mix a 6-damage attack, two 3-damage hits, 6 Block and one Weak.

Each Mourner has Grief 2: whenever another enemy dies, from any source, every surviving Mourner gains 2 Strength. Grief stacks, so the last Mourner standing has 4 Strength. Intents show the extra damage at once, and each Mourner's panel shows its Grief.

## Ember Husks

Starting in version 55, one third of ordinary late Kilnward fight rooms roll Ember Husks, checked before the Casting Crew. The Ember Husk and Cinder Husk have 14 HP each and the Kiln Tender has 22. The Husks alternate 5-damage attacks, two 3-damage hits and 4 Block, staggered against each other. The Tender cycles a 7-damage attack, 6 Block and two 4-damage hits. The encounter shares the ordinary reward table and the shuffle seed of the room it replaces.

Each Husk has Burst 4: when it dies, from any source, it bursts for 4 damage against the player. Block absorbs the burst, and Weak, Strength and Vulnerable do not change it. A burst that brings the player to 0 HP is a defeat even if it was the last enemy. Each Husk's panel shows its Burst.

## Reef Shellbacks

Starting in version 54, one third of ordinary late Tideworks fight rooms roll Reef Shellbacks, checked before the Tideglass Patrol. The 30-HP Shellback acts before the 18-HP Reef Darter. The Shellback cycles an 8-damage attack, 6 Block and two 5-damage hits. The Darter cycles a 6-damage attack, 1 Weak and two 4-damage hits. The encounter shares the ordinary reward table and the shuffle seed of the room it replaces.

The Shellback has Shell 5: each direct hit deals at most 5 damage to it, after Strength, Weak and Vulnerable and before its Block. Poison and Scorch bypass the Shell. Its panel shows the Shell and the damage preview applies it, so several small hits or Poison beat one large hit.

## Lantern Wake

Starting in version 53, one third of ordinary late Mute Belfry fight rooms roll Lantern Wake, checked before the Belfry Duet. The 30-HP Lull Lantern acts before the 42-HP Pall Bearer. The Lantern cycles Lull 2, an 8-damage attack and 8 Block. The Bearer cycles an 11-damage attack, 10 Block and two 6-damage hits. The encounter shares the ordinary reward table and the shuffle seed of the room it replaces.

Lull is not an attack. When it resolves, the player draws 2 fewer cards at the start of their next turn, after opening powers and before the draw, but always draws at least one card. Lull lasts only that turn. A Lantern that Poison or Scorch kills before it acts does not Lull.

## Slag Hounds

Starting in version 52, one third of ordinary Kilnward fight rooms on displayed floors one and four roll Slag Hounds. The Ash, Cinder and Clinker Hounds have 17 HP each and act in that order. Each cycles two Pack bites and 5 Block, staggered so that two Hounds bite on most turns. The encounter shares the ordinary reward table and the shuffle seed of the room it replaces.

A Pack bite deals 4 damage plus 2 for each other Hound alive when it lands, so 8 with the full pack and 4 for the last Hound. The intent shows the current bite and what it would deal alone, and counts out an earlier Hound that Poison or Scorch will kill before this one acts. The attack oath, Strength, Weak and Vulnerable apply as for any attack.

## Mimic Pool

Starting in version 51, one third of ordinary Tideworks fight rooms on displayed floors one and four roll the Mimic Pool. The 24-HP Brine Mimic cycles Mimic, 5 Block, Mimic and a 5-damage attack. The 16-HP Kelp Lurker cycles 1 Weak, a 5-damage attack and two 3-damage hits. The encounter shares the ordinary reward table and the shuffle seed of the room it replaces.

A Mimic turn copies the type of the last card the player played that turn. After an Attack it strikes for 8, after a Skill it gains 8 Block, after a Power it gains 1 Strength, and if no card was played it applies 1 Weak. The copied type resets at the start of each player turn. The intent updates as cards are played and lists all four outcomes. The attack oath and Vulnerable apply to the copied attack as to any attack.

## Vesper Thieves

Starting in version 50, one third of ordinary Mute Belfry fight rooms on displayed floors one and three roll Vesper Thieves. The 24-HP Candle Pilferer acts before the 34-HP Clapper Brute. The Pilferer cycles Pilfer 7, a 5-damage attack, Pilfer 7 and 1 Weak. The Brute cycles an 8-damage attack, 7 Block and two 5-damage hits. The encounter shares the ordinary reward table and the shuffle seed of the room it replaces.

Pilfer takes up to 7 of the player's Block during the enemy turn, before the Brute strikes, and adds it to the Pilferer's own Block, which lasts through the player's next turn. It is not an attack, so Weak and the attack oath do not change it. The intent shows the Block it would take from the player's current Block. A Pilferer that Poison or Scorch will kill before it acts takes nothing.

## Knell Echoes

Starting in version 46, one third of ordinary Mute Belfry fight rooms on displayed floors two and four roll Knell Echoes. The Rope Toller has 38 HP and cycles a 7-damage attack, 9 Block, a 5×2 attack and 2 Strength. The Echo Shade has 24 HP and cycles Echo, 1 Weak and Echo. The encounter shares the ordinary reward table and carries the same shuffle seed as the room it replaces.

Echo strikes once. If the Toller attacked earlier in the same enemy phase, Echo copies one hit of that attack: its base damage, including the attack oath, plus the Toller's Strength, whether or not the hit got through Block. The Shade's own Strength and Weak and the player's Vulnerable then apply. If the Toller was defeated earlier, falls to Poison or Scorch before acting, or is not attacking, Echo strikes for 4 plus the attack oath. The forecast uses the Toller's visible intent and current Strength.

## Kiln Sappers

Starting in version 49, one third of ordinary Kilnward fight rooms on displayed floors two and three roll Kiln Sappers. The 34-HP Kiln Sapper acts before the 22-HP Slag Bomb. The Sapper cycles an 8-damage attack, 6 Block and two 4-damage hits. The encounter shares the ordinary reward table and the shuffle seed of the room it replaces.

The Slag Bomb's fuse shows 2, then 1, then it detonates for 14 damage and destroys itself. Its fuse turns do nothing else. The detonation is an attack, so Weak, Vulnerable, Strength and the attack oath apply, and Block absorbs it. The fuse intent shows the blast before Weak and Vulnerable, which are judged when it lands. Defeating the bomb earlier prevents the blast. A detonation that leaves no enemies standing ends the fight in victory; a lethal one is a defeat.

## Casting Crew

Starting in version 44, one third of ordinary Kilnward fight rooms on displayed floors four and six roll the Casting Crew. The Slag Driver has 36 HP and the Draft Skimmer has 27. The crew shares the ordinary reward table and carries the same shuffle seed as the room it replaces.

Hot Rivet hits for 8 or 10 before modifiers. It adds one Scorch per HP lost to the hit, up to 3. The intent shows the Scorch that would get through the player's current Block. At the start of the player's turn, Scorch deals its current amount in damage and falls by one. On its Draw Draft turn the Skimmer spends up to 2 remaining Scorch from the player, giving 3 Block per stack to each surviving crew member. If you fully block Hot Rivet and carry no other Scorch, Draw Draft yields zero. Defeating the Skimmer prevents the conversion.

## Kilnward events

Version 43 rotates Kilnward event rooms among the original Ash Collector and three new events. The room seed determines the event and each disclosed offer. The choices below open only in Kilnward on a version 43 run.

| Event | First choice | Second choice |
|---|---|---|
| The Copper Auction | Pay 54 gold for the named unowned relic. | Choose an upgraded card to sell for 30 gold and recover up to 10 missing HP. At least one card must remain in the deck. |
| The Cooling Trough | Spend one chosen potion to recover up to 16 missing HP. | Pay 22 gold to recover up to 12 HP, or lose 8 current HP to gain 5 maximum HP. You must survive the HP payment. |
| The Imprint Press | Lose 7 HP to copy a chosen regular card, including its upgrade. You must survive the payment. | Pay 34 gold to add the named upgraded neutral card. |

Leaving advances the route without payment. The Auction sale leaves merchant removal prices alone. The bath consumes the exact belt slot and disables at full HP. Curse and status cards cannot be copied. The Press sells one seeded upgrade from Cloudbrace, Splinter Arc, Fuse Coil and Hookline. All choices use their displayed stock and consume no reward RNG.

## More Tideworks and Kilnward events

Version 111 adds five events to each of the Tideworks and the Kilnward, so each region rotates nine. The room seed determines the event and each offer. Version 110 and older runs keep their original rotations.

| Event | Region | Choices |
|---|---|---|
| The Salvage Barge | Tideworks | Lose 11 HP for the named unowned relic. Or lose 4 HP to gain 32 gold. |
| The Brine Font | Tideworks | Spend a chosen potion to gain 6 maximum HP and recover 6 HP. Or pay 18 gold to recover 12 HP. |
| The Pilot’s Chart | Tideworks | Turn a chosen card into a random class card and gain 18 gold. Or pay 38 gold to add the named upgraded neutral card. |
| The Wrecker’s Lantern | Tideworks | Lose 8 maximum HP for the named unowned relic. Or lose 5 HP to remove a chosen card. |
| The Gull Market | Tideworks | Remove a chosen upgraded card for 35 gold. Or pay 22 gold for the named potion. |
| The Slag Heap | Kilnward | Lose 7 HP to gain 18 gold and the named potion. Or pay 26 gold for the named potion. |
| The Apprentice’s Bench | Kilnward | Lose 7 HP to turn a chosen card into a random upgraded class card. Or pay 36 gold to add the named upgraded neutral card. |
| The Bellows Shrine | Kilnward | Lose 7 HP to gain 4 maximum HP. Or remove a chosen card and recover 7 HP. |
| The Ash Cartographer | Kilnward | Give up a chosen relic for 75 gold. Or pay 56 gold for the named unowned relic. |
| The Quench Barrel | Kilnward | Lose 9 HP to upgrade 2 random cards. Or recover 9 HP. |

- Every event can be left for free, and you must survive any HP payment.
- Merchants still lie ahead in these regions, so several of these events pay in gold, unlike the Mute Belfry's.
- The Chart sells one seeded upgrade from Waypost Lantern, Anchor Pin, Crossing Toll and Shelter Roll. The Bench sells one from Coal Mark, Traveling Forge, Rivet Burst and Bulwark Lash.
- A relic that paid out when you took it, or that came with a price, cannot be sold to the Cartographer.
- A removal or sale needs at least two cards in the deck.
- Healing stops at the maximum HP you had before the event raised it.

## The last eleven events

Version 116 adds four events each to the Tideworks and the Kilnward and three to the Mute Belfry, completing the 50. The Tideworks and the Kilnward now rotate seventeen events and the Mute Belfry sixteen. Version 115 and older runs keep their rotations.

| Event | Region | Choices |
|---|---|---|
| The Ballast Hold | Tideworks | Remove a chosen card for the named potion. Or pay 24 gold to upgrade 2 random cards. |
| The Tidecaller’s Debt | Tideworks | Gain 80 gold and a Silt Knot. Or upgrade a chosen card and take a Silt Knot. |
| The Pearl Diver | Tideworks | Spend a chosen potion for the named unowned relic. Or pay 35 gold for 5 maximum HP. |
| The Harbor Chapel | Tideworks | Lose 2 maximum HP to upgrade 2 random cards. Or remove a chosen upgraded card to recover 20 HP and gain 3 maximum HP. |
| The Bone Kiln | Kilnward | Give up a chosen relic for 8 maximum HP. Or turn a chosen card into a random class card and take the named potion. |
| The Smelters’ Strike | Kilnward | Take a Silt Knot to upgrade 2 random cards. Or pay 30 gold to recover 10 HP and upgrade 1 random card. |
| The Assay Office | Kilnward | Remove a chosen card for 15 gold and the named potion. Or copy a chosen card and take a Silt Knot. |
| The Cinder Road | Kilnward | Spend a chosen potion for the named upgraded travel card. Or lose 5 HP to upgrade a chosen card and take the named potion. |
| The Hollow Organ | Mute Belfry | Remove a chosen upgraded card for 6 maximum HP. Or lose 2 HP to turn a chosen card into a random class card and gain 3 maximum HP. |
| The Tower Crows | Mute Belfry | Give up a chosen relic for the named upgraded card. Or lose 2 HP for the named potion and 2 maximum HP. |
| The Empty Pews | Mute Belfry | Lose 3 maximum HP to recover 25 HP. Or remove a chosen card for 3 maximum HP. |

- The Cinder Road's porter offers one seeded upgrade from Packframe, Trail Rations, Waystone and Ridge Line. The crows offer one from Briar Screen, Fallow Ward, Inkknife and Forked Gust.
- A heal that comes with a maximum HP cost is shown and paid against the lower maximum, and is refused if it would heal nothing.
- No event in the Mute Belfry pays in gold.

## Four more events in each region

Version 115 adds four events to each region, so the Tideworks and the Kilnward rotate thirteen and the Mute Belfry twelve besides its last bellrope. The room seed determines the event and each offer. Version 114 and older runs keep their rotations.

| Event | Region | Choices |
|---|---|---|
| The Drowned Buoy | Tideworks | Take the named unowned relic and a Silt Knot. Or recover 10 HP. |
| The Net Mender | Tideworks | Spend a chosen potion to upgrade 2 random cards. Or pay 28 gold to upgrade a chosen card. |
| The Customs House | Tideworks | Pay 48 gold for the named unowned relic. Or lose 2 maximum HP to gain 55 gold. |
| The Lighthouse Larder | Tideworks | Recover 14 HP. Or lose 8 HP to add the named upgraded watch card. |
| The Cracked Kiln | Kilnward | Lose 4 HP and 1 maximum HP for the named unowned relic. Or spend a chosen potion for 40 gold. |
| The Glassblowers’ Wager | Kilnward | Lose 5 HP for 15 gold and 1 random upgrade. Or pay 30 gold for the named potion and 1 random upgrade. |
| The Tinder Market | Kilnward | Give up a chosen relic for the named potion, 15 HP and 3 maximum HP. Or recover 9 HP. |
| The Furnace Grate | Kilnward | Lose 2 maximum HP to remove a chosen card. Or lose 3 HP for the named potion. |
| The Rope Loft | Mute Belfry | Lose 3 HP for the named potion and 1 random upgrade. Or lose 2 maximum HP to upgrade a chosen card. |
| The Muffled Bell | Mute Belfry | Lose 3 HP and 3 maximum HP for the named unowned relic. Or gain 10 maximum HP and a Silt Knot. |
| The Alms Box | Mute Belfry | Pay 40 gold to remove a chosen card. Or lose 3 maximum HP to copy a chosen card. |
| The Founder’s Workshop | Mute Belfry | Give up a chosen relic to upgrade 3 random cards. Or recover 9 HP. |

- Every event can be left for free, and you must survive any HP payment.
- No new Mute Belfry event pays in gold. The Alms Box takes gold instead, which is often all that is left to spend it on there.
- The Larder offers one seeded upgrade from Nightwatch Standard, Last Light, Camp Beacon and Signal Fire.
- When a choice costs both HP and maximum HP, its text says your current HP falls only if the lower maximum would still cut it after the HP payment.
- A choice is refused whole if any part of it cannot happen, for example a random upgrade with nothing left to upgrade or a potion with no free slot.

## Mute Belfry events

Version 105 rotates Mute Belfry event rooms among the last bellrope, the region's old three-choice bargain, and eight new events. The room seed determines the event and each offer.

| Event | Choices |
|---|---|
| The Broken Choir | Turn a chosen card into a random class card and recover 9 HP. Or pay 30 gold, and the new card comes upgraded. |
| The Cracked Mould | Lose 5 HP to upgrade 2 random cards. Or pay 24 gold to upgrade a chosen card. |
| The Widow’s Ledger | Pay 36 gold to remove a chosen card and recover 11 HP. Or lose 8 maximum HP for the named unowned relic. |
| The Unlit Window | Pay 24 gold to recover 10 HP and gain 4 maximum HP. Or lose 2 maximum HP for the named potion. |
| The Moth-Eaten Vestments | Spend a chosen potion to recover 12 HP and gain 6 maximum HP. Or lose 5 HP to upgrade a chosen card. Or pay 16 gold to recover 11 HP. |
| The Sleeping Ringer | Lose 12 HP for the named unowned relic. Or lose 4 HP for the named potion. Or recover 10 HP. |
| The Quiet Reliquary | Give up a chosen relic for the named unowned one and recover 10 HP. Or pay 60 gold for the same relic. Or pay 14 gold to recover 11 HP. |
| The Echoing Stair | Pay 24 gold to copy a chosen card. Or lose 4 HP to add the named upgraded neutral card. |

- Every event can be left for free, and you must survive any HP payment.
- Few of these rooms have a merchant after them, so none of the new events pays in gold.
- A changed card becomes a different card from your character's reward pool. Curses can be changed. The result is hidden until it is done, and then the cleared room names it.
- A relic that already paid out when you took it, or that came with a price, cannot be given up at the Reliquary.
- Healing stops at the maximum HP you had before the event raised it.
- Curse and status cards cannot be copied.

## The Drowned Anchorite

Starting in version 63, one fifth of Tideworks elite rooms roll the Drowned Anchorite, checked before the Barnacle Hulk, Wreck Crew, Sexton of Glass and Lockwarden rolls. The Anchorite has 80 HP and cycles a 13-damage attack, 10 Block, three 4-damage hits and 2 Strength.

The Anchorite has Moorings 18. It loses at most 18 HP between the start of one of your turns and the next, from every source including Poison; damage past that is held back and lost. Block it absorbs does not count toward the limit. The panel shows the limit and how much is left this round. The encounter uses the same seeded elite reward table.

## The Barnacle Hulk

Starting in version 60, one quarter of Tideworks elite rooms roll the Barnacle Hulk, checked before the Wreck Crew, Sexton of Glass and Lockwarden rolls. The Hulk has 72 HP and cycles a 12-damage attack, 11 Block, three 4-damage hits and 2 Strength.

The Hulk has Accrete 2 under 5. Each damaging hit of yours whose damage, after Strength, Weak and Vulnerable, is under 5 leaves it 2 Block after the hit lands, if it survives. The threshold is judged before its Block absorbs anything. Poison and Scorch do not accrete. Where the Shellback rewards many small hits, the Hulk rewards few heavy ones. The panel shows the Accrete value and threshold. The encounter uses the same seeded elite reward table.

## The Wreck Crew

Starting in version 57, one third of Tideworks elite rooms roll the Wreck Crew, checked before the Sexton of Glass and Lockwarden split. The Drowned Deckhand and Drowned Bosun have 12 HP each and the Wreck Captain has 46. The Deckhand cycles a 5-damage attack, two 2-damage hits and 4 Block; the Bosun cycles 1 Weak, a 5-damage attack and 4 Block. The Captain cycles a 9-damage attack, two 4-damage hits and Muster.

Muster gives the Captain 5 Block and raises the first fallen crewman, by position, at full HP with no Block or statuses. A raised crewman resumes its pattern where it fell and acts again from the next enemy phase. The intent names the crewman who will rise, including one that Poison or Scorch will kill earlier in the same enemy phase. The fight ends only when all three are down, so defeating the Captain stops any further Muster. The encounter uses the same seeded elite reward table.

## The Lockwarden

Starting in version 42, half of Tideworks elite rooms roll the Lockwarden in place of the Sexton of Glass. The elite has 66 HP and alternates Gatefall, 10 Block and two 6-damage hits. Other rooms and earlier saves retain their encounter selection. Both elites use the same seeded reward table.

Gatefall deals 8 base damage plus 6 for each intact seal. The first seal breaks at 48 HP and the second at 24 HP, reducing the strike from 20 to 14 to 8 before attack modifiers. Block absorbs hits before they can break a seal. Poison and Scorch resolve before the attack, and the forecast includes their damage. A lethal tick stops Gatefall entirely. Cards that would break another seal show the reduced damage while aiming.

## Tideworks events

Version 41 selects from the existing ferryman and three new events when a Tideworks event room opens. Encounter selection and the Cache's stock use room-seeded rolls. Visiting or leaving an event consumes no campaign reward RNG. Kilnward got its own events in version 43 and the Mute Belfry in version 105. Earlier saves use their original offers. From version 105, a run sees every event in a region once before any repeats there.

| Event | First choice | Second choice |
|---|---|---|
| The Silt Sieve | Pay 30 gold to remove a chosen card while at least two remain. | Gain 25 gold and add Silt Knot, an Unplayable Curse, to your deck. |
| The Floodglass Bench | Pay 6 HP to upgrade a chosen eligible card. You must be able to survive the payment. | Pay 18 gold to recover up to 12 missing HP. |
| The Lamplighter’s Cache | Lose 8 maximum HP and take the named unowned relic. Current HP falls only as far as the new cap. | Pay 24 gold for the named potion when there is an empty slot. |

Each event can be left without payment. Removing a card at the Sieve leaves merchant removal prices alone. Silt Knot stays in the campaign deck and clogs a hand when drawn. A normal discard at the end of a combat turn keeps it in circulation until a campaign choice removes it. Deck-index decisions name the exact slot in the save journal. A full belt can be freed while the Cache is open, preserving its stock and price. The Dwindling wages penalty applies to the original six-HP work bargain.

## Brine Leeches

Starting in version 48, one third of ordinary Tideworks fight rooms on displayed floors two and three roll Brine Leeches. The 30-HP Brine Leech acts before the 30-HP Wrack Drudge. The Leech cycles Leech for 6, 6 Block, Leech for 6 and 1 Weak. The Drudge cycles 1 Vulnerable, a 9-damage attack and 8 Block. The encounter shares the ordinary reward table and the shuffle seed of the room it replaces.

Leech is an attack, so Strength, Weak, Vulnerable and the attack oath apply. After it strikes, the Leech regains HP equal to the HP the player lost to it, up to its maximum HP. Damage stopped by Block heals nothing. A Leech that kills the player, or is killed during its own strike, heals nothing. The intent shows the heal against the player's current Block, after the Leech's own Poison and Scorch.

## Tideglass Patrol

Starting in version 40, ordinary Tideworks fights on displayed floors four and six can roll the Tideglass Patrol. Its seeded roll selects it in one quarter of eligible rooms. It shares the ordinary reward table. Earlier campaigns keep their encounter selections. Room paths, bosses, opening fights and later acts use their existing tables.

The 32-HP Tideglass Crawler acts before the 24-HP Silt Lantern. The Crawler cycles through a 6-damage attack, Undertow, 6 Block and Undertow. The Lantern gives it 7 Block after the opening attack, then cycles through a 6-damage attack, a 6-Block Ward and 1 Weak. The Lantern wards itself when the Crawler is gone.

Undertow deals 6 base damage plus one per point of the Crawler’s remaining Block, up to five bonus damage. It reads the Block before the enemy turn clears it. Honed edges adds one base damage. Weak and Vulnerable apply after both adjustments. Chipping below five Block lowers the forecast as each point is removed. Clearing all Block leaves the base attack. Defeating the Lantern stops its future wards, while the Crawler can still use its own Block.

## Apothecary potions

Campaign version 39 expands the potion pool to nine items. Normal and elite drop rates, belt capacity and shop stock size follow their existing rules. Merchants stock two distinct potions. Earlier saves keep their original potion availability and rolls.

| Potion | Price | Effect |
|---|---:|---|
| Brassleaf Cordial | 45 | Gain 1 Strength for the fight, then draw 2 cards. The draw obeys the hand limit. |
| Cinder Salts | 45 | Hit every living enemy for 7 base damage. Block and Glaze can absorb it. Strength, Weak and Vulnerable leave the damage unchanged. |
| Glassroot Tonic | 45 | Gain 2 Dexterity for the fight. It improves Block from cards while effects such as Wardglass and Engraver’s Lens keep their printed amounts. |
| Hush Extract | 35 | Apply 2 Weak to one enemy. Its attack forecast updates immediately. |
| Seambreak Solvent | 40 | Remove up to 12 Block from one enemy, then apply 1 Vulnerable. Removing the last Block can interrupt a charged attack. |
| Verdigris Oil | 35 | Apply 6 Poison to one enemy. Poison deals damage at the start of its turn and declines by one stack. |

## Tinctures

Campaign version 69 adds six more potions to drops and merchant stock, for 15 in all. Version 68 and older journals keep their original potion pool and rolls.

| Potion | Price | Effect |
|---|---:|---|
| Smoke Vial | 40 | Apply 2 Weak to every living enemy. It needs no target. |
| Tarnish Draught | 45 | Apply 2 Vulnerable to every living enemy. It needs no target. |
| Ironwood Sap | 50 | Gain 1 Strength and 1 Dexterity for the fight. |
| Quickwick Oil | 35 | Draw 3 cards. The draw obeys the hand limit. |
| Brine Flask | 40 | Gain 6 Block, then heal 4 HP. Dexterity leaves the Block unchanged. |
| Scorch Powder | 40 | Apply 4 Scorch to every living enemy. Enemy Scorch deals its value at the start of that enemy's turn, then falls by 1. |

A Reflux Smelter returns Weak, Vulnerable or Scorch from an area potion to you, as it does for any other source.

## Distillates

Campaign version 70 adds six more potions to drops and merchant stock, for 21 in all. Version 69 and older journals keep their original potion pool and rolls.

| Potion | Price | Effect |
|---|---:|---|
| Thunder Jar | 45 | Hit every living enemy for 5 base damage, then apply 1 Weak to every enemy still standing. Block can absorb the damage. |
| Copper Tincture | 40 | Gain 1 Energy and 5 Block. Dexterity leaves the Block unchanged. |
| Dawnmilk | 50 | Heal 14 HP. |
| Leech Salve | 40 | Apply 4 Poison to one enemy, then heal 3 HP. |
| Rust Bloom | 40 | Apply 3 Vulnerable to one enemy. |
| Ironroot Tea | 55 | Gain 2 Strength for the fight. |

## Elixirs

Campaign version 71 adds six more potions to drops and merchant stock, for 27 in all. Version 70 and older journals keep their original potion pool and rolls.

| Potion | Price | Effect |
|---|---:|---|
| Rattling Bomb | 55 | Hit every living enemy for 10 base damage. Block can absorb it. Strength, Weak and Vulnerable leave the damage unchanged. |
| Shellwax | 45 | Gain 8 Block, then 1 Dexterity for the fight. The potion's own Block is fixed. |
| Quiet Ink | 45 | Gain 1 Energy and draw 2 cards. The draw obeys the hand limit. |
| Bitter Nettle | 45 | Apply 9 Poison to one enemy. |
| Hearthsalt | 45 | Heal 6 HP and gain 1 Strength for the fight. |
| Cracklewine | 45 | Apply 1 Weak and 1 Vulnerable to every living enemy. It needs no target. |

## Reserve draughts

Campaign version 72 adds the last eight potions to drops and merchant stock, completing the 35-potion pool. Version 71 and older journals keep their original potion pool and rolls.

| Potion | Price | Effect |
|---|---:|---|
| Pewter Draught | 45 | Gain 14 Block. Dexterity leaves it unchanged. |
| Emberwine | 45 | Gain 2 Energy. |
| Bellows Tonic | 45 | Gain 1 Strength for the fight and 6 Block. |
| Glassfly Venom | 40 | Apply 5 Poison and 1 Weak to one enemy. |
| Ashen Phial | 40 | Apply 2 Scorch and 1 Weak to every living enemy. It needs no target. |
| Warden’s Balm | 55 | Heal 10 HP, then gain 1 Dexterity for the fight. |
| Broken Seal | 45 | Remove up to 20 Block from one enemy. Removing the last Block can interrupt a charged attack, as Seambreak Solvent does. |
| Fog Ink | 35 | Gain 4 Block and draw 2 cards. |

Choose an enemy for targeted potions. Escape cancels without consuming the potion or a fight's allowance. An accepted potion resolves in written order, then Wick Coil can draw, and the fight checks for victory. Potions are free to use in Energy and leave played-card counters, Follow and played-card relics alone. A full belt needs an empty slot before claiming a reward or buying a bottle. The remaining bottles carry forward.

## Guild relics

Campaign version 38 adds six shared relics to elite victories, treasure, passage caches and 110-gold merchant stock. The roll selects from unowned relics available to the character. Version 37 and older journals keep their original pools. Each Guild relic can trigger once per combat and becomes ready for the next fight.

| Relic | Effect |
|---|---|
| Engraver’s Lens | Gain 4 Block after playing the first upgraded card. Dexterity affects the card's own Block and leaves the relic's 4 Block fixed. |
| Fracture Gauge | Draw 1 after the first played card removes the last point of an enemy's Block. Both damage absorbed by Block and direct Block removal qualify. |
| Night Glass | Gain 1 Energy after playing the first card with Retain. It can trigger on the turn you draw that card. |
| Rout Standard | Gain 1 Energy the first time a played card defeats an enemy while another enemy is still alive after that card resolves. |
| Third Bell | Gain 1 Strength at the start of player turn three, after the normal draw and before Omens resolve. |
| Wick Coil | Draw 2 after the first successfully used potion finishes resolving. The normal ten-card hand limit still applies. |

## Curio relics

Campaign version 66 adds six more shared relics to the same pools, for 18 in all. Version 65 and older journals keep their original pools. Each Curio relic triggers once per combat. Relics that share a trigger resolve one after another in the order they were acquired.

| Relic | Effect |
|---|---|
| Lead Sounding | Gain 6 Block at the start of each fight, after the opening draw, so it lasts through the first enemy turn. |
| Tarnished Pin | At the start of each fight, every living enemy gains 1 Vulnerable. A Reflux Smelter returns 1 Vulnerable to you. |
| Tally Wheel | Draw 2 more at the start of player turn two, after the normal draw and before Omens resolve. The hand limit still applies. |
| Breach Wedge | Gain 5 Block after the first played card removes the last point of an enemy's Block, as Fracture Gauge judges it. |
| Ember Bead | Gain 1 Strength after playing the first Power. |
| Cork Float | Gain 6 Block after the first successfully used potion finishes resolving. |

## Chandler relics

Campaign version 67 adds six more shared relics to the same pools, for 24 in all. Version 66 and older journals keep their original pools. Each Chandler relic triggers once per combat.

| Relic | Effect |
|---|---|
| Ropewalk Knot | Draw 1 after the first Skill you play finishes resolving. Status and Curse cards do not count. |
| Sexton’s Coin | Heal 4 HP the first time a card you play defeats an enemy, including the blow that wins the fight. Poison and other deaths outside your plays do not count. |
| Fourth Chime | Gain 2 Energy at the start of player turn four, after the normal draw and before Omens resolve. |
| Brass Thimble | Start each fight with 1 Dexterity. |
| Soot Lantern | At the start of each fight, every living enemy gains 1 Weak. A Reflux Smelter returns 1 Weak to you. |
| Mended Bellrope | Heal 3 HP at the start of player turn three. |

## Tinker relics

Campaign version 68 adds six more shared relics to the same pools, for 30 in all. Version 67 and older journals keep their original pools. Each Tinker relic triggers once per combat.

| Relic | Effect |
|---|---|
| Gaffer’s Glove | Gain 4 Block after the first Attack you play finishes resolving. |
| Tinder Pouch | At the start of each fight, every living enemy gains 2 Scorch. Enemy Scorch deals its value at the start of that enemy's turn, after its Block clears, then falls by 1. A Reflux Smelter returns 2 Scorch to you. |
| Fog Horn | Gain 10 Block at the start of player turn four, after that turn's Block is cleared. |
| Cinder Tongs | Draw 1 after the first played card that Exhausts. It shares the trigger with Copper Latch, and both resolve in the order they were acquired. |
| Tattered Pennant | Gain 8 Block the first time a played card defeats an enemy while another enemy still stands, as Rout Standard judges it. |
| Pilgrim’s Candle | Draw 2 the first time a card you play defeats an enemy, including the last one. |

## Shipwright relics

Campaign version 73 adds six more shared relics to the same pools, for 36 in all. Version 72 and older journals keep their original pools. Each Shipwright relic triggers once per combat.

| Relic | Effect |
|---|---|
| Salted Ledger | Draw 2 more cards at the start of each fight, after the opening hand. The hand limit still applies. |
| Keel Plank | Gain 8 Block at the start of player turn two, after that turn's Block is cleared. |
| Gallows Chalk | Gain 1 Strength the first time a card you play defeats an enemy. |
| Chimework Spring | Gain 1 Energy after the first Power you play. |
| Rivet Pouch | After the first Attack you play finishes resolving, every living enemy gains 1 Vulnerable. |
| Ash Circlet | At the start of player turn three, every living enemy gains 3 Scorch. Enemy Scorch burns at the start of that enemy's turn. |

## Harbor relics

Campaign version 74 adds six more shared relics to the same pools, for 42 in all. Version 73 and older journals keep their original pools. Each Harbor relic triggers once per combat.

| Relic | Effect |
|---|---|
| Lantern Wick | Draw 1 after the first played card with Retain, alongside Night Glass. |
| Harbor Bell | Gain 1 Strength at the start of player turn four, after the normal draw and before Omens resolve. |
| Tallow Seal | Gain 1 Energy after the first played card removes the last point of an enemy's Block, as Fracture Gauge judges it. |
| Mooring Hook | Gain 1 Strength after the first successfully used potion finishes resolving. |
| Tide Quill | Draw 1 after the first upgraded card you play. |
| Slate Charm | At the start of player turn two, every living enemy gains 1 Weak. |

## Lamplighter relics

Campaign version 75 adds six more shared relics to the same pools, for 48 in all. Version 74 and older journals keep their original pools. Each Lamplighter relic triggers once per combat.

| Relic | Effect |
|---|---|
| Wick Trimmer | Gain 6 Block after the first played card that Exhausts. |
| Lamp Oil | Heal 3 HP after the first Skill you play. Healing never exceeds maximum HP. |
| Lamplighter’s Pole | Gain 1 Energy at the start of player turn three. |
| Oilcloth | Draw 2 at the start of player turn four. The hand limit still applies. |
| Soapstone | At the start of each fight, every enemy gains 2 Poison. Enemy Poison ticks at the start of that enemy's turn. |
| Chain Link | The first time a played card defeats an enemy while another still stands, gain 5 Block, then draw 1. |

## Surveyor relics

Campaign version 76 adds six more shared relics to the same pools, for 54 in all. Version 75 and older journals keep their original pools. Each Surveyor relic triggers once per combat.

| Relic | Effect |
|---|---|
| Map Pin | Gain 5 Block after the first Skill you play. |
| Tally Stick | Gain 1 Energy at the start of player turn two. |
| Brine Jar | The first time a played card removes an enemy's last Block, every living enemy gains 3 Poison. |
| Surveyor’s Rope | Heal 5 HP the first time a card you play defeats an enemy, including the last one. |
| Drift Glass | Gain 1 Energy after the first successfully used potion in combat. |
| Stern Lamp | Gain 10 Block at the start of player turn three, after that turn's Block is cleared. |

## Ferry relics

Campaign version 77 adds six more shared relics to the same pools, for 60 in all. Version 76 and older journals keep their original pools. Each Ferry relic triggers once per combat. From this batch on, the combat suite rejects a new relic whose trigger and kinds of effect match another relic, even with different amounts. Two earlier pairs, Spare Ratchet with Salted Ledger and Sexton's Coin with Surveyor's Rope, are grandfathered so saved runs keep their rules.

| Relic | Effect |
|---|---|
| Rope Ladder | Draw 2 after the first Power you play. |
| River Stone | At the start of player turn four, every living enemy gains 2 Weak. |
| Ferryman’s Lantern | Gain 6 Block after the first played card with Retain. |
| Eelskin | Gain 1 Energy after the first upgraded card you play. |
| Lock Keeper | Gain 1 Strength the first time a played card removes an enemy's last Block. |
| Oarlock | Draw 1 after the first Attack you play. |

## Weir relics

Campaign version 78 adds six more shared relics to the same pools, for 66 in all. Version 77 and older journals keep their original pools. Each Weir relic triggers once per combat.

| Relic | Effect |
|---|---|
| Cinder Anvil | Gain 1 Strength after the first played card that Exhausts. |
| Hymn Book | Gain 1 Energy after the first Skill you play. |
| Toll Rope | Gain 1 Energy after the first Attack you play. |
| Barnacle | Gain 8 Block the first time a card you play defeats an enemy, including the last one. |
| Weir Stone | At the start of player turn two, every living enemy gains 3 Poison. Enemy Poison ticks at the start of that enemy's turn. |
| Salvage Hook | Gain 1 Strength after the first upgraded card you play. |

## Watch relics

Campaign version 79 adds six more shared relics to the same pools, for 72 in all. Version 78 and older journals keep their original pools. Each Watch relic triggers once per combat.

| Relic | Effect |
|---|---|
| Ragged Banner | Gain 1 Strength the first time a played card defeats an enemy while another still stands. |
| Hearth Brick | Heal 4 HP after the first Power you play. Healing never exceeds maximum HP. |
| Patience Stone | Gain 1 Strength after the first played card with Retain. |
| Watch Glass | Draw 2 at the start of player turn three. The hand limit still applies. |
| Salve Cork | Heal 5 HP after the first successfully used potion in combat. |
| Burnisher | After the first upgraded card you play, every living enemy gains 1 Vulnerable. |

## Keeper relics

Campaign version 80 adds two relic triggers and six shared relics that use them, for 78 relics in all. Version 79 and older journals keep their original pools. Each Keeper relic triggers once per combat.

- **Unspent Energy:** when you end a turn with at least 1 Energy left, these relics resolve first, before Vigils, discards and enemy turns. Block gained this way lasts through the enemy turns.
- **Enemy wound:** after an enemy finishes its turn, if your HP is lower than when that enemy began, these relics resolve before the next enemy acts.
- Neither trigger may draw cards or give Energy, since both would be lost before your next turn.

| Relic | Effect |
|---|---|
| Banked Ember | The first time you end a turn with unspent Energy, gain 8 Block. |
| Miser’s Purse | The first time you end a turn with unspent Energy, gain 1 Strength. |
| Slack Tide | The first time you end a turn with unspent Energy, every living enemy gains 1 Weak. |
| Grudge Knot | The first time an enemy's turn costs you HP, gain 1 Strength. |
| Bruise Salve | The first time an enemy's turn costs you HP, heal 4 HP. |
| Shell Plate | The first time an enemy's turn costs you HP, gain 6 Block. |

## Mill relics

Campaign version 81 adds a reshuffle trigger and six shared relics that use it, for 84 relics in all. Version 80 and older journals keep their original pools. A reshuffle happens when you must draw from an empty draw pile and your discard pile is shuffled into it. These relics resolve once the draw that caused it has finished: at the start of a turn, after that turn's normal draw; during a card, after the card's effects finish. Each triggers once per combat.

| Relic | Effect on the first reshuffle |
|---|---|
| Deckhand’s Glove | Draw 2. |
| Turnstone | Gain 1 Energy. |
| Millwheel | Gain 7 Block. |
| Spindle | Gain 1 Strength. |
| Silt Sieve | Every living enemy gains 3 Poison. |
| Loom Shuttle | Heal 4 HP. |

## Brink relics

Campaign version 82 adds a half-HP trigger and six shared relics that use it, for 90 relics in all. Version 81 and older journals keep their original pools. Each Brink relic triggers once per combat, the first time you are at or below half your maximum HP and still alive.

- If you start a fight at or below half HP, they resolve right after combat-start relics.
- If a card, potion or Tower Clock strike drops you there, they resolve before that command finishes.
- If an enemy drops you there, they resolve after that enemy's whole turn, including the countdown of its statuses. Block gained then protects only against enemies still to act. Enemies still to act will count their new Weak or Vulnerable down by one at the end of their own turn, as usual.
- They may not draw cards or give Energy.

| Relic | Effect |
|---|---|
| Last Candle | Heal 6 HP. |
| Splinted Shield | Gain 10 Block. |
| Blood Oath | Gain 2 Strength. |
| Hollow Bell | Every living enemy gains 2 Weak. |
| Rusted Nail | Every living enemy gains 2 Vulnerable. |
| Tar Cloak | Gain 2 Dexterity. |

## Ward relics

Campaign version 83 adds a debuff trigger and six shared relics that use it, for 96 relics in all. Version 82 and older journals keep their original pools. Each Ward relic triggers once per combat, the first time you gain Weak, Vulnerable, Poison or Scorch from any source. They resolve on the same schedule as Brink relics:
- An enemy's debuff resolves them after that enemy's whole turn.
- A debuff during a card or potion, such as Scorch from a Mantle, resolves them before that command finishes.
- Weak you start a fight with resolves them before your first turn begins.

They may not draw cards or give Energy. If Thorn Collar's damage defeats the last enemy, you win at once, before any Poison or Scorch on you ticks.

| Relic | Effect |
|---|---|
| Salt Ward | Remove up to 2 of each of your Weak, Vulnerable, Poison and Scorch. |
| Thorn Collar | Deal 6 damage to every enemy, through Block. |
| Lead Lining | Gain 1 Dexterity. |
| Spite Thorn | Gain 1 Strength. |
| Bitter Root | Heal 5 HP. |
| Gall Stone | Every living enemy gains 3 Poison. |

## Rival relics

Campaign version 84 adds an enemy-Strength trigger and six shared relics that use it, for 102 relics in all. Version 83 and older journals keep their original pools. Each Rival relic triggers once per combat, the first time any enemy gains Strength. When they resolve depends on where the Strength came from:
- From an enemy's own move: after that enemy's whole turn.
- From a Watchman's Vigil at the end of your turn: before any enemy acts.
- During a card, such as a Molten core or a grieving ally: before that card's command finishes.
- At the start of your turn: before the command finishes.

They may not draw cards or give Energy. Hush Weight leaves negative Strength alone, and Strength an enemy gains after it has fired is not removed.

| Relic | Effect |
|---|---|
| Hush Weight | Every living enemy loses up to 2 Strength. |
| Damping Cloth | Every living enemy gains 2 Weak. |
| Rival’s Mark | Gain 2 Strength. |
| Steady Hand | Gain 1 Dexterity. |
| Challenge Coin | Deal 5 damage to every enemy, through Block. |
| Mender’s Thread | Heal 5 HP. |

## Pocket relics

Campaign version 85 adds a fourth-card trigger and six shared relics that use it, for 108 relics in all. Version 84 and older journals keep their original pools. Each Pocket relic triggers once per combat, the first time you play a fourth card in one turn. The count restarts every turn, potions do not count, and unused Pocket relics show the count beside their name. They resolve after the fourth card's own effects and other card-play relics.

| Relic | Effect |
|---|---|
| Lining Pocket | Draw 2 cards. |
| Second Bellows | Gain 1 Energy. |
| Open Palm | Gain 8 Block. |
| Empty Scabbard | Gain 1 Strength. |
| Last Ember | Deal 6 damage to every enemy, through Block. |
| Quiet Tithe | Heal 4 HP. |

If a relic's damage bursts a Husk and kills you, the fight is lost and no later relic on that trigger resolves.

## Wayfarer relics

Campaign version 86 adds six relics that pay out in the campaign instead of in combat, for 114 relics in all. Version 85 and older journals keep their original pools. They work every time, not once, and never do anything inside a fight. Healing stops at maximum HP. The room text names each payout.

| Relic | Effect |
|---|---|
| Toll Purse | Gain 35 gold on reaching a merchant, before you shop. |
| Roadside Cairn | Heal 8 HP on reaching an event, before its choices are offered. |
| Bedding Roll | Resting heals 8 more HP. The rest button shows the full amount. |
| Whetstone Kit | Upgrading at a rest site also heals 10 HP, after any oath's HP cost. |
| Pilgrim’s Flask | Heal 2 HP after each fight won in the three acts. The optional Underworks trial ends the run, so it pays nothing there. |
| Bounty Ledger | Gain 40 more gold for defeating an elite encounter. An elite that awards the Ledger does not also pay it. |

## Satchel relics

Campaign version 87 adds six relics that act once, at the moment you take them, for 120 relics in all. Version 86 and older journals keep their original pools. This applies to every source: elites, boss caches, treasure, merchants and events. Random upgrades and potions roll from the room's seed, so they do not change later rewards. If a relic finds nothing to heal, fill or upgrade, the room text says it had no effect.

| Relic | Effect on pickup |
|---|---|
| Stout Thread | Gain 8 maximum HP and 8 HP. |
| Sealed Purse | Gain 90 gold. |
| Grinder’s Gift | Upgrade 2 random cards that are not yet upgraded. |
| Deep Sash | Gain 1 potion slot, also under the Short belt oath. |
| Crate of Vials | Fill up to 2 empty potion slots with random potions. |
| Warm Ladle | Heal 24 HP, up to your maximum. |

## Breakwater relics

Campaign version 88 adds six relics that reward a full block, for 126 relics in all. Version 87 and older journals keep their original pools. They trigger once per combat, the first time enemies deal you damage during their turn and Block stops every point of it. Damage during your own turn, such as a Tower Clock striking at Midnight, is not part of the enemies' turn. A turn without enemy damage does not count, and neither does one where damage reached HP and was healed back. The effects resolve at the start of your next turn, after that turn's draw and before Omens.

| Relic | Effect on your next turn |
|---|---|
| Breakwater Bell | Gain 1 Energy. |
| Harbor Log | Draw 2 more cards. |
| Unbowed Crest | Gain 1 Strength. |
| Answering Hammer | Deal 8 damage to every enemy. Your Block is already gone, so a Husk it kills bursts against your HP. |
| Opened Guard | Give every enemy 2 Vulnerable. |
| Seasoned Planks | Gain 1 Dexterity. |

## Abacus relics

Campaign version 89 adds six relics that count, for 132 relics in all. Version 88 and older journals keep their original pools. Each counts for the whole fight, pays out every time its count fills, and then starts over, so it is never spent. Counts begin at 0 each fight. The relic list shows progress such as "Striker's Count (3/5)". When you hold more than six relics, the collapsed list still shows up to five counts in progress.

A card counts after its own effects resolve. The card that wins the fight triggers no payout. Cards that Exhaust without being played do not count for Ash Pips.

| Relic | Counts | Payout |
|---|---|---|
| Striker’s Count | Every fifth Attack | Gain 1 Strength. |
| Knotted Cord | Every fifth Skill | Gain 1 Dexterity. |
| Bead Abacus | Every eighth card | Gain 1 Energy. |
| Ash Pips | Every second played card that Exhausts | Gain 5 Block. |
| Scored Tablet | Every second upgraded card | Draw 1 card. |
| Water Clock | Every third turn | Deal 6 damage to every enemy as the turn starts, before Omens. A Husk it kills bursts against your HP. |

## Bargain relics

Campaign version 90 adds six bargains, for 138 relics in all. Each pairs a strong effect with a cost. After an act boss, the passage offers one bargain as a third choice next to healing and the ordinary relic. Bargains appear nowhere else, so you never receive one without choosing it. The offer rolls from the room's seed and does not change other rewards. Version 89 and older journals have no bargains.

| Relic | Effect | Cost |
|---|---|---|
| Overwound Spring | Gain 1 more Energy each turn. | Every enemy starts each fight with 2 Strength. |
| Bottomless Satchel | Draw 1 more card each turn. | Lose 3 HP at the start of each fight, but never your last. |
| Glass Heart | Start each fight with 3 Strength. | Lose 14 maximum HP when you take it. |
| Leaden Anchor | Start each fight with 10 Block and 2 Dexterity. | Also start with 2 Weak. |
| Debtor’s Seal | Gain 220 gold when you take it. | Resting heals 8 less HP. |
| Hungry Grindstone | Upgrade 4 random cards when you take it. | Lose all your gold. |

Costs apply before the first turn and do not count as gaining Weak or enemies gaining Strength for other relics. A fight that opens at or below half HP, including after the Satchel's cost, still triggers the half-HP relics. An enemy raised during a fight does not receive the Spring's Strength.

If you are at full health and every card is upgraded, a rest site now lets you move on.

## Character relics

Campaign version 91 adds three relics for each character, for 150 relics in all. Only that character can find them. From version 91, each of a character's own relics is four times as likely to be drawn as a shared relic. Version 90 and older journals keep their original odds.

| Character | Relic | Effect |
|---|---|---|
| Bellkeeper | Cracked Tongue | Each card you play that removes an enemy's last Block also deals 4 damage to every enemy. |
| Bellkeeper | Furnace Roll | Every third card you play that Exhausts in a combat, gain 1 Energy, at most once each turn. |
| Bellkeeper | Cinder Apron | At the start of each turn, gain 1 Block for each card in your Exhaust pile, up to 6. |
| Glasswright | Slow Kiln | At the start of each turn, gain 1 Heat. |
| Glasswright | Annealing Fork | Every fourth Heat you spend in a combat, draw 1 card. |
| Glasswright | Crucible Lid | Whenever you end your turn with 4 or more Heat, gain 5 Block. |
| Mothbinder | Silk Bobbin | Every third card that Follows in a combat, gain 1 Energy. |
| Mothbinder | Wing Dust | Every second card that Follows in a combat, give every enemy 2 Poison. |
| Mothbinder | Twin Spool | Each turn starts as if you had just played a Skill, so the first card can Follow. |
| Starreader | Star Chart | Whenever one of your Omens resolves, gain 3 Block. |
| Starreader | Folded Almanac | Start each fight with an Omen set: gain 1 Energy and draw 1 card. |
| Starreader | Second Sight | Whenever you Unseal an Omen, draw 1 card. |

Cracked Tongue pays once per card, even if the card breaks several enemies. A card with several Follow effects counts once. When several Omens resolve at the start of a turn, Star Chart pays after the last one. The Omen set by Folded Almanac does not count as setting your first Omen for Dawn Compass.

## Clockwork relics

Campaign version 123 retires the 33 shared relics introduced through version 73 and adds 34 Clockwork relics in their place, for 151 relics in new runs. Version 122 and older journals keep their original pools and relic rules. The first eight are rule relics: they have no trigger and change a rule for the whole fight. The rest act on a fixed turn or the first time something happens in a fight. "The enemy with the most HP" is chosen when the effect resolves; a sleeping enemy skips its next move and shows "Asleep" as its intent.

| Relic | Effect |
| --- | --- |
| Borrowed Hour | Energy you leave unspent at the end of your turn comes back doubled two turns later, up to 6. |
| Twice-Brewed Cork | The first potion you drink each fight works twice. |
| Inverted Prism | Whenever your own cards or potions make you lose HP, gain twice that much Block. |
| Shepherd's Crook | When your damage kills an enemy, the damage left over hits the enemy with the least HP. |
| Resonance Fork | The 5th card you play each turn resolves a second time. |
| Grudge Mirror | When an enemy's attack makes you lose HP, deal that much damage back to it. |
| Overflow Valve | At the end of your turn, deal damage to every enemy equal to your Block above 10, up to 12. |
| Glass Lung | At the end of your turn, gain 2 Block for each card still in your hand. |
| Gilded Pendulum | On odd turns, draw 1 more card. On even turns, gain 5 Block. |
| Stopped Clock | On turn 4, every enemy sleeps through its next move. |
| Mirror Shard | At the start of each fight, copy the costliest card in your hand. The copy costs 0 and is exhausted. |
| Quicksilver Thimble | On turn 2, cards in your hand cost 1 less that turn. |
| Amber Locket | On turn 3, keep your whole hand at the end of the turn. |
| Tick Metronome | Gain 1 Block each time you play a card. |
| Slow Fuse | At the start of each fight, light a fuse: deal 4 damage to every enemy at the start of each of your next 5 turns. |
| Weathervane | At the start of your turn, gain 3 Block for each enemy that intends to attack. |
| Turncoat Mask | The first time you are debuffed each fight, give the enemy with the most HP 1 Weak and 1 Vulnerable, then move all your debuffs onto it. |
| Lullaby Box | The first time you fall to half HP each fight, the enemy with the most HP sleeps through its next move. |
| Kinship Knot | On turn 2, gain 1 Energy for each different card type in your hand. |
| Leech Clasp | The first time an enemy gains Strength each fight, take 2 Strength from the enemy with the most HP. |
| Mending Hourglass | The first time you fall to half HP each fight, heal the HP you lost since the start of your last turn, at least 5 and up to 15. |
| Captured Squall | After your first potion each fight, deal 10 damage to every enemy at the start of your next turn. |
| Encore Ribbon | Every 7th card you play resolves a second time. |
| Plumb Line | At the start of your turn, deal 4 damage to the enemy with the most HP. |
| Promissory Note | At the start of each fight, gain 2 Energy. Next turn, start with 1 less Energy. |
| Dog-Eared Calendar | On turn 3, every card you played last turn returns to your hand. They cost 0 that turn. |
| Lye Pouch | At the start of each fight, exhaust every Status and Curse in your piles and gain 3 Block for each. |
| Flint Kiss | After you play your first Power each fight, gain 2 Energy at the start of your next turn. |
| Rising Spur | The first time enemies hit only your Block in a round, gain 1 Strength plus 1 for each turn so far, up to 4. |
| Pressed Flower | After you play your first Retain card each fight, keep your whole hand at the end of that turn. |
| Gleaner's Needle | After your first kill each fight, heal 2 HP plus 1 for each card you have played this fight, up to 10. |
| Two-Faced Coin | On turn 2, heal 8 if you are at half HP or less. Otherwise gain 8 Block. |
| Pry Bar | After you play your first Attack each fight, remove all Block from the enemy with the most HP, then deal 4 damage plus the Block removed to it. |
| Pickpocket's Glove | After your first kill each fight, draw cards until you hold 6. |

## Rule-bending cards

From campaign version 132 every enemy starts with 130% of its listed HP, rounded, and each enemy attack deals 1 more damage on top of the Oath's bonus (12 at most). The Mothbinder starts with 46 HP and the Starreader with 77; the Bellkeeper keeps 64 and the Glasswright 66.

From campaign version 133 the toughness depends on the act: act 1 enemies have their listed HP and no extra damage, act 2 enemies have 130% HP and 1 more damage, and act 3 enemies have 200% HP and 4 more damage, all on top of the Oath (12 extra damage at most). The Mothbinder starts with 42 HP.

From campaign version 128 the Mothbinder's cards bend the rules of a fight, from version 129 the Glasswright's, from version 130 the Starreader's and from version 131 the Bellkeeper's. Older journals keep their old card values through `card_revisions.gd`.  The new card effects are:

| Effect | What it does |
|---|---|
| Mirror | The next hit on you, or the next few, goes back at the enemy that swung it instead of at you. Mirror ends when your turn starts. |
| Turncoat | The target's attacks this round hit its living ally with the most HP. With no ally left, it hits itself. |
| Intent hit | Deal the printed damage plus the damage the target intends this turn. |
| Intent block | Gain the printed Block plus all the damage enemies intend this turn, up to the cap. |
| Loan | Draw now; next turn you draw that many fewer (at least 1). |
| Autoplay | Play the top card of your draw pile free. A power goes to your hand free; a status or curse goes to the discard. |
| Rewind | Put the last discarded cards back on top of your draw pile. |
| Hatch | Every Pupated card returns at once, upgraded and free. |
| Morph | The rightmost cards in hand turn into random upgraded cards of your character and the named rarity. They vanish when played. The fight's seed picks them. |
| Undying Rot | Enemy Poison deals its damage but no longer counts down. |
| Follow memory | Follow and Patterns still see the last card of your previous turn. |
| Rot guard | Gain Block plus 1 per Poison on all enemies, up to the cap. |
| Block to Poison | The target's Block is stripped and becomes that much Poison. |
| Twin | The next card you play this turn resolves twice. The twinned card cannot twin itself. |
| Swap Block | You and the target trade Block. |
| Refract | Your next Attack, or the next few, hits every enemy instead of one. Refract ends when your turn starts. |
| Fate | Mark an enemy. At your next dawn, after any Omens, it loses again all the HP it lost since the mark, up to the card's cap. Block does not stop it. |

From version 130 an Omen can also hold Mirror, Twin, Refract, Autoplay, Intent hit or Fate, so the bend lands at the next dawn. Some cards also use effects from the relics and potions, such as skipping an enemy's move, keeping your hand, returning last turn's cards free, stealing Strength, doubling your Block, firing your Block at every enemy, replaying your last card or upgrading your hand. Those work exactly as they do on a relic or potion.

## Kindred relics

Campaign version 127 retires the six bargains from version 90 and the twelve character relics from version 91, and adds 18 Kindred relics. The starting relics stay. Version 126 and older journals keep their original pools. Each character's three relics appear only for that character, four times as often as a shared relic. The six bargains are offered only at boss passages, and each has the cost written on it; a boss never offers a retired bargain.

| Relic | Effect |
| --- | --- |
| Echo Clapper | Cards you Recast come back upgraded for the rest of the fight. |
| Splinter Quiver | Whenever an enemy dies, add 2 Copper Splinters to your hand. |
| Tolling Hammer | Whenever you apply Vulnerable to an enemy, apply 1 more. |
| Shardstorm Lens | Whenever you play a Glass Shard, deal 2 damage to every enemy. |
| Overheated Core | Heat you would gain past your limit deals 3 damage per Heat to the enemy with the most HP. |
| Mirror Kiln | Whenever a Glass Shard is exhausted, gain 1 Heat. |
| Silk Loom | Whenever you complete a Pattern, Pupate the top card of your discard pile for 1 turn. |
| Carrion Bloom | When a poisoned enemy dies, every other enemy gains its Poison. |
| Chrysalis Pin | Whenever a card emerges from Pupate, draw 1 card. |
| Candle Stub | Whenever you Burn Omens, gain 3 Block for each Omen burnt. |
| Tallow Crown | Whenever you set an Omen, Wax every waiting Omen by 1. |
| Eclipse Glass | When your last waiting Omen resolves, it resolves twice. |
| Red Ledger | Your attack hits deal half again as much damage. Cost: start each fight with 2 Weak. |
| Twinned Soul | The first card you play each turn resolves a second time. Cost: lose 12 maximum HP when you take this. |
| Debt Collector | Whenever an enemy dies, gain 1 Energy and draw 2 cards. Cost: resting heals 8 less HP. |
| Glutton's Spoon | When you take this, add copies of 3 random cards in your deck that are not starting Strikes or Defends. Cost: resting heals 10 less HP. |
| Hermit's Lantern | When you take this, remove 5 random starting Strike or Defend cards from your deck. Cost: lose all your gold. |
| Sleepless Eye | At the start of your turn, gain 2 Block for each card in your hand. Cost: every enemy starts each fight with 2 Strength. |

## Wayside relics

Campaign version 126 retires the 24 shared relics introduced in versions 86 to 89 and adds 24 Wayside relics in their place. Version 125 and older journals keep their original pools and relic rules. The first twelve act between fights. From version 126 relics on merchant, event, rest and victory triggers may also raise maximum HP, upgrade cards, fill potion slots, remove a starting Strike or Defend (never below 5 cards), or copy a card that is not one. The next six are rule relics; the last six act on a first event or a running count.

| Relic | Effect |
| --- | --- |
| Peddler's Scale | Whenever you reach a merchant, upgrade a random card in your deck. |
| Merchant's Satchel | Whenever you reach a merchant, fill up to 2 empty potion slots with random potions. |
| Storyteller's Coin | Whenever you reach an event, gain 3 maximum HP. |
| Ash Pillow | Whenever you rest to recover, also remove a random starting Strike or Defend card from your deck. |
| Smith's Apron | Whenever you upgrade a card at a rest site, also upgrade a random card in your deck. |
| Notched Belt | Whenever you win a fight, gain 1 maximum HP. |
| Trophy Hook | Whenever you defeat an elite encounter, add a copy of a random card in your deck that is not a starting Strike or Defend. |
| Bandolier of Spoils | Whenever you defeat an elite encounter, fill an empty potion slot with a random potion. |
| Twin Mold | When you take this, add copies of 2 random cards in your deck that are not starting Strikes or Defends. |
| Pruning Knife | When you take this, remove 3 random starting Strike or Defend cards from your deck. |
| Heirloom Thread | When you take this, gain 1 potion slot and fill an empty slot with a random potion. |
| Tinker's Bundle | When you take this, upgrade 2 random cards in your deck and heal 10 HP. |
| Steady Drip | Enemy Poison only wears down on odd turns. |
| Sapper's Ring | Your attack hits count double against enemy Block. |
| Pinfeather Charm | Whenever you play a card that costs 0, gain 2 Block. |
| Overcharge Coil | At the end of your turn, deal 4 damage to the enemy with the most HP for each unspent Energy. |
| Stoic Mask | While you have no Block, enemy attack hits deal 2 less damage to you. |
| Spite Lens | Whenever you gain Weak or Vulnerable, every enemy gains the same. |
| Victor's Mantle | After your first kill each fight, gain 2 Block for each card in your hand. |
| Alchemist's Whet | After your first potion each fight, upgrade every card in your hand for the rest of the fight. |
| Crowbar | After your first Attack each fight, take all Block from the enemy holding the most Block. |
| Reaver's Hook | The first time an enemy gains Strength each fight, take all Block from the enemy holding the most Block. |
| Fourth Watch Quilt | On turn 4, gain 3 Block for each card in your hand. |
| Breaker's Whet | Every 3rd time you break an enemy's Block in a fight, upgrade every card in your hand for the rest of the fight. |

## Lantern relics

Campaign version 125 retires the 36 shared relics introduced in versions 80 to 85 and adds 36 Lantern relics in their place, so new runs still offer 151 relics. Version 124 and older journals keep their original pools and relic rules. The first ten are rule relics; the rest act on a set turn, a first event or a running count. Three new effect kinds arrive with them: upgrading the whole hand for the fight, Block for each card in hand, and taking an enemy's Block.

| Relic | Effect |
| --- | --- |
| Spillway | Healing past your maximum HP becomes Block instead. |
| Quickwater Charm | Your Weak, Vulnerable, Poison and Scorch wear off twice as fast. |
| Steeping Jar | Each attack hit from a card you Retained deals 3 more damage for each turn you held it. |
| Spinning Top | When you play the last card in your hand, draw 2 cards. Twice each turn. |
| Dinner Gong | At the end of your turn, deal 1 damage to every enemy for each card you played this turn. |
| Second Shadow | The first time you would die each fight, you stay at 1 HP and gain 15 Block instead. |
| Cracked Loupe | Vulnerable enemies take 75% more damage from your attacks instead of 50%. |
| Numbing Net | Enemies that have Poison deal 2 less damage with each hit. |
| Ember Heart | Whenever you heal, deal that much damage to the enemy with the most HP. |
| Glass Knuckles | Your attack hits deal 2 more damage. Enemy attack hits deal 1 more damage to you. |
| Whetstone Ring | On turn 2, upgrade every card in your hand for the rest of the fight. |
| Smith's Tongs | The first time your discard pile is shuffled into your draw pile each fight, upgrade every card in your hand for the rest of the fight. |
| Tempering Oil | After your first Power each fight, upgrade every card in your hand for the rest of the fight. |
| Cinder Whet | Every 4th card you exhaust in a fight, upgrade every card in your hand for the rest of the fight. |
| Magpie Hook | At the start of your turn, take all Block from the enemy holding the most Block. |
| Quilted Vest | At the start of your turn, gain 1 Block for each card in your hand. |
| Saver's Quilt | The first time you end a turn with unspent Energy each fight, gain 3 Block for each card in your hand. |
| Spiteful Needle | The first time you are debuffed each fight, take 2 Strength from the enemy with the most HP. |
| Ironwood Splint | The first time you fall to half HP each fight, gain 1 Strength plus 1 for each turn so far, up to 4. |
| Lull Chime | Every 10th card you play in a fight, every enemy sleeps through its next move. |
| Doubled Seal | The first Skill you play each fight resolves a second time. |
| Soot Stencil | After your first card that Exhausts each fight, copy the costliest card in your hand. The copy costs 0 and is exhausted. |
| Second Helping | After your first kill each fight, every card you played last turn returns to your hand. They cost 0 that turn. |
| Pall Cloth | The first time you kill an enemy while another still stands each fight, every enemy sleeps through its next move. |
| Poppy Stopper | After your first potion each fight, every enemy sleeps through its next move. |
| Gilded Stencil | After the first upgraded card you play each fight, copy the costliest card in your hand. The copy costs 0 and is exhausted. |
| Breaker's Due | The first time you break an enemy's Block each fight, take 2 Strength from the enemy with the most HP. |
| Unbroken Seal | The first time your Block stops every hit in a round each fight, the cards in your hand cost 1 less on your next turn. |
| Counting Sheep | The first time you play a fourth card in one turn each fight, the enemy with the most HP sleeps through its next move. |
| Siesta Bell | On turn 3, the enemy with the most HP sleeps through its next move. |
| Pyre Clock | On turn 4, exhaust your hand and deal 4 damage to every enemy for each card. |
| Morning Whetstone | At the start of each fight, upgrade every card in your opening hand for the rest of the fight. |
| Scribe's Bead | Every 5th Skill you play in a fight, the cards in your hand cost 1 less that turn. |
| Stunning Weight | Every 5th Attack you play in a fight, the enemy with the most HP sleeps through its next move. |
| Siege Ledger | Every 2nd time you break an enemy's Block in a fight, take 1 Strength from the enemy with the most HP. |
| Gilt Echo | Every 3rd upgraded card you play in a fight resolves a second time. |

## Ballast relics

Campaign version 124 retires the 36 shared relics introduced in versions 74 to 79 and adds 36 Ballast relics in their place, so new runs still offer 151 relics. Version 123 and older journals keep their original pools and relic rules. The first ten are rule relics, which change a rule for the whole fight; the rest act on a set turn, a first event or a running count.

| Relic | Effect |
| --- | --- |
| Ballast Keel | At the start of your turn, keep a third of your Block instead of losing all of it. |
| Mourning Veil | When an enemy dies, every other enemy takes damage equal to a fifth of its maximum HP. |
| Changeling Bead | When you play a card of a different type than the card you played before it this turn, draw 1 card. Up to 2 times each turn. |
| Undertow Charm | Your attacks treat Weak enemies as Vulnerable. |
| Fulcrum Weight | Your Dexterity also adds to the damage of each attack hit. |
| Cinder Pollen | When an enemy gains Poison, it also gains 1 Scorch. When an enemy gains Scorch, it also gains 1 Poison. |
| Envy Gauge | Whenever an enemy gains Block, you gain half as much. |
| Grievance Ledger | HP you lose on the enemies' turn is added to your next attack hit, up to 15. |
| Kiln Mouth | Whenever one of your cards is exhausted, deal 3 damage to the enemy with the most HP. |
| Morning Coin | On odd turns, the cards in your hand cost 1 less until you play a card. |
| Signet Mold | After your first Attack each fight, shuffle a copy of it into your draw pile. |
| Wax Stamp | After your first Power each fight, shuffle a copy of it into your draw pile. |
| Shuffler's Glove | On turn 2, discard your hand, then draw that many cards plus 1. |
| Riffle Card | The first time your discard pile is shuffled into your draw pile each fight, the cards in your hand cost 1 less that turn. |
| Coiled Spring | The first time an enemy's turn costs you HP each fight, gain 1 Energy and draw 2 more cards on your next turn. |
| Tarnished Halo | The first time you fall to half HP each fight, deal damage to every enemy equal to your Block. |
| Counting Lantern | The first time you end a turn with unspent Energy each fight, double your Block. |
| Patient Spool | Every 3rd card you exhaust in a fight returns to your hand, free that turn. |
| Grave Lantern | The first time you kill an enemy while another still stands each fight, give the enemy with the most HP 3 Poison, then give every other enemy as much Poison as it has. |
| Cascade Gear | The first time you play a fourth card in one turn each fight, the cards in your hand cost 1 less that turn. |
| Brace Bell | The first time an enemy gains Strength each fight, double your Block. |
| Turnkey | The first time you break an enemy's Block each fight, the enemy with the most HP sleeps through its next move. |
| Laurel Pin | After your first kill each fight, the cards in your hand cost 1 less that turn. |
| Ember Locket | After your first card that Exhausts each fight, deal 5 damage to every enemy at the start of your next 3 turns. |
| Twin Engraving | The first upgraded card you play each fight resolves a second time. |
| Hourglass Stopper | After your first potion each fight, every card you played last turn returns to your hand. They cost 0 that turn. |
| Nightcap | At the start of each fight, the enemy with the most HP sleeps through its first move. |
| Tracing Paper | On turn 3, copy the costliest card in your hand. The copy costs 0 and is exhausted. |
| Late Post | On turn 4, draw cards until you hold 7. |
| Spite Nail | The first time you fall to half HP each fight, deal damage to the enemy with the most HP equal to your missing HP, up to 30. |
| Mason's Chisel | Every 4th Attack you play in a fight removes all Block from the enemy with the most HP, then deals 3 damage plus the Block removed to it. |
| Ash Censer | The first time you end a turn with unspent Energy each fight, exhaust your hand and deal 3 damage to every enemy for each card. |
| Rampart Horn | Every 4th Skill you play in a fight, deal damage to every enemy equal to your Block. |
| Held Breath | After your first Retain card each fight, deal 2 damage to every enemy for each card in your hand. |
| Tide Table | At the start of every 3rd turn, the cards in your hand cost 1 less that turn. |
| Thornback Shell | The first time you are debuffed each fight, double your Block. |

## Coldfire cards

Campaign version 92 adds eight Glasswright cards, for 44 of 75. Version 91 and older journals keep their original card pool. Version 100 raised several of their values, and the table shows the current ones. Version 92 to 99 journals keep the earlier values.

| Card | Type, rarity, cost | Effect | Upgraded |
|---|---|---|---|
| Cold Chisel | Attack, common, 1 | Deal 8 damage. Cold: deal 6 more. | 10, then 8 |
| Cold Start | Skill, common, 1 | Gain 9 Block. Cold: gain 2 Heat. | 12 Block, 3 Heat |
| Radiant Shard | Attack, common, 1 | Deal 8 damage, plus 1 for each Heat you hold. | 11 damage |
| Cooling Rack | Power, uncommon, 1 | Once each turn, after a card Tempers, gain 5 Block. | 8 Block |
| Rekindle | Skill, uncommon, 0, Exhaust | Double your Heat and draw 1 card. | Gain 1 Heat first |
| Frosted Screen | Skill, uncommon, 1 | Give every enemy 1 Weak and gain 5 Block. Cold: gain 4 more Block. | 7 and 5 Block |
| Flashover | Attack, rare, 2 | Spend all Heat. Deal 8 damage to every enemy, plus 3 for each Heat spent. | 12 damage |
| Shower of Sparks | Power, rare, 2 | Whenever a card Tempers, deal 5 damage to every enemy. | 7 damage |

- **Cold** effects work only if you hold no Heat when they resolve. The check happens in the card's own order, so an earlier effect on the card can change it.
- Flashover's spending is not a Temper, so it does not trigger Cooling Rack or Shower of Sparks. It does count for Annealing Fork.
- Each copy of Cooling Rack works once each turn, starting from the next Temper after you play it. Dexterity adds to its Block.
- Shower of Sparks triggers once for each card that Tempers. Strength does not change its damage. Cooling Rack's Block arrives before the sparks.

## Long Thread cards

Campaign version 93 adds eight Mothbinder cards, for 44 of 75. Version 92 and older journals keep their original card pool.

| Card | Type, rarity, cost | Effect | Upgraded |
|---|---|---|---|
| Long Stitch | Attack, common, 1 | Deal 7 damage, plus 3 for each card that Followed this turn. | 9, plus 4 |
| Gathered Silk | Skill, common, 1 | Gain 7 Block, plus 3 for each card that Followed this turn. | 9, plus 4 |
| Loose Thread | Attack, common, 1 | Deal 5 damage. Follow any card: deal 5 more. | 6, then 7 |
| Hatching | Attack, uncommon, 1 | Deal 6 damage, then remove all of the target's Poison and deal 3 damage for each stack. | 9 damage |
| Shake the Wings | Skill, uncommon, 1 | Gain 5 Block and create 2 Dust Motes. | 6 Block, 3 Motes |
| Weaver's Count | Power, uncommon, 1 | The second card that Follows each turn gives 1 Energy and draws 1 card. | Costs 0 |
| Unspool | Attack, rare, 1 | Deal 6 damage, and hit again for each card that Followed this turn, up to 4 more times. | 8 damage |
| Hungry Brood | Power, rare, 2 | At the start of each later turn, give every enemy 2 Poison. | Costs 1 |

- The Follow count goes up once for each card whose Follow condition is met, and resets at the start of your turn. A card does not count itself. The fight screen shows the count beside the last card type.
- Follow any card works after any card you played this turn, including a Power. It does not work on the first card.
- Hatching's burst is one hit. Block and Shell reduce it, and Strength does not change it. It can break a charged guard.
- A Dust Mote is a 0-cost Skill: gain 2 Block, give an enemy 1 Poison, Exhaust. It exists only during fights and is never offered as a reward. Motes that do not fit in your hand go to the discard pile.
- Each copy of Weaver's Count pays once each turn.
- Hungry Brood's Poison arrives after your own Poison resolves and before you draw. Enemies with Reflux return it as usual.

## Open Sky cards

Campaign version 94 adds eight Starreader cards, for 44 of 75. Version 93 and older journals keep their original card pool.

| Card | Type, rarity, cost | Effect | Upgraded |
|---|---|---|---|
| Plumb Line | Attack, common, 1 | Deal 6 damage, plus 3 for each Omen waiting, up to 9 more. | 8, plus 4, up to 12 more |
| Long Comet | Attack, common, 1 | Deal 3 damage. Omen: deal 10 damage. | 4, then 12 |
| Night Ledger | Skill, common, 1 | Gain 6 Block. Omen: draw 2 cards. | 9 Block |
| Twin Dawn | Skill, uncommon, 1, Exhaust | Gain 5 Block. Copy your first Omen to the back of the queue. | Costs 0 |
| Broken Seal | Power, uncommon, 1 | Unseal your first Omen. From then on, deal 4 damage to every enemy for each Omen you Unseal. | 6 damage |
| Open the Sky | Skill, rare, 1, Exhaust | Gain 8 Block, then Unseal every Omen. | 12 Block |
| Full Constellation | Attack, rare, 2 | Deal 8 damage to every enemy, plus 4 for each Omen waiting, up to 12 more. | 11, plus 5, up to 15 more |
| Second Dawn | Power, rare, 2 | The first Omen released at the start of each turn happens twice. | Costs 1 |

- Plumb Line and Full Constellation count Omens without using them up.
- A copied Omen keeps its target and counts as a separate Omen for relics.
- Broken Seal does not answer the Omen that it Unseals itself. Each copy answers every later Unseal, after that Omen's own effects. Strength does not change its damage.
- Each copy of Second Dawn adds one more repeat of the same first Omen. A repeat is spent even if its target has died, and it does not trigger relics such as Star Chart again. Omens that you Unseal do not repeat.

## Copperwork cards

Campaign version 95 adds eight Bellkeeper cards, for 44 of 75. Version 94 and older journals keep their original card pool. Version 100 raised several of their values, and the table shows the current ones. Version 95 to 99 journals keep the earlier values.

| Card | Type, rarity, cost | Effect | Upgraded |
|---|---|---|---|
| Shear Pin | Attack, common, 1 | Remove 5 Block from an enemy, then deal 8 damage. | 7 Block, 11 damage |
| Patched Hull | Skill, common, 1 | Gain 7 Block and create 1 Copper Splinter. | 10 Block |
| Scrap Hammer | Attack, common, 1 | Deal 7 damage, plus 1 for each card in your Exhaust pile, up to 10 more. | 9, up to 14 more |
| Filings Hopper | Power, uncommon, 1 | Create 1 Copper Splinter at the start of each later turn. | Costs 0 |
| Breaker's Rhythm | Power, uncommon, 1 | Gain 4 Block. The first time each turn that a card breaks an enemy's Block, gain 5 Block. | 5 and 8 Block |
| Melt Down | Skill, uncommon, 1 | Gain 7 Block. Exhaust every Copper Splinter in your hand and gain 4 Block for each. | 9, plus 5 each |
| Deep Toll | Attack, rare, 2 | Deal 18 damage. Strength counts 3 times. | 22 damage, 5 times |
| Honed Copper | Power, rare, 1 | Copper Splinters deal 2 more damage. Create 2 Copper Splinters. | 3 more damage |

- Filings Hopper creates its Splinter before you draw.
- Breaker's Rhythm needs the enemy to have no Block left once the card finishes. A killing blow through Block counts. Dexterity adds to the Block.
- Melted Splinters count as Exhausted cards, but they are not played. They do not trigger Tempered Bearing or relics that need a played card. Dexterity does not change the Block from each Splinter.
- Honed Copper affects every Copper Splinter you play, and each copy adds to the bonus.

## Emberwork cards

Campaign version 96 adds eight Glasswright cards, for 52 of 75. Version 95 and older journals keep their original card pool.

| Card | Type, rarity, cost | Effect | Upgraded |
|---|---|---|---|
| Ember Flick | Attack, common, 1 | Deal 5 damage and apply 2 Scorch. | 8 damage |
| Kiln Mitts | Skill, common, 1 | Gain 7 Block. Alight: gain 2 Heat. | 10 Block |
| Soot Veil | Skill, common, 1 | Gain 6 Block and apply 2 Scorch to every enemy. | 9 Block |
| Crackling Edge | Attack, uncommon, 1 | Alight: draw 1 card. Deal 8 damage. | 11 damage |
| Slow Char | Skill, uncommon, 1 | Gain 4 Block and apply 3 Scorch. Temper 2: apply 2 more. | 6 Block, 4 Scorch |
| Draw the Flame | Attack, uncommon, 1 | Deal 6 damage, plus 2 for each Scorch on the target. | 8, plus 3 each |
| Everlit Kiln | Power, rare, 1 | Apply 2 Scorch to every enemy. Enemy Scorch no longer fades. | 4 Scorch |
| Blowback | Attack, rare, 2 | Deal 9 damage to every enemy and apply 2 Scorch to each. Temper 3: apply 3 more. | 12 damage |

- **Alight** effects work only if a living enemy has Scorch when they resolve. The check happens in the card's own order.
- Draw the Flame leaves the Scorch in place. Strength, Weak and Vulnerable apply after the bonus.
- While Everlit Kiln is active, enemy Scorch still burns each turn but does not fall by 1. Your own Scorch still fades. Extra copies only add their Scorch. Enemy panels mark the Scorch as held.

## Duskveil cards

Campaign version 97 adds eight Mothbinder cards, for 52 of 75. Version 96 and older journals keep their original card pool.

| Card | Type, rarity, cost | Effect | Upgraded |
|---|---|---|---|
| Dusk Cut | Attack, common, 1 | Deal 6 damage and apply 1 Weak. | 9 damage |
| Muffled Step | Skill, common, 1 | Gain 8 Block. Dimmed: gain 3 more. | 10 Block, then 4 |
| Lamp Snuffer | Attack, common, 1 | Deal 7 damage. Dimmed: deal 4 more. | 9 damage, then 5 |
| Smothering Dust | Skill, uncommon, 1 | Gain 4 Block. Apply 1 Weak and 2 Poison to every enemy. | 5 Block, 3 Poison |
| Dust Cloak | Power, uncommon, 1 | Gain 4 Block. Once a turn, after you apply Weak, gain 4 Block. | 5 Block, then 6 |
| Flicker | Skill, uncommon, 0 | Gain 4 Block. Dimmed: draw 2 cards. Exhaust. | 7 Block |
| Eclipse Wings | Skill, rare, 2 | Gain 12 Block and apply 2 Weak to every enemy. Exhaust. | 16 Block, 3 Weak |
| Drain the Lamp | Attack, rare, 2 | Deal 12 damage and gain Block equal to the HP lost. | 16 damage |

- **Dimmed** effects work only if a living enemy is Weak when they resolve.
- Dust Cloak triggers after the first card each turn that applies Weak to an enemy, starting with the next card. Every copy triggers together, and Dexterity applies. Weak from a relic or potion does not count.
- Drain the Lamp counts only HP actually lost, so damage stopped by Block and damage beyond the enemy's last HP give nothing. Dexterity does not change the Block.

## Kept Stars cards

Campaign version 98 adds eight Starreader cards, for 52 of 75. Version 97 and older journals keep their original card pool.

| Card | Type, rarity, cost | Effect | Upgraded |
|---|---|---|---|
| Morning Edge | Attack, common, 1 | Deal 7 damage. Fulfilled: gain 4 Block. | 9 damage, then 6 |
| Kept Promise | Skill, common, 1 | Gain 8 Block. Fulfilled: draw 1 card. | 11 Block |
| Hush Before Dawn | Skill, common, 1 | Gain 7 Block. Omen: apply 1 Weak to every enemy. | 10 Block |
| Star Reckoning | Attack, uncommon, 1 | Deal 6 damage, plus 4 for each Omen resolved this turn, up to 12 more. | 8, plus 5 each, up to 15 |
| Dawnkeeper | Power, uncommon, 1 | Gain 2 Block. Whenever an Omen resolves, gain 2 Block. | 3 Block, then 3 |
| Answered Call | Skill, uncommon, 0 | Gain 3 Block. Fulfilled: gain 1 Energy and draw 1 card. Exhaust. | 6 Block |
| Great Conjunction | Attack, rare, 2 | Deal 7 damage to every enemy. Omen: deal 13 to every enemy. | 9, then 17 |
| Fate Kept | Skill, rare, 1 | Gain 8 Block. Fulfilled: gain 2 Strength. Exhaust. | 12 Block |

- **Fulfilled** effects work only if an Omen has resolved this turn, at dawn or by Unseal. Omens still waiting do not count.
- Dawnkeeper answers every Omen, every copy triggers, and Dexterity applies each time.
- A repeat from Second Dawn is not another Omen, so it does not raise Star Reckoning's bonus or trigger Dawnkeeper.

## Long Watch cards

Campaign version 99 adds eight Bellkeeper cards, for 52 of 75. Version 98 and older journals keep their original card pool.

| Card | Type, rarity, cost | Effect | Upgraded |
|---|---|---|---|
| Swung Bell | Attack, common, 1, Retain | Deal 7 damage, plus 4 per turn held, up to 12 more. | 9, plus 5 each, up to 15 |
| Braced Beam | Skill, common, 1, Retain | Gain 6 Block, plus 3 per turn held, up to 9 more. | 8, plus 4 each, up to 12 |
| Check the Ropes | Skill, common, 1 | Gain 8 Block. Wind 1. | 11 Block |
| Wind the Works | Skill, uncommon, 0 | Draw 2 cards. Wind 1. Exhaust. | Wind 3 |
| Long Watch | Power, uncommon, 1 | Gain 3 Block. Once a turn, after you play a held card, gain 6 Block. | 4 Block, then 9 |
| Full Peal | Attack, uncommon, 1, Retain | Deal 5 damage to every enemy, plus 3 per turn held, up to 9 more. | 7, plus 4 each, up to 12 |
| Great Bell | Attack, rare, 2, Retain | Deal 15 damage, plus 8 per turn held, up to 24 more. | 19, plus 10 each, up to 30 |
| Clockwork Heart | Power, rare, 1 | Gain 5 Block. At the start of each turn, Wind 1. | 9 Block |

- A card is **held** for one turn each time it is Retained at the end of your turn. Every Retain card counts its turns. Playing a card starts its count again.
- **Wind** makes every Retain card in your hand count as held for that many more turns. Clockwork Heart winds before you draw, so it affects only cards you kept.
- A held card shows its current damage or Block on its face.
- Long Watch answers any card held for at least one turn, whatever it does. Each copy triggers once a turn, and Dexterity applies.

## Leadwork cards

Campaign version 101 adds eight Glasswright cards, for 60 of 75. Version 100 and older journals keep their original card pool.

| Card | Type, rarity, cost | Effect | Upgraded |
|---|---|---|---|
| Leaded Edge | Attack, common, 1 | Deal 8 damage. Set 6. | 11 damage, Set 8 |
| Thick Pane | Skill, common, 1 | Gain 7 Block. Set 6. | 10 Block, Set 9 |
| Shatter the Pane | Attack, common, 1 | Lose up to 14 Block. Deal 7 damage, plus 1 for each Block lost. | Up to 22 Block, 9 damage |
| Double Pane | Skill, uncommon, 1 | Gain 6 Block. Temper 2: gain 5 Block and Set 8. | 8 Block, then 6 and Set 12 |
| Clear View | Skill, uncommon, 0, Exhaust | Draw 1 card. Kept Block: gain 2 Heat and draw 1 card. | Draw 2 first |
| Lead Line | Power, uncommon, 1 | Gain 5 Block. Every turn, Set 6. | 7 Block, Set 9 |
| Great Pane | Skill, rare, 2 | Gain 15 Block. Set 15. | 20 Block, Set 20 |
| Rose Window | Power, rare, 1 | When Set keeps Block, deal that much damage to every enemy, up to 8. | Up to 12 |

- Block normally disappears at the start of your turn. **Set** lets you keep up to that much of the Block the enemies left. Set amounts add together, and cards must Set again each turn. The hero panel shows the total.
- Lead Line Sets from the turn you play it, and copies add together.
- **Kept Block** effects work only if Set carried some Block into this turn. Later losing that Block does not turn them off.
- Each copy of Rose Window deals its damage at the start of your turn, before you draw. Strength does not change it.
- Shatter the Pane loses only the Block it uses.

## Lodestar cards

Campaign version 114 adds the last seven Starreader cards, for 75 of 75. Version 113 and older journals keep their original card pool. They add no new rule: each mixes earlier Starreader ideas (Omens, Far Omens, Unseal, Fulfilled and Aligned).

| Card | Type, rarity, cost | Effect | Upgraded |
|---|---|---|---|
| Low Star | Attack, common, 0 | Deal 3 damage. Fulfilled: deal 4 more. | 5, then 5 |
| Harbor Lamp | Skill, common, 1 | Gain 6 Block. Aligned 2: gain 1 Energy. | 9 Block |
| Slow Meteor | Attack, common, 1 | Deal 5 damage. Far Omen: deal 8 damage to every enemy. | 7, then 11 |
| Lamplighter | Skill, uncommon, 1 | Gain 5 Block. Fulfilled: gain 5 more. Aligned 1: draw 1 card. | 7, then 7 |
| Night Tally | Skill, uncommon, 0 | Gain 3 Block. Far Omen: gain 1 Energy. Aligned 2: draw 2 cards. | 6 Block |
| Daybreak Volley | Attack, rare, 2 | Deal 9 damage to every enemy. Fulfilled: deal 9 more to every enemy. | 12, then 11 |
| Sky Unbound | Skill, rare, 1, Exhaust | Unseal every Omen. Fulfilled: gain 1 Energy and draw 2 cards. | Costs 0 |

- Sky Unbound Unseals before it checks Fulfilled, so an Omen it releases counts. With no Omen waiting and none resolved this turn, it gives no bonus.
- Lamplighter pays most when one Omen has already resolved this turn and another still waits, such as a Far Omen.
- Night Tally's own Far Omen counts toward its Aligned check, so one other waiting Omen is enough.

## Eclosion cards

Campaign version 113 adds the last seven Mothbinder cards, completing its 75. Version 112 and older journals keep their original card pool. They mix the Mothbinder's earlier ideas, Follow, Dimmed, Festering, Weak, Poison and Dust Motes, and add no new rule.

| Card | Type, rarity, cost | Effect | Upgraded |
|---|---|---|---|
| Gauze Jab | Attack, common, 1 | Deal 7 damage. Dimmed: add a Dust Mote to your hand. | 10 damage |
| Ash Veil | Skill, common, 1 | Gain 6 Block. Dimmed: apply 1 Poison to every enemy. | 8 Block, 2 Poison |
| Pupal Shell | Skill, common, 0 | Add a Dust Mote to your hand. Festering 3: gain 5 Block. | 7 Block |
| Wither Lash | Attack, uncommon, 1 | Deal 4 damage to every enemy. Follow a Skill: apply 1 Weak to every enemy. | 6 damage |
| Molting | Skill, uncommon, 1 | Apply 1 Weak to every enemy. Follow a Skill: draw 2 cards. | 2 Weak |
| Imago | Attack, rare, 2 | Deal 16 damage. Dimmed: apply 6 Poison to the target. | 20 damage, 8 Poison |
| Final Molt | Skill, rare, 1 | Apply 3 Poison to every enemy. Dimmed: draw 2 cards. | 4 Poison |

- Dimmed checks for any living Weak enemy, not only the target, so Imago can poison a target that is not Weak itself.
- The Weak from Molting or Wither Lash counts for any Dimmed card played after it.

## Recasting cards

Campaign version 112 adds the last seven Bellkeeper cards, completing its 75. Version 111 and older journals keep their original card pool. They mix the Bellkeeper's earlier ideas, Held, Wind, Cracked, Pealing and Copper Splinters, and add no new rule.

| Card | Type, rarity, cost | Effect | Upgraded |
|---|---|---|---|
| Muted Clapper | Skill, common, 0, Retain | Gain 3 Block, plus 2 for each turn held, up to 6 more. Cracked: draw 1 card. | 5 Block, plus 2 a turn up to 8 |
| Opening Round | Attack, common, 1 | Deal 7 damage. Pealing 2: add a Copper Splinter to your hand. | 10 damage |
| Swarf Shield | Skill, common, 0 | Gain 2 Block. Cracked: add a Copper Splinter to your hand. | 4 Block |
| Shatter Toll | Attack, uncommon, 1 | Deal 5 damage to every enemy. Cracked: deal 3 more to every enemy. | 7, then 4 |
| Rewind the Frame | Skill, uncommon, 1 | Gain 6 Block. Wind 1. Cracked: draw 1 card. | 8 Block, Wind 2 |
| Founder's Bell | Attack, rare, 2, Retain | Deal 12 damage, plus 6 for each turn held, up to 24 more. Cracked: draw 1 card. | 15, plus 7 a turn up to 28; Cracked draws 2 |
| Last Change | Skill, rare, 1, Exhaust | Apply 1 Vulnerable to every enemy. Add 2 Copper Splinters to your hand. | Costs 0 |

- Each Cracked effect checks for a living Vulnerable enemy when it resolves, after the card's earlier effects. Founder's Bell draws even when a different enemy from its target is the Vulnerable one, and not when its hit killed the only Vulnerable enemy.
- Wind from Rewind the Frame or any other card counts as held turns for Muted Clapper and Founder's Bell, like every Retain card.

## Annealing cards

Campaign version 110 adds seven Glasswright cards, completing its 75. Version 109 and older journals keep their original card pool.

| Card | Type, rarity, cost | Effect | Upgraded |
|---|---|---|---|
| Bulwark Lens | Skill, common, 1 | Gain 8 Block. Annealed 10: draw 1 card. | 9 Block; Annealed draws 2 |
| Hot Slab | Attack, common, 1 | Deal 7 damage. Gain 1 Heat. Annealed 6: deal 5 more. | 9, then 7 |
| Marver | Skill, common, 0 | Gain 4 Block. Annealed 8: gain 2 Heat. | 6 Block |
| Stress Crack | Attack, uncommon, 1 | Deal 5 damage to every enemy. Annealed 8: deal 5 more to every enemy. | 7, then 6 |
| Annealing Oven | Skill, uncommon, 1 | Gain 9 Block. Gain 1 Heat. Annealed 12: gain 1 Energy. | 11 Block; Annealed also draws 1 |
| Lehr | Attack, rare, 2 | Deal 16 damage. Annealed 12: deal 16 more. | 20, then 20 |
| Toughened Pane | Skill, rare, 1, Exhaust | Gain 12 Block. Annealed 16: gain 2 Energy and draw 2 cards. | 15 Block; Annealed draws 3 |

- **Annealed N** effects work only if you hold at least N Block when they resolve. The check happens in the card's own order, so Block the same card gave first counts, with Dexterity. The check spends no Block.
- Block kept from last turn counts. Set Block waiting for next turn does not, because you do not hold it yet.
- No card meets its own Annealed check from 0 Block, upgraded or not.

## Alignment cards

Campaign version 109 adds eight Starreader cards, for 68 of 75. Version 108 and older journals keep their original card pool.

| Card | Type, rarity, cost | Effect | Upgraded |
|---|---|---|---|
| Sextant Cut | Attack, common, 1 | Deal 7 damage. Aligned 1: deal 4 more. | 9, then 6 |
| Orrery Ward | Skill, common, 1 | Gain 7 Block. Aligned 1: gain 4 more Block. | 9, then 6 |
| Hung Lantern | Skill, common, 0 | Draw 1 card. Omen: gain 5 Block. | 8 Block |
| Transit | Attack, uncommon, 1 | Deal 5 damage. Omen: deal 5 damage to that enemy. Aligned 2: draw 2 cards. | 7, then 7 |
| Starwheel | Attack, uncommon, 1 | Deal 4 damage to every enemy. Aligned 2: deal 6 more to every enemy. | 6, then 7 |
| Azimuth | Skill, uncommon, 1 | Gain 8 Block. Aligned 1: apply 1 Weak to every enemy. | 11 Block |
| Grand Cross | Attack, rare, 2 | Deal 15 damage. Aligned 3: deal 15 more. | 19, then 18 |
| Zenith | Skill, rare, 0, Exhaust | Omen: gain 1 Energy. Aligned 2: gain 2 Energy. | Omen gains 2 Energy |

- **Aligned N** effects work only if at least N Omens are waiting when they resolve. The check happens in the card's own order, so an Omen the same card sets first counts.
- Far Omens and copied Omens count while they wait. An Omen released by Unseal or resolved at dawn no longer counts. Ordinary Omens resolve at the next dawn, so in practice the count is this turn's Omens plus any Far Omen still waiting.
- No card meets its own Aligned check: Transit and Zenith each set one Omen and need two.

## Pealwork cards

Campaign version 108 adds eight Bellkeeper cards, for 68 of 75. Version 107 and older journals keep their original card pool.

| Card | Type, rarity, cost | Effect | Upgraded |
|---|---|---|---|
| Change Ringer | Attack, common, 1 | Deal 7 damage. Pealing 2: deal 4 more. | 9, then 6 |
| Rope Sally | Skill, common, 1 | Gain 7 Block. Pealing 2: gain 4 more Block. | 9, then 6 |
| Tenor Strike | Attack, common, 0 | Deal 4 damage. Pealing 3: draw 1 card. | 6 damage |
| Call Change | Skill, uncommon, 0 | Add a Copper Splinter to your hand. Pealing 3: gain 1 Energy. | 2 Splinters |
| Round of Bells | Attack, uncommon, 1 | Deal 3 damage twice. Pealing 3: deal 3 damage twice more. | 4 twice, then 4 twice |
| Plain Hunt | Skill, uncommon, 1 | Gain 8 Block. Pealing 2: apply 1 Vulnerable to every enemy. | 11 Block |
| Grandsire | Attack, rare, 2 | Deal 20 damage. Pealing 4: deal 12 more. | 25, then 14 |
| Quarter Peal | Skill, rare, 0, Exhaust | Draw 2 cards. Pealing 4: gain 2 Energy. | Draw 3 |

- **Pealing N** effects work only if this card is at least the Nth card you have played this turn, counting itself. The count starts again at the start of each turn. Potions do not count; Copper Splinters and every other card do.
- Every threshold is at least 2, so a Pealing card played first never gets its bonus.
- No card can create a Pealing card in a fight, because the count is kept only in fights whose starting deck holds one. Older fights keep their exact saved state.

## Rotsilk cards

Campaign version 107 adds eight Mothbinder cards, for 68 of 75. Version 106 and older journals keep their original card pool.

| Card | Type, rarity, cost | Effect | Upgraded |
|---|---|---|---|
| Blight Barb | Attack, common, 1 | Deal 5 damage. Apply 2 Poison. Festering 3: deal 4 more. | 7, then 6 |
| Spore Quilt | Skill, common, 1 | Gain 6 Block. Festering 3: gain 4 more Block. | 8, then 5 |
| Puffball | Skill, common, 0 | Apply 1 Poison to every enemy. Festering 4: draw 1 card. | 2 Poison each |
| Rot Lure | Skill, uncommon, 1 | Apply 4 Poison. Festering 6: gain 1 Energy. | 5 Poison |
| Mildew Shroud | Skill, uncommon, 1 | Gain 8 Block. Festering 4: apply 1 Weak to every enemy. | 11 Block |
| Creeping Rot | Attack, uncommon, 1 | Deal 5 damage to every enemy. Festering 4: apply 2 Poison to every enemy. | 7 damage, 3 Poison |
| Bloomburst | Attack, rare, 2 | Deal 14 damage. Festering 8: deal 10 more. | 18, then 13 |
| Deep Rot | Skill, rare, 1, Exhaust | Apply 5 Poison. Festering 10: gain 2 Energy and draw 1 card. | 7 Poison |

- **Festering N** effects work only if any living enemy has at least N Poison when they resolve. The check happens in the card's own order, so Poison the same card applies first counts.
- The enemy holding the Poison need not be the one you target. Bloomburst can hit one enemy because another is badly Poisoned. Poison on a defeated enemy does not count.
- No upgrade meets its own Festering check from zero Poison, so each one still asks for setup.

## Brimwork cards

Campaign version 106 adds eight Glasswright cards, for 68 of 75. Version 105 and older journals keep their original card pool.

| Card | Type, rarity, cost | Effect | Upgraded |
|---|---|---|---|
| Molten Lip | Attack, common, 1 | Deal 6 damage. Gain 1 Heat. Brimming 3: deal 5 more. | 9, then 7 |
| Gathering Rod | Skill, common, 1 | Gain 6 Block. Gain 1 Heat. Brimming 3: gain 5 more Block. | 9, then 6 |
| Hot Punty | Attack, common, 0 | Deal 4 damage. Brimming 2: draw 1 card. | 6 damage |
| Banked Coals | Skill, uncommon, 0, Retain | Gain 1 Heat. Brimming 3: gain 1 Energy. | 2 Heat |
| Overflow | Attack, uncommon, 1 | Deal 6 damage to every enemy. Brimming 3: deal 5 more to every enemy. | 8, then 6 |
| Crucible Wall | Skill, uncommon, 1 | Gain 9 Block. Brimming 3: Set 6. | 12 Block, Set 8 |
| Crown Glass | Attack, rare, 2 | Deal 16 damage. Brimming 4: deal 12 more. | 20, then 16 |
| Full Gather | Skill, rare, 1, Exhaust | Double your Heat. Brimming 6: gain 2 Energy and draw 1 card. | Costs 0 |

- **Brimming N** effects work only if you hold at least N Heat when they resolve, and they spend none of it. The check happens in the card's own order, so Heat the same card gains first counts.
- A fighter without Heat never meets a Brimming check.

## Dustwing cards

Campaign version 102 adds eight Mothbinder cards, for 60 of 75. Version 101 and older journals keep their original card pool.

| Card | Type, rarity, cost | Effect | Upgraded |
|---|---|---|---|
| Powdered Needle | Attack, common, 1 | Deal 6 damage. Create 1 Dust Mote. | 9 damage |
| Dust Shawl | Skill, common, 1 | Gain 6 Block. Create 1 Dust Mote. | 9 Block |
| Rising Cloud | Attack, common, 1 | Deal 7 damage, plus 2 per Mote played, up to 10 more. | 9 damage, up to 14 more |
| Thick Dust | Skill, uncommon, 1 | Gain 6 Block, plus 2 per Mote played, up to 8 more. | 8 Block, up to 10 more |
| Wingbeat | Skill, uncommon, 0, Exhaust | Create 2 Dust Motes. | 3 Motes |
| Moth Nursery | Power, uncommon, 1 | Create 1 Dust Mote now and on each later turn. | 2 Motes now |
| Great Flight | Attack, rare, 2 | Deal 10 damage to every enemy, plus 2 per Mote played, up to 12 more. | 13 damage, up to 16 more |
| Glittering Dust | Power, rare, 1 | Create 1 Dust Mote. When you play a Mote, deal 3 damage to every enemy. | 5 damage |

- A Dust Mote is a free Skill that gives 2 Block, applies 1 Poison and Exhausts. It exists only in combat.
- "Per Mote played" counts every Mote you have played this fight. Motes still in your hand do not count.
- Each copy of Glittering Dust answers every Mote after the Mote has resolved. Strength does not change the damage.

## Long Night cards

Campaign version 103 adds eight Starreader cards, for 60 of 75. Version 102 and older journals keep their original card pool.

| Card | Type, rarity, cost | Effect | Upgraded |
|---|---|---|---|
| Far Arrow | Attack, common, 1 | Deal 3 damage. Far Omen: deal 14 damage. | 4, then 18 |
| Deep Ward | Skill, common, 1 | Gain 3 Block. Far Omen: gain 12 Block. | 4, then 16 |
| Hasten Dawn | Skill, common, 1 | Gain 7 Block. Draw 1 card. Your Far Omens arrive at the next dawn. | 10 Block |
| Night Map | Skill, uncommon, 0, Exhaust | Far Omen: gain 2 Energy and draw 2 cards. | Also gain 4 Block now |
| Distant Storm | Attack, uncommon, 1 | Deal 3 damage to every enemy. Far Omen: deal 12 to every enemy. | 4, then 16 |
| The Long Night | Power, uncommon, 1 | Gain 6 Block. Each dawn, gain 5 Block for each Omen still waiting. | 8 Block, then 7 each |
| Great Year | Attack, rare, 2 | Deal 7 damage. Far Omen: deal 30 damage. | 9, then 40 |
| Polestar | Power, rare, 1 | Gain 7 Block. Whenever a Far Omen resolves, gain 1 Strength. | 2 Strength |

- A **Far Omen** resolves at the start of the turn after next. At the first dawn the ordinary Omens go ahead of it, and it stays queued behind them. Unseal can release it sooner.
- Its targeted effects still need the chosen enemy to survive. A copied Far Omen waits as long as the first has left to wait.
- The Long Night counts after the dawn's Omens have resolved. Dexterity applies once per copy.
- Polestar answers a Far Omen released at dawn or by Unseal, hurried or not. A repeat from Second Dawn does not count.

## Faultline cards

Campaign version 104 adds eight Bellkeeper cards, for 60 of 75. Version 103 and older journals keep their original card pool.

| Card | Type, rarity, cost | Effect | Upgraded |
|---|---|---|---|
| Hairline Tap | Attack, common, 1 | Deal 6 damage. Apply 1 Vulnerable. | 8 damage, 2 Vulnerable |
| Split the Seam | Attack, common, 1 | Deal 8 damage, plus 5 if the target is Vulnerable. | 10, plus 7 |
| Shore Up | Skill, common, 1 | Gain 8 Block. Cracked: gain 4 more. | 10 Block, then 6 |
| Widen the Fault | Skill, uncommon, 0, Exhaust | Apply 1 Vulnerable, then double the target's Vulnerable. Draw 1 card. | Draw 2 |
| Ground Shock | Attack, uncommon, 1 | Deal 7 damage to every enemy. Apply 1 Vulnerable to every enemy. | 10 damage |
| Rubble Wall | Power, uncommon, 1 | Gain 6 Block. The first time each turn that you apply Vulnerable, gain 5 Block. | 8 Block, then 7 |
| Bring It Down | Attack, rare, 2 | Deal 15 damage, plus 10 if the target is Vulnerable. | 19, plus 14 |
| Endless Tremor | Power, rare, 1 | Apply 1 Vulnerable to every enemy. Enemy Vulnerable no longer fades. | Also gain 6 Block |

- The bonus on Split the Seam and Bring It Down is added before Vulnerable raises the whole hit by half.
- **Cracked** effects work only if a living enemy is Vulnerable at that point.
- Rubble Wall pays after the first card each turn that applies Vulnerable to an enemy. It starts with the card after it, each copy pays, and Dexterity applies. Vulnerable from relics and potions does not count.
- Endless Tremor holds only Vulnerable on enemies. Yours still fades, and extra copies change nothing.

Played-card relics resolve after the card reaches its destination and its existing class and Exhaust triggers finish. An Omen released by playing a card can qualify for Fracture Gauge or Rout Standard. Natural dawn Omens, end-turn Poison and simply keeping a Retain card in hand leave those played-card relics ready. Final measure grants enemy Block after card and relic resolution.

## The long climb (version 142)

New runs use this structure. Runs saved by version 141 or earlier keep their eight-room acts and all their own rules.

- Each act has fifteen rooms and a boss on a five-lane map. Room 1 is a fight, room 9 is treasure and room 15 is a rest. Elites start at room 6. Every act has at least three elites, two merchants and four events.
- Before the first room the player chooses one of four gifts: two plain, one with a price and one wager for a boss relic.
- A fight does not repeat within an act until its pool runs out.
- Elites and strongboxes offer two relics to choose between. A strongbox can pay 45 gold instead. The first two bosses offer three rare cards as well as their relics, and pay 75 gold.
- Act 2 and 3 reward cards come upgraded 25% and 45% of the time. The chance of a rare card grows with each common one offered. One offer in four is a neutral card.
- Merchants sell five cards (one at half price), three potions and three relics. Resting heals 30% of maximum HP.
- Enemy HP and damage rise room by room. The tables are `ENEMY_HP` and `ENEMY_ATTACK` in `long_climb.gd`.
- Ash Censer and Pyre Clock never burn the last five cards.

### X cards, the extra turn and curses

An X card spends all the Energy left after its own cost and runs its effects once per Energy spent, plus one if the upgrade says X+1. It needs at least one pass to be played. A card that costs 0 this turn counts the Energy without spending it. A card that repeats the play (Twin, Ghost, echo relics) repeats the same X. A fused X card pays its other half first.

| Card | Who | Effect per Energy | Upgrade |
|---|---|---|---|
| All In | Neutral | 8 damage | 11 damage |
| Open the Sluices | Neutral | 6 damage to all | 8 damage |
| Every Last Plank | Neutral | 7 Block | 10 Block |
| Ring All Night | Bellkeeper | A brass and a silver Peal | X+1 |
| Open Every Damper | Glasswright | 7 damage and 2 Heat | 10 damage |
| Spin Until Dawn | Mothbinder | 6 Block and 1 Silk | X+1 |
| Count the Stars | Starreader | 5 Block and 1 card | X+1 |

The Long Dusk (neutral, 3 Energy, Exhaust, upgraded to 2) gives another turn before any enemy acts.

Cold Ember costs 2 HP if it is in hand at the end of your turn, and Creeping Doubt gives 1 Weak. Splinter in the Thumb costs 1 HP whenever you play an Attack while holding it. Owed Toll costs 1 Energy, draws a card and exhausts. They come from three new events (The Sunken Strongroom, The Spendthrift Furnace and The Hour Broker) and from one priced gift.

## Neutral cards

Starting in campaign version 29, all four characters can take neutral cards. An elite victory offers two class cards and one neutral card, with the usual elite rarity rolls. A merchant stocks two class cards and one neutral card at the standard rarity price. The third slot uses the original number of RNG draws. Normal fight rewards and the starting decks keep their class pools. Versions through 28 keep their original offers.

| Wayfarer card | Rarity | Base effect |
|---|---|---|
| Waypost Lantern | Common | Spend 1 Energy to gain 6 Block and apply 1 Weak to a chosen enemy. |
| Trail Rations | Common | Spend 1 Energy to gain 5 Block and heal 2 HP. Exhaust. |
| Ridge Line | Common | Spend 1 Energy to deal 5 damage to all enemies and draw 1. |
| Bulwark Lash | Uncommon | Spend 1 Energy to deal 8 damage, plus 1 per 2 current Block up to 6 bonus damage. |
| Traveling Forge | Uncommon | Spend 1 Energy to gain 7 Block and recover 1 Energy. Retain. Exhaust. |
| Signal Fire | Rare | Spend 2 Energy to deal 10 damage to all enemies, then apply 2 Vulnerable to the selected enemy if it survives. |

Bulwark Lash reads the player's current Block and leaves it available for enemy attacks. Its bonus joins base damage before Strength, Weak, Vulnerable and enemy Block. The upgrade raises base damage to 10 and the bonus cap to 8. A target forecast uses the actual damage rule.

Campaign version 30 adds Lamplight to the same shared elite and merchant slot, bringing the neutral pool to twelve. Version 29 keeps the six Wayfarer choices.

| Lamplight card | Rarity | Base effect |
|---|---|---|
| Anchor Pin | Common | Spend 1 Energy to deal 8 damage. Retain. |
| Courier's Fold | Common | Spend 1 Energy to gain 5 Block and draw 1. Retain. |
| Passage Wedge | Common | Remove up to 8 Block from a chosen enemy and draw 1 without spending Energy. Exhaust. |
| Crossing Toll | Uncommon | Spend 1 Energy to gain 3 Block plus 1 per exhausted card, then deal 5 damage. |
| Coal Mark | Uncommon | Spend 1 Energy to deal 6 damage, then apply 2 Scorch. |
| Camp Beacon | Rare | Spend 1 Energy to gain 3 Block and put the Power into play. Start later turns with 2 Block plus 2 per card retained from the prior turn, up to 6 bonus Block. |

Camp Beacon counts cards that survived the previous turn's hand cleanup. The trigger runs after Poison and Scorch, before drawing or resolving Omens. Each Beacon grants Block separately and applies Dexterity once. The upgrade gives 5 immediate Block and raises the recurring base to 3.

Campaign version 31 adds Stormbreak to the same shared slot, bringing the neutral pool to eighteen. Older campaigns keep the pool for their save version.

| Stormbreak card | Rarity | Base effect |
|---|---|---|
| Cloudbrace | Common | Spend 1 Energy to gain 5 Block and apply 1 Weak to all living enemies. |
| Splinter Arc | Common | Spend 1 Energy to hit all enemies twice for 3 damage each time. |
| Fuse Coil | Common | Spend 1 Energy to gain 2 Energy. Retain. Exhaust. |
| Forked Gust | Uncommon | Spend 1 Energy to deal 4 damage to all enemies, then 5 damage to the selected enemy. |
| Stormmark | Uncommon | Spend 1 Energy to apply 1 Vulnerable to all living enemies and draw 1. Exhaust. |
| Sparksplitter | Rare | Pay 1 Energy for 6 damage to all enemies. Automatically spend up to 2 more Energy for 4 additional damage per Energy to each enemy. |

Sparksplitter checks remaining Energy after paying its cost. It can be played at 1 Energy for its base damage and leaves any Energy above the extra spend cap available. At 3 Energy the base card hits each enemy for 14 before modifiers. The upgrade starts at 8 base damage. Strength, Weak, Vulnerable and enemy Block apply to each hit through the usual attack rules.

Campaign version 32 adds Second Watch, bringing the shared neutral pool to twenty-four cards. The elite and merchant slot counts stay the same.

| Second Watch card | Rarity | Base effect |
|---|---|---|
| Inkknife | Common | Spend 1 Energy to deal 8 damage and draw 1. |
| Briar Screen | Common | Spend 1 Energy to gain 7 Block and apply 1 Vulnerable to the selected enemy. |
| Hookline | Common | Spend 1 Energy to gain 5 Block and return the newest Attack in discard to hand. |
| Reprise Strike | Uncommon | Spend 1 Energy to deal 6 damage and return the newest Skill in discard to hand. |
| Shelter Roll | Uncommon | Spend 1 Energy to gain 7 Block and draw 2. Exhaust. |
| Nightwatch Standard | Rare | Spend 1 Energy to gain 5 Block and put the Power into play. On later turns gain 1 Block plus 1 per exhausted card, up to 6 bonus Block. |

Returning a card moves the same instance from discard, including any upgrade. The return is skipped when the discard has no eligible card or the hand is full. Nightwatch Standard triggers after Poison and Scorch, before the draw or Omens, with Dexterity applied once per copy of the Power. The upgrade gives 7 immediate Block and raises the recurring base to 2.

Campaign version 33 completes the thirty-card neutral pool with Last Light. The third elite reward and merchant slots keep the same rules and RNG draw count. Version 32 saves keep the twenty-four-card pool.

| Last Light card | Rarity | Base effect |
|---|---|---|
| Last Light | Uncommon | Spend 1 Energy to deal 7 damage, plus 6 when the draw pile is empty. Retain. |
| Packframe | Common | Spend 1 Energy to gain 5 Block plus 1 per two cards in the draw pile, up to 6 bonus Block. Then draw 1. |
| Waystone | Rare | Spend 1 Energy to gain 4 Block, then gain 1 Dexterity and 1 Strength. |
| Fallow Ward | Common | Spend 1 Energy to gain 6 Block and apply 2 Poison to the selected enemy. |
| Rivet Burst | Uncommon | Spend 1 Energy to remove up to 6 Block from the selected enemy, then deal 7 damage. |
| Pilgrim's Flask | Common | Heal 3 HP for 0 Energy. Exhaust. |

Last Light and Packframe count the current draw pile when their effects resolve. Packframe calculates Block before drawing, including when its draw causes a reshuffle. Discarded cards count toward these effects after they return to the draw pile. Last Light+ raises base damage to 10. Packframe+ raises base Block to 8. Their bonuses use the normal damage and Block modifiers.

## The Underworks trial

Campaign version 6 offers the Underworks after Hollow Crown. Finishing at the gate records the three-act victory. Descending restores up to 18 HP and carries the deck, relics and potions into a separate seeded boss encounter. Either trial outcome retains the campaign victory and records the trial result in history. Winning the trial clears the 25th room. Versions 4 and 5 replay through their original endings.

The Still Engine starts at 136 HP. Its four-turn cycle is Return Stroke, two 9-damage hits, 17 Block, and 2 Strength. Return Stroke deals 24 base damage before modifiers. With at least 12 Block when the move resolves, the player takes no damage and the Engine loses up to 14 HP through Block. Below the threshold, Block reduces damage as usual. The live intent confirms when the player has braced. Mega Crit's announced final act is the structural reference for an extra challenge after the main climb. [Slay the Spire 1.0 release notes](https://steamcommunity.com/games/646570/announcements/detail/1714084208003916507)

## The Glasswright

The Glasswright starts at 66 HP (60 in runs from before version 117) with four Score the Pane, four Silica Apron, one Kiln Tap, one Baffle Plate and the Banked Crucible. The Crucible starts every fight with 2 Heat. Heat stores up to 6 across turns. It resets at the next fight. Heat and Energy are separate resources.

Temper resolves in printed order. It spends the listed Heat if the full amount is available, then resolves its bonus effects in order. Otherwise the bonuses are skipped. Base effects still resolve. For example, Anneal the Edge gains 1 Heat before its Temper 3 check. Bright Seam applies Vulnerable before the second hit. Target forecasts use the same resolution path as real plays.

Heatshield banks Heat for retained Block and Dexterity. Flashforge spends it on clustered damage, vulnerable setups and Strength. Forgework mixes recovery, guard removal and attacks that sustain the Heat cycle. Undercut removes up to 7 Block from a living enemy, then Temper 2 can remove up to 7 more. Each removal bypasses attack modifiers and deals zero HP damage. Removing the last point of Block interrupts the Carillon's charged Double Toll. Target previews show the amount removed, capped by the target's current Block.

Campaign version 8 adds six Glasswright cards to the reward and merchant pools. Version 7 journals keep their original pools, starter relic and character. Versions 4–6 restore under their original Bellkeeper rules.

Campaign version 28 adds six Crucible cards to Glasswright rewards and merchants, for thirty card definitions and twenty-eight eligible rewards. It keeps the same starting deck. Versions 8–27 use the previous pool.

Quench spends up to its printed limit in available Heat and yields 2 Block per Heat spent. The base Block and the conversion each apply Dexterity once, and each is floored at zero. With no Heat, only the base Block resolves. Temper still checks for its full Heat cost at its printed position. Throughdraft gains Heat before that check, so it can use Heat it just gained.

| Card | Base effect |
|---|---|
| Flue Draft | Gain 6 Block and 1 Heat, then draw 1. |
| Cinder Etch | A free 4-damage Attack that gains 1 Heat and Exhausts. |
| Quench Basin | Gain 6 Block, then Quench up to 3 Heat. |
| Prism Edge | Deal 8 damage, then Temper 2 to gain 2 Strength. |
| Throughdraft | Gain 3 Block and 2 Heat. Temper 3 to gain 1 Energy and draw 2. Retain. Exhaust. |
| Sun Furnace | Deal 7 damage, then Temper 3 to apply 4 Scorch. |

Campaign version 35 adds six Kiln Reserve cards to Glasswright rewards and merchants, bringing the class to thirty-six card definitions and thirty-four draftable cards. Versions 28 through 34 keep the Crucible pool.

| Kiln Reserve card | Rarity | Cost | Base effect |
|---|---|---:|---|
| Heat Sink | Common | 1 | Gain 6 Block plus 1 per stored Heat. Keep that Heat available. |
| Waterline | Uncommon | 1 | Gain 5 Block. Quench up to 3 Heat, then draw 1 if at least 2 Heat was spent. |
| Kiln Reserve | Rare | 1 | Gain 4 Block. At the start of later turns, gain 1 Heat before drawing. |
| Running Bead | Common | 1 | Deal 5 damage and gain 1 Heat. Temper 2 to deal 3 more damage and draw 1. |
| Bellows Pin | Common | 0 | Gain 4 Block and 1 Heat. Retain. Exhaust. |
| Prism Quake | Uncommon | 2 | Deal 5 damage to all enemies. Temper 3 to apply 1 Vulnerable to all survivors, then deal 7 more to all. |

Heat Sink applies Dexterity once. Waterline applies it to both its base and Quench Block gains. Waterline checks the amount it spent, and draws after Quench resolves and before moving to discard. Kiln Reserve and its upgrade grant 1 or 2 Heat per copy on later turns. Poison and Scorch resolve first. Heat caps at six. Running Bead can use the Heat it just gained for Temper.

## The Mothbinder

The Mothbinder starts at 62 HP with three Nick, three Fold the Wings, Pinwheel, Serrated Stitch, two Silk Screen and Spindle Charm. This starting deck applies from campaign version 11. Version 10 uses four Nick, four Fold the Wings, Serrated Stitch and one Silk Screen. Follow checks the immediately preceding card played this turn. A card's base effects resolve in printed order, and the listed Follow bonuses resolve at their printed position when the previous card has the matching type. A Power becomes the previous card after it resolves. Potions preserve the previous card and the next turn starts with no previous card. A conditional-only enemy target is required when its Follow bonus is ready.

Spindle Charm grants 1 Energy after the first matched Follow each fight, once the card moves out of play. Silksteel chains attacks and breaks guards. Nightspore combines Poison, Weak and Block. Campaign versions 10–25 offer the sixteen original rewards. Version 26 adds twelve cards to Mothbinder rewards and merchant stock, for twenty-eight eligible rewards in total. The ten-card starter follows the existing version rules.

Sporeweave combines Poison setup with immediate attacks, Follow defense and recovery. Briar Piercer adds 1 damage for each stack of Poison on the selected enemy, up to 6. Briar Piercer+ starts at 9 damage and caps its bonus at 8. The strike leaves the stacks available for their usual tick and applies Strength, Weak, Vulnerable, and Block in normal attack order.

| Card | Base effect |
|---|---|
| Tack Stitch | A free 4-damage Attack. Follow Skill grants 2 Block. |
| Dustfall | Apply 4 Poison. |
| Crossweave | Gain 7 Block and draw 1. |
| Awl Thrust | Deal 7 damage. Follow Attack applies 1 Vulnerable after the hit. |
| Foil Wings | Spend 2 Energy for 12 Block. Follow Attack applies 1 Weak to the selected enemy. |
| Briar Piercer | Deal 7 damage plus the capped Poison bonus. |
| Sporefall | Apply 3 Poison. Follow Attack applies 1 Vulnerable and draws 1. |
| Ravel | Gain 4 Block. Follow Attack refunds 1 Energy and draws 1. Retain and Exhaust. |
| Fan Lash | Deal 5 damage to all enemies. Follow Skill grants 4 Block. |
| Sealed Hem | Strip 7 enemy Block and gain 6 Block. |
| Wide Loom | Gain 1 Strength and 1 Dexterity. Follow Attack grants 4 Block and draws 1. |
| Last Cocoon | Spend 2 Energy to gain 12 Block and recover up to 5 HP. Follow Attack draws 2. Retain and Exhaust. |

Campaign version 36 adds six Silken Rhythm cards to Mothbinder rewards and merchants, bringing the class to thirty-six card definitions and thirty-four draftable cards. Versions 26 through 35 use the Sporeweave pool.

| Silken Rhythm card | Rarity | Cost | Base effect |
|---|---|---:|---|
| Darning Lunge | Common | 1 | Deal 7 damage. Follow Skill strips up to 5 enemy Block before the hit. |
| Gossamer Guard | Common | 1 | Gain 7 Block. Follow Attack applies 1 Weak to all living enemies. |
| Spore Relay | Uncommon | 1 | Gain 4 Block and apply 2 Poison to a chosen enemy. Follow Attack copies up to 3 of its Poison to each other living enemy. |
| Soft Landing | Common | 0 | Gain 3 Block. Follow Attack applies 2 Poison to a chosen enemy. Retain. Exhaust. |
| Widowcut | Uncommon | 1 | Deal 6 damage. Follow Skill adds a second hit for 3 damage plus up to 4 from the target's Poison. |
| Silken Rhythm | Rare | 1 | Gain 4 Block. While this Power is in play, the first activated Follow each turn grants 3 Block. |

Spore Relay copies from the target's Poison after its own Poison applies. The original stacks remain on the target. The upgrade raises the copy cap to 4. The copy affects living recipients, and a solo fight still allows the card to activate Follow. Silken Rhythm resolves after the card moves and after Spindle Charm. Each copy grants Block once per turn after entering play, with Dexterity applied to that copy's Block. The upgrade grants 6 Block on play and 4 Block on a matched Follow.

## The Starreader

The Starreader starts at 61 HP with three Star Cut, four Quiet Ward, Dawn Needle, Shelter Star, Ringfall and Dawn Compass. Ringfall deals 3 damage to every living enemy and sets an Omen to deal 5 damage to every living enemy next turn. Campaign version 12 has a fourth Star Cut in Ringfall's slot. New campaigns use the revised deck from version 13.

An Omen stores its effects and any chosen target. Pending Omens resolve from the front of the queue after the next turn's Block reset, damage over time, Energy reset and normal draw. New Omens enter at the back. Targeted effects skip a fallen enemy. Self and area effects still resolve. Unseal resolves the front Omen during the current card play and removes it from the queue.

Dawn Compass grants 1 Energy after the first card that sets an Omen moves out of play each fight. Eclipse Hook can strike the Carillon's newly raised guard before the player acts on turn two. Starlit Levee can bank Block for that turn. Daybreak emphasizes timed attacks and Stillwater emphasizes wards and Weak. The character and its rewards enter the campaign in version 12.

Campaign version 14 adds four rewards. Crownward grants 6 Block now and 1 Energy at dawn. Vesper Edge deals 4 damage and schedules 1 Weak on the target plus 5 Block for the player. Hold the Hour costs 0, grants 4 Block and Unseals the front Omen. It Retains until played and Exhausts on play. True Meridian costs 2, grants 3 Block and 1 Strength now, then 2 Strength at dawn. The Hollow Crown's Siphon forecast includes Energy from pending Omens. Unsealing one early moves its Energy to the current turn, which can also help meet Siphon's reserve requirement.

Campaign version 27 adds eight cards to Starreader rewards and merchants, bringing the pool to twenty-eight rewards and thirty card definitions. Skyturn gives the player control over which Omen resolves first. Rechart moves the newest whole Omen to the front when at least two are queued. Its target and effects travel together, and the other entries keep their relative positions.

| Card | Base effect |
|---|---|
| Dawn Signal | A free 3-damage Attack. The Omen grants 3 Block. Exhaust. |
| Counterglow | Gain 6 Block, then Unseal. |
| Surveyor's Cut | Deal 7 damage. The Omen applies 1 Vulnerable to that enemy and grants 3 Block. |
| Dusk Screen | Gain 7 Block. The Omen draws 1 after the normal dawn draw. |
| Rechart | A free Skill that grants 3 Block and moves the newest Omen to the front. Exhaust. |
| Borrowed Noon | Gain 4 Block. The Omen grants 2 Energy. Exhaust. |
| Falling Arc | Deal 4 damage to all enemies. The Omen applies 1 Weak to the chosen enemy and grants 3 Block. |
| Overtake Dawn | Spend 2 Energy to Unseal before dealing 12 damage to the chosen enemy. |

Campaign version 37 adds six Astral Vigil cards to Starreader rewards and merchants, bringing the class to thirty-six card definitions and thirty-four draftable cards. Versions 27 through 36 use the Skyturn pool.

| Astral Vigil card | Rarity | Cost | Base effect |
|---|---|---:|---|
| Vigil Mantle | Common | 1 | Gain 5 Block plus 2 per queued Omen, up to 6 bonus Block. |
| Parallax Edge | Common | 1 | Deal 5 damage. Queue an Omen to apply 1 Vulnerable and deal 4 damage to the chosen enemy. |
| Pale Wick | Common | 0 | Gain 3 Block. Queue an Omen to gain 1 Energy. Retain. Exhaust. |
| Far Seal | Uncommon | 1 | Gain 6 Block and resolve the Omen at the back of the current queue. |
| Ecliptic Sweep | Uncommon | 1 | Deal 4 damage to all enemies. Queue an Omen to apply 1 Weak to all living enemies. |
| Astral Vigil | Rare | 1 | Gain 4 Block. After the first Omen that resolves naturally each turn, gain 4 more Block. |

Vigil Mantle leaves pending Omens in place. Far Seal checks the order at play time, so Rechart can change which Omen it releases. The queued target follows its Omen. At dawn, the first natural Omen completes all its effects before Astral Vigil adds Block. Copies stack once each per turn and apply Dexterity separately. The Astral Vigil upgrade raises the immediate Block to 6 and the dawn Block to 5.

## The Shrouded Duet

From version 15, a late normal Mute Belfry room selects the Shrouded Duet when its seeded encounter roll is divisible by three. The Knellbearer has 42 HP and cycles through an 11-damage attack, 1 Vulnerable and two 5-damage hits. The Veilwright has 32 HP and cycles through Thread Ward for 11 Block, an 8-damage attack, Thread Ward for 9 Block and a 7-damage attack. The Knellbearer acts first, so Thread Ward applies after its Block reset and persists through the next player turn. If it falls, including from lethal Poison before the ward, the Veilwright applies the Block to itself. The intent announces the expected recipient.

## The Sluiceheart

Version 16 uses a separate seeded roll on the Tideworks boss room. Odd rolls select the Sluiceheart and even rolls select the Drowned Carillon. The displayed map name and final encounter use that same roll. Earlier versions keep the Carillon. The Sluiceheart has 112 HP. Its five-turn cycle is Backpressure for 12 damage, 12 Block, two hits of 8, Backpressure for 16 damage, then 3 Strength.

Each Attack card played on a Backpressure turn adds 4 base damage to the incoming hit, up to three charges. Free Attacks count once, and multiple hits from one card count once. Skills, powers, potions and delayed Omen impacts leave pressure unchanged. The counter resets for the next player turn. Normal Strength, Weak, Vulnerable, Block and oath rules apply to the resulting hit. The intent updates after each card.

## The Kiln Matron

From version 17, odd Kilnward boss-room rolls select the Kiln Matron. Even rolls and earlier versions select Furnace Cantor. The Kiln Matron has 120 HP. Her five-turn cycle is Refire for three Glaze layers, one hit of 20, two hits of 8, Refire for two layers and one hit of 14. Refire replaces her remaining layers with the stated number.

Each positive direct damage hit consumes one layer, which absorbs up to 5 damage before normal Block. A fully absorbed hit can still consume a layer. Multiple hits from a single card count separately. Direct Omen hits consume layers as they resolve. Poison and Scorch bypass Glaze, and effects that remove Block leave it in place. Glaze persists between turns. Target previews show how much a selected card will deal to HP, Block and Glaze.

## The Dross Saint

Version 20 adds the Dross Saint as the third Kilnward boss. Versions 17–19 retain the Furnace Cantor and Kiln Matron rotation. The same seeded boss-room roll selects from the available versioned roster, and the battle uses its original room shuffle seed.

The Dross Saint has 136 HP. Its cycle is Spill for two Dross, two hits of 12, 13 Block, Spill for one Dross and a hit of 19. Spill creates uniquely tracked Dross cards on top of the draw pile, ahead of the queued draw cards, without rolling shuffle RNG. Dross costs 1 Energy, grants 3 base Block and Exhausts when played. An unplayed copy is discarded and can be drawn again. Dross is temporary and cannot enter the campaign deck or card rewards.

## The Saltcoil

Version 19 adds the Saltcoil as the third Tideworks boss. The same seeded room roll indexes the ordered list of bosses available in the save version. Version 19 uses three choices, versions 16–18 use two, and earlier runs use the Carillon. The room's combat seed uses its own roll.

The Saltcoil has 104 HP and fights beside the 25 HP Tide Anchor. Its five-turn cycle is Sounding for 9 base damage, 13 Block, two hits of 7, Sounding for 12 base damage and 1 Strength. The Tide Anchor adds 9 base damage to either Sounding if it is alive when the Saltcoil takes its turn. The intent shows the current damage and what it would be if the player destroyed the Anchor before the strike. Strength, Weak, Vulnerable, Block and oath modifiers apply as usual.

The Anchor cycles through 5 Block, one hit of 7 and 1 Vulnerable. It acts after the Saltcoil, so a Poison tick on the Anchor during its own phase comes after the Saltcoil's strike. Both enemies must fall to win.

## The Mourning Harp

From version 18, odd Mute Belfry boss-room rolls select the Mourning Harp. Even rolls and earlier versions select Hollow Crown. The Harp has 151 HP and cycles through Aftertone, 14 Block, two hits of 8, a stronger Aftertone and 2 Strength. A victory against either boss can open the optional Underworks trial.

Aftertone counts the visible cards still in hand when the player ends the turn. Retained and Ethereal cards count before cleanup, and cards drawn or created during the turn count while they remain in hand. The opening attack hits once for 10 base damage plus 3 per card, up to four cards. The stronger attack uses 13 plus 4 per card with the same cap. The intent shows the current forecast, with normal Strength, Weak, Vulnerable and oath modifiers. Block absorbs the hit as usual.

## The Last Witness

Version 21 adds the Last Witness as the third Mute Belfry boss. Earlier saves keep their original boss roster and selection. A Last Witness victory opens the same optional Underworks gate as the Crown and Harp.

The Last Witness has 154 HP. Its five-turn cycle is Verdict for 23 damage or 14 Block, two hits of 12, a hit of 17, Verdict for 27 damage or 16 Block, and 2 Strength. During a Verdict turn, play at least one Attack and one Skill in either order to have the boss gain the specified Block in place of its hit. Repeating one type leaves the other requirement open. Zero-cost cards count, and each check starts fresh. Potions, powers and delayed effects leave the requirements unchanged. The attack uses normal Strength, Weak, Vulnerable, Block and oath rules.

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
