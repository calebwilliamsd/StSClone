"""Synthesize the sound sets of every Kilnward (act 2) enemy.

Usage (from the repo root):
    /home/claude/bpyenv/bin/python art/audio/enemies_act2.py godot/assets/audio

Writes <outdir>/enemies/<slug>/<cue>.ogg for every enemy that can appear in a
Kilnward encounter and in no Tideworks encounter. Cues: attack, hurt, death,
block, cast, and intro for elites and bosses.

Everything is built from physical-model style pieces: modal struck metal
(anvil bars, plates, bowls), glass and porcelain chimes with fast inharmonic
partials, clay pot knocks, low-passed fire roar with slow flicker, high-passed
steam hiss, band-passed bellows breaths with leather creak, Minnaert bubbles
for molten slag, granular debris for brick, cinder and glass, and growls or
chants from band-limited saws through formant filters with pitch jitter.
The Kilnward sits in E phrygian, so pitched elements lean on E and F.
A short, dry foundry room is added to each sound; bosses get a larger hall.
"""
import os
import sys
import zlib

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from audiolib import (RATE, bandpass, bell, convolve, highpass, lowpass, midi, normalize,  # noqa: E402
                      reverb_ir, rms_db, write_ogg)

R = RATE
TAU = 2 * np.pi


# ---------------------------------------------------------------------------
# basic helpers
# ---------------------------------------------------------------------------
def ns(sec):
    return max(1, int(round(R * sec)))


def tt(sec):
    return np.arange(ns(sec)) / R


def buf(sec):
    return np.zeros(ns(sec))


def put(out, sig, at, gain=1.0):
    """Mix sig into out starting at `at` seconds (truncates at the end)."""
    i = int(round(at * R))
    if i >= len(out) or i + len(sig) <= 0:
        return out
    s = sig
    if i < 0:
        s, i = sig[-i:], 0
    end = min(len(out), i + len(s))
    out[i:end] += s[:end - i] * gain
    return out


def noise(sec, rng):
    return rng.uniform(-1, 1, ns(sec))


def gauss(sec, rng):
    return rng.normal(0, 0.5, ns(sec))


def osc(freq, sec=None, phase=0.0):
    f = np.full(ns(sec), float(freq)) if np.isscalar(freq) else np.asarray(freq, float)
    return np.sin(TAU * np.cumsum(f) / R + phase)


def glide(f0, f1, sec, shape=1.0):
    """Exponential pitch glide from f0 to f1; shape > 1 front-loads the move."""
    x = np.linspace(0, 1, ns(sec)) ** (1.0 / shape)
    return f0 * (f1 / f0) ** x


def expdec(sec, tau, attack=0.001):
    x = tt(sec)
    return np.exp(-x / tau) * np.minimum(1.0, x / max(attack, 1e-5))


def swell(sec, peak_at, curve_up=2.0, curve_down=1.5):
    x = np.linspace(0, 1, ns(sec))
    p = peak_at / sec
    return np.where(x < p, (x / max(p, 1e-6)) ** curve_up, ((1 - x) / max(1 - p, 1e-6)) ** curve_down)


def smooth(sec, rate, rng, lo=0.0, hi=1.0):
    """Smoothstep-interpolated random control signal at about `rate` points per second."""
    n = ns(sec)
    k = max(3, int(sec * rate) + 3)
    pts = rng.uniform(0, 1, k)
    pos = np.arange(n) * (k - 2) / n
    i = pos.astype(int)
    f = pos - i
    s = f * f * (3 - 2 * f)
    return lo + (hi - lo) * (pts[i] * (1 - s) + pts[i + 1] * s)


def band(sig, lo, hi, order=2):
    return highpass(lowpass(sig, hi, order), lo, order)


def times_from_env(env, count, rng):
    cdf = np.cumsum(np.maximum(env, 0) + 1e-12)
    cdf /= cdf[-1]
    return np.searchsorted(cdf, rng.random(count))


def tv_bandpass(sig, c0, c1, q=3.0, block=1024):
    """Band-pass whose centre moves exponentially from c0 to c1 (overlap-add STFT)."""
    n = len(sig)
    hop = block // 2
    win = 0.5 - 0.5 * np.cos(TAU * np.arange(block) / block)
    pad = np.concatenate([np.zeros(hop), sig, np.zeros(block)])
    out = np.zeros(len(pad))
    steps = (len(pad) - block) // hop + 1
    f = np.fft.rfftfreq(block, 1 / R)
    for k in range(steps):
        prog = min(1.0, max(0.0, (k * hop - hop) / max(1, n)))
        c = c0 * (c1 / c0) ** prog
        bw = c / q
        g = 1 / np.sqrt(1 + ((f - c) / (bw / 2)) ** 4)
        seg = pad[k * hop:k * hop + block] * win
        out[k * hop:k * hop + block] += np.fft.irfft(np.fft.rfft(seg) * g, block)
    return out[hop:hop + n]


def tv_lowpass(sig, c0, c1, block=1024):
    n = len(sig)
    hop = block // 2
    win = 0.5 - 0.5 * np.cos(TAU * np.arange(block) / block)
    pad = np.concatenate([np.zeros(hop), sig, np.zeros(block)])
    out = np.zeros(len(pad))
    steps = (len(pad) - block) // hop + 1
    f = np.fft.rfftfreq(block, 1 / R)
    for k in range(steps):
        prog = min(1.0, max(0.0, (k * hop - hop) / max(1, n)))
        c = c0 * (c1 / c0) ** prog
        g = 1 / np.sqrt(1 + (f / c) ** 4)
        seg = pad[k * hop:k * hop + block] * win
        out[k * hop:k * hop + block] += np.fft.irfft(np.fft.rfft(seg) * g, block)
    return out[hop:hop + n]


def sat(sig, drive=2.0):
    return np.tanh(sig * drive) / np.tanh(drive)


def unit(sig):
    p = np.max(np.abs(sig))
    return sig / p if p > 0 else sig


# ---------------------------------------------------------------------------
# struck solids: metal, glass, porcelain, clay, brick, wood
# ---------------------------------------------------------------------------
BAR = [1.0, 2.756, 5.404, 8.933, 13.34, 18.64]                 # free-free iron bar (anvil horn)
PLATE = [1.0, 1.59, 2.14, 2.30, 2.65, 2.92, 3.16, 3.50, 4.15]  # thick plate, tin and iron sheet
BOWL = [1.0, 2.71, 5.15, 8.43, 12.1]                           # crucible / bowl rim
GLASS = [1.0, 2.32, 4.25, 6.63, 9.38, 12.9]                    # thin glass shell
PORCELAIN = [1.0, 2.61, 4.95, 7.6, 10.8]
CLAY = [1.0, 1.52, 2.31, 3.12, 4.4]                            # hollow fired clay body
WOOD = [1.0, 2.57, 4.1, 6.3]


def modal(f0, ratios, sec, rng, tau=0.5, tilt=0.6, damp=0.8, detune=0.004, amps=None, attack=0.0004):
    """Sum of decaying partials. tilt shapes amplitude by mode number, damp shortens high modes."""
    x = tt(sec)
    out = np.zeros_like(x)
    for k, r in enumerate(ratios):
        f = f0 * r * (1 + rng.uniform(-detune, detune))
        if f > R * 0.45:
            continue
        a = (amps[k] if amps is not None else 1.0 / (1 + k) ** tilt) * rng.uniform(0.75, 1.0)
        life = tau / (1 + damp * k * r ** 0.5)
        out += a * np.sin(TAU * f * x + rng.uniform(0, TAU)) * np.exp(-x / life)
    return out * np.minimum(1, x / attack)


def contact(sec, rng, lo, hi, tau):
    """Contact noise of an impact."""
    return band(noise(sec, rng), lo, hi) * expdec(sec, tau, 0.0002)


def metal(f0, rng, sec=0.6, tau=0.5, kind=BAR, bright=1.0, click=0.5, damp=0.8):
    s = modal(f0, kind, sec, rng, tau=tau, tilt=0.9 - 0.4 * bright, damp=damp)
    s = unit(s) + click * unit(contact(sec, rng, 2000, 12000, 0.004))
    return s


def glass(f0, rng, sec=0.4, tau=0.12, crack=0.4):
    s = unit(modal(f0, GLASS, sec, rng, tau=tau, tilt=0.4, damp=1.2, detune=0.01))
    s += crack * unit(contact(sec, rng, 4000, 16000, 0.002))
    return s


def ceramic(f0, rng, sec=0.3, tau=0.09):
    s = unit(modal(f0, PORCELAIN, sec, rng, tau=tau, tilt=0.5, damp=1.0, detune=0.008))
    return s + 0.35 * unit(contact(sec, rng, 2500, 12000, 0.0015))


def clay(f0, rng, sec=0.3, tau=0.07):
    """Hollow fired-clay knock: a Helmholtz boom under a few dull shell modes."""
    body = modal(f0, CLAY, sec, rng, tau=tau, tilt=1.0, damp=1.4, detune=0.02)
    boom = osc(f0 * 0.5, sec) * expdec(sec, tau * 1.4, 0.001)
    return unit(body) + 0.7 * boom + 0.5 * unit(contact(sec, rng, 600, 4000, 0.006))


def wood(f0, rng, sec=0.25, tau=0.05):
    s = unit(modal(f0, WOOD, sec, rng, tau=tau, tilt=1.0, damp=1.8, detune=0.02))
    return s + 0.6 * unit(contact(sec, rng, 400, 3000, 0.008))


def thud(rng, sec=0.4, f0=110, f1=40, tau=0.12, grit=0.4, grit_band=(300, 2500)):
    """Heavy low impact: falling-pitch body plus a burst of filtered grit."""
    body = osc(glide(f0, f1, sec, 3.0), sec) * expdec(sec, tau, 0.0015)
    g = band(noise(sec, rng), *grit_band) * expdec(sec, tau * 0.35, 0.0005)
    return unit(body) + grit * unit(g)


def creak(sec, rng, rate0=40, rate1=25, f=600, tau=0.004, jitter=0.25):
    """Stick-slip creak (leather, hinges, iron under load): a train of tiny resonant clicks."""
    n = ns(sec)
    out = np.zeros(n)
    pos = 0.0
    k = 0
    while True:
        prog = pos / n
        rate = rate0 * (rate1 / rate0) ** prog
        pos += R / rate * (1 + rng.uniform(-jitter, jitter))
        if pos >= n:
            break
        out[int(pos)] += rng.uniform(0.5, 1.0) * (1 if k % 2 else -1)
        k += 1
    kl = ns(tau * 6)
    kx = np.arange(kl) / R
    kern = np.sin(TAU * f * kx) * np.exp(-kx / tau)
    return np.convolve(out, kern)[:n]


def crackle(sec, rng, rate=60, lo=1500, hi=10000, env=None, size=1.0):
    """Sparse random clicks: cinders, embers, crazing glaze."""
    n = ns(sec)
    count = max(1, rng.poisson(rate * sec))
    e = np.ones(n) if env is None else env
    pos = times_from_env(e, count, rng)
    amps = rng.uniform(-1, 1, count) * np.clip(rng.pareto(2.2, count) + 0.3, 0, 4) * size
    imp = np.zeros(n)
    np.add.at(imp, np.clip(pos, 0, n - 1), amps)
    kl = ns(0.003)
    kern = rng.uniform(-1, 1, kl) * np.exp(-np.arange(kl) / (0.0006 * R))
    return band(np.convolve(imp, kern)[:n], lo, hi)


def grains(sec, rng, count, kind, env=None, f_range=(800, 3000), gain_decay=0.0):
    """Granular debris: each grain is a tiny struck object of the given kind."""
    n = ns(sec)
    out = np.zeros(n)
    e = np.ones(n) if env is None else env
    pos = np.sort(times_from_env(e, count, rng))
    for p in pos:
        f = np.exp(rng.uniform(np.log(f_range[0]), np.log(f_range[1])))
        if kind == "brick":
            g = band(noise(0.04, rng), f * 0.6, f * 1.6) * expdec(0.04, rng.uniform(0.004, 0.012), 0.0003)
        elif kind == "metal":
            g = modal(f, PLATE, 0.12, rng, tau=rng.uniform(0.02, 0.07), tilt=0.5, damp=1.0, detune=0.01)
        elif kind == "glass":
            g = modal(f, GLASS, 0.08, rng, tau=rng.uniform(0.01, 0.04), tilt=0.3, damp=1.2, detune=0.02)
        elif kind == "ceramic":
            g = modal(f, PORCELAIN, 0.08, rng, tau=rng.uniform(0.01, 0.035), tilt=0.4, damp=1.0, detune=0.02)
        elif kind == "clay":
            g = modal(f, CLAY, 0.06, rng, tau=rng.uniform(0.008, 0.02), tilt=1.0, damp=1.4, detune=0.03)
        elif kind == "ash":
            g = lowpass(noise(0.09, rng), f) * expdec(0.09, rng.uniform(0.015, 0.04), 0.004)
        else:  # cinder: tiny bright pops
            g = band(noise(0.015, rng), f, f * 3) * expdec(0.015, 0.002, 0.0002)
        g = unit(g) * rng.uniform(0.3, 1.0) * np.exp(-gain_decay * p / R)
        put(out, g, p / R)
    return out


def bounce(rng, sec, start, first_gap, ratio, count, maker, gain_ratio=0.65):
    """An object dropping and bouncing: hits at shrinking intervals and levels."""
    out = buf(sec)
    at, gap, g = start, first_gap, 1.0
    for _ in range(count):
        if at >= sec:
            break
        put(out, maker(), at, g)
        at += gap * rng.uniform(0.85, 1.1)
        gap *= ratio
        g *= gain_ratio
    return out


# ---------------------------------------------------------------------------
# air, fire, steam, molten
# ---------------------------------------------------------------------------
def fire(sec, rng, cutoff=900, flicker=7, depth=0.55, rumble=0.6, crack=0.25):
    """Fire roar: low-passed noise with slow amplitude flicker, a sub rumble and embers."""
    body = lowpass(gauss(sec, rng), cutoff, 2)
    low = lowpass(gauss(sec, rng), 140, 2)
    fl = 1 - depth + depth * smooth(sec, flicker, rng)
    out = unit(body) * fl + rumble * unit(low) * (0.7 + 0.3 * smooth(sec, flicker * 0.5, rng))
    if crack:
        out += crack * unit(crackle(sec, rng, rate=50, lo=1200, hi=8000))
    return out


