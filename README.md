# Bellwrought

Bellwrought is an original roguelike deckbuilder in development. The current playable slice is a native Godot combat laboratory with seeded fights, card targeting, enemy intentions, damage forecasts and deterministic replay. [MASTER_SPEC.md](MASTER_SPEC.md) is the authoritative game specification; [PROGRESS.md](PROGRESS.md) lists unfinished work. This is not a packaged release.

## Play the native combat lab

On this Windows machine, double-click `Run Bellwrought.cmd`. It launches the Godot project with the portable Godot 4.7.2 executable installed at `C:\Tools\Godot-4.7.2\Godot_v4.7.2-stable_win64.exe`. If that path changes, edit the launcher or run the project from an [official Godot download](https://godotengine.org/download/windows/):

```powershell
& 'C:\Tools\Godot-4.7.2\Godot_v4.7.2-stable_win64.exe' --path .\godot
```

The lab opens on the Drowned Carillon. Select Starter, Guard Break, or Iron Ward in the deck picker, then choose Restart Fight to apply the seed, encounter, and deck. Guard Break uses efficient burst damage to interrupt Double Toll. Iron Ward can use Weak and Block to absorb it. All presets start with one Spark Vial potion.

Click a card to play it and choose a living enemy for targeted effects. Escape cancels targeting and Space ends the turn. Hover over a card to see keyword definitions and its upgrade. Reduce motion turns off impact flashes. The window supports sizes down to 900×700.

## Verify

Run from this folder:

```powershell
& 'C:\Tools\Godot-4.7.2\Godot_v4.7.2-stable_win64_console.exe' --headless --path .\godot --script res://tests/test_combat.gd
& 'C:\Tools\Godot-4.7.2\Godot_v4.7.2-stable_win64_console.exe' --headless --path .\godot --script res://tests/test_bellkeeper_cards.gd -- --boss-probe
node lab.mjs test
node lab.mjs build
```

The Godot simulation is the authoritative engine for new native work. The JavaScript engine and browser lab are the restored reference checkpoint; `node lab.mjs build` writes `dist/bellwrought-lab.html`. Both contain development encounters, not a complete run. The executable Godot editor is a local dependency and is not committed to the repository.
