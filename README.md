# Bellwrought

Bellwrought is an original roguelike deckbuilder in development. The current playable slice is a native Godot combat laboratory with seeded fights, card targeting, enemy intentions, damage forecasts and deterministic replay. [MASTER_SPEC.md](MASTER_SPEC.md) is the authoritative game specification; [PROGRESS.md](PROGRESS.md) lists unfinished work. This is not a packaged release.

## Play the native combat lab

On this Windows machine, double-click `Run Bellwrought.cmd`. It launches the Godot project with the portable Godot 4.7.2 executable installed at `C:\Tools\Godot-4.7.2\Godot_v4.7.2-stable_win64.exe`. If that path changes, edit the launcher or run the project from an [official Godot download](https://godotengine.org/download/windows/):

```powershell
& 'C:\Tools\Godot-4.7.2\Godot_v4.7.2-stable_win64.exe' --path .\godot
```

Choose an encounter and seed, then click a card. For a targeted card, click a living enemy; Escape cancels targeting. Space ends the turn. The lab starts with a Copper Latch relic and one Spark Vial potion; click the potion to gain energy and draw a card. Restart uses the selected seed and encounter. The window supports sizes down to 900×700.

## Verify

Run from this folder:

```powershell
& 'C:\Tools\Godot-4.7.2\Godot_v4.7.2-stable_win64_console.exe' --headless --path .\godot --script res://tests/test_combat.gd
node lab.mjs test
node lab.mjs build
```

The Godot simulation is the authoritative engine for new native work. The JavaScript engine and browser lab are the restored reference checkpoint; `node lab.mjs build` writes `dist/bellwrought-lab.html`. Both contain development encounters, not a complete run. The executable Godot editor is a local dependency and is not committed to the repository.