def roar_burst(rng, sec, c0=500, c1=4000, c2=600, peak=0.12):
    """Fireball whoomp: noise whose low-pass opens fast then closes."""
    n1 = ns(peak)
    a = tv_lowpass(gauss(peak, rng), c0, c1)
    b = tv_lowpass(gauss(sec - peak, rng), c1, c2)
    sig = np.concatenate([a, b])[:ns(sec)]
    env = swell(sec, peak, 1.2, 2.2)
    out = unit(sig) * env[:len(sig)]
    out += 0.6 * unit(lowpass(gauss(sec, rng), 120)) * env
    return out


def hiss(sec, rng, lo=3000, hi=14000):
    return band(gauss(sec, rng), lo, hi)


def steam_jet(rng, sec, c0=1500, c1=5000, q=1.5):
    return tv_bandpass(gauss(sec, rng), c0, c1, q)


def whoosh(rng, sec, c0=300, c1=1600, q=1.8, peak=0.6):
    """Swing through air: band-passed noise with a moving centre and a bell-shaped envelope."""
    s = tv_bandpass(gauss(sec, rng), c0, c1, q)
    return unit(s) * swell(sec, sec * peak, 2.0, 2.0)


def breath(rng, sec, c0=500, c1=900, q=1.2, peak=0.5, creak_amt=0.0, creak_f=420):
    """Bellows breath: band-passed noise with a slow envelope; optional leather creak."""
    s = unit(tv_bandpass(gauss(sec, rng), c0, c1, q)) * swell(sec, sec * peak, 1.5, 1.5)
    if creak_amt:
        c = creak(sec, rng, 45, 22, creak_f, 0.004)
        s += creak_amt * unit(c) * swell(sec, sec * peak, 1.0, 1.0)
    return s


def bubbles(sec, rng, rate=12, f_range=(70, 220), rise=1.8, life=(0.03, 0.09), env=None):
    """Minnaert bubbles: short sines whose pitch rises as they burst (thick molten slag)."""
    n = ns(sec)
    out = np.zeros(n)
    count = max(1, rng.poisson(rate * sec))
    pos = times_from_env(np.ones(n) if env is None else env, count, rng)
    for p in pos:
        L = rng.uniform(*life)
        f0 = np.exp(rng.uniform(np.log(f_range[0]), np.log(f_range[1])))
        x = tt(L * 3)
        f = f0 * (1 + (rise - 1) * np.minimum(1, x / L))
        b = np.sin(TAU * np.cumsum(f) / R) * np.exp(-x / L) * np.minimum(1, x / 0.003)
        put(out, b * rng.uniform(0.4, 1.0), p / R)
    return out


def sizzle(sec, rng, density=0.6, lo=2500):
    """Quench sizzle: high noise with fast random amplitude plus fine crackle."""
    am = smooth(sec, 60, rng) ** 3
    s = unit(hiss(sec, rng, lo, 15000)) * (0.3 + 0.7 * am)
    return s + density * unit(crackle(sec, rng, rate=220, lo=3000, hi=14000))


def pour(sec, rng, depth=1.0, f_range=(60, 200)):
    """Molten slag pouring: glugging bubbles over a low stream, sizzling where it lands."""
    stream = unit(lowpass(gauss(sec, rng), 380)) * (0.6 + 0.4 * smooth(sec, 9, rng))
    glug = unit(bubbles(sec, rng, rate=18 * depth, f_range=f_range, rise=1.7, life=(0.04, 0.1)))
    return 0.55 * stream + glug + 0.35 * unit(sizzle(sec, rng, 0.4))


def grind(sec, rng, f=320, rate=28, low=0.6):
    """Stone or iron grinding under load: stick-slip scraping over a low rumble."""
    stick = creak(sec, rng, rate, rate * 0.8, f, 0.006, 0.4)
    scrape = band(noise(sec, rng), f * 0.7, f * 4) * (0.4 + 0.6 * smooth(sec, 20, rng))
    rum = lowpass(gauss(sec, rng), 90)
    return unit(stick) + 0.7 * unit(scrape) + low * unit(rum)


def whistle(freqs, rng, breathy=0.5, q=12):
    """Breathy pipe whistle following a frequency contour (vents, leaks, wheezes)."""
    sec = len(freqs) / R
    wob = 1 + 0.004 * (smooth(sec, 7, rng) - 0.5)
    tone = osc(freqs * wob) * (1 + 0.25 * unit(lowpass(gauss(sec, rng), 250)))
    air = tv_bandpass(gauss(sec, rng), freqs[0], freqs[-1], q)
    return (1 - breathy) * unit(tone) + breathy * unit(air)


def pipe_chord(notes, sec, rng, q=60, tone=0.35):
    """Steam organ: noise through narrow resonances at each pipe's harmonics."""
    out = np.zeros(ns(sec))
    g = gauss(sec, rng)
    for f in notes:
        s = np.zeros_like(out)
        for k in range(1, 5):
            if f * k < R * 0.45:
                s += bandpass(g, f * k, q * k ** 0.5) / k
        out += unit(s) + tone * osc(f * (1 + 0.003 * (smooth(sec, 5, rng) - 0.5)))
    return out


# ---------------------------------------------------------------------------
# voices: growls, grunts, chants
# ---------------------------------------------------------------------------
VOWELS = {
    "a": [(800, 6, 1.0), (1150, 7, 0.55), (2900, 9, 0.18)],
    "o": [(450, 6, 1.0), (800, 7, 0.5), (2830, 9, 0.12)],
    "u": [(325, 6, 1.0), (700, 7, 0.35), (2530, 9, 0.08)],
    "e": [(400, 6, 1.0), (1700, 8, 0.45), (2600, 9, 0.2)],
    "uh": [(600, 5, 1.0), (1040, 6, 0.5), (2250, 8, 0.15)],
}


def saw_v(freq, nh=48):
    phi = TAU * np.cumsum(freq) / R
    out = np.zeros(len(freq))
    for k in range(1, nh + 1):
        g = np.clip((0.45 * R - k * freq) / (0.05 * R), 0, 1)
        if not g.any():
            break
        out += g * np.sin(k * phi) / k
    return out


def formant(src, vowel, shift=1.0):
    out = np.zeros_like(src)
    for fc, q, g in VOWELS[vowel]:
        out += g * bandpass(src, fc * shift, q)
    return out


def voice(rng, sec, f0, f1, vowel="uh", shift=1.0, jitter=0.03, rough=0.4, breath_amt=0.25,
          vowel2=None, nh=48, glide_shape=1.0):
    """Growl or grunt: jittery saw through formants, with a sub-harmonic for roughness."""
    f = glide(f0, f1, sec, glide_shape) * (1 + jitter * 2 * (smooth(sec, 30, rng) - 0.5))
    src = saw_v(f, nh)
    if rough:
        src *= 1 + rough * np.sin(TAU * np.cumsum(f * 0.5) / R + rng.uniform(0, TAU))
    v = formant(src, vowel, shift)
    if vowel2:
        x = np.linspace(0, 1, len(v))
        v = v * (1 - x) + formant(src, vowel2, shift) * x
    br = bandpass(gauss(sec, rng), VOWELS[vowel][0][0] * shift * 1.5, 2.0)
    return unit(v) + breath_amt * unit(br)


def chant(rng, sec, notes, vowels=("u", "a", "o"), shift=0.8, vib=0.006):
    """Wordless furnace chant: stacked jittery voices morphing between vowels."""
    out = np.zeros(ns(sec))
    x = np.linspace(0, 1, ns(sec))
    for i, f0 in enumerate(notes):
        f = f0 * (1 + vib * np.sin(TAU * 4.6 * tt(sec) + i)) * (1 + 0.004 * (smooth(sec, 6, rng) - 0.5))
        src = saw_v(f, 64)
        src *= 1 + 0.15 * np.sin(TAU * np.cumsum(f * 0.5) / R)
        segs = len(vowels) - 1
        v = np.zeros_like(out)
        for j, vw in enumerate(vowels):
            w = np.clip(1 - np.abs(x * segs - j), 0, 1)
            v += formant(src, vw, shift) * w
        out += unit(v) * (0.8 ** i)
    return out


# ---------------------------------------------------------------------------
# room and mastering
# ---------------------------------------------------------------------------
_IR = {}


def room(sig, seconds=0.7, mix=0.18, damping=4500, seed=11):
    key = (seconds, damping, seed)
    if key not in _IR:
        _IR[key] = reverb_ir(seconds, damping, seed, stereo=False)
    wet = convolve(sig, _IR[key])
    out = wet * mix
    out[:len(sig)] += sig * (1 - mix)
    return out


TARGET_RMS = {"attack": -15.0, "hurt": -16.0, "block": -17.0, "cast": -17.0, "death": -16.0, "intro": -15.0}
PEAK_DB = -1.2


def _peak_env(sig, block=64, hold=4):
    """Block peak envelope with a short look-ahead hold, interpolated back to samples."""
    n = len(sig)
    pad = (-n) % block
    a = np.abs(np.concatenate([sig, np.zeros(pad)])).reshape(-1, block).max(axis=1)
    m = a.copy()
    for k in range(1, hold + 1):
        m[:-k] = np.maximum(m[:-k], a[k:])
        m[k:] = np.maximum(m[k:], a[:-k])
    kk = np.ones(hold * 2 + 1) / (hold * 2 + 1)
    m = np.maximum(m, np.convolve(m, kk, mode="same"))
    centres = np.arange(len(m)) * block + block / 2
    return np.interp(np.arange(n), centres, m)


def _limit(sig, threshold, ratio):
    env = _peak_env(sig)
    gain = np.where(env > threshold, (threshold / np.maximum(env, 1e-9)) ** (1 - 1 / ratio), 1.0)
    k = ns(0.003)
    gain = np.convolve(gain, np.ones(k) / k, mode="same")
    return sig * gain


def master(sig, cue, sec, tail_fade=0.06, low_cut=28):
    """Trim to length, remove DC, fade the edges, bring RMS toward the cue's target, peak to -1.2 dBFS."""
    n = ns(sec)
    s = np.zeros(n)
    s[:min(n, len(sig))] = sig[:n]
    s = highpass(s, low_cut, 2)   # small creatures keep no sub-bass; bosses keep the floor
    s -= np.mean(s)
    fi = ns(0.0015)
    s[:fi] *= np.linspace(0, 1, fi) ** 2
    fo = ns(min(tail_fade, sec * 0.3))
    s[-fo:] *= np.linspace(1, 0, fo) ** 2
    target = TARGET_RMS[cue]
    for _ in range(14):
        s = normalize(s, PEAK_DB)
        if rms_db(s) >= target - 0.5:
            break
        s = _limit(s, 0.45, 2.5)
    s = normalize(s, PEAK_DB)
    over = rms_db(s) - (target + 2.5)
    if over > 0:   # naturally dense sounds: pull the level back, but keep the peak above -3 dBFS
        s = normalize(s, max(-3.0, PEAK_DB - over))
    s[0] = 0.0
    s[-1] = 0.0
    return s


# ---------------------------------------------------------------------------
# shared pieces for the Kilnward's people
# ---------------------------------------------------------------------------
def grunt(rng, sec, f0, fall=0.75, vowel="uh", shift=1.0, rough=0.5, muffle=2200):
    v = voice(rng, sec, f0, f0 * fall, vowel, shift, 0.04, rough, 0.35)
    return lowpass(v, muffle) * swell(sec, min(0.04, sec * 0.2), 1.0, 1.6)


def cinder_spray(rng, sec, rate=160, start_level=1.0):
    env = expdec(sec, sec * 0.3, 0.002) * start_level
    return crackle(sec, rng, rate=rate, lo=2000, hi=12000, env=env)


def ash_puff(rng, sec, cutoff=1400):
    return unit(lowpass(gauss(sec, rng), cutoff)) * swell(sec, min(0.05, sec * 0.15), 1.0, 2.5)


def fire_out(rng, sec, cutoff=1100):
    """A fire guttering out: flickering roar that sinks and pops."""
    f = fire(sec, rng, cutoff, flicker=11, depth=0.8, rumble=0.4, crack=0.5)
    return f * np.linspace(1, 0, ns(sec)) ** 1.6


