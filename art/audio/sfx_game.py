"""Synthesize Bellwrought's game sound effects: the route, rewards, menus and
the combat layers (turn start, energy, statuses, hero flavors, enemy stand-ins).

Usage (from the repo root):
    /home/claude/bpyenv/bin/python art/audio/sfx_game.py godot/assets/audio/sfx

Every sound is built from oscillators, filtered noise, modal resonators and
envelopes on top of art/audio/audiolib.py. Nothing is sampled or recorded.
The palette follows the game: bronze bells, tide water, glass, furnace heat,
moth wings and starlight. Output is mono Ogg Vorbis, each file mastered to a
peak of about -1 dBFS and to the loudness of its family (quiet UI ticks,
fuller rewards and combat layers).

The building blocks here are also used by synth_sounds.py for the vertical
slice's sounds, so both share one production chain.
"""
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import audiolib as al  # noqa: E402

RATE = al.RATE


# ---- time and envelopes ------------------------------------------------
def n_of(seconds):
    return int(round(RATE * seconds))


def tt(seconds):
    return np.arange(n_of(seconds)) / RATE


def env(seconds, tau, attack=0.002, hold=0.0):
    """Smooth raised-cosine attack, optional hold, exponential decay."""
    x = tt(seconds)
    rise = np.clip(x / max(attack, 1e-5), 0, 1)
    rise = 0.5 - 0.5 * np.cos(np.pi * rise)
    fall = np.exp(-np.maximum(x - attack - hold, 0) / max(tau, 1e-5))
    return rise * fall


def swell(seconds, peak_at=0.5, power=2.0):
    """Rises to 1 at peak_at (fraction), then falls to 0, curved."""
    x = np.linspace(0, 1, n_of(seconds))
    up = np.clip(x / peak_at, 0, 1) ** power
    down = np.clip((1 - x) / (1 - peak_at), 0, 1) ** (power * 0.6)
    return np.minimum(up, down)


def place(target, source, start, gain=1.0):
    """Adds source into target at start seconds. A source that does not begin
    at silence (a filter's ringing cut at its start) is eased in over 1 ms."""
    source = np.asarray(source, dtype=float)
    if len(source) > 64 and abs(source[0]) > 1e-3 * (np.max(np.abs(source)) + 1e-12):
        k = n_of(0.001)
        source = source.copy()
        source[:k] *= 0.5 - 0.5 * np.cos(np.linspace(0, np.pi, k))
    return al.mix_at(target, source, max(0.0, start), gain)


def mix(*parts):
    """Adds signals of different lengths, all starting together."""
    out = np.zeros(max(len(part) for part in parts))
    for part in parts:
        out[:len(part)] += part
    return out


def pad_to(sig, seconds):
    out = np.zeros(max(len(sig), n_of(seconds)))
    out[:len(sig)] = sig
    return out


# ---- sources -----------------------------------------------------------
def noise(seconds, seed):
    return np.random.default_rng(seed).normal(0, 0.5, n_of(seconds))


# audiolib's filters work on the whole buffer in the FFT domain, which wraps a
# sound's end onto its start. Padding with silence first keeps every edge clean.
PAD = 8192


def _padded(fn, sig, *args):
    sig = np.asarray(sig, dtype=float)
    return fn(np.concatenate([np.zeros(PAD), sig, np.zeros(PAD)]), *args)[PAD:PAD + len(sig)]


