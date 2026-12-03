# Bellwrought

Bellwrought is an original Windows roguelike deckbuilder in development. The Tideworks is its first playable act. A native 3D combat demo features the Drowned Carillon in a lit vault with animated models and combat effects. The source project requires Godot 4.7.2. See the [master spec](MASTER_SPEC.md) and [roadmap](PROGRESS.md).

## Play

On this Windows machine, double-click `Run Bellwrought.cmd`. It launches the Godot project with the portable Godot 4.7.2 executable installed at `C:\Tools\Godot-4.7.2\Godot_v4.7.2-stable_win64.exe`. If that path changes, edit the launcher or run the project from an [official Godot download](https://godotengine.org/download/windows/):

```powershell
& 'C:\Tools\Godot-4.7.2\Godot_v4.7.2-stable_win64.exe' --path .\godot
```

The launcher opens the Tideworks route map. Pick a highlighted starting fight, or choose **3D combat demo** to go straight to the Carillon. Select Starter, Guard Break, or Iron Ward and choose **Restart fight** to apply the selected encounter, seed and deck. Guard Break can remove the boss's Block to interrupt Double Toll. Iron Ward can use Weak and Block to absorb it.

Click a card, then click the enemy model or its intent panel. You can also drag a card onto the stage and drop it on the enemy model. Escape cancels targeting and Space ends the turn. Hover over a card for its upgrade and keywords. **Reduce motion** suppresses combat animation and flashes while keeping feedback text. The window supports sizes down to 900×700.

The full Carillon fight is recorded locally at `dist/Bellwrought-3D-Polish.mp4` when the demonstration has been exported.

## Verify

Run from this folder:

```powershell
& 'C:\Tools\Godot-4.7.2\Godot_v4.7.2-stable_win64_console.exe' --headless --path .\godot --script res://tests/test_combat.gd
& 'C:\Tools\Godot-4.7.2\Godot_v4.7.2-stable_win64_console.exe' --headless --path .\godot --script res://tests/test_bellkeeper_cards.gd -- --boss-probe
& 'C:\Tools\Godot-4.7.2\Godot_v4.7.2-stable_win64_console.exe' --headless --path .\godot --script res://tests/test_act_map.gd
& 'C:\Tools\Godot-4.7.2\Godot_v4.7.2-stable_win64_console.exe' --headless --path .\godot --script res://tests/test_act_run.gd -- --act-probe
& 'C:\Tools\Godot-4.7.2\Godot_v4.7.2-stable_win64_console.exe' --headless --path .\godot --script res://tests/test_act_screen.gd
node lab.mjs test
node lab.mjs build
```

To watch the full native boss sequence play automatically, run:

```powershell
& 'C:\Tools\Godot-4.7.2\Godot_v4.7.2-stable_win64.exe' --path .\godot --script res://tests/showcase_3d.gd
```

Pass `--max-fps 60 --resolution 1920x1080` before `--script` and `-- --frame-timing` after the script path to measure the live replay's frame intervals on your machine.

The Godot rules engine is authoritative. The JavaScript engine and its optional browser lab are reference fixtures. The browser build command writes `dist/bellwrought-lab.html`.