# ---------------------------------------------------------------------------
# family: kiln workers (Cinder Porter, Kiln Warden, Vent Canticle, Ash Mendicant)
# brick bodies, tin plates and a fire grate in the chest
# ---------------------------------------------------------------------------
def worker(p, cue, rng):
    tin = p["tin"]
    v0 = p["voice"]
    if cue == "attack":
        sec = p.get("atk_len", 0.62)
        out = buf(sec)
        put(out, whoosh(rng, 0.26, p["swing"][0], p["swing"][1]), 0.0, 0.6)
        hit = 0.21
        w = p["weapon"]
        if w == "hod":      # a tin coal hod swung full of cinders
            put(out, metal(tin, rng, 0.4, 0.18, PLATE, 0.8, 0.6), hit, 0.9)
            put(out, thud(rng, 0.25, 160, 70, 0.05, 0.5), hit, 0.6)
            put(out, cinder_spray(rng, 0.4, 220), hit + 0.01, 0.45)
            put(out, ash_puff(rng, 0.3, 1200), hit + 0.02, 0.25)
        elif w == "poker":  # an iron poker / halberd
            put(out, metal(tin * 1.2, rng, 0.45, 0.32, BAR, 0.9, 0.7), hit, 1.0)
            put(out, thud(rng, 0.3, 130, 55, 0.06, 0.5), hit, 0.7)
            put(out, cinder_spray(rng, 0.35, 140), hit, 0.35)
        elif w == "steam":  # a jet of steam from the vents, then a tin elbow
            put(out, unit(steam_jet(rng, 0.42, 1800, 5200, 1.4)) * swell(0.42, 0.06, 1.0, 1.4), 0.12, 0.8)
            put(out, whistle(glide(midi(76), midi(77), 0.3), rng, 0.6) * expdec(0.3, 0.1, 0.01), 0.13, 0.35)
            put(out, metal(tin, rng, 0.35, 0.16, PLATE, 0.8, 0.5), hit + 0.04, 0.6)
        else:               # bowl: a tin begging bowl swiped with ash
            put(out, metal(tin, rng, 0.42, 0.35, BOWL, 1.0, 0.4), hit, 0.75)
            put(out, contact(0.12, rng, 600, 5000, 0.02), hit - 0.04, 0.5)
            put(out, ash_puff(rng, 0.35, 1600), hit, 0.45)
            put(out, grunt(rng, 0.14, v0 * 1.3, 0.7, "a", 1.1), 0.02, 0.3)
        put(out, grunt(rng, 0.16, v0, 0.8, "uh", p["shift"]), 0.0, 0.22)
        return room(out, 0.6, 0.16), sec
    if cue == "hurt":
        sec = 0.42
        out = buf(sec)
        put(out, metal(tin * 1.08, rng, 0.35, 0.09, PLATE, 0.7, 0.7, damp=1.4), 0.0, 0.8)
        put(out, thud(rng, 0.2, 200, 90, 0.03, 0.6), 0.0, 0.5)
        put(out, grunt(rng, 0.26, v0 * 1.15, 0.7, "a", p["shift"], 0.6), 0.025, 0.65)
        put(out, cinder_spray(rng, 0.25, 120), 0.01, 0.3)
        return room(out, 0.5, 0.14), sec
    if cue == "block":
        sec = p.get("blk_len", 0.46)
        out = buf(sec)
        put(out, thud(rng, 0.3, 120 * p["size"], 50, 0.07, 0.5, (200, 1500)), 0.0, 0.9)
        put(out, metal(tin * 0.85, rng, 0.4, 0.22, PLATE, 0.5, 0.4), 0.012, 0.7)
        put(out, grains(0.3, rng, 6, "metal", expdec(0.3, 0.08), (1800, 4200)), 0.02, 0.18)
        if p.get("vent"):
            put(out, unit(hiss(0.2, rng, 2500)) * expdec(0.2, 0.05, 0.005), 0.0, 0.3)
        return room(out, 0.5, 0.14), sec
    if cue == "cast":
        kind = p["cast"]
        if kind == "ash":        # Cinder Porter throws a fistful of ash: Weak
            sec = 0.82
            out = buf(sec)
            put(out, grunt(rng, 0.18, v0 * 1.2, 0.9, "a", p["shift"]), 0.04, 0.4)
            put(out, whoosh(rng, 0.3, 250, 900, 1.5), 0.08, 0.5)
            put(out, ash_puff(rng, 0.6, 1800), 0.22, 0.9)
            put(out, crackle(0.6, rng, 90, 3000, 11000, expdec(0.6, 0.18)), 0.24, 0.35)
        elif kind == "brace":    # Kiln Warden stokes its grate and braces
            sec = 0.78
            out = buf(sec)
            put(out, fire(0.7, rng, 1400, 9, 0.5, 0.6) * swell(0.7, 0.28, 1.5, 1.6), 0.03, 0.75)
            put(out, grunt(rng, 0.3, v0, 1.05, "o", p["shift"], 0.6), 0.08, 0.5)
            put(out, grains(0.5, rng, 9, "metal", swell(0.5, 0.2), (1200, 3200)), 0.1, 0.22)
        elif kind == "sear":     # Vent Canticle sings through its vents: Sear
            sec = 1.05
            out = buf(sec)
            sw = swell(0.95, 0.35, 1.4, 1.3)
            put(out, pipe_chord([midi(64), midi(65), midi(71)], 0.95, rng, 55) * sw, 0.02, 0.8)
            put(out, unit(hiss(0.95, rng, 3500)) * sw, 0.02, 0.32)
            put(out, voice(rng, 0.95, midi(40), midi(41), "o", 0.9, 0.01, 0.2, 0.2) * sw, 0.02, 0.35)
            put(out, crackle(0.9, rng, 60, 2500, 9000, sw), 0.05, 0.2)
        else:                    # Ash Mendicant inhales ash and mutters: Strength
            sec = 1.0
            out = buf(sec)
            put(out, breath(rng, 0.45, 350, 1300, 1.3, 0.8), 0.0, 0.55)
            put(out, voice(rng, 0.5, v0, v0 * 0.94, "u", p["shift"], 0.05, 0.6, 0.3) * swell(0.5, 0.12, 1.2, 1.2), 0.42, 0.6)
            put(out, crackle(0.55, rng, 120, 2000, 9000, swell(0.55, 0.2)), 0.38, 0.3)
            put(out, fire(0.5, rng, 900, 8, 0.5, 0.5) * swell(0.5, 0.18), 0.45, 0.3)
        return room(out, 0.6, 0.16), sec
    if cue == "death":
        sec = p.get("death_len", 1.7)
        out = buf(sec)
        put(out, grunt(rng, 0.55, v0 * 1.1, 0.55, "o", p["shift"], 0.7, 1800), 0.0, 0.6)
        put(out, thud(rng, 0.6, 95 * p["size"], 38, 0.16, 0.7, (150, 1800)), 0.38, 1.0)
        put(out, grains(0.9, rng, 26, "brick", expdec(0.9, 0.22), (500, 2400)), 0.4, 0.55)
        put(out, bounce(rng, 0.9, 0.0, 0.16, 0.62, 5,
                        lambda: metal(tin * rng.uniform(0.95, 1.1), rng, 0.3, 0.12, PLATE, 0.7, 0.5)), 0.32, 0.5)
        put(out, fire_out(rng, sec - 0.2, 1200), 0.1, 0.35)
        if p.get("vent"):
            put(out, whistle(glide(midi(76), midi(64), 0.9, 0.7), rng, 0.55) * swell(0.9, 0.08, 1.0, 1.2), 0.05, 0.45)
            put(out, unit(hiss(1.0, rng, 2500)) * expdec(1.0, 0.35, 0.01), 0.05, 0.3)
        if p["weapon"] == "bowl":
            put(out, rolling_bowl(rng, 1.0, tin), 0.55, 0.45)
            put(out, breath(rng, 0.9, 900, 300, 1.2, 0.15), 0.0, 0.5)
        return room(out, 0.7, 0.18), sec
    raise ValueError(cue)


def rolling_bowl(rng, sec, f0):
    """A tin bowl dropped and wobbling to rest: struck rings that speed up and fade."""
    out = buf(sec)
    at, gap, g = 0.0, 0.16, 1.0
    while at < sec - 0.05 and g > 0.05:
        put(out, metal(f0 * rng.uniform(0.98, 1.02), rng, 0.25, 0.2, BOWL, 0.8, 0.3), at, g)
        at += gap
        gap *= 0.78
        g *= 0.8
    return out


WORKERS = {
    "Cinder Porter": dict(tin=460, voice=150, shift=1.05, size=1.0, weapon="hod", swing=(350, 1700),
                          cast="ash", death_len=1.6),
    "Kiln Warden": dict(tin=280, voice=104, shift=0.88, size=0.8, weapon="poker", swing=(220, 1100),
                        cast="brace", atk_len=0.7, blk_len=0.6, death_len=1.9),
    "Vent Canticle": dict(tin=390, voice=128, shift=0.95, size=0.95, weapon="steam", swing=(500, 2200),
                          cast="sear", vent=True, death_len=1.8),
    "Ash Mendicant": dict(tin=620, voice=136, shift=1.0, size=0.9, weapon="bowl", swing=(400, 1500),
                          cast="mutter", atk_len=0.56, blk_len=0.4, death_len=1.8),
}


def worker_block_mendicant(rng):
    """Ash Mendicant pulls its rags close: cloth rustle and a bowl clink."""
    sec = 0.4
    out = buf(sec)
    rust = band(noise(0.32, rng), 1800, 7000) * (smooth(0.32, 70, rng) ** 2) * swell(0.32, 0.08)
    put(out, unit(rust), 0.0, 0.6)
    put(out, metal(620 * 1.02, rng, 0.35, 0.25, BOWL, 0.9, 0.3), 0.07, 0.6)
    put(out, thud(rng, 0.2, 140, 70, 0.04, 0.3), 0.06, 0.45)
    return room(out, 0.5, 0.14), sec


# ---------------------------------------------------------------------------
# family: clay husks (Ember Husk, Cinder Husk)
# ---------------------------------------------------------------------------
def husk(p, cue, rng):
    cf = p["clay"]
    br = p["bright"]
    if cue == "attack":
        sec = 0.52
        out = buf(sec)
        put(out, whoosh(rng, 0.2, 300, 1200, 1.6), 0.0, 0.45)
        put(out, clay(cf, rng, 0.3, 0.07), 0.17, 1.0)
        put(out, thud(rng, 0.2, 180, 80, 0.04, 0.4), 0.17, 0.5)
        put(out, cinder_spray(rng, 0.32, 150 * br), 0.18, 0.5)
        put(out, roar_burst(rng, 0.28, 600, 2500 * br, 500, 0.05), 0.16, 0.35)
        return room(out, 0.55, 0.15), sec
    if cue == "hurt":
        sec = 0.36
        out = buf(sec)
        put(out, clay(cf * 1.1, rng, 0.25, 0.05), 0.0, 0.8)
        put(out, crackle(0.2, rng, 600, 1500, 9000, expdec(0.2, 0.04)), 0.0, 0.7)
        put(out, grains(0.3, rng, 7, "clay", expdec(0.3, 0.07), (900, 2600)), 0.01, 0.4)
        put(out, unit(hiss(0.3, rng, 2500)) * expdec(0.3, 0.08, 0.005), 0.02, 0.2 * br)
        return room(out, 0.5, 0.14), sec
    if cue == "block":
        sec = 0.42
        out = buf(sec)
        put(out, clay(cf * 0.8, rng, 0.3, 0.09), 0.0, 0.9)
        put(out, thud(rng, 0.25, 150, 70, 0.05, 0.3), 0.0, 0.5)
        put(out, grains(0.38, rng, 6, "ceramic", np.linspace(0.2, 1, ns(0.38)), (3000, 6500)), 0.04, 0.22)
        return room(out, 0.5, 0.14), sec
    if cue == "cast":
        sec = 0.72
        out = buf(sec)
        sw = swell(0.68, 0.36, 1.6, 1.4)
        f = fire(0.68, rng, 700 + 900 * br, 8, 0.5, 0.6)
        put(out, unit(bandpass(f, cf * 0.9, 1.5) + 0.6 * f) * sw, 0.02, 0.9)
        put(out, crackle(0.68, rng, 140 * br, 2000, 10000, sw), 0.02, 0.45)
        put(out, osc(cf * 0.5, 0.68) * sw * 0.25, 0.02, 1.0)
        return room(out, 0.55, 0.15), sec
    if cue == "death":   # Burst: the shell cracks open and the coal explodes outward
        sec = p["death_len"]
        out = buf(sec)
        put(out, crackle(0.15, rng, 500, 1500, 10000, expdec(0.15, 0.06)), 0.0, 0.6)
        put(out, clay(cf, rng, 0.2, 0.04), 0.0, 0.6)
        put(out, roar_burst(rng, 0.8, 300, 3000 * br, 300, 0.07), 0.1, 1.0)
        put(out, thud(rng, 0.5, 120, 36, 0.12, 0.5), 0.1, 0.9)
        put(out, grains(0.9, rng, 34, "clay", expdec(0.9, 0.2), (700, 3000)), 0.11, 0.6)
        put(out, cinder_spray(rng, 1.0, 240 * br), 0.12, 0.5)
        put(out, fire_out(rng, 0.9, 900 + 500 * br), 0.3, 0.3)
        return room(out, 0.7, 0.18), sec
    raise ValueError(cue)


HUSKS = {
    "Ember Husk": dict(clay=430, bright=1.25, death_len=1.3),
    "Cinder Husk": dict(clay=310, bright=0.8, death_len=1.4),
}


# ---------------------------------------------------------------------------
# Kiln Tender: broad worker, scorched leather hood and apron, long iron coal rake
# ---------------------------------------------------------------------------
def leather_flap(rng, sec=0.12):
    return unit(band(noise(sec, rng), 350, 2200)) * expdec(sec, 0.018, 0.002)


def kiln_tender(cue, rng):
    vf = 112
    if cue == "attack":
        sec = 0.78
        out = buf(sec)
        drag = grains(0.32, rng, 16, "metal", swell(0.32, 0.22), (1100, 2600)) \
            + 0.6 * unit(band(noise(0.32, rng), 500, 3000)) * swell(0.32, 0.24)
        put(out, unit(drag), 0.0, 0.45)
        put(out, whoosh(rng, 0.22, 220, 1000, 1.6), 0.12, 0.5)
        put(out, metal(235, rng, 0.5, 0.35, BAR, 0.8, 0.6), 0.3, 1.0)
        put(out, thud(rng, 0.3, 140, 55, 0.07, 0.5), 0.3, 0.7)
        put(out, grains(0.4, rng, 14, "cinder", expdec(0.4, 0.1), (2500, 6000)), 0.31, 0.4)
        put(out, grunt(rng, 0.2, vf * 1.2, 0.75, "a", 0.9), 0.24, 0.35)
        return room(out, 0.6, 0.16), sec
    if cue == "hurt":
        sec = 0.44
        out = buf(sec)
        put(out, leather_flap(rng, 0.15), 0.0, 0.8)
        put(out, thud(rng, 0.25, 160, 70, 0.04, 0.4), 0.0, 0.5)
        put(out, grunt(rng, 0.3, vf * 1.2, 0.7, "a", 0.9, 0.6), 0.02, 0.8)
        put(out, glass(3400, rng, 0.15, 0.03, 0.2), 0.005, 0.15)  # glass visor rattles
        return room(out, 0.5, 0.14), sec
    if cue == "block":
        sec = 0.5
        out = buf(sec)
        put(out, metal(178, rng, 0.45, 0.3, BAR, 0.5, 0.3), 0.0, 0.8)
        put(out, thud(rng, 0.3, 100, 45, 0.07, 0.4), 0.0, 0.8)
        put(out, leather_flap(rng, 0.12), 0.05, 0.45)
        put(out, leather_flap(rng, 0.12), 0.13, 0.3)
        return room(out, 0.5, 0.14), sec
    if cue == "cast":   # rakes the coals up
        sec = 0.9
        out = buf(sec)
        sw = swell(0.85, 0.4, 1.3, 1.3)
        put(out, grains(0.85, rng, 30, "cinder", sw, (1500, 5000)), 0.0, 0.5)
        put(out, grains(0.85, rng, 12, "metal", sw, (900, 2200)), 0.0, 0.35)
        put(out, fire(0.85, rng, 1200, 8, 0.5, 0.6) * sw, 0.03, 0.6)
        put(out, unit(band(noise(0.85, rng), 400, 2500)) * sw * smooth(0.85, 12, rng), 0.0, 0.3)
        return room(out, 0.6, 0.16), sec
    if cue == "death":
        sec = 1.9
        out = buf(sec)
        put(out, grunt(rng, 0.6, vf * 1.1, 0.5, "o", 0.9, 0.7, 1700), 0.0, 0.6)
        put(out, bounce(rng, 1.2, 0.0, 0.2, 0.6, 6, lambda: metal(235 * rng.uniform(0.97, 1.04), rng, 0.4, 0.25, BAR, 0.8, 0.5)), 0.28, 0.6)
        put(out, thud(rng, 0.7, 85, 32, 0.18, 0.7), 0.5, 1.0)
        put(out, leather_flap(rng, 0.2), 0.52, 0.5)
        put(out, fire_out(rng, 1.4, 1000), 0.2, 0.3)
        put(out, grains(0.8, rng, 18, "brick", expdec(0.8, 0.2), (500, 2000)), 0.52, 0.35)
        return room(out, 0.7, 0.18), sec
    raise ValueError(cue)