def lowpass(sig, cutoff, order=2):
    out = _padded(al.lowpass, sig, cutoff, order)
    # A zero-phase filter rings a little before an onset; at the very start of a
    # buffer that ringing is cut, so ease it in over a few of its cycles.
    k = min(len(out) // 4, n_of(min(0.012, 3.0 / cutoff)))
    if k > 1:
        out[:k] *= 0.5 - 0.5 * np.cos(np.linspace(0, np.pi, k))
    return out


def highpass(sig, cutoff, order=2):
    return _padded(al.highpass, sig, cutoff, order)


def band(sig, low, high, order=2):
    return highpass(lowpass(sig, high, order), low, order)


def damped(freq, seconds, tau, phase=0.0, glide=0.0):
    """One damped partial. glide bends the pitch by that fraction over the decay."""
    x = tt(seconds)
    f = freq * (1 + glide * np.exp(-x / max(tau * 0.5, 1e-4)))
    return tail(np.sin(2 * np.pi * np.cumsum(f) / RATE + phase) * np.exp(-x / tau))


def modal(freq, ratios, amps, taus, seconds, seed=0, spread=0.0, attack=0.0008):
    """A struck resonant body: a sum of damped partials at inharmonic ratios.
    spread adds a slightly detuned twin to each partial, so it beats like real metal."""
    rng = np.random.default_rng(seed)
    out = np.zeros(n_of(seconds))
    for ratio, amp, tau in zip(ratios, amps, taus):
        f = freq * ratio
        if f > RATE * 0.45:
            continue
        out += amp * damped(f, seconds, tau, rng.random() * 0.3)
        if spread:
            out += amp * 0.45 * damped(f * (1 + spread * rng.uniform(0.5, 1.5)), seconds, tau * 0.9, rng.random() * 6.28)
    x = tt(seconds)
    return tail(out * np.clip(x / attack, 0, 1), seconds * 0.3)


def tail(sig, seconds=0.05):
    """Fades the last moments of a buffer, so a ring cut short never clicks."""
    k = min(len(sig) // 3, n_of(seconds))
    if k > 1:
        sig = sig.copy()
        sig[-k:] *= 0.5 + 0.5 * np.cos(np.linspace(0, np.pi, k))
    return sig


# Cast bronze bell: hum, prime, tierce (minor third), quint, nominal and upper partials.
BELL_RATIOS = [0.5, 1.0, 1.183, 1.506, 2.0, 2.514, 2.662, 3.011, 4.166, 5.433, 6.796]
BELL_AMPS = [0.55, 1.0, 0.5, 0.32, 0.62, 0.26, 0.2, 0.18, 0.12, 0.08, 0.05]
BELL_LIFE = [1.7, 1.0, 0.85, 0.7, 0.6, 0.42, 0.38, 0.33, 0.22, 0.15, 0.1]


def bell(freq, seconds, decay=1.0, bright=1.0, seed=0, strike=0.25, muted=1.0):
    """A bronze bell with beating partials and a short strike transient.
    muted < 1 shortens the upper partials (a cracked or damped bell)."""
    amps = [a * (bright if r > 2 else 1.0) for r, a in zip(BELL_RATIOS, BELL_AMPS)]
    taus = [life * decay * (muted if r > 1.2 else 1.0) for r, life in zip(BELL_RATIOS, BELL_LIFE)]
    body = modal(freq, BELL_RATIOS, amps, taus, seconds, seed, spread=0.0016)
    if strike:
        hit = band(noise(0.03, seed + 7), freq * 2, min(freq * 12, 16000)) * env(0.03, 0.006, 0.0005)
        body = place(body, hit, 0, strike * 2.5)
    return body


# Free-free bar ratios: a glass rod or a wine glass rim, bright and pure.
GLASS_RATIOS = [1.0, 2.756, 5.404, 8.933]


def glass(freq, seconds, decay=1.0, seed=0, tink=0.4):
    body = modal(freq, GLASS_RATIOS, [1.0, 0.42, 0.2, 0.08], [0.9 * decay, 0.45 * decay, 0.2 * decay, 0.09 * decay],
                 seconds, seed, spread=0.0009, attack=0.0004)
    if tink:
        hit = band(noise(0.012, seed + 3), 4000, 15000) * env(0.012, 0.002, 0.0002)
        body = place(body, hit, 0, tink * 3)
    return body


COIN_RATIOS = [1.0, 1.594, 2.136, 2.653, 3.156, 4.06]


def coin(freq, seed, life=0.18):
    rng = np.random.default_rng(seed)
    amps = [1.0, 0.7, 0.55, 0.4, 0.3, 0.18]
    taus = [life * rng.uniform(0.8, 1.2) * k for k in (1.0, 0.8, 0.6, 0.5, 0.4, 0.3)]
    tone = modal(freq, COIN_RATIOS, amps, taus, life * 3, seed, spread=0.003, attack=0.0003)
    tick = band(noise(0.006, seed), 5000, 16000) * env(0.006, 0.0012, 0.0002)
    return place(tone, tick, 0, 1.4)


def thump(top, bottom, seconds, tau, seed=0, click=0.4, body_harm=0.25):
    """A felt-heavy hit: a sine falling in pitch with a soft second harmonic and a click."""
    x = tt(seconds)
    f = bottom + (top - bottom) * np.exp(-x / (tau * 0.35))
    phase = 2 * np.pi * np.cumsum(f) / RATE
    sig = tail((np.sin(phase) + body_harm * np.sin(2 * phase + 0.3)) * env(seconds, tau, 0.0015))
    if click:
        crack = band(noise(0.04, seed), 600, 5000) * env(0.04, 0.006, 0.0004)
        sig = place(sig, crack, 0, click)
    return sig


def swept(seconds, start, end, q=1.6, seed=0, block=1024):
    """Noise through a band-pass whose centre moves from start to end Hz (log),
    built from overlapped FFT frames, so it is fast for long sounds too."""
    sig = noise(seconds, seed)
    n = len(sig)
    hop = block // 4
    frames = max(1, (n - block) // hop + 1)
    pad = np.zeros(frames * hop + block)
    pad[:n] = sig
    win = np.hanning(block)
    freqs = np.fft.rfftfreq(block, 1 / RATE)
    out = np.zeros_like(pad)
    norm = np.zeros_like(pad)
    for i in range(frames):
        centre = start * (end / start) ** (i / max(1, frames - 1))
        width = centre / q
        gain = np.exp(-0.5 * ((freqs - centre) / (width * 0.6)) ** 2)
        seg = pad[i * hop:i * hop + block] * win
        out[i * hop:i * hop + block] += np.fft.irfft(np.fft.rfft(seg) * gain, block) * win
        norm[i * hop:i * hop + block] += win ** 2
    return (out / np.maximum(norm, 1e-3))[:n]


def chirp(f0, f1, seconds, tau=None, shape=1.0):
    x = np.linspace(0, 1, n_of(seconds))
    f = f0 * (f1 / f0) ** (x ** shape)
    sig = np.sin(2 * np.pi * np.cumsum(f) / RATE)
    return tail(sig * (env(seconds, tau, 0.002) if tau else 1.0), 0.01)


def crackle(seconds, rate, seed, low=1500, high=9000, life=0.002):
    """Sparse fire crackles: tiny noise pops at random times."""
    rng = np.random.default_rng(seed)
    out = np.zeros(n_of(seconds))
    count = max(1, int(rate * seconds))
    for start in np.sort(rng.uniform(0, seconds * 0.95, count)):
        size = rng.uniform(0.2, 1.0) ** 2
        pop = band(noise(0.012, int(start * 1e5) + seed), low, high) * env(0.012, life * rng.uniform(0.6, 1.6), 0.0002)
        place(out, pop, start, size)
    return out


def flutter(seconds, rate=21.0, seed=0, low=500, high=3200):
    """Moth wings: band noise beaten by an irregular wingbeat."""
    rng = np.random.default_rng(seed)
    x = tt(seconds)
    wobble = np.cumsum(1 + 0.18 * np.sin(2 * np.pi * 3.1 * x + rng.random() * 6)) / RATE
    beat = np.abs(np.sin(np.pi * rate * wobble)) ** 3
    air = band(noise(seconds, seed), low, high)
    soft = band(noise(seconds, seed + 1), 150, 700) * 0.6
    return (air + soft) * beat


def sparkle(seconds, count, seed, low=2600, high=8800, life=0.09, scale=None):
    """Starlight: short sine grains at random times and pitches from a scale."""
    rng = np.random.default_rng(seed)
    out = np.zeros(n_of(seconds))
    for _ in range(count):
        if scale:
            f = rng.choice(scale) * 2 ** rng.integers(0, 2)
        else:
            f = np.exp(rng.uniform(np.log(low), np.log(high)))
        dur = life * rng.uniform(0.6, 1.8)
        grain = tail(np.sin(2 * np.pi * f * tt(dur * 5)) * env(dur * 5, dur, 0.004), dur)
        place(out, grain, rng.uniform(0, seconds * 0.8), rng.uniform(0.3, 1.0))
    return out


def pad(freqs, seconds, attack=0.4, release=0.8, detune=0.004, seed=0):
    """A soft sustained chord of detuned sines with their octave, for warmth."""
    rng = np.random.default_rng(seed)
    x = tt(seconds)
    out = np.zeros_like(x)
    for f in freqs:
        for d in (-detune, 0, detune):
            out += np.sin(2 * np.pi * f * (1 + d) * x + rng.random() * 6) * (0.6 if d else 1.0)
            out += 0.18 * np.sin(2 * np.pi * 2 * f * (1 + d) * x + rng.random() * 6)
    shape = np.minimum(np.clip(x / attack, 0, 1), np.clip((seconds - x) / release, 0, 1))
    return out * (0.5 - 0.5 * np.cos(np.pi * shape))


def room(sig, mix=0.2, seconds=1.2, damping=4000, seed=7):
    """Mono reverb from audiolib's synthetic hall."""
    ir = al.reverb_ir(seconds, damping, seed, stereo=False)
    wet = al.convolve(sig, ir)
    dry = np.zeros_like(wet)
    dry[:len(sig)] = sig
    return dry * (1 - mix) + wet * mix * 0.5


# ---- mastering ---------------------------------------------------------
last_aim = None
# The lowest peak a mastered sound may sit at, just inside the -3 dBFS limit.
FLOOR_DB = -2.9


def master(sig, rms=None, peak_db=-1.0, tail_db=-62.0):
    """Clean a sound for the game: remove DC, trim the silent tail, fade both
    ends so nothing clicks, and set the peak. With an RMS target the sound is
    then moved toward it: a thin sound is thickened with a gentle saturator, a
    dense one keeps its first transient and lowers its body, and may sit as low
    as -3 dBFS. The game's volume table trims what is left."""
    global last_aim
    last_aim = rms
    sig = highpass(np.asarray(sig, dtype=float), 28, 2)
    peak = np.max(np.abs(sig)) + 1e-12
    loud = np.nonzero(np.abs(sig) > peak * 10 ** (tail_db / 20))[0]
    end = min(len(sig), (loud[-1] if len(loud) else len(sig) - 1) + n_of(0.03))
    sig = al.fade(sig[:end], 0.0012, min(0.04, end / RATE * 0.2))
    sig = al.normalize(sig, peak_db)
    if rms is not None:
        drive = 1.0
        while al.rms_db(sig) < rms - 0.5 and drive < 6:
            drive *= 1.15
            sig = al.normalize(np.tanh(sig * drive) / np.tanh(drive), peak_db)
        if al.rms_db(sig) > rms + 1.0:
            # First let the peak sit lower, within the -3 dBFS floor.
            sig = al.normalize(sig, max(FLOOR_DB, peak_db - (al.rms_db(sig) - rms)))
        keep = n_of(0.004)
        body = 1.0
        while al.rms_db(sig) > rms + 1.0 and body > 0.3 and len(sig) > keep * 4:
            body *= 0.9
            gain = np.full(len(sig), body)
            gain[:keep] = 1.0
            ramp = n_of(0.006)
            gain[keep:keep + ramp] = np.linspace(1.0, body, ramp)
            shaped = sig * gain
            if np.max(np.abs(shaped)) < 10 ** (FLOOR_DB / 20):
                break
            sig = shaped
    # The fades and the shaping can leave a small offset; take it out smoothly.
    window = np.hanning(len(sig))
    sig = sig - np.mean(sig) * window / np.mean(window)
    top = 20 * np.log10(np.max(np.abs(sig)) + 1e-12)
    return al.normalize(sig, min(max(top, FLOOR_DB), peak_db))


# ---- the sounds ---------------------------------------------------------
# Notes in D dorian, the game's home key.
def hz(note):
    return al.midi(note)


D3, F3, A3, C4, D4, E4, F4, G4, A4, B4, C5, D5, E5, F5, G5, A5, B5, C6, D6 = (
    hz(n) for n in (50, 53, 57, 60, 62, 64, 65, 67, 69, 71, 72, 74, 76, 77, 79, 81, 83, 84, 86))


def map_hover():
    ping = modal(2350, [1.0, 2.72, 5.1], [1.0, 0.35, 0.1], [0.05, 0.02, 0.01], 0.16, 1)
    tick = band(noise(0.01, 2), 1800, 9000) * env(0.01, 0.0012, 0.0002)
    return master(place(ping * 0.12, tick, 0, 1.0), rms=-27)


def map_select():
    tok = thump(420, 230, 0.25, 0.05, 3, click=0.5)
    ping = bell(D5, 1.0, decay=0.45, bright=0.8, seed=4, strike=0.15)
    out = place(pad_to(tok * 0.8, 1.0), ping, 0.01, 0.55)
    return master(room(out, 0.25, 1.0), rms=-21)


def travel():
    air = swept(0.9, 500, 1800, q=1.2, seed=5) * swell(0.9, 0.55, 1.6)
    out = pad_to(air * 0.9, 1.0)
    for i, at in enumerate((0.18, 0.47)):
        step = mix(thump(150, 80, 0.16, 0.035, 10 + i, click=0.7), band(noise(0.08, 20 + i), 800, 3000) * env(0.08, 0.012))
        place(out, step, at, 0.55 - 0.15 * i)
    lantern = bell(A5, 0.6, decay=0.25, bright=0.6, seed=6, strike=0.05)
    place(out, lantern, 0.6, 0.12)
    return master(room(out, 0.2, 0.9), rms=-23)


def act_transition():
    seconds = 5.0
    toll = bell(hz(38), seconds, decay=2.6, bright=0.8, seed=11, strike=0.4)
    tide = swept(seconds, 160, 900, q=0.9, seed=12) * swell(seconds, 0.35, 1.5)
    deep = tail(np.sin(2 * np.pi * hz(26) * tt(seconds)) * env(seconds, 1.2, 0.05), 1.0)
    answer = bell(hz(57), seconds - 0.9, decay=1.6, bright=0.6, seed=13, strike=0.2)
    out = mix(toll, 0.55 * tide, 0.18 * deep)
    place(out, answer, 0.9, 0.4)
    return master(room(out, 0.4, 3.0, 2600), rms=-17)


def gold_gain():
    rng = np.random.default_rng(21)
    out = np.zeros(n_of(0.9))
    times = np.sort(rng.uniform(0, 0.34, 7))
    for i, at in enumerate(times):
        place(out, coin(rng.uniform(2900, 4300), 30 + i, life=rng.uniform(0.12, 0.22)), at, rng.uniform(0.5, 1.0))
    glint = sparkle(0.6, 5, 22, 5000, 10000, 0.05)
    place(out, glint, 0.12, 0.18)
    return master(room(out, 0.15, 0.6, 7000), rms=-21)


def gold_spend():
    out = np.zeros(n_of(0.8))
    for i, (at, f) in enumerate(((0.0, 3900), (0.07, 3400), (0.15, 3050))):
        place(out, coin(f, 40 + i, life=0.14), at, 0.9 - 0.15 * i)
    pouch = mix(thump(220, 120, 0.18, 0.04, 45, click=0.3), band(noise(0.15, 46), 300, 2000) * env(0.15, 0.03))
    place(out, pouch, 0.22, 0.45)
    return master(room(out, 0.12, 0.5, 6000), rms=-22)


def gold_short():
    out = np.zeros(n_of(0.5))
    for i, at in enumerate((0.0, 0.09)):
        knock = thump(260, 170, 0.1, 0.03, 50 + i, click=0.35)
        place(out, knock, at, 0.6)
    a = damped(hz(57), 0.35, 0.09) + damped(hz(58), 0.35, 0.09) * 0.7
    place(out, lowpass(a, 900) * env(0.35, 0.12, 0.01), 0.16, 0.5)
    return master(out, rms=-23)


def shop_buy():
    latch = mix(thump(600, 300, 0.08, 0.02, 60, click=0.9), modal(1800, [1, 2.4, 3.9], [1, 0.4, 0.2], [0.03, 0.02, 0.01], 0.08, 61) * 0.5)
    out = pad_to(latch * 0.8, 1.4)
    place(out, bell(G5, 1.2, 0.5, 0.9, 62, 0.15), 0.06, 0.5)
    place(out, bell(D6, 1.1, 0.5, 0.9, 63, 0.12), 0.17, 0.45)
    place(out, coin(3600, 64), 0.03, 0.3)
    return master(room(out, 0.2, 1.0), rms=-20)


def relic_gain():
    seconds = 2.4
    rise = swept(0.6, 900, 5000, q=2.0, seed=70) * swell(0.6, 0.9, 2.0)
    out = pad_to(rise * 0.25, seconds)
    place(out, bell(A4, 2.0, 0.9, 1.0, 71, 0.3), 0.5, 0.6)
    place(out, bell(E5, 1.9, 0.8, 1.0, 72, 0.2), 0.53, 0.45)
    place(out, glass(A5 * 2, 1.5, 0.8, 73, 0.3), 0.55, 0.25)
    place(out, sparkle(1.4, 14, 74, scale=[A5, C6, E5 * 2, A5 * 2]), 0.55, 0.22)
    return master(room(out, 0.3, 2.0, 5000), rms=-19)


def boss_relic():
    seconds = 4.6
    crescendo = swept(1.2, 120, 2600, q=0.8, seed=80) * swell(1.2, 0.97, 2.6)
    out = pad_to(crescendo * 0.45, seconds)
    place(out, np.sin(2 * np.pi * np.cumsum(np.linspace(40, 73, n_of(1.2))) / RATE) * swell(1.2, 0.97, 2.0), 0, 0.35)
    for i, (f, gain) in enumerate(((D3, 0.8), (A3, 0.55), (D4, 0.5), (F4, 0.35), (A4, 0.3))):
        place(out, bell(f, seconds - 1.2, 1.8, 1.0, 81 + i, 0.35), 1.18 + i * 0.012, gain)
    boom = thump(90, 38, 1.2, 0.35, 88, click=0.5)
    place(out, boom, 1.17, 0.7)
    place(out, sparkle(2.4, 30, 89, scale=[D5, F5, A5, D6]), 1.25, 0.2)
    place(out, pad([D4, A4], 3.0, 0.2, 2.2, seed=90), 1.2, 0.12)
    return master(room(out, 0.42, 3.2, 3000), rms=-16)


def potion_gain():
    clink = glass(1460, 0.7, 0.5, 100, 0.5)
    out = pad_to(clink * 0.7, 0.9)
    rng = np.random.default_rng(101)
    for i in range(5):
        f = rng.uniform(380, 700)
        bloop = chirp(f, f * 1.9, 0.05, 0.02)
        place(out, bloop, 0.08 + i * rng.uniform(0.05, 0.08), 0.22)
    return master(room(out, 0.15, 0.6), rms=-22)


def potion_drink():
    pop = mix(chirp(500, 1500, 0.03, 0.01) * 0.6, band(noise(0.02, 110), 1000, 6000) * env(0.02, 0.004))
    out = pad_to(pop, 1.1)
    for i, at in enumerate((0.18, 0.36, 0.53)):
        gulp = mix(lowpass(chirp(220 - i * 20, 120, 0.12, 0.05), 900), thump(160, 90, 0.1, 0.03, 111 + i, click=0.1) * 0.5)
        place(out, gulp, at, 0.7)
    place(out, sparkle(0.5, 9, 112, scale=[D6, A5, F5]), 0.6, 0.25)
    return master(room(out, 0.12, 0.6), rms=-21)


def potion_throw():
    whoosh = swept(0.3, 700, 2600, q=1.3, seed=120) * swell(0.3, 0.75, 1.5)
    out = pad_to(whoosh * 0.6, 1.0)
    rng = np.random.default_rng(121)
    burst = band(noise(0.25, 122), 2000, 12000) * env(0.25, 0.05, 0.0005)
    place(out, burst, 0.26, 0.6)
    for i in range(12):
        place(out, glass(rng.uniform(2200, 6500), 0.4, rng.uniform(0.15, 0.35), 130 + i, 0.5), 0.26 + rng.uniform(0, 0.12),
              rng.uniform(0.15, 0.4))
    place(out, thump(200, 90, 0.2, 0.05, 140, click=0.3), 0.26, 0.4)
    return master(room(out, 0.18, 0.8), rms=-19)


def card_swish(seconds, low, high, seed, gain=1.0):
    return swept(seconds, low, high, q=1.4, seed=seed) * swell(seconds, 0.4, 1.4) * gain


def reward_reveal():
    out = pad_to(card_swish(0.35, 900, 4200, 150, 0.6), 1.7)
    for i, f in enumerate((D5, F5, A5, D6)):
        place(out, bell(f, 1.2, 0.55, 0.8, 151 + i, 0.12), 0.12 + i * 0.09, 0.42 - i * 0.04)
    place(out, sparkle(0.8, 8, 156, scale=[D6, A5]), 0.4, 0.12)
    return master(room(out, 0.28, 1.4), rms=-20)


def card_pick():
    slide = card_swish(0.18, 1200, 4500, 160, 0.7)
    snap = thump(700, 320, 0.05, 0.012, 161, click=0.8) * 0.6
    out = pad_to(slide, 0.8)
    place(out, snap, 0.16, 0.8)
    place(out, bell(A5, 0.6, 0.35, 0.7, 162, 0.08), 0.17, 0.3)
    return master(room(out, 0.15, 0.6), rms=-21)


def reward_skip():
    out = card_swish(0.4, 3200, 700, 170, 0.8)
    out = place(pad_to(out, 0.5), damped(hz(62), 0.3, 0.08) * 0.15, 0.25)
    return master(out, rms=-25)


def anvil(freq, seconds, seed):
    ratios = [1.0, 1.41, 2.24, 2.9, 3.63, 4.47, 5.7]
    amps = [0.7, 1.0, 0.65, 0.5, 0.35, 0.25, 0.15]
    taus = [0.5, 0.42, 0.3, 0.25, 0.18, 0.12, 0.08]
    body = modal(freq, ratios, amps, taus, seconds, seed, spread=0.002, attack=0.0002)
    hit = band(noise(0.02, seed + 1), 2000, 14000) * env(0.02, 0.003, 0.0002)
    return place(body, hit, 0, 0.8)


def card_upgrade():
    out = np.zeros(n_of(1.8))
    place(out, anvil(1150, 0.9, 180), 0.0, 0.8)
    place(out, thump(180, 90, 0.2, 0.05, 181, click=0.2), 0.0, 0.4)
    place(out, anvil(1240, 0.9, 182), 0.26, 0.65)
    rise = sparkle(0.9, 22, 183, scale=[D5, E5, A5, D6]) * np.linspace(0.3, 1.0, n_of(0.9))
    place(out, rise, 0.4, 0.35)
    place(out, glass(D6, 1.1, 0.8, 184, 0.2), 0.75, 0.3)
    return master(room(out, 0.22, 1.2, 5000), rms=-19)


def rest_heal():
    seconds = 2.8
    fire = crackle(seconds, 30, 190, 1200, 7000) + band(noise(seconds, 191), 120, 900) * 0.35
    fire *= swell(seconds, 0.3, 1.0)
    warm = pad([D3, A3, F4], seconds, 0.7, 1.4, seed=192)
    out = mix(fire * 0.6, warm * 0.18)
    place(out, bell(D5, 2.0, 0.9, 0.5, 193, 0.08), 0.45, 0.25)
    return master(room(out, 0.3, 1.8, 3500), rms=-20)


def card_remove():
    rng = np.random.default_rng(200)
    seconds = 0.45
    jitter = np.repeat(rng.uniform(0.2, 1.0, int(seconds * 300) + 1), RATE // 300)[:n_of(seconds)]
    tear = band(noise(seconds, 201), 700, 6500) * jitter * swell(seconds, 0.3, 1.2)
    out = pad_to(tear, 1.4)
    embers = crackle(0.9, 26, 202, 2500, 9000) * np.linspace(1, 0, n_of(0.9))
    place(out, embers, 0.3, 0.7)
    fade_out = swept(0.8, 3000, 400, q=1.5, seed=203) * env(0.8, 0.25, 0.05)
    place(out, fade_out, 0.35, 0.35)
    return master(room(out, 0.2, 1.0), rms=-21)


def chest_open():
    out = np.zeros(n_of(1.9))
    clunk = mix(thump(140, 60, 0.35, 0.08, 210, click=0.6), anvil(780, 0.4, 211) * 0.3)
    place(out, clunk, 0.0, 0.9)
    x = tt(0.5)
    creak_f = 170 + 90 * np.sin(np.pi * x / 0.5) + 15 * np.sin(2 * np.pi * 23 * x)
    creak = np.sin(2 * np.pi * np.cumsum(creak_f) / RATE)
    creak = band(np.sign(creak) * np.abs(creak) ** 0.4, 250, 2600) * swell(0.5, 0.4, 1.2)
    place(out, creak * 0.35, 0.16, 1.0)
    place(out, sparkle(1.0, 16, 212, scale=[D6, A5, F5 * 2]), 0.5, 0.3)
    place(out, bell(A5, 1.1, 0.6, 0.9, 213, 0.1), 0.55, 0.3)
    return master(room(out, 0.25, 1.2), rms=-18)


def event_choice():
    rustle = band(noise(0.25, 220), 1500, 7000) * swell(0.25, 0.35, 1.3)
    out = pad_to(rustle * 0.5, 1.4)
    place(out, bell(A3, 1.3, 0.7, 0.6, 221, 0.12), 0.08, 0.6)
    place(out, bell(E4, 1.2, 0.6, 0.5, 222, 0.08), 0.1, 0.3)
    return master(room(out, 0.3, 1.4, 3500), rms=-21)


def riffle(seconds, count, seed, rising=True):
    rng = np.random.default_rng(seed)
    out = np.zeros(n_of(seconds + 0.05))
    for i in range(count):
        frac = i / max(1, count - 1)
        at = seconds * (frac ** 0.8) * 0.85
        f = 2000 + 3000 * (frac if rising else 1 - frac)
        click = band(noise(0.025, seed + i), f * 0.5, f * 1.6) * env(0.025, 0.004, 0.0004)
        place(out, click, at + rng.uniform(-0.004, 0.004), rng.uniform(0.6, 1.0))
    return out


def deck_open():
    out = mix(riffle(0.28, 10, 230, True), card_swish(0.3, 800, 3000, 231, 0.3))
    return master(out, rms=-25)


def deck_close():
    out = riffle(0.22, 8, 240, False)
    out = place(pad_to(out, 0.4), thump(260, 150, 0.1, 0.025, 241, click=0.3) * 0.5, 0.23)
    return master(out, rms=-25)


def menu_open():
    slide = swept(0.25, 600, 2200, q=1.4, seed=250) * swell(0.25, 0.7, 1.4)
    out = pad_to(slide * 0.5, 0.7)
    place(out, bell(D5, 0.6, 0.3, 0.6, 251, 0.1), 0.15, 0.4)
    return master(room(out, 0.15, 0.6), rms=-25)


def menu_close():
    slide = swept(0.22, 2200, 600, q=1.4, seed=260) * swell(0.22, 0.3, 1.4)
    out = pad_to(slide * 0.5, 0.6)
    place(out, bell(A4, 0.5, 0.28, 0.5, 261, 0.1), 0.1, 0.35)
    return master(room(out, 0.12, 0.5), rms=-26)


def tooltip():
    tick = band(noise(0.008, 271), 2500, 11000) * env(0.008, 0.0009, 0.0002)
    out = place(glass(3100, 0.18, 0.05, 270, 0.0) * 0.1, tick, 0, 1.0)
    return master(out, rms=-28)


def slider_tick():
    out = modal(1900, [1.0, 2.9], [1.0, 0.2], [0.012, 0.006], 0.08, 280, attack=0.0003) * 0.18
    out = place(out, band(noise(0.006, 281), 2500, 9000) * env(0.006, 0.0008, 0.0002), 0, 1.0)
    return master(out, rms=-27)


def turn_start():
    breath = swept(0.55, 300, 2400, q=1.0, seed=290) * swell(0.55, 0.85, 2.0)
    rise = chirp(D4, D5, 0.55) * swell(0.55, 0.9, 2.2) * 0.15
    return master(room(breath * 0.7 + rise, 0.2, 0.8), rms=-22)


def energy_gain():
    x = tt(0.6)
    f = 180 * 2 ** (1.6 * np.clip(x / 0.35, 0, 1))
    tone = np.sin(2 * np.pi * np.cumsum(f) / RATE)
    tone = (tone + 0.4 * np.sin(2 * np.pi * np.cumsum(2 * f) / RATE) + 0.2 * np.sin(2 * np.pi * np.cumsum(3 * f) / RATE))
    glow = tone * swell(0.6, 0.55, 1.6)
    out = mix(glow * 0.5, crackle(0.6, 25, 301, 2000, 8000) * 0.3)
    return master(room(out, 0.15, 0.6), rms=-22)


def burn(seconds, seed):
    roar = swept(seconds, 400, 2400, q=0.9, seed=seed) * swell(seconds, 0.25, 1.2)
    fizz = band(noise(seconds, seed + 1), 4000, 12000) * env(seconds, seconds * 0.35, 0.05) * 0.3
    pops = crackle(seconds, 40, seed + 2, 1500, 9000)
    return mix(roar * 0.6, fizz, pops * 0.8)


def card_exhaust():
    out = burn(1.0, 310)
    out = place(pad_to(out, 1.2), swept(0.6, 2600, 300, q=1.6, seed=313) * env(0.6, 0.2, 0.02), 0.45, 0.4)
    return master(room(out, 0.15, 0.8), rms=-20)


def card_discard():
    flick = band(noise(0.01, 321), 2000, 9000) * env(0.01, 0.0012, 0.0002)
    out = place(pad_to(card_swish(0.14, 2600, 1200, 320, 0.25), 0.3), flick, 0.0, 1.0)
    return master(out, rms=-26)


def status_tick():
    hiss = band(noise(0.3, 330), 2500, 10000) * env(0.3, 0.07, 0.003)
    x = tt(0.3)
    bubbles = np.sin(2 * np.pi * (300 + 200 * np.sin(2 * np.pi * 31 * x)) * x) * env(0.3, 0.06, 0.003) * 0.35
    out = mix(hiss + bubbles, thump(200, 110, 0.15, 0.04, 331, click=0.2) * 0.4)
    return master(out, rms=-20)


def low_hp():
    out = np.zeros(n_of(1.1))
    for at, top, gain in ((0.0, 78, 1.0), (0.2, 92, 0.75)):
        beat = thump(top, 44, 0.35, 0.09, int(at * 100) + 340, click=0.05, body_harm=0.4)
        place(out, lowpass(beat, 260), at, gain)
    return master(room(out, 0.18, 0.7, 1500), rms=-18)


def hero_bellkeeper():
    out = mix(bell(C6, 0.9, 0.35, 0.9, 350, 0.2), 0.4 * bell(G5, 0.9, 0.3, 0.6, 351, 0.1))
    return master(room(out, 0.2, 0.7), rms=-22)


def hero_glasswright():
    x = tt(0.9)
    ring = glass(1320, 0.9, 0.7, 360, 0.5) * (1 + 0.25 * np.sin(2 * np.pi * 5.5 * x))
    ring = mix(ring, 0.3 * glass(1320 * 1.5, 0.9, 0.5, 361, 0.2))
    return master(room(ring, 0.2, 0.8, 7000), rms=-22)


def hero_mothbinder():
    out = flutter(0.42, 23, 370) * swell(0.42, 0.35, 1.2)
    return master(out, rms=-21)


def hero_starreader():
    out = mix(sparkle(0.6, 18, 380, scale=[D6, E5 * 2, A5 * 2, B5 * 2]), glass(A5 * 2, 0.8, 0.5, 381, 0.1) * 0.2)
    return master(room(out, 0.3, 1.0, 8000), rms=-23)


def enemy_death():
    seconds = 2.0
    out = thump(110, 34, 0.9, 0.28, 390, click=0.6)
    out = pad_to(out, seconds)
    rng = np.random.default_rng(391)
    for i in range(14):
        at = 0.05 + (i / 14) ** 1.3 * 0.9
        chunk = band(noise(0.08, 392 + i), 150 + 1000 * (1 - i / 14), 2000 + 3000 * (1 - i / 14)) * env(0.08, 0.02)
        place(out, chunk, at + rng.uniform(0, 0.03), 0.7 - i * 0.03)
    sigh = bell(hz(41), 1.6, 0.8, 0.5, 393, 0.05, muted=0.5)
    place(out, sigh, 0.1, 0.4)
    return master(room(out, 0.3, 1.8, 2500), rms=-16)


def enemy_block():
    clank = modal(620, [1.0, 1.52, 2.37, 3.1, 4.2], [1.0, 0.7, 0.45, 0.3, 0.15], [0.18, 0.14, 0.1, 0.07, 0.05], 0.6, 400,
                  spread=0.003, attack=0.0003)
    out = mix(clank * 0.7, thump(170, 90, 0.2, 0.05, 401, click=0.5) * 0.6)
    return master(room(out, 0.15, 0.6, 3000), rms=-19)


def enemy_cast():
    seconds = 1.2
    x = tt(seconds)
    bend = 2 ** (0.25 * np.sin(2 * np.pi * 1.3 * x))
    tones = sum(np.sin(2 * np.pi * np.cumsum(np.full(len(x), f) * bend) / RATE) for f in (hz(45), hz(45.2), hz(52)))
    out = lowpass(tones, 900) * swell(seconds, 0.45, 1.5) * 0.4
    out = mix(out, swept(seconds, 200, 1400, q=1.2, seed=410) * swell(seconds, 0.5, 1.8) * 0.5)
    return master(room(out, 0.3, 1.4, 2500), rms=-19)


SOUNDS = {
    "map_hover": map_hover, "map_select": map_select, "travel": travel, "act_transition": act_transition,
    "gold_gain": gold_gain, "gold_spend": gold_spend, "gold_short": gold_short, "shop_buy": shop_buy,
    "relic_gain": relic_gain, "boss_relic": boss_relic, "potion_gain": potion_gain, "potion_drink": potion_drink,
    "potion_throw": potion_throw, "reward_reveal": reward_reveal, "card_pick": card_pick, "reward_skip": reward_skip,
    "card_upgrade": card_upgrade, "rest_heal": rest_heal, "card_remove": card_remove, "chest_open": chest_open,
    "event_choice": event_choice, "deck_open": deck_open, "deck_close": deck_close, "menu_open": menu_open,
    "menu_close": menu_close, "tooltip": tooltip, "slider_tick": slider_tick, "turn_start": turn_start,
    "energy_gain": energy_gain, "card_exhaust": card_exhaust, "card_discard": card_discard,
    "status_tick": status_tick, "low_hp": low_hp, "hero_bellkeeper": hero_bellkeeper,
    "hero_glasswright": hero_glasswright, "hero_mothbinder": hero_mothbinder, "hero_starreader": hero_starreader,
    "enemy_death": enemy_death, "enemy_block": enemy_block, "enemy_cast": enemy_cast,
}


# ---- checks ------------------------------------------------------------
def report(name, sig, target=None, loop=False):
    """Print the numbers a mix engineer would listen for, and return problems."""
    problems, peak, rms = measure(sig, loop)
    note = "" if target is None else "  (aim %d)" % target
    print("%-18s %5.2fs  peak %6.2f dBFS  rms %6.2f dBFS%s  %s" % (name, len(sig) / RATE, peak, rms, note,
                                                                ", ".join(problems) or "ok"))
    return problems


def measure(sig, loop=False):
    peak = 20 * np.log10(np.max(np.abs(sig)) + 1e-12)
    rms = al.rms_db(sig)
    start_jump = abs(sig[0])
    end_jump = abs(sig[-1])
    dc = float(np.mean(sig))
    clipped = int(np.sum(np.abs(sig) >= 0.999))
    problems = []
    if not -3.0 <= peak <= -0.5:
        problems.append("peak %.2f" % peak)
    if loop:
        # A loop must flow from its last sample into its first like any other step.
        seam = abs(sig[0] - sig[-1])
        if seam > 4 * np.percentile(np.abs(np.diff(sig)), 99.9):
            problems.append("seam %.3f" % seam)
    elif start_jump > 0.02 or end_jump > 0.01:
        problems.append("edge %.3f/%.3f" % (start_jump, end_jump))
    if abs(dc) > 0.005:
        problems.append("dc %.4f" % dc)
    if clipped:
        problems.append("clipped %d" % clipped)
    if rms < -40:
        problems.append("nearly silent")
    return problems, peak, rms


def main():
    out_dir = sys.argv[1] if len(sys.argv) > 1 else "godot/assets/audio/sfx"
    only = set(sys.argv[2:])
    failed = []
    for name, build in SOUNDS.items():
        if only and name not in only:
            continue
        sig = build()
        if report(name, sig, last_aim):
            failed.append(name)
        al.write_ogg(os.path.join(out_dir, name + ".ogg"), sig, quality=6)
    if failed:
        print("check these:", ", ".join(failed))
        sys.exit(1)


if __name__ == "__main__":
    main()
