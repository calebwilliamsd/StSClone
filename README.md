# Bellwrought

Bellwrought is an original Windows roguelike deckbuilder in development. Guide the Bellkeeper, Glasswright, Mothbinder or Starreader through the Tideworks, Kilnward and the Mute Belfry. A native 3D combat demo features the Drowned Carillon in a lit vault with animated models and combat effects. The source project requires Godot 4.7.2. See the [master spec](MASTER_SPEC.md) and [roadmap](PROGRESS.md).

## Play

Open `dist/Bellwrought-Belfry-Windows/Bellwrought.exe` on this machine or extract `dist/Bellwrought-Belfry-Windows.zip` and open the executable inside. The package includes the Windows engine and the Godot license notices. To run the source project, open `Run Bellwrought.cmd` or use the Godot command below. [Godot 4.7.2 downloads](https://godotengine.org/download/archive/4.7.2-stable/)

```powershell
& 'C:\Tools\Godot-4.7.2\Godot_v4.7.2-stable_win64.exe' --path .\godot
```

### Title screen and pause menu

The game opens on a title screen. **Continue** picks up the saved run and shows its character, act and HP; **New run** starts over (after a warning if a run is saved); **Settings**, **Credits** and **Quit** are there too. During a run, press Escape or choose **Menu** on the route map or combat screen to pause. The pause menu offers **Resume**, **Restart run** (the same character, seed and oath from the first room, not recorded in Records), **Settings**, **Quit to title** and **Quit game**. Every room and combat move is autosaved, so quitting never loses a run.

#### How to play and Library

**How to play** (on the title screen between New run and Settings, and in the pause menu) is a short guide in seven pages, turned with Back and Next: the climb and the route map, fighting (Energy, Block, intents, End turn or Space), card rarities and upgrades, relics and potions, rest sites, merchants and events, the rule-bending keywords, and the four characters. The first new run offers it once; the offer is remembered as `seen_tutorial` in `settings.json`.

The **Library** (title screen and pause menu) lists everything a new run can meet at the current content version. The Cards tab filters by character and rarity, searches names and rules text, and shows each card's cost, type, rarity, text and upgraded text. The Relics tab filters by character and searches, the Potions tab shows each potion's effect and price, and the Keywords tab explains each keyword in one line.

#### Profiles

The title screen has three profiles. Each one keeps its own saved run and its own run history: Records, oath unlocks and achievements. Each profile button shows its run (character, act and HP), or **Empty**, and its wins. **Continue** and **New run** use the chosen profile, and the game reopens on the last profile used. **Delete profile** clears the chosen profile's run and history after a confirmation; settings are shared by all profiles and are kept. Profile 1 uses the save files from before profiles existed (`bellwrought-run.dat` and `bellwrought-ledger.dat`), so an earlier run and its records appear there; Profiles 2 and 3 use `bellwrought-run-profile2.dat`, `bellwrought-ledger-profile2.dat` and so on in the Godot user folder.

### Settings

Choose **Settings** on the route map or the combat screen to set full screen or a window size, interface size (85% to 150%), animation speed (0.5× to 2×), reduced motion, separate master, music and sound effect volumes, and keys and controller buttons. Changes apply at once and are saved to `settings.json` in the Godot user folder, apart from run saves. F11 switches full screen on every screen. A window too small for the chosen interface size shows it smaller, so the layout still fits.

#### Music

A music player runs on every screen and crossfades when the game moves between the title, the route map, a fight, an elite, a boss, and the end of a run (victory or defeat). It loops, follows the **Music and ambience** volume, and keeps playing under the pause menu. The track list is the `TRACKS` table at the top of `godot/scripts/music_player.gd`: to add a track, drop an original file such as `res://assets/music/boss.ogg` into `godot/assets/music/` (the paths are already listed). A listed file that is missing is skipped.

**All seven music tracks are still placeholders.** No real music has been made yet, so every context (title, map, fight, elite, boss, victory, defeat) plays the existing original ambience loop (`assets/slice/audio/ambience.wav`) in their place.

#### Controls

**Settings → Keys and controller…** lists every action with its keys and controller buttons. Choose **Rebind**, then press a key or a controller button; Escape backs out. A key that another action already uses is swapped with the old one, or refused with a reason when there is nothing to swap. **Restore default controls** brings back the defaults. Changes are saved in `settings.json` and apply on the next launch.

| Action | Keys | Controller |
| --- | --- | --- |
| Confirm | Enter | A |
| Cancel or back (cancel targeting) | Escape | B |
| Pause menu | Escape | Start |
| End turn | Space, E | Y |
| Route: previous / next room | Left, Down / Right, Up | D-pad left, down / right, up |
| Full screen | F11 | — |
| Pick 1 to 9 (route rooms, slice cards) | 1 to 9 | — |

#### Controller

The title screen, pause menu, Settings and route map move by focus with the d-pad or left stick; A accepts and B backs out. On the route map, the first d-pad or A press puts focus on a room. In a fight, the first press focuses the hand: move between cards with left and right, press A to play one, and a card that needs a target moves focus to the first living enemy, where left and right choose the enemy and A plays the card. B cancels targeting, Y ends the turn and Start opens the pause menu.

#### Language

**Language** in Settings lists the languages in `godot/translations/ui.csv`, which `project.godot` registers as the interface translation. Only English is there for now. The title screen, pause menu, Settings window and the route map's buttons and labels read their text from that table; card, relic, event and combat text is English only for now. To add a language, add a column named for its locale code (for example `fr`) with a translation of every row, then reopen the project so Godot imports it. The choice is saved in `settings.json` and applied when the game starts; the title screen switches at once, and other screens switch the next time they open.

Campaign fights play the vertical slice's synthesized sounds: card plays, light and heavy hits, blocked hits, Block, buffs and debuffs, healing, relics, the enemy turn, the new turn bell, victory and defeat, over the slice's ambience. Route map buttons click. Each command plays at most 14 sounds, so long chains stay readable. Sound never changes a fight: it only reads the events the rules already produced.

### Vertical slice

Choose **Vertical slice** on the main menu, or start the executable with `-- --vertical-slice`, to play one finished-quality fight against the Drowned Carillon: Blender-built models, painted card art, a fanned and animated hand, drag-to-target, synthesized sound and an animated rewards screen. Drag a card onto the boss or press 1–9 to select, E or Space to end the turn, and Escape or right-click to cancel. Its guard (Block) interrupts the Double Toll when you break it. The full fight is recorded in `dist/Bellwrought-Vertical-Slice.mp4`.

The game opens the route map or resumes your last autosave. The name at the top of the route identifies the act boss from the start. Point at a room to see what it offers. Pick a highlighted starting fight with the mouse, the number on its badge, or the arrow keys and Enter, or choose **3D combat demo** to go straight to the Carillon. Select an encounter and deck, then choose **Restart fight**. Guard Break can remove the Carillon's Block to interrupt Double Toll. Iron Ward can use Weak and Block to absorb it. Campaign victories unlock the next oath. Use **Records** to see lifetime statistics for each character, the 17 achievements and the last 20 completed runs. A run that earns an achievement names it on the route map. On Windows, run and history files are stored under `%APPDATA%\Godot\app_userdata\Bellwrought` with backup copies.

The campaign has twenty cumulative difficulty settings. After **Rising toll**, win to unlock **Dwindling wages**, **Hollow cache**, **Flaked start** and **Final measure** in order. An older history with a full Rising toll victory already earns Dwindling wages. Select a setting and choose **New run**. Hover over the oath name to read all active rules. In `dist/Bellwrought-Final-Measure.mp4`, the Saltcoil party gains Block after the fourth card of a turn and Iron Ward plays through to victory.

All four characters can draft from the thirty-card **Neutral** pool after elite fights or buy a neutral card from a merchant in new campaigns. In the 3D combat demo, choose **Carillon · Campaign**, **Bellkeeper · Wayfarer** and seed 44. Play Waypost Lantern and Hook and Brace to reach 10 Block, then use Bulwark Lash to deal 13 damage. The attack leaves your Block available. The full fight is recorded in `dist/Bellwrought-Wayfarer.mp4`.

Choose **Carillon · Campaign**, **Bellkeeper · Lamplight** and seed 3 to try Camp Beacon. Play Camp Beacon and Crossing Toll, then end the turn with Anchor Pin and Courier's Fold in hand. The Power gives you 6 Block before the next draw. The full fight is recorded in `dist/Bellwrought-Lamplight.mp4`.

Choose **Kiln Choir**, **Bellkeeper · Stormbreak** and seed 942 in the 3D combat demo. Play Stormmark, Cloudbrace and Fuse Coil, use Spark Vial, then play Splinter Arc and Sparksplitter. Hover over Sparksplitter before playing it to see how much extra Energy it will spend. Finish the Vent Canticle with Wedge Strike. The full fight is recorded in `dist/Bellwrought-Stormbreak.mp4`.

Choose **Carillon · Campaign**, **Bellkeeper · Second Watch** and seed 450. Play Nightwatch Standard, Inkknife and Hookline, then use Spark Vial. Replay the recovered Inkknife, Exhaust Shelter Roll and use Reprise Strike to return Hookline. End the turn to see Nightwatch give 2 Block before the draw. The full fight is recorded in `dist/Bellwrought-Second-Watch.mp4`.

Choose **Carillon · Campaign**, **Bellkeeper · Last Light** and seed 134. Play Packframe first for 9 Block while eight cards remain in the draw pile. Play Waystone and Inkknife, then end the turn while holding Last Light. On turn two, play Hanging Weight to clear the boss's Block. Use Spark Vial to draw the last card, then hit with Last Light for 14 damage. The full fight is recorded in `dist/Bellwrought-Last-Light.mp4`.

Choose **Carillon · Campaign**, **Bellkeeper · Cinderwork** and seed 642. Play Tempered Bearing, Bell Hammer, Spare Casting and one Copper Splinter, then end the turn. Breach Plate strips 7 of the boss's 14 Block. Bellows Ram breaks the rest to interrupt Double Toll, regain 1 Energy and draw 1 card. Follow with Cinder Maul and Ash Ledger. The full fight is recorded in `dist/Bellwrought-Cinderwork.mp4`.

Select **Glasswright** before entering the first room of a new run. Start fights with 2 Heat and build up to 6. **Temper** pays its full Heat cost for a bonus. **Quench Basin** turns available Heat into extra Block. In the 3D combat demo, choose **Carillon · Campaign**, **Glasswright · Crucible** and seed 3. Play Quench Basin, then Flue Draft and Cinder Etch to rebuild 2 Heat. On the next turn, use Throughdraft to gain Heat and Temper for Energy and cards. The full fight is in `dist/Bellwrought-Crucible.mp4`.

Choose **The Drowned Carillon**, **Glasswright · Kiln Reserve** and seed 3. Play Kiln Reserve and Bellows Pin, then Heat Sink for 9 Block while holding 3 Heat. Waterline spends that Heat for 6 additional Block and draws one card. End the turn to see the Power restore Heat before the next draw. The full fight is recorded in `dist/Bellwrought-Kiln-Reserve.mp4`.

Choose **Carillon · Campaign**, **Glasswright · Forgework** and seed 42 to try Undercut. End the first turn, then use Undercut against the Carillon's 14 Block. The full fight is in `dist/Bellwrought-Forgework.mp4`.

In a new campaign or the **Hollow Crown** combat demo, end a Siphon turn with at least 1 unspent Energy to start the next turn with 2 Energy. Spending your last Energy drops that forecast to 1. The intent updates as you play, and the battle log shows the drain when it lands. The full encounter is recorded in `dist/Bellwrought-Hollow-Crown.mp4`.

Select **Mothbinder** before entering the first room of a new run. Follow requires the listed card type immediately before the current card in the same turn. The HUD shows the previous type, and ready Follow cards have gold borders. The starting deck includes Pinwheel for groups and two copies of Silk Screen for defense. Choose **Carillon · Campaign**, **Mothbinder · Sporeweave** and seed 42 in the 3D combat demo to try Dustfall, Tack Stitch and Briar Piercer. Briar Piercer gains damage from the target's Poison. The complete fight is recorded in `dist/Bellwrought-Sporeweave.mp4`.

Choose **Kiln Choir**, **Mothbinder · Silken Rhythm** and seed 79. Play Silken Rhythm, attack with Tack Stitch, then target the Vent Canticle with Spore Relay to give both enemies 2 Poison. The Power gives 3 Block after Spindle Charm. Darning Lunge activates a second Follow. On the next turn the Power can grant Block again. The full fight is recorded in `dist/Bellwrought-Silken-Rhythm.mp4`.

Select **Starreader** to queue Omens for the next turn. Hover over the Omen HUD to inspect their order. Rechart moves the newest Omen to the front, and Unseal releases the front Omen early. In the 3D combat demo, choose **Hollow Crown**, **Starreader · Skyturn** and seed 10. Play Dusk Screen and Borrowed Noon, use Rechart, then play Counterglow to take the Energy immediately and update the Crown's Siphon forecast. The full fight is in `dist/Bellwrought-Skyturn.mp4`.

Choose **Carillon · Campaign**, **Starreader · Astral Vigil** and seed 6810. Play Astral Vigil, then Parallax Edge and Pale Wick to queue two Omens. Vigil Mantle gives 9 Block. Far Seal releases the last queued Omen for 1 Energy, leaving Parallax Edge to resolve at dawn and trigger the Power's extra 4 Block. The full fight is recorded in `dist/Bellwrought-Astral-Vigil.mp4`.

Choose **Rookery**, **Starreader · Starter** and seed 47 in the combat demo, then select **Restart fight**. Play Ringfall to hit both enemies and Shelter Star to set a Block Omen. End the turn to see the damage and Block resolve in order. The complete fight is recorded in `dist/Bellwrought-Ringfall-Rookery.mp4`.

Choose **Hollow Crown**, **Starreader · Meridian** and seed 56 to try the new draft cards. Play Crownward and True Meridian and end the turn with 1 Energy. Siphon and both Omens leave you with 3 Energy and 3 Strength. Play Vesper Edge on the Crown, then Hold the Hour to lower the current attack from 16 to 12 and gain 9 Block. The complete fight is recorded in `dist/Bellwrought-Meridian-Hollow-Crown.mp4`.

Choose **The Shrouded Duet**, **Guard Break** and seed 42 to try the new Mute Belfry encounter. Play Close Shutters and end the turn. Wedge Strike removes all 11 Block from the Knellbearer on turn two and deals 2 damage. You can also target the Veilwright to stop it from shielding the Knellbearer. The complete fight is recorded in `dist/Bellwrought-Shrouded-Duet.mp4`.

Choose **The Sluiceheart**, **Iron Ward** and seed 42 to try the alternate Tideworks boss. Close Shutters leaves Backpressure at 12 damage. Hook and Brace raises the forecast to 16 and brings your Block to 10. Finish the turn to see the wave take 6 HP, or use defensive cards on Backpressure turns and save your Attacks for the turns between them. The full fight is recorded in `dist/Bellwrought-Sluiceheart.mp4`.

Choose **The Kiln Matron**, **Iron Ward** and seed 59 to try Kilnward's alternate boss. Play Backwash on turn one and end the turn. Then use Tear the Clapper and play its three Copper Splinters to clear three layers of Glaze. Hanging Weight now deals its full 15 damage. Poison bypasses the layers. The full fight is recorded in `dist/Bellwrought-Kiln-Matron.mp4`.

Choose **The Mourning Harp**, **Iron Ward** and seed 42 in the combat demo. Play Close Shutters and Hook and Brace. The first leaves Aftertone at its cap of 22 and the second drops it to 19. End the turn to take 9 HP through 10 Block. In the campaign, seed 43 previews the Harp when you reach the Mute Belfry. The full fight is recorded in `dist/Bellwrought-Mourning-Harp.mp4`.

Choose **The Saltcoil**, **Iron Ward** and seed 42 in the combat demo. Target the Tide Anchor with Hook and Brace, use Backwash, then play Close Shutters. Sounding deals 8 HP through 10 Block. On turn two, Wedge Strike and Bell Hammer can destroy the Anchor. Later Sounding attacks lose the Anchor's 9 base damage. New campaigns on seed 43 preview the Saltcoil before the first room. The full fight is recorded in `dist/Bellwrought-Saltcoil.mp4`.

Choose **The Dross Saint**, **Iron Ward** and seed 42 in the combat demo. Play Hook and Brace and Hanging Weight, then end the turn. Two Dross cards appear at the front of the next hand. Play Quiet the Room and one Dross to gain 7 Block and remove that copy from the fight. Copper Latch refunds 1 Energy on the first Exhaust play. Use Wedge Strike to keep attacking and leave the other Dross to cycle. Campaign seeds 46 and 88 preview the Dross Saint when you reach Kilnward. The full fight is recorded in `dist/Bellwrought-Dross-Saint.mp4`.

Choose **The Last Witness**, **Iron Ward** and seed 42 in the combat demo. Play Hook and Brace on the Witness to light the Attack pan, then play Close Shutters to light the Skill pan. End the turn to give the Witness 14 Block and enter turn two at full HP. In a new campaign, seeds 47 and 85 preview the Witness when you reach the Mute Belfry. The full fight is recorded in `dist/Bellwrought-Last-Witness.mp4`.

New runs can collect a potion and choose one card from the same fight. Open **Potions** on the route screen to read their effects or free a slot. Merchants sell cards, potions and an unowned relic while stock lasts. Each merchant can remove one card for a fee. The six Guild relics join the treasure, elite, passage cache and merchant pools in new runs. Existing saves keep their original pools.

Choose **Kiln Choir**, **Bellkeeper · Guild Relics** and seed 3 in the 3D combat demo. Target the Choir's first enemy with Passage Wedge to clear its guard and draw a card. Play Cloudbrace+ for 4 extra Block and Fuse Coil for 1 extra Energy, then use Spark Vial to trigger Wick Coil. Third Bell grants Strength on turn three and Rout Standard refunds Energy when the first enemy falls. The full fight is recorded in `dist/Bellwrought-Guild-Relics.mp4`.

Six Curio relics join the same pools in new runs. Choose **Sexton of Glass**, **Bellkeeper · Curio Relics** and seed 21 to open with Lead Sounding's Block and Tarnished Pin's Vulnerable, break the Sexton's guard for Breach Wedge, draw extra on turn two with Tally Wheel, and trigger Ember Bead and Cork Float with a Power and a potion. The fight is recorded in `dist/Bellwrought-Curio-Relics.mp4`.

Six Chandler relics follow in new runs. Choose **The Drowned Carillon**, **Bellkeeper · Chandler Relics** and seed 23 to see Brass Thimble's Dexterity and Soot Lantern's Weak at the start, Ropewalk Knot after a Skill, Mended Bellrope and Fourth Chime on turns three and four, and Sexton's Coin on the kill. The fight is recorded in `dist/Bellwrought-Chandler-Relics.mp4`.

Six Tinker relics follow. Choose **Bell Escort**, **Bellkeeper · Tinker Relics** and seed 27 to see Tinder Pouch's Scorch, Gaffer's Glove and Cinder Tongs on the first plays, Tattered Pennant and Pilgrim's Candle on the first kill, and Fog Horn on turn four. The showcase recording also gives the hero 80 HP and the enemies 10 opening Block, and is saved as `dist/Bellwrought-Tinker-Relics.mp4`.

Choose **Carillon · Campaign**, **Bellkeeper · Apothecary** and seed 3. End the first turn, then use Latchkey and Ratchet Step to reduce the Carillon's guard to 5 Block. Select **Seambreak Solvent** and target the boss to interrupt Double Toll. Use **Cinder Salts** for 7 damage. The full fight is recorded in `dist/Bellwrought-Apothecary.mp4`. New campaigns carry up to three potions on Pilgrim. The six-bottle belt is available in this demo.

Six Tinctures join potion drops and merchant stock in new runs. Choose **Bell Escort**, **Bellkeeper · Tinctures** and seed 28 to use all six: Weak, Vulnerable and Scorch on both enemies at once, Strength and Dexterity, three extra cards, and Block with a small heal. The fight is recorded in `dist/Bellwrought-Tinctures.mp4`.

Six Distillates follow. Choose **Carillon · Campaign**, **Bellkeeper · Distillates** and seed 32 to use Ironroot Tea, Leech Salve and Rust Bloom on the boss, Dawnmilk to recover, then Copper Tincture and Thunder Jar. The showcase starts the hero at 44 of 64 HP and is recorded in `dist/Bellwrought-Distillates.mp4`.

Six Elixirs follow. Choose **Carillon · Campaign**, **Bellkeeper · Elixirs** and seed 35 to see Bitter Nettle's Poison, Hearthsalt, Quiet Ink, Rattling Bomb, Shellwax and Cracklewine against the boss. The showcase starts the hero at 48 of 64 HP and is recorded in `dist/Bellwrought-Elixirs.mp4`.

The last eight Reserve draughts complete the 35-potion pool. **Bellkeeper · Reserve Draughts II** against **Carillon · Campaign** on seed 36 uses Warden's Balm, Broken Seal, Glassfly Venom, Emberwine, Pewter Draught and Fog Ink. **Bellkeeper · Reserve Draughts** against the **Kiln Choir** on seed 37 adds Bellows Tonic and Ashen Phial. Both fights are joined in `dist/Bellwrought-Reserve-Draughts.mp4`.

Six Shipwright relics follow. Choose **Bell Escort**, **Bellkeeper · Shipwright Relics** and seed 40 to open with Salted Ledger's extra cards, play a Power for Chimework Spring, an Attack for Rivet Pouch, then see Keel Plank, Ash Circlet and Gallows Chalk. The showcase adds Rivercoat to the deck, gives the hero 80 HP and the enemies 10 opening Block, and is recorded in `dist/Bellwrought-Shipwright-Relics.mp4`.

Six Harbor relics follow. Choose **Sexton of Glass**, **Bellkeeper · Harbor Relics** and seed 46 to see Tallow Seal break the guard, Lantern Wick and Tide Quill draw, Mooring Hook after Spark Vial, Slate Charm on turn two and Harbor Bell on turn four. The showcase gives the hero 80 HP and is recorded in `dist/Bellwrought-Harbor-Relics.mp4`.

Six Lamplighter relics follow. Choose **Bell Escort**, **Bellkeeper · Lamplighter Relics** and seed 50 to see Soapstone poison both enemies, Wick Trimmer and Lamp Oil after Rushwork, Chain Link after the first kill, then Lamplighter's Pole and Oilcloth on turns three and four. The showcase starts the hero at 70 of 80 HP with 10 enemy opening Block and is recorded in `dist/Bellwrought-Lamplighter-Relics.mp4`.

Six Surveyor relics follow. Choose **Sexton of Glass**, **Bellkeeper · Surveyor Relics** and seed 46 to see Map Pin after the first Skill, Brine Jar after a guard breaks, Drift Glass's Energy after Spark Vial, Tally Stick and Stern Lamp on turns two and three, and Surveyor's Rope on the final kill. The showcase starts the hero at 70 of 80 HP and is recorded in `dist/Bellwrought-Surveyor-Relics.mp4`.

Six Ferry relics follow. Choose **The Drowned Carillon**, **Bellkeeper · Ferry Relics** and seed 7 to see Oarlock's draw and Lock Keeper's Strength on the opening attack, Ferryman's Lantern after Anchor Pin, Rope Ladder after Rivercoat, Eelskin after an upgraded card and River Stone on turn four. The showcase gives the hero 80 HP and the enemies 6 opening Block, and is recorded in `dist/Bellwrought-Ferry-Relics.mp4`.

Six Weir relics follow. Choose **Bell Escort**, **Bellkeeper · Weir Relics** and seed 52 to see Hymn Book after the first Skill, Toll Rope after the first Attack, Salvage Hook after an upgraded Bell Hammer, Cinder Anvil after Rushwork, Weir Stone on turn two and Barnacle after the first kill. The showcase adds an upgraded Bell Hammer to the deck, gives the hero 80 HP and the enemies 10 opening Block, and is recorded in `dist/Bellwrought-Weir-Relics.mp4`.

Six Watch relics follow. Choose **Kiln Choir**, **Bellkeeper · Watch Relics** and seed 7 to see Salve Cork after Spark Vial, Patience Stone and Burnisher after an upgraded Latchkey, Ragged Banner after the first kill, Hearth Brick after Rivercoat and Watch Glass on turn three. The showcase adds Rivercoat and an upgraded Latchkey to the guild deck, starts the hero at 70 of 80 HP and gives the enemies 12 opening Block, and is recorded in `dist/Bellwrought-Watch-Relics.mp4`.

Six Keeper relics use two new triggers. Choose **Bell Escort**, **Bellkeeper · Keeper Relics** and seed 62, end a turn with Energy left for Banked Ember, Miser's Purse and Slack Tide, and take a hit for Grudge Knot, Bruise Salve and Shell Plate. The showcase starts the hero at 70 of 80 HP with 10 enemy opening Block and is recorded in `dist/Bellwrought-Keeper-Relics.mp4`.

Six Mill relics fire on the first reshuffle of the draw pile. Choose **Bell Escort**, **Bellkeeper · Mill Relics** and seed 64; the thirteen-card pressure deck runs out on turn three and all six relics fire together. The showcase starts the hero at 70 of 80 HP with 10 enemy opening Block and is recorded in `dist/Bellwrought-Mill-Relics.mp4`.

Six Brink relics fire the first time the hero is at or below half HP. Choose **Bell Escort**, **Bellkeeper · Brink Relics** and seed 66 with a wounded hero; the showcase starts at 44 of 80 HP, so the first hit sets off all six. It gives the enemies 10 opening Block and is recorded in `dist/Bellwrought-Brink-Relics.mp4`.

Six Ward relics fire the first time the hero is debuffed. Choose **Sexton**, **Bellkeeper · Ward Relics** and seed 68. The Sexton's opening Vulnerable sets off all six, and Salt Ward strips the Vulnerable straight back off. The showcase starts at 70 of 80 HP and is recorded in `dist/Bellwrought-Ward-Relics.mp4`.

Six Rival relics fire the first time an enemy gains Strength. Choose **Rookery**, **Bellkeeper · Rival Relics** and seed 71. The Lead Talon's opening Strength sets off all six, and Hush Weight strips that Strength away. The showcase starts at 70 of 80 HP, gives the enemies 10 opening Block, and is recorded in `dist/Bellwrought-Rival-Relics.mp4`.

Six Pocket relics fire the first time the hero plays a fourth card in one turn. Choose **Bell Escort**, **Bellkeeper · Pocket Relics** and seed 74. The showcase adds two free Copper Splinters to the deck, starts at 70 of 80 HP, gives the enemies 10 opening Block, and is recorded in `dist/Bellwrought-Pocket-Relics.mp4`.

Six Wayfarer relics pay gold or healing between fights. They appear in new campaigns. `dist/Bellwrought-Wayfarer-Relics.mp4` shows each one paying out in staged merchant, event, rest and elite-reward rooms. Run the checks with `--script res://tests/test_campaign_relics.gd`.

Six Satchel relics act once when taken, such as adding a potion slot or upgrading two cards. `dist/Bellwrought-Satchel-Relics.mp4` shows each one opened from a staged strongbox.

Six Breakwater relics reward the first enemy turn that your Block stops completely. `--script res://tests/showcase_3d.gd -- --breakwater-relics` plays a seeded fight with all six and is recorded in `dist/Bellwrought-Breakwater-Relics.mp4`.

Six Abacus relics count cards or turns and pay out every time the count fills. `--script res://tests/showcase_3d.gd -- --abacus-relics` plays a seeded fight with all six and is recorded in `dist/Bellwrought-Abacus-Relics.mp4`.

The eight later card batches share one showcase. `--script res://tests/showcase_3d.gd -- --batch=KEY`, with KEY one of brimwork, annealing, rotsilk, eclosion, pealwork, recasting, alignment or lodestar, plays that batch's lab deck against the two-enemy Guild Hall fight and fails unless the hero wins after playing at least five of the batch's cards. Add `--seed=N` for another fight. To record one, add `--fixed-fps 30 --write-movie dist/Bellwrought-Brimwork.avi` before `--script`.

Each act boss offers a bargain relic with an upside and a cost. `dist/Bellwrought-Bargain-Relics.mp4` shows three staged boss passages and a seeded fight with four combat bargains held, including Glass Heart.

Each character also has three relics of its own. `dist/Bellwrought-Character-Relics.mp4` shows one seeded fight per character with all three held. Try them in the combat lab with the "Own Relics" decks.

The Glasswright's Coldfire cards reward holding no Heat, spending it all at once, or Tempering often. `dist/Bellwrought-Coldfire-Cards.mp4` shows a seeded fight with them. The fight uses a short deck and the Overwound Spring relic so that every effect appears. Try the "Glasswright · Coldfire" deck in the combat lab.

The Mothbinder's Long Thread cards reward chaining Follow cards and building up Poison. `dist/Bellwrought-Long-Thread-Cards.mp4` shows a seeded fight with them, using a short deck and the Overwound Spring relic so that every effect appears. Try the "Mothbinder · Long Thread" deck in the combat lab.

The Starreader's Open Sky cards reward holding Omens, copying them, and releasing them all at once. `dist/Bellwrought-Open-Sky-Cards.mp4` shows a seeded fight with them, using a short deck and the Overwound Spring relic so that every effect appears. Try the "Starreader · Open Sky" deck in the combat lab.

The Bellkeeper's Copperwork cards sharpen, create and melt down Copper Splinters, and reward breaking Block. `dist/Bellwrought-Copperwork-Cards.mp4` shows a seeded fight with them, using a short deck and the Overwound Spring relic so that every effect appears. Try the "Bellkeeper · Copperwork" deck in the combat lab.

The Glasswright's Emberwork cards build a deck around Scorch, which burns enemies through Block each turn. `dist/Bellwrought-Emberwork-Cards.mp4` shows a seeded fight with them, using a short deck, one upgraded card and the Overwound Spring relic so that every effect appears. Try the "Glasswright · Emberwork" deck in the combat lab.

The Mothbinder's Duskveil cards weaken enemies and reward fighting weakened ones. `dist/Bellwrought-Duskveil-Cards.mp4` shows a seeded fight with them, using a short deck, one upgraded card and the Overwound Spring relic so that every effect appears. Try the "Mothbinder · Duskveil" deck in the combat lab.

The Starreader's Kept Stars cards pay off on turns when an Omen has come true. `dist/Bellwrought-Kept-Stars-Cards.mp4` shows a seeded fight with them, using a short deck, one upgraded card and the Overwound Spring relic so that every effect appears. Try the "Starreader · Kept Stars" deck in the combat lab.

The Bellkeeper's Long Watch cards hit harder the longer you hold them. `dist/Bellwrought-Long-Watch-Cards.mp4` shows a seeded fight with them, using a short deck, one upgraded card and the Overwound Spring relic so that every effect appears. Try the "Bellkeeper · Long Watch" deck in the combat lab.

The Glasswright's Leadwork cards keep Block from one turn to the next and turn it into damage. `dist/Bellwrought-Leadwork-Cards.mp4` shows a seeded fight with them, using a short deck, one upgraded card and the Overwound Spring relic so that every effect appears. Try the "Glasswright · Leadwork" deck in the combat lab.

The Mothbinder's Dustwing cards create free Dust Motes and grow stronger as you play them. `dist/Bellwrought-Dustwing-Cards.mp4` shows a seeded fight with them, using a short deck, one upgraded card and the Overwound Spring relic so that every effect appears. Try the "Mothbinder · Dustwing" deck in the combat lab.

The Starreader's Long Night cards set Far Omens, which take two turns to arrive but hit much harder. `dist/Bellwrought-Long-Night-Cards.mp4` shows a seeded fight with them, using a short deck, one upgraded card and the Overwound Spring relic so that every effect appears. Try the "Starreader · Long Night" deck in the combat lab.

The Starreader's Alignment cards pay off while enough Omens are waiting. Try the "Starreader · Alignment" deck in the combat lab.

The Glasswright's Annealing cards pay off while you hold enough Block. Try the "Glasswright · Annealing" deck in the combat lab.

The Bellkeeper's Pealwork cards grow stronger the more cards you have already played that turn. Try the "Bellkeeper · Pealwork" deck in the combat lab.

The Bellkeeper's Recasting cards mix its earlier ideas: held cards, Wind, Cracked bonuses, Pealing and Copper Splinters. Try the "Bellkeeper · Recasting" deck in the combat lab.

The Mothbinder's Rotsilk cards pay off once any enemy carries enough Poison. Try the "Mothbinder · Rotsilk" deck in the combat lab.

The Mothbinder's Eclosion cards mix its earlier ideas: Follow, Dimmed, Festering and Dust Motes. Try the "Mothbinder · Eclosion" deck in the combat lab.

From version 118 the Mothbinder's cards follow three plans that work together. **Patterns** reward playing card types in a set order, and your last cards from the previous turn count. **Pupate** sets the top card of your discard pile aside; it comes back upgraded and costs 0 that turn. **Spread** copies Poison from the target to every other enemy. Spore Count lets Poison cards stand in for any type in a Pattern, and Silk Husk and Loom of Hours turn the other plans into Poison.

From version 119 the Glasswright gains a third plan. **Glass Shards** are free attacks that deal 4 and exhaust. Many cards make them, some cards hit or block harder for each Shard played this fight, Laminate gives Block and Set the Mold gives Heat whenever you play one. **Thermal Mass** turns kept Block into Heat each turn, and **Refractory Shell** raises the Heat cap above 6.

From version 120 the Starreader has two new ways to use its Omens. **Wax** makes every waiting Omen deal and block more, and Clockwork Heaven waxes them at the end of each turn. **Burn** removes Omens without resolving them to power a card; a Far Omen counts as two. Ember Almanac and Pyre of Stars reward each Omen burned.

From version 121 the Bellkeeper can **Recast**: Salvage Run and Lost Wax Casting return the newest exhausted card to hand, free this turn. Split the Seam, Ring the Fault and Bring It Down hit harder for each Vulnerable stack, and Singing Copper and Copper Mail make Copper Splinters that add Vulnerable or Block when played.

From version 122 every potion is new. Each one bends a rule of the fight: Bottled Yesterday returns the cards you played last turn at no cost, Echo Draught resolves your last card again, Lullaby Syrup puts an enemy to sleep for one move, Quicksilver makes your hand cheaper, and Credit Brandy borrows Energy from your next turn. Older saves keep their old potions.

From version 123 the oldest shared relics are replaced by Clockwork relics that change how a fight works. Borrowed Hour gives back unspent Energy doubled two turns later, Resonance Fork plays your 5th card each turn twice, Shepherd's Crook carries overkill to the next enemy, Stopped Clock puts every enemy to sleep on turn 4, and Dog-Eared Calendar replays your previous turn for free. Older saves keep their relics.

From version 124 the relics from versions 74 to 79 make way for Ballast relics. Ballast Keel keeps a third of your Block between turns, Mourning Veil makes each enemy's death wound the rest, Morning Coin makes your hand cheaper on odd turns until you play a card, Changeling Bead draws when you switch card types, and Envy Gauge gives you half of every enemy's Block.

From version 125 the relics from versions 80 to 85 make way for Lantern relics. Second Shadow saves you once from a killing blow, Spinning Top draws when you empty your hand, Dinner Gong hits every enemy once for each card you played, Steeping Jar makes Retained attacks hit harder the longer you hold them, and Whetstone Ring upgrades your whole hand on turn 2.

From version 126 the relics from versions 86 to 89 make way for Wayside relics. Pruning Knife and Ash Pillow cut starting Strikes and Defends from your deck, Twin Mold and Trophy Hook copy your best cards, Notched Belt grows your maximum HP with every win, Sapper's Ring makes your hits count double against Block, and Spite Lens hands every debuff you take to the enemies too.

From version 127 the bargains and the character relics make way for Kindred relics. Each character gets three relics that lean on its own plan: Splinter Quiver and Tolling Hammer for the Bellkeeper, Shardstorm Lens and Overheated Core for the Glasswright, Silk Loom and Carrion Bloom for the Mothbinder, Candle Stub and Tallow Crown for the Starreader. The six new bargains ask more and give more: Twinned Soul plays your first card each turn twice for 12 maximum HP, and Hermit's Lantern strips five starting Strikes and Defends for all your gold.

From version 128 the Mothbinder's cards bend the rules of a fight. Eclipse Wings sends the next two hits back at their attackers, Awl Thrust turns an enemy on its ally, Undying Rot stops enemy Poison from wearing off, Unspool replays last turn's cards for free, and Final Molt turns cards in hand into random upgraded rares. From version 129 the Glasswright follows: Bright Seam and Prism Edge Refract the next Attack into every enemy, Set the Mold makes each Glass Shard charge a Refract, Double Pane doubles your Block, Great Pane bounces the next three hits and Waterline upgrades your whole hand. From version 130 the Starreader's Grand Cross and Overtake Dawn mark an enemy with Fate, which makes it lose all that HP again at the next dawn; Escapement's Omen twins your first card of the next turn; and Overwind makes your next two cards play twice. From version 131 the Bellkeeper's Peals bend too: Change Ringer twins the next card, Rope Sally doubles your Block, Plain Hunt stops a move and Grandsire marks Fate; Deep Toll turns an enemy on its ally, Breach Plate trades Block with the enemy and Bellows Ram steals Strength. From version 132 enemies are tougher: 30% more HP and 1 more damage on each attack, with the Mothbinder starting at 46 HP and the Starreader at 77. From version 133 toughness rises act by act instead: normal enemies in act 1, 130% HP and +1 damage in act 2, double HP and +4 damage in act 3, with the Mothbinder at 42 HP.

The Starreader's Lodestar cards mix its earlier ideas: Omens, Far Omens, Unseal, Fulfilled and Aligned. Try the "Starreader · Lodestar" deck in the combat lab.

The Glasswright's Brimwork cards pay off while you hold enough Heat, without spending it. Try the "Glasswright · Brimwork" deck in the combat lab.

The Bellkeeper's Faultline cards make enemies Vulnerable and then hit them harder for it. `dist/Bellwrought-Faultline-Cards.mp4` shows a seeded fight with them, using a short deck, one upgraded card and the Overwound Spring relic so that every effect appears. Try the "Bellkeeper · Faultline" deck in the combat lab.

Choose **Tideglass Patrol**, **Guard Break** and seed 3. Use Close Shutters and end turn to see the Silt Lantern ward the Crawler for 7 Block. Target the Crawler with Latchkey and then Ratchet Step. The Undertow forecast falls from 11 to 9 and then to 6 damage. The full fight is recorded in `dist/Bellwrought-Tideglass-Patrol.mp4`. New campaigns can meet the Patrol in ordinary Tideworks fights on floors four and six.

New Tideworks campaigns can find **The Silt Sieve**, **The Floodglass Bench** and **The Lamplighter’s Cache**. Inspect the cost and consequence of each choice before committing. Card removal and upgrade use a picker, and the Cache lets you free a full potion slot before paying. The campaign recording in `dist/Bellwrought-Tideworks-Events.mp4` follows a Bench upgrade into native 3D combat.

Choose **The Lockwarden**, **Guard Break** and seed 3 in the 3D combat demo. Gatefall starts at 20 damage. Bring the Lockwarden to 48 and 24 HP to shatter its two seals and reduce the strike to 14 and then 8. The native fight is recorded in `dist/Bellwrought-Lockwarden.mp4`. New campaigns can meet the Lockwarden in a Tideworks elite room.

In Kilnward, look for **The Copper Auction**, **The Cooling Trough** and **The Imprint Press**. The event screen previews the terms, and the card or potion picker shows exactly what you will trade. The native campaign recording in `dist/Bellwrought-Kilnward-Events.mp4` carries a finished imprint into the Kilnward boss fight.

The Mute Belfry has eight events of its own besides the last bellrope. You can trade a card for one you cannot see, swap a relic, or sit with a sleeping ringer. `dist/Bellwrought-Belfry-Events.mp4` walks through all eight.

All 50 events are in: seventeen in each of the first two regions and sixteen in the Mute Belfry. The newest add harder trades, such as a relic that comes with a curse or a removal paid for in gold or maximum HP.

Choose **The Slagwright**, **Guard Break** and seed 3 in the 3D combat demo. After its first turn the Slagwright wears three Mantle layers. Aim Hanging Weight to see the forecast shed one layer and give you 1 Scorch. Two hits cut Slag Cast from 20 to 12. The fight is recorded in `dist/Bellwrought-Slagwright.mp4`. New campaigns can meet the Slagwright in a Kilnward elite room.

Choose **Knell Echoes**, **Guard Break** and seed 3 in the 3D combat demo. The Echo Shade's intent copies the Rope Toller's attack; once the Toller falls, the Echo drops to 4 damage. The fight is recorded in `dist/Bellwrought-Knell-Echoes.mp4`. New campaigns can meet Knell Echoes on the second and fourth floors of the Mute Belfry.

Choose **The Hush Abbess**, **Guard Break** and seed 3 in the 3D combat demo. Her Requiem shows how much damage you have dealt toward silencing it this turn; reach 12 and it does nothing. The fight is recorded in `dist/Bellwrought-Hush-Abbess.mp4`. New campaigns can meet her in a Mute Belfry elite room.

Choose **Brine Leeches**, **Guard Break** and seed 3 in the 3D combat demo. The Leech's intent shows how much it will heal from damage that gets through your Block. The fight is recorded in `dist/Bellwrought-Brine-Leeches.mp4`. New campaigns can meet the Leeches on the second and third floors of the Tideworks.

Choose **Kiln Sappers**, **Iron Ward** and seed 3 in the 3D combat demo. The Slag Bomb's fuse counts down from 2 and then explodes for 14, destroying itself; defeat it first or raise Block for the blast. The fight is recorded in `dist/Bellwrought-Kiln-Sappers.mp4`. New campaigns can meet the Sappers on the second and third floors of Kilnward.

Choose **Vesper Thieves**, **Iron Ward** and seed 4 in the 3D combat demo. The Candle Pilferer's intent shows how much of your Block it will take before the Clapper Brute strikes. The fight is recorded in `dist/Bellwrought-Vesper-Thieves.mp4`. New campaigns can meet the Thieves on the first and third floors of the Mute Belfry.

Choose **Mimic Pool** and seed 3 in the 3D combat demo. The Brine Mimic's intent changes as you play cards, because it copies the type of the last card you played that turn. The fight is recorded in `dist/Bellwrought-Mimic-Pool.mp4`. New campaigns can meet the Mimic Pool on the first and fourth floors of the Tideworks.

Choose **Slag Hounds**, **Iron Ward** and seed 5 in the 3D combat demo. Each Hound's bite grows with the number of other Hounds standing, so every kill softens the rest. The fight is recorded in `dist/Bellwrought-Slag-Hounds.mp4`. New campaigns can meet the Hounds on the first and fourth floors of Kilnward.

Choose **Lantern Wake**, **Iron Ward** and seed 6 in the 3D combat demo. The Lull Lantern's intent warns when you will draw 2 fewer cards next turn. The fight is recorded in `dist/Bellwrought-Lantern-Wake.mp4`. New campaigns can meet the Wake in late Mute Belfry fights.

Choose **Reef Shellbacks**, **Iron Ward** and seed 7 in the 3D combat demo. The Shellback's Shell caps every hit at 5 damage, so small hits and Poison work best on it. The fight is recorded in `dist/Bellwrought-Reef-Shellbacks.mp4`. New campaigns can meet the Shellbacks in late Tideworks fights.

Choose **Ember Husks**, **Iron Ward** and seed 8 in the 3D combat demo. Each Husk bursts for 4 damage when it dies, so keep Block up when you finish one off. The fight is recorded in `dist/Bellwrought-Ember-Husks.mp4`. New campaigns can meet the Husks in late Kilnward fights.

Choose **Dirge Mourners**, **Iron Ward** and seed 9 in the 3D combat demo. Each Mourner gains 2 Strength whenever another enemy dies, so the last one standing hits hardest. The fight is recorded in `dist/Bellwrought-Dirge-Mourners.mp4`. New campaigns can meet the Mourners on the second and third floors of the Mute Belfry.

Choose **Wreck Crew**, **Iron Ward** and seed 10 in the 3D combat demo. The Wreck Captain's Muster raises a fallen crewman at full HP, so time your kills or go for the Captain. The fight is recorded in `dist/Bellwrought-Wreck-Crew.mp4`. New campaigns can meet the Crew as a Tideworks elite.

Choose **Bellows Twins**, **Iron Ward** and seed 15 in the 3D combat demo. A Bellows you leave untouched on your turn heals 6, so spread a little damage across both. The fight is recorded in `dist/Bellwrought-Bellows-Twins.mp4`. New campaigns can meet the Twins as a Kilnward elite.

Choose **Tower Clock**, **Iron Ward** and seed 12 in the 3D combat demo. Every card you play advances the Clock's hour, and at 12 it strikes Midnight at once, so raise Block before the twelfth card. The fight is recorded in `dist/Bellwrought-Tower-Clock.mp4`. New campaigns can meet the Clock as a Mute Belfry elite.

Choose **Barnacle Hulk**, **Iron Ward** and seed 13 in the 3D combat demo. Every hit of yours under 5 damage leaves the Hulk 2 more Block, so favour heavy blows. The fight is recorded in `dist/Bellwrought-Barnacle-Hulk.mp4`. New campaigns can meet the Hulk as a Tideworks elite.

Choose **Reflux Smelter**, **Iron Ward** and seed 14 in the 3D combat demo. Every Weak, Vulnerable, Poison or Scorch you put on the Smelter comes partly back to you, so weigh each debuff. The fight is recorded in `dist/Bellwrought-Reflux-Smelter.mp4`. New campaigns can meet the Smelter as a Kilnward elite.

Choose **Silent Verger**, **Iron Ward** and seed 16 in the 3D combat demo. Every Skill you play gives the Verger 3 Block, so lean on Attacks. The fight is recorded in `dist/Bellwrought-Silent-Verger.mp4`. New campaigns can meet the Verger as a Mute Belfry elite.

Choose **Drowned Anchorite**, **Iron Ward** and seed 17 in the 3D combat demo. The Anchorite loses at most 18 HP each round, so spread damage across turns instead of saving it for one burst. The fight is recorded in `dist/Bellwrought-Drowned-Anchorite.mp4`. New campaigns can meet the Anchorite as a Tideworks elite.

Choose **Kiln Colossus**, **Iron Ward** and seed 18 in the 3D combat demo. The first time it drops to half HP it gains 12 Block and 2 Strength, so try to push it past half with your last blow of a turn. The fight is recorded in `dist/Bellwrought-Kiln-Colossus.mp4`. New campaigns can meet the Colossus as a Kilnward elite.

Choose **Belfry Watchman**, **Iron Ward** and seed 20 in the 3D combat demo. Every Energy you leave unspent at the end of a turn gives the Watchman 2 Strength, so spend it all. The fight is recorded in `dist/Bellwrought-Belfry-Watchman.mp4`. New campaigns can meet the Watchman as a Mute Belfry elite.

Choose **Casting Crew**, **Guard Break** and seed 3 in the 3D combat demo. Play Close Shutters. Hot Rivet's Scorch forecast falls from 3 to 2. On the next turn, the Skimmer forecasts 3 Block for both enemies by spending your remaining Scorch. The full fight is recorded in `dist/Bellwrought-Casting-Crew.mp4`. The crew can appear in ordinary Kilnward rooms on floors four and six.

After clearing the third act in a new run, choose **Finish campaign** or descend into **The Underworks**. The Still Engine also appears in the **3D combat demo** encounter picker. On Return Stroke turns, reach 12 Block to send the attack back. The full native recording is `dist/Bellwrought-Underworks.mp4`.

Click a card, then click the enemy model or its intent panel. You can also drag a card onto the stage and drop it on the enemy model. Escape cancels targeting and Space ends the turn. Hover over a card for its upgrade and keywords. **Reduce motion** suppresses combat animation and flashes while keeping feedback text. The window supports sizes down to 900×700.

The full Carillon fight is recorded locally at `dist/Bellwrought-3D-Polish.mp4` when the demonstration has been exported.

## Verify

On GitHub, every push to main and every pull request runs all Godot test suites and the JavaScript reference tests (`.github/workflows/tests.yml`). To run every Godot suite at once on Linux or macOS, or in Git Bash on Windows:

```bash
tools/run_godot_tests.sh /path/to/godot
```

Run from this folder:

```powershell
& 'C:\Tools\Godot-4.7.2\Godot_v4.7.2-stable_win64_console.exe' --headless --path .\godot --script res://tests/test_combat.gd
& 'C:\Tools\Godot-4.7.2\Godot_v4.7.2-stable_win64_console.exe' --headless --path .\godot --script res://tests/test_kilnward_events.gd
& 'C:\Tools\Godot-4.7.2\Godot_v4.7.2-stable_win64_console.exe' --headless --path .\godot --script res://tests/test_bellkeeper_cards.gd -- --boss-probe
& 'C:\Tools\Godot-4.7.2\Godot_v4.7.2-stable_win64_console.exe' --headless --path .\godot --script res://tests/test_act_map.gd
& 'C:\Tools\Godot-4.7.2\Godot_v4.7.2-stable_win64_console.exe' --headless --path .\godot --script res://tests/test_act_run.gd -- --act-probe --campaign-probe --campaign-matrix --economy-probe --economy-holdout
& 'C:\Tools\Godot-4.7.2\Godot_v4.7.2-stable_win64_console.exe' --headless --path .\godot --script res://tests/test_act_run.gd -- --hard-oaths --hard-oaths-holdout
& 'C:\Tools\Godot-4.7.2\Godot_v4.7.2-stable_win64_console.exe' --headless --path .\godot --script res://tests/test_oath_ladder.gd -- --matrix
& 'C:\Tools\Godot-4.7.2\Godot_v4.7.2-stable_win64_console.exe' --headless --path .\godot --script res://tests/test_oath_ladder.gd -- --passage-matrix
& 'C:\Tools\Godot-4.7.2\Godot_v4.7.2-stable_win64_console.exe' --headless --path .\godot --script res://tests/test_oath_ladder.gd -- --bargain-matrix
& 'C:\Tools\Godot-4.7.2\Godot_v4.7.2-stable_win64_console.exe' --headless --path .\godot --script res://tests/test_oath_ladder.gd -- --full-ladder
& 'C:\Tools\Godot-4.7.2\Godot_v4.7.2-stable_win64_console.exe' --headless --path .\godot --script res://tests/test_act_run.gd -- --sporeweave-matrix
& 'C:\Tools\Godot-4.7.2\Godot_v4.7.2-stable_win64_console.exe' --headless --path .\godot --script res://tests/test_act_run.gd -- --skyturn-matrix
& 'C:\Tools\Godot-4.7.2\Godot_v4.7.2-stable_win64_console.exe' --headless --path .\godot --script res://tests/test_act_run.gd -- --glasswright-probe --glasswright-holdout
& 'C:\Tools\Godot-4.7.2\Godot_v4.7.2-stable_win64_console.exe' --headless --path .\godot --script res://tests/test_act_run.gd -- --glasswright-expansion
& 'C:\Tools\Godot-4.7.2\Godot_v4.7.2-stable_win64_console.exe' --headless --path .\godot --script res://tests/test_act_run.gd -- --crucible-matrix
& 'C:\Tools\Godot-4.7.2\Godot_v4.7.2-stable_win64_console.exe' --headless --path .\godot --script res://tests/test_act_run.gd -- --wayfarer-matrix
& 'C:\Tools\Godot-4.7.2\Godot_v4.7.2-stable_win64_console.exe' --headless --path .\godot --script res://tests/test_act_run.gd -- --lamplight-matrix
& 'C:\Tools\Godot-4.7.2\Godot_v4.7.2-stable_win64_console.exe' --headless --path .\godot --script res://tests/test_act_run.gd -- --stormbreak-matrix
& 'C:\Tools\Godot-4.7.2\Godot_v4.7.2-stable_win64_console.exe' --headless --path .\godot --script res://tests/test_act_run.gd -- --second-watch-matrix
& 'C:\Tools\Godot-4.7.2\Godot_v4.7.2-stable_win64_console.exe' --headless --path .\godot --script res://tests/test_act_run.gd -- --last-light-matrix
& 'C:\Tools\Godot-4.7.2\Godot_v4.7.2-stable_win64_console.exe' --headless --path .\godot --script res://tests/test_act_run.gd -- --cinderwork-matrix
& 'C:\Tools\Godot-4.7.2\Godot_v4.7.2-stable_win64_console.exe' --headless --path .\godot --script res://tests/test_act_run.gd -- --kiln-reserve-matrix
& 'C:\Tools\Godot-4.7.2\Godot_v4.7.2-stable_win64_console.exe' --headless --path .\godot --script res://tests/test_act_run.gd -- --silken-rhythm-matrix
& 'C:\Tools\Godot-4.7.2\Godot_v4.7.2-stable_win64_console.exe' --headless --path .\godot --script res://tests/test_act_run.gd -- --astral-vigil-matrix
& 'C:\Tools\Godot-4.7.2\Godot_v4.7.2-stable_win64_console.exe' --headless --path .\godot --script res://tests/test_act_run.gd -- --guild-relics-matrix
& 'C:\Tools\Godot-4.7.2\Godot_v4.7.2-stable_win64_console.exe' --headless --path .\godot --script res://tests/test_act_run.gd -- --apothecary-matrix --apothecary-holdout
& 'C:\Tools\Godot-4.7.2\Godot_v4.7.2-stable_win64_console.exe' --headless --path .\godot --script res://tests/test_act_run.gd -- --tideglass-matrix
& 'C:\Tools\Godot-4.7.2\Godot_v4.7.2-stable_win64_console.exe' --headless --path .\godot --script res://tests/test_act_run.gd -- --tideworks-events-matrix --tideworks-events-holdout
& 'C:\Tools\Godot-4.7.2\Godot_v4.7.2-stable_win64_console.exe' --headless --path .\godot --script res://tests/test_act_run.gd -- --lockwarden-matrix --lockwarden-holdout
& 'C:\Tools\Godot-4.7.2\Godot_v4.7.2-stable_win64_console.exe' --headless --path .\godot --script res://tests/test_act_run.gd -- --kilnward-events-matrix --kilnward-events-holdout
& 'C:\Tools\Godot-4.7.2\Godot_v4.7.2-stable_win64_console.exe' --headless --path .\godot --script res://tests/test_act_run.gd -- --casting-crew-matrix --casting-crew-holdout
& 'C:\Tools\Godot-4.7.2\Godot_v4.7.2-stable_win64_console.exe' --headless --path .\godot --script res://tests/test_act_run.gd -- --slagwright-matrix --slagwright-holdout
& 'C:\Tools\Godot-4.7.2\Godot_v4.7.2-stable_win64_console.exe' --headless --path .\godot --script res://tests/test_act_run.gd -- --crown-reserve
& 'C:\Tools\Godot-4.7.2\Godot_v4.7.2-stable_win64_console.exe' --headless --path .\godot --script res://tests/test_act_run.gd -- --mothbinder-probe
& 'C:\Tools\Godot-4.7.2\Godot_v4.7.2-stable_win64_console.exe' --headless --path .\godot --script res://tests/test_act_run.gd -- --mothbinder-tideworks
& 'C:\Tools\Godot-4.7.2\Godot_v4.7.2-stable_win64_console.exe' --headless --path .\godot --script res://tests/test_act_run.gd -- --starreader-probe
& 'C:\Tools\Godot-4.7.2\Godot_v4.7.2-stable_win64_console.exe' --headless --path .\godot --script res://tests/test_act_run.gd -- --starreader-starter
& 'C:\Tools\Godot-4.7.2\Godot_v4.7.2-stable_win64_console.exe' --headless --path .\godot --script res://tests/test_act_run.gd -- --starreader-meridian
& 'C:\Tools\Godot-4.7.2\Godot_v4.7.2-stable_win64_console.exe' --headless --path .\godot --script res://tests/test_act_run.gd -- --belfry-duet
& 'C:\Tools\Godot-4.7.2\Godot_v4.7.2-stable_win64_console.exe' --headless --path .\godot --script res://tests/test_act_run.gd -- --tideworks-bosses
& 'C:\Tools\Godot-4.7.2\Godot_v4.7.2-stable_win64_console.exe' --headless --path .\godot --script res://tests/test_act_run.gd -- --kilnward-bosses
& 'C:\Tools\Godot-4.7.2\Godot_v4.7.2-stable_win64_console.exe' --headless --path .\godot --script res://tests/test_act_run.gd -- --belfry-bosses
& 'C:\Tools\Godot-4.7.2\Godot_v4.7.2-stable_win64_console.exe' --headless --path .\godot --script res://tests/test_act_run.gd -- --saltcoil
& 'C:\Tools\Godot-4.7.2\Godot_v4.7.2-stable_win64_console.exe' --headless --path .\godot --script res://tests/test_act_run.gd -- --dross-saint
& 'C:\Tools\Godot-4.7.2\Godot_v4.7.2-stable_win64_console.exe' --headless --path .\godot --script res://tests/test_act_run.gd -- --last-witness
& 'C:\Tools\Godot-4.7.2\Godot_v4.7.2-stable_win64_console.exe' --headless --path .\godot --script res://tests/test_starreader.gd
& 'C:\Tools\Godot-4.7.2\Godot_v4.7.2-stable_win64_console.exe' --headless --path .\godot --script res://tests/test_mothbinder.gd
& 'C:\Tools\Godot-4.7.2\Godot_v4.7.2-stable_win64_console.exe' --headless --path .\godot --script res://tests/test_glasswright.gd
& 'C:\Tools\Godot-4.7.2\Godot_v4.7.2-stable_win64_console.exe' --headless --path .\godot --script res://tests/test_neutral_cards.gd
& 'C:\Tools\Godot-4.7.2\Godot_v4.7.2-stable_win64_console.exe' --headless --path .\godot --script res://tests/test_combat_display.gd
& 'C:\Tools\Godot-4.7.2\Godot_v4.7.2-stable_win64_console.exe' --headless --path .\godot --script res://tests/test_act_screen.gd
& 'C:\Tools\Godot-4.7.2\Godot_v4.7.2-stable_win64_console.exe' --headless --path .\godot --script res://tests/test_run_save.gd
node lab.mjs test
node lab.mjs build
```

To watch the full native boss sequence play automatically, run:

```powershell
& 'C:\Tools\Godot-4.7.2\Godot_v4.7.2-stable_win64.exe' --path .\godot --script res://tests/showcase_3d.gd
```

Pass `--max-fps 60 --resolution 1920x1080` before `--script` and `-- --frame-timing` after the script path to measure the live replay's frame intervals on your machine.
Pass `-- --underworks` to watch the Still Engine sequence.
Pass `-- --glasswright` to watch Flashforge fight the campaign Carillon.
Pass `-- --forgework` to watch Undercut interrupt Double Toll and see Forgework finish the fight.
Pass `-- --crown` to watch Flashforge play both Siphon outcomes in a full Hollow Crown fight.
Pass `-- --mothbinder` or `-- --nightspore` to play the two Carillon demonstrations automatically.
Pass `-- --tideworks` to play the revised Mothbinder starter against Bell Escort.
Pass `-- --starreader` or `-- --stillwater` to play the two Starreader demonstrations.
Pass `-- --ringfall` to play the revised Starreader starter against the Rookery.
Pass `-- --meridian` to watch the scheduled Energy and defensive Unseal sequence against the Hollow Crown.
Pass `-- --duet` to watch Thread Ward and Wedge Strike in the Mute Belfry's weaving loft.
Pass `-- --sluiceheart` to watch Backpressure build and resolve in the Tideworks sluice chamber.
Pass `-- --matron` to watch Glaze fire, chip away and expose the Kiln Matron to a heavy strike.
Pass `-- --harp` to watch Aftertone update with hand size and release across the chantry.
Pass `-- --saltcoil` to watch the Tide Anchor power Sounding and see the fight after the link breaks.
Pass `-- --dross-saint` to watch Spill and the choice between clearing Dross and playing another card.
Pass `-- --last-witness` to watch both Verdict outcomes in the tribunal.
Pass `-- --alarm-bells` to watch the Saltcoil and Tide Anchor open with 6 Block and the Bellkeeper carry two potions.
Pass `-- --heavy-draw` to watch that fight begin with four cards.
Pass `-- --rising-toll` to watch the single potion allowance and turn-four Strength bonus in a full 3D fight.
Pass `-- --final-measure` to watch the countdown and fourth-card Block rule through victory.
Pass `-- --sporeweave` to watch Crossweave, Tack Stitch and a Poison-boosted Briar Piercer hit in the native Carillon fight.
Pass `-- --skyturn` to watch Rechart change the Omen queue and Counterglow bring Energy forward against the Hollow Crown.
Pass `-- --crucible` to watch Quench, Heat carryover and Throughdraft's Temper during the Carillon fight.
Pass `-- --wayfarer` to watch the Block-powered Bulwark Lash counter and Signal Fire against the Carillon.
Pass `-- --lamplight` to watch Camp Beacon turn retained cards into opening Block against the Carillon.
Pass `-- --stormbreak` to watch Sparksplitter spend extra Energy against a group in the native arena.
Pass `-- --second-watch` to watch discard recovery and Nightwatch Standard against the Carillon.
Pass `-- --last-light` to watch Packframe and Last Light play off the draw pile against the Carillon.
Pass `-- --cinderwork` to watch Bellows Ram break Double Toll and Tempered Bearing build Strength from Exhaust.
Pass `-- --kiln-reserve` to watch Heat Sink, Waterline and Kiln Reserve cycle Heat against the Carillon.
Pass `-- --silken-rhythm` to watch Spore Relay and the once-per-turn Follow defense against Kiln Choir.
Pass `-- --astral-vigil` to watch Far Seal release the last queued Omen and Astral Vigil add Block at dawn against the Carillon.
Pass `-- --lockwarden` to watch both gate seals break and the weakening strike forecast through victory.
Pass `-- --slagwright` to watch two hits shed the Mantle for Scorch and weaken Slag Cast through victory.
Pass `-- --casting-crew` to watch a partial Block weaken Hot Rivet and the Skimmer turn the remaining Scorch into a shared ward.

## Export the Windows preview

Install the Godot 4.7.2 Windows export templates. From the project root, create the destination and run the export. Include the engine license and copyright notices when distributing the package. [Godot export guide](https://docs.godotengine.org/en/4.7/tutorials/export/exporting_projects.html)

```powershell
New-Item -ItemType Directory -Force .\dist\Bellwrought-Belfry-Windows
& 'C:\Tools\Godot-4.7.2\Godot_v4.7.2-stable_win64_console.exe' --headless --path .\godot --export-release 'Windows Preview' 'C:\Games\StSClone\dist\Bellwrought-Belfry-Windows\Bellwrought.exe'
```

The Godot rules engine is authoritative. The JavaScript engine and its optional browser lab are reference fixtures. The browser build command writes `dist/bellwrought-lab.html`.