# ---------------------------------------------------------------------------
# family: slag hounds (Ash Hound, Cinder Hound, Clinker Hound)
# lean hounds of cooling slag: dark crust, molten core showing through
# ---------------------------------------------------------------------------
def crust(p, rng, sec, env=None, count=10):
    kind = p["crust"]
    if kind == "ash":
        return grains(sec, rng, count, "ash", env, (900, 2600))
    if kind == "cinder":
        return grains(sec, rng, count * 2, "cinder", env, (2000, 6000))
    return grains(sec, rng, count, "glass", env, (2400, 6500))   # clinker: glassy slag


def hound(p, cue, rng):
    f0 = p["f0"]
    sh = p["shift"]
    if cue == "attack":
        sec = 0.56
        out = buf(sec)
        put(out, voice(rng, 0.3, f0 * 0.9, f0 * 1.3, "a", sh, 0.08, 0.8, 0.5) * swell(0.3, 0.2, 1.2, 0.8), 0.0, 0.7)
        put(out, whoosh(rng, 0.18, 500, 2000, 1.5), 0.1, 0.35)
        jaw = glass(2200 * p["jaw"], rng, 0.12, 0.02, 0.6) if p["crust"] == "clinker" else \
            unit(modal(1500 * p["jaw"], CLAY, 0.1, rng, 0.015, 0.8, 1.5)) + unit(contact(0.1, rng, 1500, 9000, 0.003))
        put(out, jaw, 0.26, 0.9)
        put(out, jaw, 0.285, 0.5)
        put(out, sizzle(0.25, rng, 0.5) * expdec(0.25, 0.07, 0.003), 0.27, 0.35)
        put(out, crust(p, rng, 0.25, expdec(0.25, 0.06), 6), 0.26, 0.4)
        return room(out, 0.5, 0.14), sec
    if cue == "hurt":
        sec = 0.36
        out = buf(sec)
        f = np.concatenate([glide(f0 * 3.0, f0 * 4.4, 0.06), glide(f0 * 4.4, f0 * 2.4, 0.2)])
        y = formant(saw_v(f * (1 + 0.03 * (smooth(0.26, 40, rng) - 0.5))), "e", sh * 1.1)
        put(out, unit(y) * swell(0.26, 0.04, 1.0, 1.5), 0.01, 0.8)
        put(out, crackle(0.2, rng, 400, 1500, 9000, expdec(0.2, 0.05)), 0.0, 0.5)
        put(out, crust(p, rng, 0.3, expdec(0.3, 0.08), 7), 0.0, 0.45)
        put(out, sizzle(0.3, rng, 0.4) * expdec(0.3, 0.1, 0.01), 0.02, 0.25)
        return room(out, 0.5, 0.14), sec
    if cue == "block":
        sec = 0.46
        out = buf(sec)
        put(out, voice(rng, 0.44, f0 * 0.7, f0 * 0.65, "u", sh * 0.9, 0.06, 0.9, 0.4) * swell(0.44, 0.08, 1.0, 1.2), 0.0, 0.8)
        put(out, crackle(0.4, rng, 180, 1500, 8000, np.linspace(1, 0.3, ns(0.4))), 0.0, 0.4)
        put(out, crust(p, rng, 0.4, np.linspace(1, 0.2, ns(0.4)), 8), 0.0, 0.4)
        return room(out, 0.5, 0.14), sec
    if cue == "cast":   # the pack bays together
        sec = 0.95
        out = buf(sec)
        f = np.concatenate([glide(f0 * 2.2, f0 * 3.3, 0.2, 2.0), glide(f0 * 3.3, f0 * 2.6, 0.65)])
        y = formant(saw_v(f * (1 + 0.006 * np.sin(TAU * 6 * tt(0.85)) + 0.015 * (smooth(0.85, 25, rng) - 0.5))), "o", sh)
        y = y + 0.4 * formant(saw_v(f * 0.5), "u", sh)
        put(out, unit(y) * swell(0.85, 0.2, 1.3, 1.2), 0.02, 0.85)
        put(out, unit(bandpass(gauss(0.85, rng), 1200 * sh, 2)) * swell(0.85, 0.2), 0.02, 0.2)
        put(out, sizzle(0.8, rng, 0.3) * swell(0.8, 0.3), 0.05, 0.18)
        return room(out, 0.6, 0.16), sec
    if cue == "death":
        sec = 1.4
        out = buf(sec)
        f = glide(f0 * 3.2, f0 * 1.4, 0.6, 0.8)
        y = formant(saw_v(f * (1 + 0.04 * (smooth(0.6, 30, rng) - 0.5))), "u", sh)
        put(out, unit(y) * swell(0.6, 0.05, 1.0, 1.0), 0.0, 0.7)
        put(out, thud(rng, 0.4, 130, 50, 0.08, 0.4), 0.35, 0.6)
        put(out, crust(p, rng, 0.9, expdec(0.9, 0.25), 28), 0.35, 0.6)
        put(out, unit(hiss(1.0, rng, 3000)) * expdec(1.0, 0.4, 0.02), 0.38, 0.4)
        put(out, crackle(0.95, rng, 50, 2500, 10000, np.linspace(1, 0.1, ns(0.95))), 0.45, 0.3)
        return room(out, 0.6, 0.16), sec
    raise ValueError(cue)


HOUNDS = {
    "Ash Hound": dict(f0=135, shift=1.12, crust="ash", jaw=1.1),
    "Cinder Hound": dict(f0=112, shift=1.0, crust="cinder", jaw=1.0),
    "Clinker Hound": dict(f0=88, shift=0.86, crust="clinker", jaw=0.9),
}


# ---------------------------------------------------------------------------
# Kiln Sappers: a demolition worker with a pick, and a walking slag charge
# ---------------------------------------------------------------------------
def kiln_sapper(cue, rng):
    vf = 142
    if cue == "attack":
        sec = 0.56
        out = buf(sec)
        put(out, whoosh(rng, 0.2, 400, 2200, 2.0), 0.0, 0.5)
        put(out, metal(1180, rng, 0.35, 0.12, BAR, 1.0, 0.9, damp=1.2), 0.18, 0.9)
        put(out, thud(rng, 0.2, 220, 100, 0.03, 0.8, (500, 3000)), 0.18, 0.5)
        put(out, grains(0.32, rng, 16, "brick", expdec(0.32, 0.07), (900, 3200)), 0.185, 0.5)
        put(out, cinder_spray(rng, 0.25, 100), 0.18, 0.3)
        put(out, grunt(rng, 0.14, vf * 1.2, 0.8, "uh"), 0.06, 0.25)
        return room(out, 0.55, 0.15), sec
    if cue == "hurt":
        sec = 0.34
        out = buf(sec)
        put(out, grunt(rng, 0.24, vf * 1.25, 0.68, "a", 1.05, 0.5), 0.01, 0.8)
        put(out, glass(3900, rng, 0.15, 0.03, 0.3), 0.0, 0.35)       # goggles
        put(out, leather_flap(rng, 0.1), 0.0, 0.5)
        put(out, thud(rng, 0.15, 200, 90, 0.03, 0.3), 0.0, 0.3)
        return room(out, 0.45, 0.13), sec
    if cue == "block":
        sec = 0.38
        out = buf(sec)
        put(out, wood(330, rng, 0.25, 0.05), 0.02, 0.7)              # pick haft
        put(out, leather_flap(rng, 0.12), 0.0, 0.6)
        put(out, metal(1180, rng, 0.3, 0.1, BAR, 0.6, 0.2), 0.03, 0.3)
        put(out, thud(rng, 0.2, 140, 70, 0.04, 0.3), 0.0, 0.5)
        return room(out, 0.45, 0.13), sec
    if cue == "cast":    # strikes a light and lights a fuse
        sec = 0.82
        out = buf(sec)
        put(out, unit(band(noise(0.05, rng), 2500, 11000)) * expdec(0.05, 0.015, 0.002), 0.03, 0.6)
        put(out, roar_burst(rng, 0.25, 800, 4000, 1200, 0.03), 0.07, 0.4)
        fz = sizzle(0.7, rng, 0.8) * swell(0.7, 0.15, 1.0, 0.6)
        put(out, fz, 0.1, 0.65)
        put(out, crackle(0.7, rng, 120, 3000, 12000, swell(0.7, 0.2)), 0.1, 0.4)
        return room(out, 0.5, 0.14), sec
    if cue == "death":
        sec = 1.45
        out = buf(sec)
        put(out, grunt(rng, 0.45, vf * 1.15, 0.5, "o", 1.0, 0.7, 1800), 0.0, 0.6)
        put(out, bounce(rng, 0.9, 0.0, 0.17, 0.58, 5, lambda: metal(1180 * rng.uniform(0.97, 1.03), rng, 0.25, 0.1, BAR, 0.8, 0.6)), 0.3, 0.5)
        put(out, thud(rng, 0.6, 100, 38, 0.14, 0.6), 0.42, 0.9)
        put(out, sizzle(1.0, rng, 0.7) * np.linspace(1, 0, ns(1.0)) ** 2, 0.25, 0.3)
        put(out, leather_flap(rng, 0.15), 0.43, 0.4)
        return room(out, 0.6, 0.16), sec
    raise ValueError(cue)


def slag_bomb(cue, rng):
    if cue == "cast":    # the fuse burns down a notch
        sec = 0.9
        out = buf(sec)
        put(out, sizzle(0.86, rng, 1.0) * (0.6 + 0.4 * smooth(0.86, 14, rng)) * swell(0.86, 0.5, 0.8, 0.8), 0.02, 0.8)
        put(out, crackle(0.86, rng, 260, 2500, 12000), 0.02, 0.45)
        for i, at in enumerate([0.12, 0.38, 0.64]):
            put(out, metal(1650 + 40 * i, rng, 0.12, 0.04, PLATE, 0.8, 0.6, damp=1.5), at, 0.45)
        hum = osc(55, 0.86) * (0.5 + 0.5 * np.sin(TAU * 7 * tt(0.86))) * swell(0.86, 0.6)
        put(out, hum, 0.02, 0.5)
        return room(out, 0.5, 0.14), sec
    if cue == "attack":  # Detonate
        sec = 1.0
        out = buf(sec)
        put(out, unit(contact(0.04, rng, 1500, 14000, 0.004)), 0.0, 0.8)
        put(out, thud(rng, 0.95, 130, 30, 0.22, 0.4, (100, 1200)), 0.0, 1.0)
        put(out, roar_burst(rng, 0.95, 400, 6000, 250, 0.03), 0.0, 1.0)
        put(out, grains(0.8, rng, 30, "metal", expdec(0.8, 0.2), (900, 4000)), 0.06, 0.35)
        put(out, grains(0.8, rng, 30, "clay", expdec(0.8, 0.18), (600, 2500)), 0.05, 0.4)
        put(out, sizzle(0.8, rng, 0.6) * expdec(0.8, 0.3, 0.05), 0.1, 0.3)
        return sat(room(out, 0.7, 0.18), 1.6), sec
    if cue == "hurt":
        sec = 0.32
        out = buf(sec)
        put(out, clay(260, rng, 0.25, 0.05), 0.0, 0.7)
        put(out, metal(720, rng, 0.3, 0.1, PLATE, 0.6, 0.4, damp=1.2), 0.0, 0.55)
        put(out, sizzle(0.25, rng, 0.9) * expdec(0.25, 0.06, 0.003), 0.01, 0.45)
        return room(out, 0.45, 0.13), sec
    if cue == "block":
        sec = 0.36
        out = buf(sec)
        put(out, creak(0.2, rng, 70, 40, 520, 0.004), 0.0, 0.7)
        put(out, metal(520, rng, 0.3, 0.14, PLATE, 0.5, 0.3), 0.14, 0.7)
        put(out, clay(220, rng, 0.2, 0.05), 0.14, 0.5)
        return room(out, 0.45, 0.13), sec
    if cue == "death":   # dud: a muffled pop, venting slag steam, crumbling shell
        sec = 1.05
        out = buf(sec)
        put(out, thud(rng, 0.4, 150, 55, 0.07, 0.4), 0.0, 0.8)
        put(out, unit(lowpass(gauss(0.25, rng), 1500)) * expdec(0.25, 0.04, 0.002), 0.0, 0.5)
        put(out, steam_jet(rng, 0.9, 3500, 1500, 1.2) * swell(0.9, 0.08, 1.0, 1.6), 0.03, 0.5)
        put(out, grains(0.8, rng, 22, "clay", expdec(0.8, 0.25), (600, 2400)), 0.05, 0.4)
        put(out, bounce(rng, 0.7, 0.0, 0.14, 0.6, 4, lambda: metal(720, rng, 0.2, 0.08, PLATE, 0.6, 0.4)), 0.12, 0.35)
        return room(out, 0.6, 0.16), sec
    raise ValueError(cue)


