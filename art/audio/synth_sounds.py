"""Synthesize the vertical slice's sound effects and ambience, which the whole
game also uses for its core combat sounds (hits, Block, cards, bells).

Usage (from the repo root):
    /home/claude/bpyenv/bin/python art/audio/synth_sounds.py godot/assets/slice/audio

Every sound is generated from modal resonators, bell partials, filtered noise
and envelopes (the toolkit in sfx_game.py, on top of audiolib.py), so nothing
recorded or third-party is used. Bell tones use the inharmonic partials of a
cast bronze bell (hum, prime, tierce, quint, nominal). The files keep their
names and stay 16-bit mono WAV, so slice_audio.gd's volume table still applies.
"""
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import audiolib as al  # noqa: E402
from sfx_game import (band, bell, card_swish, chirp, crackle, env, hz, lowpass, master, mix, modal,  # noqa: E402
                      n_of, noise, pad, pad_to, place, report, riffle, room, sparkle, swell, swept, thump, tt)
import sfx_game  # noqa: E402

G3, B3, D4, G4, B4, D5, G5 = (hz(n) for n in (55, 59, 62, 67, 71, 74, 79))


def card_draw():
    slide = card_swish(0.17, 1800, 5200, 1, 0.8)
    tick = band(noise(0.008, 2), 3000, 10000) * env(0.008, 0.0012, 0.0002)
    return master(place(pad_to(slide, 0.22), tick, 0.12, 0.6), rms=-22)


def card_hover():
    tick = band(noise(0.012, 3), 3000, 11000) * env(0.012, 0.0015, 0.0003)
    return master(place(card_swish(0.05, 3500, 6000, 4, 0.15), tick, 0, 1.0), rms=-27)


def card_play():
    whoosh = card_swish(0.24, 900, 4200, 5, 0.6)
    slap = mix(thump(240, 140, 0.12, 0.025, 6, click=1.0, body_harm=0.4), band(noise(0.05, 7), 500, 4000) * env(0.05, 0.008))
    out = place(pad_to(whoosh, 0.45), slap, 0.17, 0.9)
    return master(room(out, 0.1, 0.4), rms=-19)


def hit_light():
    body = thump(170, 62, 0.4, 0.07, 8, click=0.9, body_harm=0.35)
    crunch = band(noise(0.09, 9), 700, 6000) * env(0.09, 0.016, 0.0005)
    ring = bell(hz(80), 0.5, 0.18, 1.1, 10, 0.1)
    out = mix(body, crunch * 0.7, ring * 0.18)
    return master(room(out, 0.08, 0.4, 3500), rms=-15)


def hit_heavy():
    body = thump(120, 36, 1.0, 0.2, 11, click=1.0, body_harm=0.45)
    crunch = band(noise(0.25, 12), 250, 5000) * env(0.25, 0.04, 0.0005)
    debris = crackle(0.5, 30, 13, 800, 5000) * np.linspace(1, 0, n_of(0.5))
    clang = bell(hz(63), 1.0, 0.45, 1.3, 14, 0.3)
    out = mix(body, crunch * 0.9, clang * 0.3)
    out = place(out, debris, 0.04, 0.35)
    return master(room(out, 0.14, 0.9, 2500), rms=-14)


def block_gain():
    plate = modal(1240, [1.0, 1.34, 2.1, 2.76, 3.9], [1.0, 0.6, 0.4, 0.25, 0.12], [0.35, 0.3, 0.2, 0.12, 0.07], 0.9, 15,
                  spread=0.002)
    shine = sparkle(0.5, 8, 16, scale=[hz(88), hz(93), hz(95)])
    whoosh = swept(0.2, 1500, 6000, q=1.6, seed=17) * swell(0.2, 0.8, 1.6)
    out = pad_to(whoosh * 0.35, 1.0)
    place(out, plate, 0.16, 0.6)
    place(out, shine, 0.18, 0.2)
    return master(room(out, 0.2, 0.7), rms=-19)


