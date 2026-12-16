# Audio credits

Every sound in Bellwrought is original. Each one is synthesized by the project's own Python code from oscillators, noise, filters, envelopes, bell partials, plucked-string and modal models, and a synthetic reverb. No recordings, samples, sound fonts, downloaded or third-party audio are used. No melody or motif comes from an existing game, film or song.

The project has no license file. The sounds and the code that makes them are the project owner's own work, under the same terms as the rest of the game.

## Where each sound comes from

All generators live in `art/audio/` and build on the shared toolkit `art/audio/audiolib.py`.

| Folder | Generator | What it holds |
| --- | --- | --- |
| `godot/assets/music/` | `music_explore.py` | Title, route music for each act (`map_1` to `map_3`), shop, rest and event loops, and the victory and defeat stingers |
| `godot/assets/music/` | `music_combat.py` | Fight, elite and boss loops for each act (`fight_1` to `boss_3`) |
| `godot/assets/audio/enemies/<enemy>/` | `enemies_act1.py`, `enemies_act2.py`, `enemies_act3.py` | Each enemy's `attack`, `hurt`, `death`, `block` and `cast` sounds, plus `intro` for elites and bosses. The folder name is the enemy's name in lower case, with each run of other characters turned into `_` |
| `godot/assets/audio/sfx/` | `sfx_game.py` | 40 game sounds: route, rewards, gold, relics, potions, shop, rest, events, menus, tooltips, sliders, turn start, energy, exhaust, discard, status ticks, the low-health heartbeat, each hero's card-play flavor, and generic enemy death, Block and cast sounds |
| `godot/assets/slice/audio/` | `synth_sounds.py` | The 21 core combat and menu sounds: card play, draw, hover, hits, Block, turn bell, shuffle, buffs, debuffs, heal, victory, defeat, boss intro, buttons and the ambience loop |

Music is Ogg Vorbis. Effects are mono Ogg Vorbis, except the slice set, which is 16-bit mono WAV.

## Regenerating

Run each generator from the repository root with the project's Python environment (numpy is the only dependency, and ffmpeg writes the Ogg files):

```
python art/audio/music_explore.py godot/assets/music
python art/audio/music_combat.py godot/assets/music
python art/audio/enemies_act1.py godot/assets/audio/enemies
python art/audio/enemies_act2.py godot/assets/audio/enemies
python art/audio/enemies_act3.py godot/assets/audio/enemies
python art/audio/sfx_game.py godot/assets/audio/sfx
python art/audio/synth_sounds.py godot/assets/slice/audio
```

Every generator uses fixed seeds, so the same code always makes the same files. `sfx_game.py` and `synth_sounds.py` print each file's peak, RMS and length, and exit with an error if a file clips, clicks at its ends, carries DC offset or falls outside its peak range.

Then refresh Godot's import files:

```
cd godot
godot --headless --path . --import
```

## How the game plays them

- `scripts/music_player.gd` picks a track for each context (`map_2`, `elite_3`, `shop` and so on). If a track is missing it falls back to the generic one and then to the slice ambience. Victory and defeat play once; everything else loops.
- `scripts/slice/slice_audio.gd` holds the effect volumes and the enemy sound fallbacks. An enemy with no death, Block, cast or intro file uses the generic one. An enemy with no attack or hurt file stays quiet, because the generic impact already sounds.
- `scripts/battle_sounds.gd` turns combat events into timed cues. Sound never changes a fight.
- Music plays on the Music bus and effects on the SFX bus. Each bus has its own volume slider in Settings.