# ---------------------------------------------------------------------------
# Casting Crew: Slag Driver (furnace-shell riveter) and Draft Skimmer (porcelain vent)
# ---------------------------------------------------------------------------
def slag_driver(cue, rng):
    if cue == "attack":  # Hot Rivet: a rattle of driving blows, then the rivet seats and hisses
        sec = 0.82
        out = buf(sec)
        put(out, breath(rng, 0.2, 400, 1500, 1.4, 0.7), 0.0, 0.35)
        for i in range(4):
            put(out, metal(560 * (1 + 0.02 * i), rng, 0.12, 0.05, BAR, 0.9, 0.7, damp=1.5), 0.12 + 0.052 * i, 0.55 + 0.1 * i)
        put(out, metal(385, rng, 0.5, 0.3, BAR, 0.8, 0.8), 0.34, 1.0)
        put(out, thud(rng, 0.3, 150, 60, 0.06, 0.5), 0.34, 0.7)
        put(out, sizzle(0.42, rng, 0.7) * expdec(0.42, 0.15, 0.01), 0.37, 0.4)
        return room(out, 0.55, 0.15), sec
    if cue == "hurt":
        sec = 0.46
        out = buf(sec)
        put(out, metal(150, rng, 0.42, 0.22, PLATE, 0.4, 0.5), 0.0, 0.9)
        put(out, roar_burst(rng, 0.35, 200, 1200, 200, 0.03), 0.0, 0.5)
        put(out, cinder_spray(rng, 0.3, 160), 0.0, 0.35)
        return room(out, 0.5, 0.14), sec
    if cue == "block":
        sec = 0.55
        out = buf(sec)
        put(out, thud(rng, 0.4, 110, 45, 0.08, 0.5), 0.0, 0.9)
        put(out, metal(205, rng, 0.5, 0.3, PLATE, 0.5, 0.4), 0.0, 0.8)
        put(out, metal(820, rng, 0.35, 0.18, BOWL, 0.8, 0.2), 0.05, 0.3)   # bronze knee guard
        return room(out, 0.5, 0.14), sec
    if cue == "cast":    # draws air through the tuyere and heats a rivet
        sec = 0.92
        out = buf(sec)
        put(out, breath(rng, 0.6, 250, 900, 1.3, 0.8), 0.0, 0.6)
        put(out, fire(0.6, rng, 1600, 10, 0.4, 0.7) * swell(0.6, 0.18, 1.0, 1.4), 0.3, 0.8)
        put(out, cinder_spray(rng, 0.5, 120), 0.34, 0.3)
        return room(out, 0.55, 0.15), sec
    if cue == "death":
        sec = 2.0
        out = buf(sec)
        put(out, creak(0.7, rng, 30, 14, 180, 0.01) * swell(0.7, 0.3), 0.0, 0.6)
        put(out, thud(rng, 0.9, 80, 30, 0.22, 0.6), 0.55, 1.0)
        put(out, metal(150, rng, 1.0, 0.5, PLATE, 0.4, 0.3), 0.55, 0.6)
        for i in range(5):
            put(out, bounce(rng, 0.7, 0.0, 0.11, 0.55, 4, lambda: metal(rng.uniform(1700, 2600), rng, 0.15, 0.06, BAR, 1.0, 0.3)),
                0.62 + 0.09 * i + rng.uniform(0, 0.05), 0.3)
        put(out, fire_out(rng, 1.6, 1300), 0.15, 0.35)
        return room(out, 0.7, 0.18), sec
    raise ValueError(cue)


def draft_skimmer(cue, rng):
    tabs = [midi(88), midi(89), midi(95)]  # E6, F6, B6 glazed tabs
    if cue == "attack":
        sec = 0.56
        out = buf(sec)
        put(out, whoosh(rng, 0.3, 600, 3000, 1.5, 0.5), 0.0, 0.7)
        for i, f in enumerate(tabs):
            put(out, ceramic(f, rng, 0.3, 0.08), 0.18 + 0.025 * i, 0.4)
        put(out, unit(lowpass(gauss(0.2, rng), 900)) * expdec(0.2, 0.05, 0.004), 0.17, 0.6)
        return room(out, 0.55, 0.16), sec
    if cue == "cast":    # Sear: a scorching draft whistles through the vent
        sec = 1.0
        out = buf(sec)
        sw = swell(0.95, 0.4, 1.3, 1.3)
        put(out, whistle(glide(860, 1290, 0.95, 1.4), rng, 0.5) * sw, 0.02, 0.55)
        shimmer = sum(modal(f, GLASS, 0.95, rng, 0.6, 0.6, 0.6) for f in (tabs[0] * 2, tabs[1] * 2))
        put(out, unit(shimmer) * (0.6 + 0.4 * np.sin(TAU * 9 * tt(0.95))) * sw, 0.02, 0.25)
        put(out, unit(hiss(0.95, rng, 2500)) * sw, 0.02, 0.4)
        put(out, unit(fire(0.95, rng, 800, 6, 0.4, 0.4, 0.1)) * sw, 0.02, 0.35)
        return room(out, 0.6, 0.18), sec
    if cue == "block":   # Draft Guard: an updraft wall, tabs chattering
        sec = 0.62
        out = buf(sec)
        put(out, unit(tv_bandpass(gauss(0.6, rng), 380, 1400, 1.2)) * swell(0.6, 0.3, 1.2, 1.2), 0.0, 0.8)
        put(out, grains(0.5, rng, 9, "ceramic", swell(0.5, 0.25), (2600, 5200)), 0.05, 0.3)
        return room(out, 0.55, 0.16), sec
    if cue == "hurt":
        sec = 0.36
        out = buf(sec)
        put(out, ceramic(tabs[1] * 0.75, rng, 0.25, 0.04), 0.0, 0.7)
        put(out, crackle(0.15, rng, 500, 3000, 14000, expdec(0.15, 0.03)), 0.0, 0.5)
        put(out, grains(0.3, rng, 8, "ceramic", expdec(0.3, 0.06), (2500, 6000)), 0.01, 0.4)
        put(out, unit(lowpass(gauss(0.3, rng), 1200)) * expdec(0.3, 0.06, 0.003), 0.0, 0.35)
        return room(out, 0.5, 0.15), sec
    if cue == "death":
        sec = 1.5
        out = buf(sec)
        put(out, crackle(0.12, rng, 700, 2500, 15000, expdec(0.12, 0.04)), 0.0, 0.6)
        put(out, grains(1.0, rng, 40, "ceramic", expdec(1.0, 0.18), (1600, 6500)), 0.0, 0.7)
        put(out, grains(1.0, rng, 18, "glass", expdec(1.0, 0.25), (3000, 8000)), 0.03, 0.4)
        put(out, whistle(glide(1290, 300, 1.2, 0.7), rng, 0.6) * swell(1.2, 0.05, 1.0, 1.2), 0.05, 0.4)
        put(out, metal(330, rng, 0.6, 0.3, PLATE, 0.5, 0.3), 0.55, 0.5)  # the iron vent lands
        put(out, thud(rng, 0.4, 120, 50, 0.08, 0.3), 0.55, 0.5)
        return room(out, 0.7, 0.18), sec
    raise ValueError(cue)


# ---------------------------------------------------------------------------
# elites
# ---------------------------------------------------------------------------
def crucible_deacon(cue, rng):
    E2, F2, E3 = midi(40), midi(41), midi(52)
    if cue == "intro":
        sec = 2.9
        out = buf(sec)
        put(out, breath(rng, 0.7, 250, 900, 1.2, 0.75, 0.4, 360), 0.0, 0.5)
        ch = chant(rng, 2.4, [E2, E2 * 1.5, F2 * 2], ("u", "o", "a"), 0.85)
        put(out, ch * swell(2.4, 1.0, 1.6, 1.2), 0.4, 0.8)
        put(out, pipe_chord([midi(76), midi(77)], 1.7, rng, 60) * swell(1.7, 0.7, 1.4, 1.5), 0.9, 0.35)
        put(out, metal(E3, rng, 2.0, 1.1, BAR, 0.7, 0.6, damp=0.5), 0.55, 0.65)
        put(out, metal(E3 * 0.75, rng, 1.2, 0.9, BAR, 0.6, 0.5, damp=0.5), 1.75, 0.5)
        put(out, fire(2.5, rng, 1000, 6, 0.4, 0.7) * swell(2.5, 1.3), 0.3, 0.35)
        return room(out, 1.0, 0.24, 3800), sec
    if cue == "attack":
        sec = 0.78
        out = buf(sec)
        put(out, whoosh(rng, 0.28, 180, 900, 1.6), 0.0, 0.6)
        put(out, metal(198, rng, 0.5, 0.4, BAR, 0.8, 0.7), 0.24, 1.0)
        put(out, thud(rng, 0.35, 120, 45, 0.08, 0.6), 0.24, 0.8)
        put(out, bubbles(0.4, rng, 40, (120, 320), 1.8, (0.02, 0.05), expdec(0.4, 0.12)), 0.26, 0.5)
        put(out, sizzle(0.45, rng, 0.6) * expdec(0.45, 0.15, 0.01), 0.27, 0.4)
        put(out, grunt(rng, 0.2, 100, 0.8, "a", 0.85), 0.16, 0.3)
        return room(out, 0.7, 0.18), sec
    if cue == "cast":
        sec = 1.15
        out = buf(sec)
        sw = swell(1.1, 0.45, 1.4, 1.3)
        put(out, chant(rng, 1.1, [E2, F2 * 2], ("o", "a"), 0.85) * sw, 0.02, 0.7)
        put(out, pipe_chord([midi(64), midi(65), midi(76)], 1.1, rng, 55) * sw, 0.02, 0.45)
        put(out, unit(hiss(1.1, rng, 3000)) * sw, 0.02, 0.3)
        put(out, crackle(1.1, rng, 80, 2000, 9000, sw), 0.02, 0.2)
        return room(out, 0.8, 0.2), sec
    if cue == "block":
        sec = 0.62
        out = buf(sec)
        put(out, thud(rng, 0.45, 95, 38, 0.1, 0.6, (200, 1600)), 0.0, 1.0)
        put(out, metal(230, rng, 0.5, 0.3, PLATE, 0.5, 0.4), 0.01, 0.65)
        put(out, grains(0.4, rng, 14, "brick", expdec(0.4, 0.1), (500, 2000)), 0.01, 0.4)
        put(out, unit(hiss(0.25, rng, 2500)) * np.linspace(1, 0, ns(0.25)) ** 3, 0.0, 0.35)
        return room(out, 0.6, 0.18), sec
    if cue == "hurt":
        sec = 0.48
        out = buf(sec)
        put(out, metal(245, rng, 0.35, 0.12, PLATE, 0.7, 0.7, damp=1.2), 0.0, 0.8)
        put(out, grunt(rng, 0.32, 98, 0.7, "a", 0.85, 0.7), 0.02, 0.85)
        put(out, cinder_spray(rng, 0.3, 160), 0.0, 0.35)
        return room(out, 0.6, 0.16), sec
    if cue == "death":
        sec = 2.2
        out = buf(sec)
        put(out, chant(rng, 1.0, [E2 * 1.1], ("a", "u"), 0.85) * np.linspace(1, 0, ns(1.0)) ** 1.5, 0.0, 0.5)
        put(out, voice(rng, 0.9, 110, 52, "o", 0.85, 0.04, 0.7, 0.3) * swell(0.9, 0.05, 1.0, 1.2), 0.0, 0.55)
        put(out, whistle(glide(midi(76), midi(60), 1.1, 0.7), rng, 0.55) * swell(1.1, 0.06, 1.0, 1.2), 0.1, 0.35)
        put(out, thud(rng, 0.8, 80, 30, 0.2, 0.7), 0.6, 1.0)
        put(out, grains(1.2, rng, 34, "brick", expdec(1.2, 0.3), (400, 2200)), 0.62, 0.55)
        put(out, bounce(rng, 1.2, 0.0, 0.2, 0.6, 6, lambda: metal(198 * rng.uniform(0.98, 1.03), rng, 0.4, 0.3, BAR, 0.8, 0.5)), 0.7, 0.5)
        put(out, fire_out(rng, 1.9, 1100), 0.2, 0.35)
        return room(out, 0.9, 0.2), sec
    raise ValueError(cue)


def kiln_colossus(cue, rng):
    if cue == "intro":
        sec = 3.5
        out = buf(sec)
        put(out, grind(1.6, rng, 260, 24, 0.8) * swell(1.6, 0.9, 1.3, 1.2), 0.0, 0.55)
        for at in (0.35, 1.05):
            put(out, thud(rng, 0.8, 70, 28, 0.25, 0.6, (150, 1400)), at, 1.0)
            put(out, grains(0.6, rng, 14, "brick", expdec(0.6, 0.15), (400, 1800)), at, 0.35)
        put(out, voice(rng, 2.1, 46, 40, "o", 0.6, 0.05, 0.9, 0.4, "a", 64) * swell(2.1, 0.9, 1.6, 1.3), 1.15, 0.8)
        put(out, fire(2.3, rng, 900, 5, 0.45, 1.0) * swell(2.3, 1.0, 1.6, 1.3), 1.1, 0.7)
        put(out, sizzle(1.6, rng, 0.4) * swell(1.6, 0.8), 1.5, 0.25)
        put(out, metal(110, rng, 1.6, 1.0, BAR, 0.5, 0.4, damp=0.5), 1.05, 0.4)
        return room(sat(out, 1.4), 1.2, 0.24, 3200), sec
    if cue == "attack":
        sec = 0.92
        out = buf(sec)
        put(out, whoosh(rng, 0.34, 120, 600, 1.4), 0.0, 0.6)
        put(out, thud(rng, 0.6, 95, 30, 0.17, 0.8, (150, 1800)), 0.3, 1.0)
        put(out, grains(0.5, rng, 26, "brick", expdec(0.5, 0.12), (400, 2200)), 0.3, 0.5)
        put(out, metal(112, rng, 0.6, 0.6, BAR, 0.6, 0.5, damp=0.6), 0.31, 0.55)
        put(out, sizzle(0.5, rng, 0.5) * expdec(0.5, 0.18, 0.02), 0.33, 0.3)
        return room(sat(out, 1.3), 0.9, 0.2, 3500), sec
    if cue == "hurt":
        sec = 0.56
        out = buf(sec)
        put(out, crackle(0.18, rng, 600, 800, 7000, expdec(0.18, 0.05)), 0.0, 0.8)
        put(out, thud(rng, 0.4, 130, 55, 0.08, 0.6, (200, 1500)), 0.0, 0.8)
        put(out, grains(0.4, rng, 12, "brick", expdec(0.4, 0.1), (500, 2000)), 0.01, 0.4)
        put(out, sizzle(0.45, rng, 0.5) * expdec(0.45, 0.15, 0.01), 0.03, 0.35)
        put(out, voice(rng, 0.4, 58, 46, "o", 0.6, 0.05, 0.8, 0.3) * swell(0.4, 0.05, 1.0, 1.4), 0.03, 0.5)
        return room(out, 0.8, 0.18, 3500), sec
    if cue == "block":
        sec = 0.66
        out = buf(sec)
        put(out, grind(0.45, rng, 300, 34, 0.5) * swell(0.45, 0.2), 0.0, 0.5)
        put(out, thud(rng, 0.45, 85, 35, 0.12, 0.6, (150, 1500)), 0.18, 1.0)
        put(out, metal(118, rng, 0.45, 0.35, BAR, 0.5, 0.3, damp=0.6), 0.19, 0.5)
        return room(out, 0.8, 0.18, 3500), sec
    if cue == "cast":
        sec = 1.1
        out = buf(sec)
        sw = swell(1.05, 0.5, 1.5, 1.3)
        put(out, fire(1.05, rng, 1300, 7, 0.45, 1.0) * sw, 0.02, 0.9)
        put(out, voice(rng, 1.05, 44, 49, "o", 0.6, 0.04, 0.9, 0.4) * sw, 0.02, 0.6)
        put(out, crackle(1.05, rng, 100, 1500, 9000, sw), 0.02, 0.25)
        return room(out, 0.9, 0.2, 3500), sec
    if cue == "death":
        sec = 2.5
        out = buf(sec)
        put(out, crackle(0.3, rng, 500, 700, 7000, expdec(0.3, 0.1)), 0.0, 0.7)
        for i, at in enumerate([0.15, 0.42, 0.66, 0.95]):
            put(out, thud(rng, 0.9, 85 - 8 * i, 26, 0.25, 0.6, (150, 1600)), at, 1.0 - 0.1 * i)
            put(out, grains(0.7, rng, 22, "brick", expdec(0.7, 0.18), (350, 2000)), at, 0.45)
        put(out, voice(rng, 1.1, 55, 33, "o", 0.6, 0.05, 1.0, 0.4) * swell(1.1, 0.1, 1.0, 1.2), 0.05, 0.6)
        put(out, roar_burst(rng, 1.6, 300, 1800, 200, 0.5), 0.55, 0.7)
        put(out, metal(110, rng, 1.6, 1.1, BAR, 0.5, 0.4, damp=0.4), 0.7, 0.45)
        put(out, sizzle(1.6, rng, 0.4) * np.linspace(1, 0, ns(1.6)) ** 1.5, 0.8, 0.3)
        return room(sat(out, 1.3), 1.2, 0.24, 3200), sec
    raise ValueError(cue)