def block_hit():
    clang = modal(980, [1.0, 1.47, 2.09, 2.68, 3.32, 4.5], [1.0, 0.8, 0.55, 0.4, 0.25, 0.12],
                  [0.3, 0.24, 0.17, 0.12, 0.08, 0.05], 0.8, 18, spread=0.003, attack=0.0002)
    out = mix(clang * 0.75, thump(150, 75, 0.25, 0.05, 19, click=0.8) * 0.6,
              band(noise(0.05, 20), 2500, 11000) * env(0.05, 0.006, 0.0002) * 0.5)
    return master(room(out, 0.12, 0.6, 4000), rms=-16)


def turn_bell():
    out = bell(G4, 2.8, 1.0, 0.9, 21, 0.25)
    return master(room(out, 0.25, 1.8, 4000), rms=-19)


def enemy_turn():
    toll = bell(G3, 3.2, 1.2, 0.7, 22, 0.3)
    rumble = lowpass(noise(3.2, 23), 160) * swell(3.2, 0.25, 1.3)
    out = mix(toll, rumble * 0.6)
    return master(room(out, 0.3, 2.4, 2500), rms=-18)


def shuffle():
    out = riffle(0.5, 16, 24, True)
    out = mix(out, card_swish(0.55, 1200, 4000, 25, 0.25))
    return master(out, rms=-22)


def exhaust():
    roar = swept(0.9, 500, 2600, q=0.9, seed=26) * swell(0.9, 0.2, 1.2)
    out = mix(roar * 0.5, crackle(0.9, 45, 27, 1500, 9000) * np.linspace(1, 0.2, n_of(0.9)),
              band(noise(0.9, 28), 4000, 12000) * env(0.9, 0.3, 0.05) * 0.2)
    return master(room(out, 0.12, 0.7), rms=-20)


def victory():
    out = np.zeros(n_of(4.4))
    for index, freq in enumerate((G4, B4, D5, G5)):
        place(out, bell(freq, 3.6, 0.9, 0.85, 30 + index, 0.25), index * 0.22, 0.5)
    place(out, pad([G3, D4, B4], 3.2, 0.6, 2.0, seed=35), 0.6, 0.06)
    place(out, sparkle(2.0, 18, 36, scale=[G5, B4 * 2, D5 * 2]), 0.7, 0.12)
    return master(room(out, 0.3, 2.4, 4500), rms=-16)


def defeat():
    out = np.zeros(n_of(4.6))
    for index, freq in enumerate((hz(57), hz(55), hz(50))):
        place(out, bell(freq, 3.2, 0.9, 0.5, 40 + index, 0.2, muted=0.6), index * 0.7, 0.6)
    place(out, lowpass(noise(4.6, 44), 140) * swell(4.6, 0.5, 1.2), 0, 0.3)
    return master(room(out, 0.35, 2.8, 2200), rms=-17)


def button():
    tick = band(noise(0.01, 45), 1500, 8000) * env(0.01, 0.0015, 0.0002)
    body = thump(720, 480, 0.06, 0.012, 46, click=0.0) * 0.25
    return master(place(pad_to(body, 0.08), tick, 0, 1.0), rms=-24)


def deny():
    out = np.zeros(n_of(0.35))
    for at in (0.0, 0.12):
        x = tt(0.14)
        buzz = sum(np.sin(2 * np.pi * f * x) / k for k, f in ((1, 150), (2, 300), (3, 450), (1.5, 159)))
        place(out, lowpass(buzz, 1400) * env(0.14, 0.05, 0.004), at, 0.6)
    return master(out, rms=-21)


def power():
    rise = swept(0.8, 300, 3000, q=1.2, seed=47) * swell(0.8, 0.9, 2.0)
    tone = chirp(G3, G4, 0.8, shape=1.5) * swell(0.8, 0.9, 2.2) * 0.2
    out = pad_to(mix(rise * 0.6, tone), 1.8)
    place(out, bell(G5, 1.2, 0.5, 1.0, 48, 0.3), 0.72, 0.5)
    place(out, sparkle(0.8, 10, 49, scale=[G5, D5 * 2]), 0.75, 0.15)
    return master(room(out, 0.25, 1.2), rms=-18)