def reflux_smelter(cue, rng):
    shards = [midi(88), midi(89), midi(91), midi(95), midi(96)]  # E6 F6 G6 B6 C7
    if cue == "intro":
        sec = 3.1
        out = buf(sec)
        put(out, unit(bubbles(3.0, rng, 16, (60, 180), 1.7, (0.04, 0.1))) * swell(3.0, 1.6, 0.7, 1.2), 0.0, 0.7)
        put(out, unit(lowpass(gauss(3.0, rng), 300)) * swell(3.0, 1.6, 1.0, 1.2), 0.0, 0.35)
        for i, at in enumerate([0.2, 0.62, 1.04]):
            put(out, metal(140 + 6 * i, rng, 0.5, 0.25, PLATE, 0.4, 0.5), at, 0.7)
            put(out, thud(rng, 0.4, 100, 45, 0.09, 0.4), at, 0.7)
        put(out, metal(820, rng, 0.2, 0.06, BAR, 0.9, 0.8, damp=1.4), 1.45, 0.6)
        put(out, metal(860, rng, 0.2, 0.06, BAR, 0.9, 0.8, damp=1.4), 1.57, 0.55)
        put(out, metal(138, rng, 1.6, 1.1, BOWL, 0.6, 0.3, damp=0.4), 1.6, 0.6)
        for i, f in enumerate(shards):
            put(out, glass(f, rng, 1.2, 0.5, 0.15), 1.85 + 0.09 * i, 0.32)
        return room(out, 1.0, 0.22, 4000), sec
    if cue == "attack":
        sec = 0.78
        out = buf(sec)
        put(out, whoosh(rng, 0.22, 250, 1200), 0.0, 0.4)
        put(out, metal(820, rng, 0.25, 0.07, BAR, 0.9, 0.9, damp=1.4), 0.18, 0.8)
        put(out, metal(780, rng, 0.25, 0.07, BAR, 0.9, 0.9, damp=1.4), 0.22, 0.85)
        put(out, unit(tv_lowpass(gauss(0.5, rng), 1500, 300)) * swell(0.5, 0.05, 1.0, 1.5), 0.22, 0.6)
        put(out, bubbles(0.5, rng, 50, (100, 300), 1.9, (0.02, 0.05), expdec(0.5, 0.15)), 0.23, 0.6)
        put(out, sizzle(0.45, rng, 0.6) * expdec(0.45, 0.15, 0.01), 0.26, 0.45)
        return room(out, 0.8, 0.2), sec
    if cue == "block":
        sec = 0.58
        out = buf(sec)
        put(out, metal(176, rng, 0.55, 0.45, BOWL, 0.6, 0.6, damp=0.6), 0.0, 1.0)
        put(out, thud(rng, 0.3, 110, 50, 0.06, 0.3), 0.0, 0.5)
        for i, f in enumerate(shards[:3]):
            put(out, glass(f, rng, 0.45, 0.3, 0.1), 0.03 + 0.03 * i, 0.25)
        return room(out, 0.7, 0.18), sec
    if cue == "cast":    # the melt boils up; the mirrors flare
        sec = 1.05
        out = buf(sec)
        dens = np.linspace(0.2, 1, ns(0.9)) ** 1.5
        put(out, bubbles(0.9, rng, 50, (80, 260), 1.8, (0.025, 0.07), dens), 0.0, 0.8)
        rev = sum(glass(f, rng, 0.6, 0.35, 0.0)[::-1] for f in shards[1:4])
        put(out, unit(rev), 0.25, 0.45)
        for i, f in enumerate(shards[2:]):
            put(out, glass(f, rng, 0.2, 0.25, 0.2), 0.84 + 0.02 * i, 0.4)
        put(out, metal(138, rng, 0.9, 0.8, BOWL, 0.5, 0.0, damp=0.4) * swell(0.9, 0.5), 0.1, 0.3)
        return room(out, 0.8, 0.2), sec
    if cue == "hurt":
        sec = 0.48
        out = buf(sec)
        put(out, metal(150, rng, 0.45, 0.25, BOWL, 0.7, 0.6, damp=0.9), 0.0, 0.9)
        put(out, bubbles(0.35, rng, 50, (100, 280), 1.8, (0.02, 0.05), expdec(0.35, 0.1)), 0.02, 0.5)
        put(out, glass(shards[3], rng, 0.3, 0.12, 0.3), 0.01, 0.3)
        return room(out, 0.7, 0.18), sec
    if cue == "death":
        sec = 2.4
        out = buf(sec)
        put(out, creak(0.6, rng, 30, 15, 240, 0.008) * swell(0.6, 0.3), 0.0, 0.5)
        put(out, thud(rng, 0.6, 90, 35, 0.15, 0.5), 0.5, 0.9)
        put(out, metal(138, rng, 1.8, 1.0, BOWL, 0.6, 0.5, damp=0.4), 0.52, 0.7)
        put(out, pour(1.5, rng, 1.2) * swell(1.5, 0.3, 1.0, 1.3), 0.6, 0.65)
        put(out, crackle(0.2, rng, 600, 3000, 15000, expdec(0.2, 0.05)), 0.75, 0.5)
        put(out, grains(1.1, rng, 34, "glass", expdec(1.1, 0.25), (2500, 8500)), 0.75, 0.6)
        return room(out, 1.0, 0.22), sec
    raise ValueError(cue)


def bellows(p, cue, rng):
    """Walking forge bellows: hinged boards, pleated leather bag, iron nozzle, coal box."""
    c = p["centre"]
    bright = p["bright"]

    def flare(sec):
        if p["ash"]:
            return 0.7 * ash_puff(rng, sec, 1100) + 0.4 * unit(fire(sec, rng, 700, 8, 0.6, 0.6)) * swell(sec, 0.08)
        return roar_burst(rng, sec, 500, 3800 * bright, 500, 0.06)

    def board(gain=1.0):
        return wood(p["board"] * rng.uniform(0.97, 1.03), rng, 0.25, 0.04) * gain

    if cue == "intro":
        sec = 3.0
        out = buf(sec)
        for i, at in enumerate([0.0, 0.7, 1.35, 2.0]):
            inhale = i % 2 == 0
            put(out, breath(rng, 0.62, c * (0.7 if inhale else 1.2), c * (1.2 if inhale else 0.7), 1.2, 0.55, 0.6, p["creak"]), at, 0.7)
            put(out, board(), at + 0.58, 0.7)
            if not inhale:
                put(out, flare(0.6), at + 0.6, 0.8)
        put(out, fire(1.0, rng, 900 * bright, 7, 0.5, 0.8) * swell(1.0, 0.25, 1.0, 1.4), 2.0, 0.6)
        put(out, whistle(glide(p["nozzle"], p["nozzle"] * 1.06, 0.6), rng, 0.6) * swell(0.6, 0.4), 2.05, 0.3)
        return room(out, 0.9, 0.2), sec
    if cue == "attack":
        sec = 0.66
        out = buf(sec)
        put(out, board(), 0.0, 0.8)
        blast = unit(tv_bandpass(gauss(0.4, rng), c * 1.5, c * 4, 1.3)) * swell(0.4, 0.03, 1.0, 1.6)
        put(out, blast, 0.02, 0.7)
        put(out, flare(0.5), 0.06, 0.8)
        put(out, thud(rng, 0.25, 150, 60, 0.05, 0.4), 0.0, 0.5)
        return room(out, 0.6, 0.16), sec
    if cue == "block":
        sec = 0.56
        out = buf(sec)
        put(out, breath(rng, 0.5, c * 0.6, c * 1.1, 1.2, 0.7, 0.8, p["creak"]), 0.0, 0.8)
        put(out, board(), 0.44, 0.6)
        return room(out, 0.55, 0.15), sec
    if cue == "cast":    # Stoke: a long pump into the coal box
        sec = 1.1
        out = buf(sec)
        put(out, breath(rng, 0.55, c * 0.7, c * 1.25, 1.2, 0.6, 0.6, p["creak"]), 0.0, 0.6)
        put(out, board(0.7), 0.52, 1.0)
        put(out, unit(tv_bandpass(gauss(0.5, rng), c * 1.3, c * 0.8, 1.2)) * swell(0.5, 0.08), 0.55, 0.5)
        put(out, fire(0.55, rng, 1500 * bright, 9, 0.4, 0.8) * swell(0.55, 0.15, 1.0, 1.2), 0.55, 0.7)
        put(out, crackle(0.55, rng, 180 * bright, 2000, 11000, swell(0.55, 0.15)), 0.55, 0.35)
        return room(out, 0.6, 0.16), sec
    if cue == "hurt":
        sec = 0.42
        out = buf(sec)
        put(out, board(), 0.0, 0.7)
        w = whistle(glide(p["nozzle"] * 1.4, p["nozzle"] * 0.9, 0.3), rng, 0.7) * swell(0.3, 0.03, 1.0, 1.5)
        put(out, w, 0.01, 0.55)
        put(out, unit(band(gauss(0.3, rng), c, c * 3)) * expdec(0.3, 0.07, 0.003), 0.0, 0.45)
        return room(out, 0.5, 0.14), sec
    if cue == "death":   # deflates with a long wheeze, coals spill
        sec = 2.0
        out = buf(sec)
        put(out, whistle(glide(p["nozzle"] * 1.3, p["nozzle"] * 0.35, 1.5, 0.8), rng, 0.65) * swell(1.5, 0.05, 1.0, 1.0), 0.0, 0.55)
        put(out, breath(rng, 1.5, c * 1.3, c * 0.4, 1.1, 0.08, 0.7, p["creak"] * 0.8), 0.0, 0.65)
        put(out, board(), 1.1, 0.7)
        put(out, board(0.6), 1.22, 0.7)
        put(out, thud(rng, 0.6, 100, 38, 0.14, 0.5), 1.15, 0.8)
        put(out, grains(0.7, rng, 26, "cinder" if not p["ash"] else "ash", expdec(0.7, 0.2), (1500, 5000)), 1.17, 0.55)
        put(out, fire_out(rng, 0.8, 1000 * bright), 1.15, 0.4)
        return room(out, 0.8, 0.18), sec
    raise ValueError(cue)


BELLOWS = {
    "Ember Bellows": dict(centre=620, bright=1.2, ash=False, board=300, creak=470, nozzle=midi(76)),
    "Ash Bellows": dict(centre=460, bright=0.75, ash=True, board=260, creak=380, nozzle=midi(77)),
}


def slagwright(cue, rng):
    E1, E2 = midi(28), midi(40)
    if cue == "intro":
        sec = 3.3
        out = buf(sec)
        put(out, pour(1.4, rng, 1.0) * swell(1.4, 0.5, 1.0, 1.3), 0.0, 0.75)
        for i, at in enumerate([1.15, 1.6, 2.05]):            # three mantle layers lock
            put(out, metal(150 - 10 * i, rng, 0.5, 0.3, PLATE, 0.5, 0.5), at, 0.75)
            put(out, thud(rng, 0.45, 100, 40, 0.1, 0.5, (200, 1600)), at, 0.8)
        put(out, crackle(2.2, rng, 70, 3000, 12000, swell(2.2, 0.8)), 1.0, 0.35)
        put(out, grains(2.0, rng, 18, "glass", swell(2.0, 0.6), (3000, 7000)), 1.2, 0.3)
        put(out, voice(rng, 1.6, E2 * 0.75, E1 * 1.05, "o", 0.65, 0.05, 0.9, 0.4) * swell(1.6, 0.5, 1.5, 1.3), 1.55, 0.7)
        put(out, metal(E2 * 1.5, rng, 1.0, 0.8, BAR, 0.6, 0.6, damp=0.5), 2.45, 0.55)
        return room(out, 1.0, 0.22, 3800), sec
    if cue == "attack":
        sec = 0.82
        out = buf(sec)
        put(out, whoosh(rng, 0.28, 150, 800, 1.5), 0.0, 0.55)
        put(out, metal(130, rng, 0.55, 0.45, BAR, 0.6, 0.7, damp=0.7), 0.25, 1.0)
        put(out, thud(rng, 0.4, 110, 40, 0.1, 0.6), 0.25, 0.8)
        put(out, crackle(0.25, rng, 400, 2500, 12000, expdec(0.25, 0.05)), 0.25, 0.5)
        put(out, grains(0.4, rng, 14, "glass", expdec(0.4, 0.1), (2500, 6500)), 0.26, 0.35)
        put(out, sizzle(0.4, rng, 0.5) * expdec(0.4, 0.12, 0.01), 0.27, 0.3)
        return room(out, 0.8, 0.18), sec
    if cue == "cast":    # Pour Mantle / Slag Cast: molten slag poured, a plate sets
        sec = 1.12
        out = buf(sec)
        put(out, pour(0.85, rng, 1.2) * swell(0.85, 0.25, 1.0, 1.4), 0.0, 0.8)
        put(out, metal(148, rng, 0.4, 0.3, PLATE, 0.5, 0.5), 0.72, 0.6)
        put(out, thud(rng, 0.35, 100, 42, 0.08, 0.5), 0.72, 0.6)
        put(out, crackle(0.4, rng, 120, 3000, 12000), 0.74, 0.3)
        return room(out, 0.8, 0.18), sec
    if cue == "hurt":    # a mantle plate cracks and sheds
        sec = 0.52
        out = buf(sec)
        put(out, crackle(0.15, rng, 700, 2000, 14000, expdec(0.15, 0.04)), 0.0, 0.7)
        put(out, glass(1900, rng, 0.2, 0.04, 0.5), 0.0, 0.4)
        put(out, thud(rng, 0.3, 140, 60, 0.06, 0.5), 0.0, 0.6)
        put(out, bounce(rng, 0.4, 0.0, 0.09, 0.6, 3, lambda: metal(rng.uniform(600, 900), rng, 0.12, 0.05, PLATE, 0.5, 0.5)), 0.12, 0.4)
        put(out, sizzle(0.4, rng, 0.4) * expdec(0.4, 0.12, 0.01), 0.02, 0.3)
        return room(out, 0.7, 0.18), sec
    if cue == "block":
        sec = 0.56
        out = buf(sec)
        for i, at in enumerate([0.0, 0.12]):
            put(out, metal(152 + 12 * i, rng, 0.4, 0.25, PLATE, 0.5, 0.5), at, 0.8)
            put(out, thud(rng, 0.35, 110, 45, 0.07, 0.6, (300, 2500)), at, 0.8)
        put(out, crackle(0.5, rng, 60, 3000, 12000, np.linspace(1, 0.2, ns(0.5))), 0.12, 0.25)
        return room(out, 0.7, 0.18), sec
    if cue == "death":
        sec = 2.4
        out = buf(sec)
        put(out, voice(rng, 1.0, E2 * 0.8, E1 * 0.9, "o", 0.65, 0.05, 1.0, 0.4) * swell(1.0, 0.05, 1.0, 1.1), 0.0, 0.55)
        for i in range(7):
            at = 0.15 + 0.12 * i + rng.uniform(0, 0.05)
            put(out, metal(rng.uniform(130, 240), rng, 0.4, 0.2, PLATE, 0.5, 0.5), at, 0.6)
            put(out, thud(rng, 0.3, 120, 50, 0.06, 0.5), at, 0.4)
        put(out, sizzle(1.6, rng, 0.5) * swell(1.6, 0.3, 1.0, 1.4), 0.4, 0.45)
        put(out, bubbles(1.2, rng, 14, (60, 160), 1.7, (0.04, 0.1), np.linspace(1, 0.1, ns(1.2))), 0.5, 0.35)
        put(out, thud(rng, 1.0, 75, 28, 0.28, 0.6), 1.2, 1.0)
        put(out, grains(0.8, rng, 20, "glass", expdec(0.8, 0.2), (2500, 7000)), 1.22, 0.35)
        return room(out, 1.0, 0.22), sec
    raise ValueError(cue)


# ---------------------------------------------------------------------------
# bosses
# ---------------------------------------------------------------------------
BOSS_ROOM = dict(seconds=1.7, mix=0.27, damping=3400, seed=23)


def bronze_toll(f0, rng, sec, decay=1.0):
    return unit(bell(f0, sec, decay, 0.8, int(rng.integers(0, 1 << 30))))


def furnace_cantor(cue, rng):
    E1, E2, F2, B2 = midi(28), midi(40), midi(41), midi(47)
    if cue == "intro":
        sec = 3.9
        out = buf(sec)
        put(out, creak(0.6, rng, 28, 16, 210, 0.012) * swell(0.6, 0.35), 0.0, 0.6)   # furnace door
        put(out, roar_burst(rng, 1.0, 300, 3500, 500, 0.12), 0.55, 1.0)
        put(out, thud(rng, 0.8, 70, 28, 0.25, 0.4), 0.55, 0.8)
        ch = chant(rng, 3.1, [E2, E1 * 2 * 1.002, F2 * 2, B2], ("u", "a", "o"), 0.72)
        put(out, ch * swell(3.1, 1.6, 1.6, 1.1), 0.8, 0.85)
        put(out, voice(rng, 3.0, E1, E1, "o", 0.6, 0.01, 0.4, 0.2) * swell(3.0, 1.6, 1.6, 1.1), 0.85, 0.45)
        put(out, bronze_toll(E2 * 2, rng, 2.4, 1.2), 0.75, 0.55)
        put(out, bronze_toll(E2 * 2, rng, 1.6, 1.0), 2.25, 0.45)
        put(out, fire(3.2, rng, 1000, 5, 0.45, 1.0) * swell(3.2, 1.5, 1.2, 1.0), 0.6, 0.5)
        return room(out, **BOSS_ROOM), sec
    if cue == "attack":  # belches a fireball
        sec = 1.0
        out = buf(sec)
        put(out, breath(rng, 0.22, 300, 900, 1.3, 0.85), 0.0, 0.5)
        put(out, roar_burst(rng, 0.78, 400, 5000, 500, 0.08), 0.2, 1.0)
        put(out, thud(rng, 0.6, 90, 32, 0.15, 0.4), 0.2, 0.8)
        put(out, metal(F2 * 4, rng, 0.7, 0.6, BOWL, 0.7, 0.5, damp=0.6), 0.22, 0.45)
        put(out, cinder_spray(rng, 0.6, 260), 0.24, 0.4)
        return room(sat(out, 1.3), **BOSS_ROOM), sec
    if cue == "cast":    # Sear: the cantor sings its heat outward
        sec = 1.2
        out = buf(sec)
        sw = swell(1.15, 0.45, 1.4, 1.2)
        put(out, chant(rng, 1.15, [E2, F2 * 2, B2], ("o", "a"), 0.72) * sw, 0.02, 0.85)
        put(out, fire(1.15, rng, 1500, 7, 0.45, 0.8) * sw, 0.02, 0.55)
        put(out, unit(hiss(1.15, rng, 3500)) * sw, 0.02, 0.3)
        put(out, whistle(glide(midi(88), midi(89), 1.15), rng, 0.7) * sw, 0.02, 0.1)
        return room(out, **BOSS_ROOM), sec
    if cue == "block":   # slams its furnace doors
        sec = 0.7
        out = buf(sec)
        for i, at in enumerate([0.0, 0.11]):
            put(out, thud(rng, 0.5, 90, 34, 0.12, 0.5, (200, 1600)), at, 0.9)
            put(out, metal(170 - 15 * i, rng, 0.55, 0.4, PLATE, 0.4, 0.5), at, 0.75)
        put(out, metal(F2 * 4, rng, 0.6, 0.6, BOWL, 0.6, 0.2, damp=0.5), 0.12, 0.35)
        put(out, unit(lowpass(gauss(0.3, rng), 700)) * np.linspace(1, 0, ns(0.3)) ** 2, 0.0, 0.4)
        return room(out, **BOSS_ROOM), sec
    if cue == "hurt":
        sec = 0.6
        out = buf(sec)
        put(out, metal(F2 * 4, rng, 0.55, 0.4, BOWL, 0.8, 0.8, damp=0.6), 0.0, 0.9)
        put(out, voice(rng, 0.45, E2 * 1.5, E2, "a", 0.72, 0.06, 0.9, 0.4) * swell(0.45, 0.03, 1.0, 1.3), 0.02, 0.7)
        put(out, roar_burst(rng, 0.45, 300, 2000, 300, 0.04) * (0.5 + 0.5 * (smooth(0.45, 25, rng) > 0.5)), 0.0, 0.5)
        return room(out, **BOSS_ROOM), sec
    if cue == "death":
        sec = 2.5
        out = buf(sec)
        f = glide(E2 * 1.5, E1, 1.6, 0.9)
        dying = voice(rng, 1.6, E2 * 1.5, E1, "a", 0.72, 0.05, 0.7, 0.3, "u", 64)
        put(out, unit(dying + 0.6 * formant(saw_v(f * 1.335), "o", 0.72)) * swell(1.6, 0.1, 1.0, 1.0), 0.0, 0.7)
        for i, at in enumerate([0.55, 0.85, 1.15]):
            put(out, thud(rng, 0.9, 80 - 10 * i, 26, 0.25, 0.6), at, 0.9 - 0.15 * i)
            put(out, grains(0.7, rng, 20, "brick", expdec(0.7, 0.18), (400, 2000)), at, 0.45)
        put(out, roar_burst(rng, 1.8, 400, 2500, 150, 0.4), 0.3, 0.7)
        put(out, bronze_toll(E2 * 2, rng, 1.4, 0.9), 1.05, 0.5)
        put(out, fire_out(rng, 2.0, 1000), 0.45, 0.4)
        return room(sat(out, 1.2), **BOSS_ROOM), sec
    raise ValueError(cue)


def kiln_matron(cue, rng):
    E2 = midi(40)
    fan = [midi(n) for n in (76, 77, 79, 81, 83, 84, 86, 88, 89)]   # E5 up through F6, phrygian
    if cue == "intro":
        sec = 3.8
        out = buf(sec)
        for i, f in enumerate(fan):                   # the porcelain fan unfolds plate by plate
            at = 0.05 + 0.075 * i
            put(out, ceramic(f, rng, 0.8, 0.3), at, 0.5)
            put(out, unit(contact(0.03, rng, 2000, 8000, 0.003)), at - 0.005, 0.25)
        put(out, breath(rng, 0.9, 250, 900, 1.2, 0.8, 0.4, 300), 0.75, 0.6)
        put(out, fire(2.3, rng, 1100, 4, 0.55, 1.0) * swell(2.3, 0.6, 1.0, 1.4), 1.5, 0.8)
        put(out, roar_burst(rng, 1.0, 300, 3000, 400, 0.15), 1.5, 0.6)
        put(out, chant(rng, 2.2, [E2, E2 * 1.5], ("o", "u"), 0.8, vib=0.012) * swell(2.2, 1.0, 1.5, 1.1), 1.55, 0.55)
        put(out, grains(1.6, rng, 22, "metal", swell(1.6, 0.6), (900, 2600)), 1.6, 0.25)   # ribs rattle
        put(out, crackle(2.0, rng, 50, 4000, 14000, swell(2.0, 1.0)), 1.7, 0.35)           # glaze crazes
        put(out, glass(fan[-1], rng, 1.2, 0.6, 0.0), 2.6, 0.25)
        return room(out, **BOSS_ROOM), sec
    if cue == "attack":
        sec = 1.0
        out = buf(sec)
        put(out, whoosh(rng, 0.36, 130, 700, 1.4), 0.0, 0.6)
        put(out, thud(rng, 0.65, 90, 30, 0.18, 0.7), 0.32, 1.0)
        put(out, metal(152, rng, 0.65, 0.55, BAR, 0.6, 0.6, damp=0.6), 0.32, 0.6)
        put(out, grains(0.55, rng, 18, "ceramic", expdec(0.55, 0.15), (1800, 5000)), 0.33, 0.4)
        return room(sat(out, 1.3), **BOSS_ROOM), sec
    if cue == "cast":    # Refire: the kiln roars up and the glaze re-sets
        sec = 1.2
        out = buf(sec)
        sw = swell(1.15, 0.6, 1.6, 1.2)
        put(out, fire(1.15, rng, 1600, 6, 0.5, 1.0) * sw, 0.02, 0.9)
        put(out, crackle(1.15, rng, 90, 4000, 14000, sw), 0.02, 0.45)
        put(out, grains(1.15, rng, 14, "ceramic", sw, (3500, 7000)), 0.02, 0.3)
        put(out, chant(rng, 1.15, [E2], ("u", "o"), 0.8, vib=0.012) * sw, 0.02, 0.3)
        return room(out, **BOSS_ROOM), sec
    if cue == "block":   # glaze tiles click into place
        sec = 0.66
        out = buf(sec)
        for i, f in enumerate([fan[0], fan[2], fan[4]]):
            put(out, ceramic(f * 0.5, rng, 0.3, 0.06), 0.02 + 0.08 * i, 0.6)
            put(out, unit(contact(0.04, rng, 800, 5000, 0.006)), 0.02 + 0.08 * i, 0.3)
        put(out, thud(rng, 0.4, 100, 40, 0.09, 0.4), 0.18, 0.8)
        put(out, metal(170, rng, 0.4, 0.3, PLATE, 0.4, 0.3), 0.18, 0.4)
        return room(out, **BOSS_ROOM), sec
    if cue == "hurt":    # a glaze layer cracks away
        sec = 0.56
        out = buf(sec)
        put(out, crackle(0.25, rng, 900, 2500, 15000, expdec(0.25, 0.05)), 0.0, 0.7)
        put(out, ceramic(fan[3] * 0.5, rng, 0.3, 0.05), 0.0, 0.7)
        put(out, grains(0.45, rng, 14, "ceramic", expdec(0.45, 0.1), (2000, 6500)), 0.01, 0.45)
        put(out, voice(rng, 0.45, E2 * 1.2, E2, "o", 0.8, 0.04, 0.6, 0.3) * swell(0.45, 0.04, 1.0, 1.3), 0.03, 0.45)
        return room(out, **BOSS_ROOM), sec
    if cue == "death":
        sec = 2.5
        out = buf(sec)
        put(out, crackle(0.3, rng, 600, 2500, 15000, expdec(0.3, 0.08)), 0.0, 0.7)
        env = expdec(1.6, 0.5)
        put(out, grains(1.6, rng, 60, "ceramic", env, (1200, 7000)), 0.0, 0.7)
        for i, f in enumerate(reversed(fan)):
            put(out, ceramic(f, rng, 0.5, 0.2), 0.05 + 0.07 * i, 0.3)
        put(out, breath(rng, 1.8, 900, 180, 1.1, 0.12), 0.25, 0.7)
        put(out, unit(fire(1.8, rng, 900, 5, 0.5, 1.0, 0.2)) * np.linspace(1, 0, ns(1.8)) ** 1.3, 0.3, 0.45)
        put(out, bounce(rng, 1.2, 0.0, 0.15, 0.62, 6, lambda: metal(rng.uniform(150, 260), rng, 0.35, 0.2, BAR, 0.6, 0.5)), 0.7, 0.5)
        put(out, thud(rng, 1.0, 75, 26, 0.3, 0.6), 1.05, 1.0)
        return room(out, **BOSS_ROOM), sec
    raise ValueError(cue)