def buff():
    out = np.zeros(n_of(1.0))
    place(out, bell(hz(76), 0.9, 0.35, 0.9, 50, 0.15), 0.0, 0.6)
    place(out, bell(hz(83), 0.9, 0.3, 0.9, 51, 0.15), 0.08, 0.5)
    return master(room(out, 0.2, 0.8), rms=-20)


def debuff():
    slide = chirp(620, 210, 0.5, 0.25) * 0.5
    dull = bell(hz(63), 0.7, 0.3, 0.5, 52, 0.1, muted=0.5)
    out = mix(lowpass(slide, 2500), dull * 0.5, swept(0.4, 2000, 400, q=1.4, seed=53) * env(0.4, 0.15, 0.02) * 0.3)
    return master(room(out, 0.18, 0.7, 2500), rms=-20)


def heal():
    out = np.zeros(n_of(1.3))
    for index, freq in enumerate((hz(72), hz(76), hz(79))):
        place(out, bell(freq, 0.9, 0.35, 0.6, 54 + index, 0.1), index * 0.07, 0.5)
    place(out, pad([hz(60), hz(67)], 1.2, 0.15, 0.8, seed=58), 0, 0.05)
    return master(room(out, 0.25, 0.9), rms=-20)


def boss_intro():
    seconds = 5.4
    out = mix(bell(hz(43), seconds, 2.2, 1.2, 60, 0.45),
              lowpass(noise(seconds, 61), 140) * swell(seconds, 0.35, 1.4) * 0.8,
              thump(80, 32, 1.5, 0.4, 62, click=0.4) * 0.5)
    place(out, bell(hz(50), 4.2, 1.6, 0.8, 63, 0.3), 0.05, 0.4)
    return master(room(out, 0.35, 3.0, 2200), rms=-15)


def ambience():
    """A 24 second loop: low drones, a breathing wind, distant bells and drips."""
    seconds = 26.0
    x = tt(seconds)
    out = np.zeros_like(x)
    for freq, gain, rate in ((55.0, 0.35, 1 / 24), (82.4, 0.22, 2 / 24), (110.3, 0.12, 3 / 24)):
        out += np.sin(2 * np.pi * freq * x) * gain * (0.7 + 0.3 * np.sin(2 * np.pi * rate * x))
    wind = lowpass(lowpass(noise(seconds, 64), 420), 320)
    out += wind * 2.4 * (0.6 + 0.4 * np.sin(2 * np.pi * x * 2 / 24))
    rng = np.random.default_rng(65)
    for start in (3.0, 11.5, 18.0):
        place(out, bell(rng.choice((hz(50), hz(52), hz(48))), 5.0, 1.6, 0.4, int(start * 10), 0.1), start, 0.1)
    for start in rng.uniform(0.5, 22.5, 9):
        drip = chirp(rng.uniform(900, 1400), rng.uniform(1800, 2600), 0.06, 0.02)
        place(out, drip, start, 0.08)
    looped = al.loop_seam(out, 2.0)[:n_of(24.0)]
    # The circular filter suits a loop: its end flows into its start.
    looped = al.highpass(looped, 28)
    return al.normalize(looped - np.mean(looped), -2.5)


SOUNDS = {
    "card_draw": card_draw, "card_hover": card_hover, "card_play": card_play, "hit_light": hit_light,
    "hit_heavy": hit_heavy, "block_gain": block_gain, "block_hit": block_hit, "turn_bell": turn_bell,
    "enemy_turn": enemy_turn, "shuffle": shuffle, "exhaust": exhaust, "victory": victory, "defeat": defeat,
    "button": button, "deny": deny, "power": power, "buff": buff, "debuff": debuff, "heal": heal,
    "boss_intro": boss_intro, "ambience": ambience,
}


def main():
    out_dir = sys.argv[1] if len(sys.argv) > 1 else "godot/assets/slice/audio"
    os.makedirs(out_dir, exist_ok=True)
    failed = []
    for name, build in SOUNDS.items():
        sig = build()
        if report(name, sig, sfx_game.last_aim if name != "ambience" else None, loop=name == "ambience"):
            failed.append(name)
        al.write_wav(os.path.join(out_dir, name + ".wav"), sig)
    if failed:
        print("check these:", ", ".join(failed))
        sys.exit(1)


if __name__ == "__main__":
    main()