def ratchet(rng, sec, rate0, rate1, f=1500):
    out = buf(sec)
    at, k = 0.0, 0
    while at < sec - 0.02:
        prog = at / sec
        rate = rate0 * (rate1 / rate0) ** prog
        put(out, metal(f * rng.uniform(0.96, 1.04), rng, 0.06, 0.015, PLATE, 0.8, 0.8, damp=1.5), at, 0.6 + 0.4 * (k % 2))
        at += 1.0 / rate
        k += 1
    return out


def dross_saint(cue, rng):
    E1, B1, E2 = midi(28), midi(35), midi(40)
    if cue == "intro":
        sec = 3.9
        out = buf(sec)
        put(out, ratchet(rng, 1.3, 5, 18, 1400), 0.0, 0.45)
        put(out, grind(1.4, rng, 220, 20, 0.6) * swell(1.4, 1.3, 1.6, 0.5), 0.1, 0.5)
        put(out, unit(steam_jet(rng, 0.6, 1500, 4500, 1.3)) * swell(0.6, 0.5, 1.4, 0.4), 1.0, 0.4)
        put(out, thud(rng, 1.4, 70, 24, 0.4, 0.5, (100, 1200)), 1.55, 1.0)            # the press lands
        put(out, metal(92, rng, 1.6, 1.0, PLATE, 0.4, 0.8, damp=0.5), 1.55, 0.6)
        put(out, grains(1.0, rng, 34, "glass", expdec(1.0, 0.25), (1500, 5500)), 1.57, 0.35)
        put(out, pour(1.6, rng, 1.0, (50, 160)) * swell(1.6, 0.4, 1.0, 1.4), 1.75, 0.5)
        put(out, chant(rng, 2.3, [E1 * 2, B1 * 2, E2 * 2 * 1.06], ("u", "o"), 0.7, 0.004) * swell(2.3, 1.2, 1.8, 1.0), 1.6, 0.6)
        put(out, bronze_toll(E2, rng, 2.0, 1.3), 1.6, 0.4)
        return room(sat(out, 1.2), **BOSS_ROOM), sec
    if cue == "attack":  # the press slams down
        sec = 1.0
        out = buf(sec)
        put(out, unit(steam_jet(rng, 0.28, 1200, 3500)) * swell(0.28, 0.24, 1.5, 0.5), 0.0, 0.45)
        put(out, grind(0.25, rng, 260, 40, 0.4) * swell(0.25, 0.22), 0.04, 0.3)
        put(out, thud(rng, 0.7, 80, 26, 0.2, 0.6, (100, 1500)), 0.28, 1.0)
        put(out, metal(95, rng, 0.7, 0.5, PLATE, 0.5, 0.9, damp=0.6), 0.28, 0.7)
        put(out, grains(0.5, rng, 24, "glass", expdec(0.5, 0.12), (1500, 5000)), 0.29, 0.4)
        put(out, sizzle(0.5, rng, 0.5) * expdec(0.5, 0.2, 0.02), 0.32, 0.3)
        return room(sat(out, 1.4), **BOSS_ROOM), sec
    if cue == "cast":    # Spill: the scoop tips dross onto your draw pile
        sec = 1.1
        out = buf(sec)
        put(out, creak(0.35, rng, 35, 20, 260, 0.008) * swell(0.35, 0.2), 0.0, 0.6)
        put(out, pour(0.6, rng, 1.4, (50, 150)) * swell(0.6, 0.15, 1.0, 1.4), 0.28, 0.7)
        put(out, grains(0.6, rng, 26, "brick", expdec(0.6, 0.2), (500, 2500)), 0.45, 0.5)
        put(out, grains(0.6, rng, 14, "glass", expdec(0.6, 0.2), (2000, 5000)), 0.47, 0.35)
        put(out, metal(260, rng, 0.5, 0.35, BOWL, 0.6, 0.4), 0.3, 0.45)
        return room(out, **BOSS_ROOM), sec
    if cue == "block":   # the mold descends and clamps
        sec = 0.7
        out = buf(sec)
        put(out, grind(0.3, rng, 300, 45, 0.3) * swell(0.3, 0.25), 0.0, 0.5)
        for i, at in enumerate([0.27, 0.4]):
            put(out, thud(rng, 0.3, 110, 45, 0.07, 0.5), at, 0.8)
            put(out, metal(200 + 30 * i, rng, 0.3, 0.2, PLATE, 0.6, 0.6), at, 0.6)
        put(out, unit(hiss(0.3, rng, 2500)) * swell(0.3, 0.03, 1.0, 2.0), 0.42, 0.3)
        return room(out, **BOSS_ROOM), sec
    if cue == "hurt":
        sec = 0.6
        out = buf(sec)
        put(out, metal(118, rng, 0.55, 0.45, BOWL, 0.6, 0.8, damp=0.6), 0.0, 0.9)
        put(out, ratchet(rng, 0.3, 30, 24, 1700), 0.04, 0.3)
        put(out, sizzle(0.5, rng, 0.5) * expdec(0.5, 0.15, 0.01), 0.02, 0.4)
        put(out, voice(rng, 0.4, B1 * 2, E2, "u", 0.7, 0.03, 0.6, 0.3) * swell(0.4, 0.04, 1.0, 1.3), 0.03, 0.4)
        return room(out, **BOSS_ROOM), sec
    if cue == "death":
        sec = 2.5
        out = buf(sec)
        put(out, ratchet(rng, 0.9, 22, 4, 1500), 0.0, 0.45)
        put(out, grind(1.0, rng, 200, 16, 0.6) * swell(1.0, 0.3, 1.0, 1.2), 0.0, 0.5)
        put(out, creak(1.0, rng, 18, 8, 160, 0.015) * swell(1.0, 0.5), 0.3, 0.5)
        put(out, pour(1.3, rng, 1.6, (40, 140)) * swell(1.3, 0.3, 1.0, 1.2), 0.7, 0.6)
        put(out, roar_burst(rng, 1.3, 250, 1600, 150, 0.35), 0.75, 0.5)
        put(out, thud(rng, 1.2, 70, 24, 0.35, 0.6), 1.25, 1.0)
        put(out, metal(92, rng, 1.2, 0.9, PLATE, 0.4, 0.6, damp=0.5), 1.25, 0.5)
        put(out, grains(1.0, rng, 30, "brick", expdec(1.0, 0.25), (400, 2200)), 1.27, 0.4)
        put(out, unit(hiss(1.2, rng, 3000)) * expdec(1.2, 0.45, 0.02), 1.3, 0.3)
        return room(sat(out, 1.2), **BOSS_ROOM), sec
    raise ValueError(cue)


# ---------------------------------------------------------------------------
# roster
# ---------------------------------------------------------------------------
def _fam(fn, params):
    return lambda cue, rng: fn(params, cue, rng)


def _worker(name):
    params = WORKERS[name]

    def build(cue, rng):
        if name == "Ash Mendicant" and cue == "block":
            return worker_block_mendicant(rng)
        return worker(params, cue, rng)
    return build


# (display name, tier, encounter, builder)
ROSTER = [
    ("Cinder Porter", "normal", "kiln_sentries", _worker("Cinder Porter")),
    ("Kiln Warden", "normal", "kiln_sentries", _worker("Kiln Warden")),
    ("Vent Canticle", "normal", "kiln_choir", _worker("Vent Canticle")),
    ("Ash Mendicant", "normal", "kiln_choir", _worker("Ash Mendicant")),
    ("Ember Husk", "normal", "ember_husks", _fam(husk, HUSKS["Ember Husk"])),
    ("Cinder Husk", "normal", "ember_husks", _fam(husk, HUSKS["Cinder Husk"])),
    ("Kiln Tender", "normal", "ember_husks", kiln_tender),
    ("Ash Hound", "normal", "slag_hounds", _fam(hound, HOUNDS["Ash Hound"])),
    ("Cinder Hound", "normal", "slag_hounds", _fam(hound, HOUNDS["Cinder Hound"])),
    ("Clinker Hound", "normal", "slag_hounds", _fam(hound, HOUNDS["Clinker Hound"])),
    ("Kiln Sapper", "normal", "kiln_sappers", kiln_sapper),
    ("Slag Bomb", "normal", "kiln_sappers", slag_bomb),
    ("Slag Driver", "normal", "casting_crew", slag_driver),
    ("Draft Skimmer", "normal", "casting_crew", draft_skimmer),
    ("Crucible Deacon", "elite", "kiln_elite", crucible_deacon),
    ("Kiln Colossus", "elite", "kiln_colossus", kiln_colossus),
    ("Reflux Smelter", "elite", "reflux_smelter", reflux_smelter),
    ("Ember Bellows", "elite", "bellows_twins", _fam(bellows, BELLOWS["Ember Bellows"])),
    ("Ash Bellows", "elite", "bellows_twins", _fam(bellows, BELLOWS["Ash Bellows"])),
    ("The Slagwright", "elite", "slagwright", slagwright),
    ("Furnace Cantor", "boss", "furnace_cantor", furnace_cantor),
    ("The Kiln Matron", "boss", "kiln_matron", kiln_matron),
    ("The Dross Saint", "boss", "dross_saint", dross_saint),
]

CUES = ["attack", "hurt", "death", "block", "cast"]
LIMITS = {"attack": (0.4, 1.0), "hurt": (0.25, 0.6), "death": (0.8, 2.5), "block": (0.3, 0.7),
          "cast": (0.5, 1.2), "intro": (1.5, 4.0)}


def slug(name):
    import re
    return re.sub(r"[^a-z0-9]+", "_", name.lower()).strip("_")


def render(name, tier, builder, cue):
    rng = np.random.default_rng(zlib.crc32(f"{name}/{cue}".encode()))
    sig, sec = builder(cue, rng)
    lo, hi = LIMITS[cue]
    assert lo <= sec <= hi, (name, cue, sec)
    low_cut = {"normal": 50, "elite": 38, "boss": 28}[tier]
    return master(sig, cue, sec, tail_fade=0.12 if cue in ("death", "intro") else 0.05, low_cut=low_cut)


def decode(path):
    """Read an .ogg back through ffmpeg as float samples (what the game will actually play)."""
    import subprocess
    raw = subprocess.run(["ffmpeg", "-loglevel", "error", "-i", path, "-f", "f32le", "-ac", "1", "-ar", str(R), "-"],
                         check=True, capture_output=True).stdout
    return np.frombuffer(raw, dtype="<f4").astype(float)


def check(outdir):
    """Decode every written file and print length, peak, RMS, DC and edge-click checks."""
    import subprocess
    problems = []
    print(f"{'slug':18s} {'cue':7s} {'len':>5s} {'peak':>6s} {'rms':>6s} {'dc':>7s} {'head':>6s} {'tail':>6s} {'jump':>6s}")
    for name, tier, _enc, _b in ROSTER:
        s = slug(name)
        cues = CUES + (["intro"] if tier in ("elite", "boss") else [])
        for cue in cues:
            path = os.path.join(outdir, "enemies", s, cue + ".ogg")
            x = decode(path)
            info = subprocess.run(["ffprobe", "-v", "error", "-show_entries",
                                   "stream=channels,sample_rate,duration_ts", "-of", "default=nw=1", path],
                                  check=True, capture_output=True, text=True).stdout
            meta = dict(line.split("=") for line in info.split())
            x = x[:int(meta["duration_ts"])]   # the decoder may pad the last packet past the stream's end
            sec = len(x) / R
            peak = 20 * np.log10(np.max(np.abs(x)) + 1e-12)
            rms = rms_db(x)
            dc = float(np.mean(x))
            head = float(np.max(np.abs(x[:8])))                 # must start from silence
            tail = float(np.max(np.abs(x[-64:])))               # must end in silence
            jump = float(np.max(np.abs(np.diff(x[-512:]))))     # no step in the fade-out
            clipped = int(np.sum(np.abs(x) >= 0.999))
            loud = np.convolve(np.abs(x) > 10 ** (-40 / 20), np.ones(ns(0.05)), mode="valid")
            print(f"{s:18s} {cue:7s} {sec:5.2f} {peak:6.2f} {rms:6.1f} {dc:7.4f} {head:6.3f} {tail:6.4f} {jump:6.4f}")
            lo, hi = LIMITS[cue]
            if meta["channels"] != "1" or meta["sample_rate"] != str(R):
                problems.append(f"{s}/{cue}: format {meta}")
            if not lo <= sec <= hi + 0.01:
                problems.append(f"{s}/{cue}: length {sec:.2f}")
            if not -3.0 <= peak <= -0.5:
                problems.append(f"{s}/{cue}: peak {peak:.2f}")
            if abs(dc) > 0.002:
                problems.append(f"{s}/{cue}: dc {dc:.4f}")
            if head > 0.03 or tail > 0.01 or jump > 0.02:
                problems.append(f"{s}/{cue}: edge click head {head:.3f} tail {tail:.4f} jump {jump:.4f}")
            if clipped:
                problems.append(f"{s}/{cue}: {clipped} clipped samples")
            if loud.max() < ns(0.05) * 0.5:
                problems.append(f"{s}/{cue}: mostly silent")
    print("\n".join(problems) if problems else "all files pass: mono 44.1 kHz, lengths, peaks, DC, edges, clipping")
    return not problems


def main():
    outdir = sys.argv[1] if len(sys.argv) > 1 else "godot/assets/audio"
    if "--check" in sys.argv:
        sys.exit(0 if check(outdir) else 1)
    only = sys.argv[2:]   # optional slugs to render
    for name, tier, _enc, builder in ROSTER:
        s = slug(name)
        if only and s not in only:
            continue
        cues = CUES + (["intro"] if tier in ("elite", "boss") else [])
        for cue in cues:
            sig = render(name, tier, builder, cue)
            write_ogg(os.path.join(outdir, "enemies", s, cue + ".ogg"), sig, quality=6)
            print(f"{s:18s} {cue:7s} {len(sig) / R:5.2f}s  rms {rms_db(sig):6.1f}")


if __name__ == "__main__":
    main()
