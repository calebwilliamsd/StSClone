"""Synthesize sound sets for the Mute Belfry's enemies (act 3) and the Underworks trial boss.

Usage (from the repo root):
    /home/claude/bpyenv/bin/python art/audio/enemies_act3.py godot/assets/audio/enemies

Writes <outdir>/<slug>/<cue>.ogg (mono, 44.1 kHz, Vorbis q6) for every enemy that can
appear in the Mute Belfry and in no earlier act, plus The Still Engine, which belongs to
no act. Cues: attack, hurt, death, block, cast, and intro for elites and bosses.

Everything is generated here from physical-model style building blocks: muted and cracked
bell partials with doublet beating and a crack buzz, modal strikes for iron, bronze, wood,
stone and glass, Karplus-Strong and modal harp strings, stick-slip wooden creaks through
slowly swept band-passes, formant-filtered noise whispers, additive formant choirs,
clockwork ticks and ratchets, chain clinks, cloth swishes, candle flames and dust.
The Belfry is B minor with locrian touches (C and F against B), in a huge stone room.
Fixed seeds make every run identical.
"""
import os
import re
import sys
import zlib

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import audiolib as al  # noqa: E402
from audiolib import RATE, t  # noqa: E402

TAU = 2 * np.pi


# ---------------------------------------------------------------------------
# basics
# ---------------------------------------------------------------------------
def N(seconds):
    return int(RATE * seconds)


def R(seed):
    return np.random.default_rng(seed)


def fit(sig, seconds):
    n = N(seconds)
    if len(sig) >= n:
        return sig[:n].copy()
    return np.pad(sig, (0, n - len(sig)))


def tail_fade(sig, seconds=0.006):
    """Ease the last few milliseconds to zero, so a truncated ring never ends in a step."""
    n = min(len(sig), N(seconds))
    sig = np.array(sig, dtype=float)
    if n:
        sig[-n:] *= np.cos(np.linspace(0, np.pi / 2, n)) ** 2
    return sig


def place(seconds, *items):
    """items: (start, signal[, gain]) mixed into a silent buffer of the given length.

    Each item is eased out at its own end and at the buffer's end, so nothing steps to silence.
    """
    out = np.zeros(N(seconds))
    for item in items:
        start, sig = item[0], item[1]
        gain = item[2] if len(item) > 2 else 1.0
        room = len(out) - int(start * RATE)
        if room <= 0:
            continue
        al.mix_at(out, tail_fade(np.asarray(sig)[:room]), start, gain)
    return out


def shape(seconds, points):
    """Piecewise-linear envelope from (time, value) pairs."""
    x = t(seconds)
    times = [p[0] for p in points]
    values = [p[1] for p in points]
    return np.interp(x, times, values)


def env(seconds, tau, attack=0.002):
    return al.decay(seconds, tau, attack)


def drift(seconds, rate, seed, depth=1.0):
    """Smooth random wander in [-depth, depth], about `rate` changes a second."""
    count = max(2, int(seconds * rate) + 3)
    pts = R(seed).uniform(-1, 1, count)
    x = np.linspace(0, count - 1, N(seconds))
    out = np.interp(x, np.arange(count), pts)
    k = max(1, int(RATE / rate / 3))
    out = np.convolve(out, np.ones(k) / k, mode="same")
    return out * depth


def unit(sig):
    return sig / (np.max(np.abs(sig)) + 1e-12)


def glide(f0, f1, seconds, tau=None):
    """Exponential pitch glide from f0 toward f1 (time constant tau, else linear in log)."""
    x = t(seconds)
    if tau is None:
        return f0 * (f1 / f0) ** (x / seconds)
    return f1 + (f0 - f1) * np.exp(-x / tau)


def osc(freq, seconds, phase=0.0):
    f = np.broadcast_to(np.asarray(freq, dtype=float), (N(seconds),))
    return np.sin(TAU * np.cumsum(f) / RATE + phase)


# ---------------------------------------------------------------------------
# filters and space
# ---------------------------------------------------------------------------
def sweep_bp(sig, f0, f1, q=3.0, block=2048):
    """Band-pass whose centre moves exponentially from f0 to f1 (overlap-add, Hann blocks)."""
    hop = block // 2
    win = np.hanning(block + 1)[:-1]
    padded = np.pad(sig, (block, block))
    out = np.zeros(len(padded))
    steps = (len(padded) - block) // hop + 1
    for i in range(steps):
        frac = min(1.0, max(0.0, (i * hop - block) / max(1, len(sig))))
        centre = f0 * (f1 / f0) ** frac
        seg = padded[i * hop:i * hop + block] * win
        out[i * hop:i * hop + block] += al.bandpass(seg, centre, q)
    return out[block:block + len(sig)]


def sweep_lp(sig, f0, f1):
    return al.sweep_filter(np.pad(sig, (0, 1024)), f0, f1)[:len(sig)]


def resonate(sig, freqs, amps, taus, seconds=0.25):
    """Causal modal filter bank: convolve with a sum of damped sines."""
    x = t(seconds)
    ir = np.zeros_like(x)
    for f, a, tau in zip(freqs, amps, taus):
        if f < RATE / 2.2:
            ir += a * np.sin(TAU * f * x) * np.exp(-x / tau)
    return al.convolve(sig, ir)[:len(sig)]


_IR = {}


def space(sig, mix=0.2, seconds=2.4, damping=2600, seed=31, predelay=0.012):
    """Mono convolution reverb; the output keeps the input length (pad first for tails)."""
    key = (seconds, damping, seed)
    if key not in _IR:
        _IR[key] = al.reverb_ir(seconds, damping, seed, stereo=False)
    ir = np.concatenate([np.zeros(N(predelay)), _IR[key]])
    wet = al.convolve(sig, ir)[:len(sig)]
    return sig * (1 - mix) + wet * mix * 2.2


def cathedral(sig, mix=0.3, seconds=4.5):
    return space(sig, mix, seconds, damping=1900, seed=47, predelay=0.03)


def echo(sig, delay, feedback=0.5, count=4, darken=0.7):
    out = sig.copy()
    tap = sig.copy()
    cutoff = 9000.0
    for i in range(1, count + 1):
        cutoff *= darken
        tap = al.lowpass(tap, cutoff) * feedback
        d = N(delay * i)
        if d >= len(out):
            break
        out[d:] += tap[:len(out) - d]
    return out


def reverse_swell(sig, mix=0.6, seconds=2.0):
    """A reversed reverb bloom that rises into the original's start."""
    wet = space(np.pad(sig, (0, N(seconds))), mix=1.0, seconds=seconds, damping=3000, seed=53)
    return wet[::-1]


# ---------------------------------------------------------------------------
# sources
# ---------------------------------------------------------------------------
def modal(freqs, amps, taus, seconds, seed=0, attack=0.0006):
    x = t(seconds)
    ph = R(seed).random(len(freqs)) * TAU
    out = np.zeros_like(x)
    for f, a, tau, p in zip(freqs, amps, taus, ph):
        if f < RATE / 2.2:
            out += a * np.sin(TAU * f * x + p) * np.exp(-x / tau)
    return out * np.minimum(1, x / attack)


def burst(seconds, lp=4000, hp=0.0, tau=0.01, seed=0):
    sig = al.noise(seconds, seed) * env(seconds, tau, 0.0008)
    sig = al.lowpass(sig, lp, 2)
    if hp:
        sig = al.highpass(sig, hp, 2)
    return sig


def mbell(f, seconds, mute=0.5, bright=0.6, crack=0.0, beat=1.2, length=1.0, thunk=0.5, seed=0):
    """Muted or cracked cast bell.

    mute: 0 open bell .. 1 heavily damped (shorter, highs die first).
    crack: adds irregular partials, wide doublet beating and a buzzing crack rattle.
    """
    r = R(seed)
    x = t(seconds)
    out = np.zeros_like(x)
    fund = np.zeros_like(x)
    for ratio, amp, life in al.BELL:
        ratio = ratio * (1 + r.normal(0, 0.014 * crack))
        fr = f * ratio
        if fr > 15000:
            continue
        tau = life * length * (1 - 0.75 * mute) / (1 + mute * 1.6 * max(0.0, ratio - 1))
        a = amp * (bright if ratio > 2 else 1.0)
        split = beat * (0.6 + r.random()) * (1 + 7 * crack)
        p1, p2 = r.random(2) * TAU
        part = 0.5 * (np.sin(TAU * (fr - split / 2) * x + p1) + np.sin(TAU * (fr + split / 2) * x + p2))
        e = np.exp(-x / tau)
        out += a * part * e
        if abs(ratio - 1.0) < 0.05:
            fund = part * e
    out *= np.minimum(1, x * 2000)
    if crack > 0:
        gate = np.clip((fund - 0.55) * 5, 0, 1)
        rattle = al.bandpass(al.noise(seconds, seed + 7), min(6000, f * 7), 1.2)
        out += crack * 1.4 * rattle * gate
        out += crack * 0.35 * (np.tanh(3 * out) - out)
    out += thunk * burst(seconds, lp=min(5000, f * 4), tau=0.006 + 0.01 * mute, seed=seed + 3) * 2.5
    return unit(out)


def clank(f, seconds, tau=0.25, bright=1.0, seed=0):
    """Iron bar / plate strike: free-bar mode ratios, quick highs."""
    ratios = [1.0, 2.76, 5.40, 8.93, 13.3]
    amps = [1.0, 0.7 * bright, 0.45 * bright, 0.25 * bright, 0.12 * bright]
    taus = [tau, tau * 0.5, tau * 0.28, tau * 0.16, tau * 0.1]
    sig = modal([f * q for q in ratios], amps, taus, seconds, seed)
    sig += burst(seconds, lp=7000, hp=800, tau=0.004, seed=seed + 1) * 1.2
    return unit(sig)


def ring_clang(f, seconds, tau=0.5, seed=0):
    """Metal ring (torus): closely spaced in-plane modes that beat."""
    ratios = [1.0, 1.006, 2.83, 2.85, 5.43, 8.9]
    amps = [1.0, 0.8, 0.55, 0.45, 0.3, 0.15]
    taus = [tau, tau * 0.95, tau * 0.6, tau * 0.55, tau * 0.35, tau * 0.2]
    sig = modal([f * q for q in ratios], amps, taus, seconds, seed)
    sig += burst(seconds, lp=8000, hp=1500, tau=0.003, seed=seed + 1) * 0.8
    return unit(sig)


def glass(f, seconds, tau=0.4, seed=0):
    ratios = [1.0, 2.32, 4.25, 6.63, 9.3]
    amps = [1.0, 0.55, 0.32, 0.18, 0.08]
    taus = [tau, tau * 0.6, tau * 0.4, tau * 0.25, tau * 0.15]
    sig = modal([f * q * (1 + 0.002 * i) for i, q in enumerate(ratios)], amps, taus, seconds, seed)
    return unit(sig + burst(seconds, lp=12000, hp=4000, tau=0.0015, seed=seed) * 0.4)


def wood(f, seconds, tau=0.05, seed=0):
    """Dry wooden knock: few low-Q modes plus a contact click."""
    ratios = [1.0, 2.57, 4.1, 6.3]
    amps = [1.0, 0.5, 0.25, 0.1]
    taus = [tau, tau * 0.6, tau * 0.4, tau * 0.25]
    sig = modal([f * q for q in ratios], amps, taus, seconds, seed)
    sig += burst(seconds, lp=3500, hp=200, tau=0.006, seed=seed + 2) * 0.9
    return unit(sig)


def thump(f, seconds, drop=2.2, tau=0.12, grit=0.4, seed=0):
    """Body impact: a sine dropping in pitch plus low noise."""
    freq = glide(f * drop, f, seconds, tau=0.025)
    sig = osc(freq, seconds) * env(seconds, tau, 0.001)
    sig += grit * burst(seconds, lp=f * 8, tau=0.02, seed=seed)
    return unit(sig)


def grains(seconds, density, lp=3000, hp=200, grain=0.004, seed=0, env_pts=None):
    """Granular crumble/rustle: sparse impulses with short decays modulating noise."""
    r = R(seed)
    n = N(seconds)
    dens = np.full(n, float(density)) if env_pts is None else shape(seconds, env_pts) * density
    hits = (r.random(n) < dens / RATE) * r.uniform(0.2, 1.0, n)
    k = t(grain * 6)
    kern = np.exp(-k / grain)
    amp = np.convolve(hits, kern)[:n]
    sig = al.noise(seconds, seed + 1) * amp
    sig = al.lowpass(sig, lp, 2)
    if hp:
        sig = al.highpass(sig, hp, 2)
    return sig


def crackle(seconds, density, centre=3000, seed=0, env_pts=None):
    """Sparse pops of ember or ash: tiny noise grains (about a millisecond) in a band."""
    r = R(seed)
    n = N(seconds)
    dens = np.full(n, float(density)) if env_pts is None else shape(seconds, env_pts) * density
    pops = (r.random(n) < dens / RATE) * r.uniform(0.2, 1, n)
    k = t(0.004)
    grain = np.convolve(pops, np.sin(np.pi / 2 * np.minimum(1, k / 0.0008)) ** 2 * np.exp(-k / 0.001))[:n]
    return unit(al.bandpass(grain * al.noise(seconds, seed + 1), centre, 0.8))


def whoosh(seconds, f0, f1, q=1.6, peak=0.5, seed=0, power=1.5):
    sig = sweep_bp(al.noise(seconds, seed), f0, f1, q)
    x = t(seconds) / seconds
    e = np.where(x < peak, (x / peak) ** power, ((1 - x) / (1 - peak)) ** (power * 1.3))
    return unit(sig * e)


def cloth(seconds, f0=900, f1=2600, peak=0.4, rustle=0.6, seed=0):
    """Fabric swish: swept noise plus a fine granular rustle."""
    sw = whoosh(seconds, f0, f1, q=1.1, peak=peak, seed=seed)
    ru = grains(seconds, 900, lp=6000, hp=1200, grain=0.002, seed=seed + 5)
    x = t(seconds) / seconds
    e = np.exp(-((x - peak) / 0.35) ** 2)
    return unit(sw + rustle * unit(ru) * e)


def creak(seconds, rate0, rate1, body=(230, 520, 940, 1650), band=(500, 1300), q=3.0, seed=0):
    """Stick-slip wooden or rope creak: an irregular pulse train through body modes and a swept band."""
    r = R(seed)
    x = t(seconds)
    rate = rate0 * (rate1 / rate0) ** (x / seconds) * (1 + 0.25 * drift(seconds, 12, seed))
    phase = np.cumsum(rate) / RATE
    idx = np.nonzero(np.diff(np.floor(phase)) > 0)[0]
    pulses = np.zeros_like(x)
    pulses[idx] = r.uniform(0.3, 1.0, len(idx))
    taus = [0.018, 0.012, 0.008, 0.005]
    amps = [1.0, 0.8, 0.5, 0.3]
    s = resonate(pulses, body, amps, taus, 0.12)
    s = 0.7 * sweep_bp(s, band[0], band[1], q) + 0.3 * s
    return unit(s)


def clink(f, seed=0, tau=0.03):
    return modal([f, f * 2.32, f * 3.86, f * 5.6], [1, 0.6, 0.35, 0.2], [tau, tau * 0.6, tau * 0.4, tau * 0.25],
                 tau * 5 + 0.01, seed)


def chain(seconds, density, base=2600, spread=0.5, seed=0, env_pts=None, tau=0.03):
    """Chain rattle: many small link clinks at random times."""
    r = R(seed)
    out = np.zeros(N(seconds) + N(0.3))
    dens = shape(seconds, env_pts) if env_pts else np.ones(N(seconds))
    lam = density * seconds
    count = r.poisson(lam)
    times = np.sort(r.uniform(0, seconds, count))
    for i, tm in enumerate(times):
        w = dens[min(len(dens) - 1, N(tm))]
        if r.random() > w:
            continue
        f = base * (1 + r.uniform(-spread, spread))
        al.mix_at(out, clink(f, seed + i, tau * r.uniform(0.6, 1.4)), tm, r.uniform(0.3, 1.0))
    return out[:N(seconds)]


def tick(f=3800, seed=0, body=0.3):
    s = modal([f, f * 1.53, f * 2.37, f * 0.41], [1, 0.6, 0.35, body], [0.006, 0.004, 0.003, 0.012], 0.05, seed)
    return s + burst(0.05, lp=12000, hp=2500, tau=0.0007, seed=seed) * 0.8


def ratchet(seconds, times, f=3200, seed=0, gain_fn=None):
    out = np.zeros(N(seconds) + N(0.06))
    r = R(seed)
    for i, tm in enumerate(times):
        g = gain_fn(i, tm) if gain_fn else 1.0
        al.mix_at(out, tick(f * r.uniform(0.94, 1.06), seed + i), tm, g * r.uniform(0.8, 1.0))
    return out[:N(seconds)]


def flame(seconds, seed=0, bright=900, crack=0.15):
    base = al.lowpass(al.noise(seconds, seed), bright, 2)
    flick = 1 + 0.6 * drift(seconds, 9, seed + 1)
    s = unit(base * flick)
    return s + crack * unit(crackle(seconds, 25, 3500, seed + 2))


def sub(f0, f1, seconds, tau=0.6):
    return osc(glide(f0, f1, seconds), seconds) * env(seconds, tau, 0.01)


# ---- voices ---------------------------------------------------------------
FORMANTS = {
    "a": [(730, 1.0, 90), (1090, 0.5, 110), (2440, 0.22, 170), (3400, 0.08, 250)],
    "o": [(570, 1.0, 80), (840, 0.45, 90), (2410, 0.1, 170), (3300, 0.04, 250)],
    "u": [(320, 1.0, 60), (870, 0.18, 90), (2240, 0.04, 170)],
    "e": [(530, 1.0, 70), (1840, 0.35, 100), (2480, 0.2, 170), (3500, 0.07, 250)],
    "i": [(280, 1.0, 60), (2250, 0.3, 100), (3000, 0.18, 170)],
    "m": [(260, 1.0, 50), (1050, 0.04, 100), (2200, 0.015, 150)],
}


def fgain(freqs, vowel):
    g = 0.015
    for centre, amp, bw in FORMANTS[vowel]:
        g = g + amp / (1 + ((freqs - centre) / (bw / 2)) ** 2)
    return g


def voice(freq, seconds, vowel="a", vowel_to=None, vib=5.2, vib_depth=0.006, tilt=0.7,
          breath=0.05, seed=0, top=5200):
    """Additive sung voice: harmonics weighted by formant resonances; vowel may morph."""
    r = R(seed)
    n = N(seconds)
    f = np.broadcast_to(np.asarray(freq, dtype=float), (n,)).copy()
    x = t(seconds)
    f *= 1 + vib_depth * np.sin(TAU * vib * x + r.random() * TAU) * np.minimum(1, x / 0.35)
    f *= 1 + 0.003 * drift(seconds, 4, seed + 1)
    phase = TAU * np.cumsum(f) / RATE
    m = np.linspace(0, 1, n) if vowel_to else None
    out = np.zeros(n)
    kmax = int(top / max(40.0, float(np.min(f))))
    for k in range(1, kmax + 1):
        fk = k * f
        g = fgain(fk, vowel)
        if vowel_to:
            g = g * (1 - m) + fgain(fk, vowel_to) * m
        g = g / k ** tilt * (fk < min(top * 1.3, RATE / 2.3))
        out += g * np.sin(k * phase + r.random() * TAU)
    if breath:
        out = unit(out) + breath * whisper(seconds, vowel, vowel_to, seed=seed + 9)
    return unit(out)


def choir(notes, seconds, vowel="o", vowel_to=None, per_note=3, cents=9, seed=0, **kw):
    out = np.zeros(N(seconds))
    r = R(seed)
    for i, note in enumerate(notes):
        for v in range(per_note):
            det = 2 ** (r.uniform(-cents, cents) / 1200)
            out += voice(np.asarray(note) * det, seconds, vowel, vowel_to, vib=r.uniform(4.5, 5.8),
                         seed=seed + 17 * i + v, **kw)
    return unit(out)


def whisper(seconds, vowel="a", vowel_to=None, seed=0, sib=0.15):
    nse = al.noise(seconds, seed)
    spec_f = np.fft.rfftfreq(len(nse), 1 / RATE)
    spec = np.fft.rfft(nse)
    a = np.fft.irfft(spec * fgain(spec_f, vowel), len(nse))
    if vowel_to:
        b = np.fft.irfft(spec * fgain(spec_f, vowel_to), len(nse))
        m = np.linspace(0, 1, len(nse))
        a = a * (1 - m) + b * m
    a = unit(a)
    if sib:
        a += sib * unit(al.bandpass(al.noise(seconds, seed + 1), 5200, 1.5))
    return unit(a)


def hush(seconds, seed=0, centre=3200):
    """A long 'shh': broad sibilant band."""
    s = al.bandpass(al.noise(seconds, seed), centre, 0.9)
    s += 0.4 * al.bandpass(al.noise(seconds, seed + 1), centre * 1.9, 1.5)
    return unit(s)


def harp(f, seconds, pos=0.28, bright=1.0, tau=1.6, seed=0):
    """Modal harp string with slight stiffness, plucked at `pos`."""
    x = t(seconds)
    out = np.zeros_like(x)
    r = R(seed)
    for k in range(1, 26):
        fk = k * f * np.sqrt(1 + 0.00012 * k * k)
        if fk > 14000:
            break
        a = abs(np.sin(k * np.pi * pos)) / k ** (1.35 - 0.3 * bright)
        tk = tau / (1 + 0.35 * (k - 1) / bright)
        out += a * np.sin(TAU * fk * x + r.random() * 0.3) * np.exp(-x / tk)
    out *= np.minimum(1, x / 0.0015)
    out += 0.3 * burst(seconds, lp=6000, hp=1500, tau=0.002, seed=seed)
    return unit(out)


def snap(f, seconds, seed=0):
    """A string snapping: crack, recoiling pitch, short buzz."""
    freq = f * (0.55 + 0.45 * np.exp(-t(seconds) / 0.04))
    tone = 0.0
    for k in (1, 2, 3, 4):
        tone = tone + osc(freq * k, seconds) / k
    tone = tone * env(seconds, 0.09, 0.0005)
    crack = burst(seconds, lp=9000, hp=1800, tau=0.006, seed=seed) * 2.5
    return unit(tone + crack + 0.4 * al.pluck(f * 1.01, seconds, 0.985, seed) * env(seconds, 0.15))


# ---------------------------------------------------------------------------
# mastering, checks and pictures
# ---------------------------------------------------------------------------
TARGET_RMS = {"attack": -15.0, "hurt": -16.0, "block": -18.0, "cast": -18.0, "death": -16.5, "intro": -17.5}
LENGTHS = {"attack": (0.4, 1.0), "hurt": (0.25, 0.6), "death": (0.8, 2.5), "block": (0.3, 0.7),
           "cast": (0.5, 1.2), "intro": (1.5, 4.0)}
PEAK_DB = -1.0
MAX_TRIM_DB = 1.6  # never pull a loud cue's peak below -2.6 dBFS


def edges(sig, fade_in=0.002, fade_out=0.06):
    """Raised-cosine fades: zero slope at both ends of each ramp, so no clicks."""
    sig = sig.copy()
    a, b = N(fade_in), N(fade_out)
    if a:
        sig[:a] *= np.sin(np.linspace(0, np.pi / 2, a)) ** 2
    if b:
        sig[-b:] *= np.cos(np.linspace(0, np.pi / 2, b)) ** 2
    return sig


def _smooth(x, seconds):
    k = max(1, N(seconds))
    c = np.cumsum(np.concatenate([np.zeros(k), x]))
    out = (c[k:] - c[:-k]) / k
    shift = k // 2
    return np.concatenate([out[shift:], np.full(shift, out[-1])])


def level(sig, target):
    """Bring RMS toward `target` with a smooth RMS compressor, keeping peaks at PEAK_DB."""
    sig = al.normalize(sig, PEAK_DB)
    for _ in range(10):
        if al.rms_db(sig) >= target - 0.4:
            break
        envl = np.sqrt(_smooth(sig ** 2, 0.012)) + 1e-9
        thr = np.percentile(envl, 70)
        gain = np.where(envl > thr, (envl / thr) ** (1 / 2.2 - 1), 1.0)
        gain = _smooth(gain, 0.006)
        sig = al.normalize(sig * gain, PEAK_DB)
    sig = al.normalize(al.soft_clip(sig, 1.15), PEAK_DB)
    over = al.rms_db(sig) - (target + 1.5)
    if over > 0:
        sig = sig * 10 ** (-min(over, MAX_TRIM_DB) / 20)
    return sig


def master(sig, cue, seconds, low_cut=32):
    lo, hi = LENGTHS[cue]
    assert lo <= seconds <= hi, (cue, seconds)
    sig = fit(sig, seconds)
    sig = al.highpass(sig, low_cut, 2)
    sig = sig - np.mean(sig)
    tail = min(0.2, max(0.07, seconds * 0.2))
    sig = edges(sig, 0.003, tail)
    return level(sig, TARGET_RMS[cue])


def decode(path):
    import subprocess
    raw = subprocess.run(["ffmpeg", "-loglevel", "error", "-i", path, "-f", "f32le", "-ac", "1", "-ar", str(RATE), "-"],
                         check=True, capture_output=True).stdout
    return np.frombuffer(raw, dtype="<f4").astype(float)


def centroid(sig):
    spec = np.abs(np.fft.rfft(sig))
    f = np.fft.rfftfreq(len(sig), 1 / RATE)
    return float(np.sum(f * spec) / (np.sum(spec) + 1e-12))


def check(sig):
    peak = 20 * np.log10(np.max(np.abs(sig)) + 1e-12)
    rms = al.rms_db(sig)
    jump = np.max(np.abs(np.diff(sig)))
    # A click is a step out of or into silence: look at the first millisecond and the last five.
    edge_jump = max(np.max(np.abs(np.diff(sig[:N(0.001)]))), np.max(np.abs(np.diff(sig[-N(0.005):]))))
    issues = []
    # A lone step: one large sample jump with a smooth signal on both sides of it.
    # (A real onset is followed by more large jumps, so it is not flagged.)
    df = np.abs(np.diff(sig))
    for i in np.argsort(df)[-12:]:
        before = np.median(df[max(0, i - 40):i]) if i > 0 else 0.0
        after = np.median(df[i + 1:i + 41]) if i + 1 < len(df) else 0.0
        if df[i] > 0.12 and df[i] > 10 * max(before, after, 1e-4):
            issues.append("mid-click")
            break
    if not -3.0 <= peak <= -0.5:
        issues.append("peak")
    if abs(sig[0]) > 0.02 or abs(sig[-1]) > 0.02 or edge_jump > 0.05:
        issues.append("edge-click")
    if abs(np.mean(sig)) > 0.005:
        issues.append("dc")
    if np.mean(np.abs(sig) > 0.999) > 0.0005:
        issues.append("clip")
    if rms < -40:
        issues.append("quiet")
    return peak, rms, jump, issues


def _colour(v):
    """0..1 -> RGB, a dark-violet to amber ramp."""
    r = np.clip(1.6 * v - 0.2, 0, 1)
    g = np.clip(1.8 * v - 0.8, 0, 1)
    b = np.clip(np.sin(np.pi * v) * 0.9 + 0.1 * v, 0, 1)
    return (np.stack([r, g, b], axis=-1) * 255).astype(np.uint8)


def spectrogram_png(sig, path, height=256):
    import struct
    size, hop = 2048, 256
    win = np.hanning(size)
    frames = max(1, (len(sig) - size) // hop + 1)
    padded = np.pad(sig, (0, size))
    spec = np.array([np.abs(np.fft.rfft(padded[i * hop:i * hop + size] * win)) for i in range(frames)]).T
    freqs = np.fft.rfftfreq(size, 1 / RATE)
    rows = np.geomspace(30, 20000, height)[::-1]
    idx = np.clip(np.searchsorted(freqs, rows), 0, len(freqs) - 1)
    db = 20 * np.log10(spec[idx] + 1e-9)
    db -= db.max()
    v = np.clip((db + 90) / 90, 0, 1)
    img = _colour(v)
    h, w, _ = img.shape
    rawrows = b"".join(b"\x00" + img[y].tobytes() for y in range(h))

    def chunk(tag, data):
        return struct.pack(">I", len(data)) + tag + data + struct.pack(">I", zlib.crc32(tag + data) & 0xFFFFFFFF)

    png = b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", w, h, 8, 2, 0, 0, 0))
    png += chunk(b"IDAT", zlib.compress(rawrows, 9)) + chunk(b"IEND", b"")
    with open(path, "wb") as fh:
        fh.write(png)


def write_ogg(path, sig, quality=6):
    """audiolib.write_ogg with ffmpeg's bit-exact flags, so reruns give byte-identical files
    (the stock call picks a random Ogg stream serial each time)."""
    import subprocess
    import tempfile
    os.makedirs(os.path.dirname(os.path.abspath(path)), exist_ok=True)
    with tempfile.NamedTemporaryFile(suffix=".wav", delete=False) as tmp:
        al.write_wav(tmp.name, sig)
    try:
        subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", tmp.name, "-c:a", "libvorbis", "-q:a", str(quality),
                        "-fflags", "+bitexact", "-flags:a", "+bitexact", "-map_metadata", "-1", path], check=True)
    finally:
        os.unlink(tmp.name)


def slug(name):
    return re.sub(r"[^a-z0-9]+", "_", name.lower()).strip("_")


# ---------------------------------------------------------------------------
# B minor / locrian pitches
# ---------------------------------------------------------------------------
B1, C2, D2, F2, Fs2 = 61.74, 65.41, 73.42, 87.31, 92.50
B2, C3, D3, E3, F3, Fs3, G3, A3 = 123.47, 130.81, 146.83, 164.81, 174.61, 185.0, 196.0, 220.0
B3, C4, D4, E4, F4, Fs4, G4, A4 = 246.94, 261.63, 293.66, 329.63, 349.23, 369.99, 392.0, 440.0
B4, C5, D5, E5, F5, Fs5, A5 = 493.88, 523.25, 587.33, 659.26, 698.46, 739.99, 880.0
B5, D6, Fs6 = 987.77, 1174.66, 1479.98


# ---------------------------------------------------------------------------
# shared family pieces
# ---------------------------------------------------------------------------
def env_swell(seconds, rise, fall_tau):
    x = t(seconds)
    return np.minimum(1, x / max(rise, 1e-4)) * np.exp(-np.maximum(0, x - rise) / fall_tau)


def grunt(f0, f1, seconds, vowel="a", breath=0.4, seed=0, lp=None):
    v = voice(glide(f0, f1, seconds), seconds, vowel, vib_depth=0.004, breath=breath, seed=seed, tilt=0.9)
    v = v * env_swell(seconds, 0.03, seconds * 0.35)
    return al.lowpass(v, lp) if lp else v


def toll(f, seconds, at, mute=0.5, crack=0.2, length=1.0, seed=0, gain=1.0):
    """Helper returning a place() item for a bell stroke."""
    return (at, mbell(f, seconds, mute=mute, crack=crack, length=length, seed=seed), gain)


def bounce_times(start, first_gap, ratio=0.62, count=6):
    times, gap, tm = [], first_gap, start
    for _ in range(count):
        times.append(tm)
        tm += gap
        gap *= ratio
    return times


def shatter(seconds, count, lo=2200, hi=7000, seed=0, spread=0.5, tau=0.12):
    """Many glass tings with thinning density: a pane or ring breaking."""
    r = R(seed)
    out = np.zeros(N(seconds) + N(0.6))
    for i in range(count):
        tm = spread * (r.random() ** 2.2)
        f = r.uniform(lo, hi)
        al.mix_at(out, glass(f, 0.5, tau * r.uniform(0.5, 1.4), seed + i), tm, r.uniform(0.2, 1.0) * (1 - tm / (spread * 1.6)))
    out[:N(0.06)] += burst(0.06, lp=12000, hp=1800, tau=0.01, seed=seed) * 2.0
    return out[:N(seconds)]


# ---------------------------------------------------------------------------
# Hollow retainers: slate bodies, patina chains, a cold ring of light
# ---------------------------------------------------------------------------
def latch_wraith(s):
    out = {}
    d = 0.6
    out["attack"] = (space(place(d,
        (0.0, whoosh(0.34, 600, 2800, seed=s), 0.7),
        (0.17, wood(1400, 0.12, 0.018, seed=s + 1), 0.8),
        (0.175, clank(2300, 0.2, 0.05, seed=s + 2), 0.6),
        (0.17, thump(95, 0.3, tau=0.07, seed=s + 3), 0.6),
        (0.16, sweep_bp(al.noise(0.22, s + 4), 3200, 5600, 5) * env(0.22, 0.06), 0.5),
        (0.0, chain(0.6, 30, 3000, seed=s + 5, env_pts=[(0, 0.2), (0.17, 1), (0.6, 0)]), 0.35),
    ), 0.15, 1.6), d)
    d = 0.4
    out["hurt"] = (space(place(d,
        (0.0, whisper(0.32, "a", "o", seed=s + 10) * env_swell(0.32, 0.015, 0.09), 0.8),
        (0.0, grunt(340, 250, 0.3, "a", 0.6, s + 11), 0.45),
        (0.0, thump(110, 0.2, tau=0.05, seed=s + 12), 0.6),
        (0.01, chain(0.35, 60, 2800, seed=s + 13, env_pts=[(0, 1), (0.35, 0)]), 0.4),
    ), 0.15, 1.6), d)
    d = 1.6
    out["death"] = (cathedral(place(d,
        (0.0, clank(2400, 0.3, 0.06, seed=s + 20), 0.5),
        (0.0, whisper(1.4, "o", "u", seed=s + 21) * shape(1.4, [(0, 0), (0.05, 1), (1.4, 0)]), 0.7),
        (0.02, voice(glide(300, 120, 1.2), 1.2, "o", "u", vib_depth=0.012, breath=0.3, seed=s + 22)
         * shape(1.2, [(0, 0), (0.1, 1), (1.2, 0)]), 0.45),
        (0.25, chain(1.0, 35, 2400, seed=s + 23, env_pts=[(0, 0.3), (0.5, 1), (1.0, 0.1)]), 0.45),
        (0.85, chain(0.3, 140, 2000, seed=s + 24, env_pts=[(0, 1), (0.3, 0)]), 0.5),
        (0.86, thump(70, 0.4, tau=0.1, seed=s + 25), 0.5),
    ), 0.3), d)
    d = 0.5
    out["block"] = (space(place(d,
        (0.02, wood(1600, 0.1, 0.015, seed=s + 30), 0.8),
        (0.02, clank(2600, 0.15, 0.04, seed=s + 31), 0.4),
        (0.15, wood(1300, 0.12, 0.02, seed=s + 32), 0.9),
        (0.15, clank(2100, 0.2, 0.05, seed=s + 33), 0.5),
        (0.15, thump(120, 0.2, tau=0.05, seed=s + 34), 0.4),
        (0.0, chain(0.5, 70, 2700, seed=s + 35, env_pts=[(0, 0.4), (0.15, 1), (0.25, 0.2), (0.5, 0)]), 0.35),
    ), 0.14, 1.4), d)
    d = 0.9
    inhale = whisper(0.85, "o", "a", seed=s + 40) * shape(0.85, [(0, 0), (0.7, 1), (0.85, 0)])
    out["cast"] = (space(place(d,
        (0.0, inhale, 0.8),
        (0.0, sub(55, 75, 0.85, tau=5) * shape(0.85, [(0, 0), (0.7, 1), (0.85, 0)]), 0.5),
        (0.0, mbell(F4, 0.75, mute=0.6, crack=0.2, seed=s + 41)[::-1] * shape(0.75, [(0, 0), (0.6, 1), (0.75, 1)]), 0.35),
        (0.74, chain(0.15, 120, 3200, seed=s + 42, env_pts=[(0, 1), (0.15, 0)]), 0.4),
    ), 0.2, 2.0), d)
    return out


def bell_clasp(s):
    out = {}
    d = 0.55
    out["attack"] = (space(place(d,
        (0.0, whoosh(0.25, 500, 2200, seed=s), 0.6),
        (0.14, ring_clang(Fs4 * 2, 0.4, tau=0.16, seed=s + 1), 0.7),
        (0.14, ring_clang(C5 * 1.5, 0.4, tau=0.1, seed=s + 2), 0.35),
        (0.14, thump(100, 0.3, tau=0.07, seed=s + 3), 0.8),
        (0.15, chain(0.3, 50, 2600, seed=s + 4, env_pts=[(0, 1), (0.3, 0)]), 0.3),
    ), 0.15, 1.6), d)
    d = 0.4
    out["hurt"] = (space(place(d,
        (0.0, ring_clang(Fs4 * 2, 0.35, tau=0.12, seed=s + 10), 0.6),
        (0.05, ring_clang(Fs4 * 2.03, 0.3, tau=0.09, seed=s + 11), 0.4),
        (0.0, thump(115, 0.2, tau=0.05, seed=s + 12), 0.7),
        (0.0, chain(0.35, 70, 2500, seed=s + 13, env_pts=[(0, 1), (0.35, 0)]), 0.35),
        (0.0, grunt(260, 200, 0.22, "o", 0.7, s + 14), 0.25),
    ), 0.15, 1.6), d)
    # The ring drops and spins down like a settling coin, faster and faster.
    d = 1.8
    gaps = np.geomspace(0.13, 0.012, 28)
    times = 0.35 + np.concatenate([[0], np.cumsum(gaps)])[:-1]
    spin = np.zeros(N(d) + N(0.3))
    for i, tm in enumerate(times):
        g = 0.55 * (1 - i / len(times)) + 0.15
        al.mix_at(spin, ring_clang(Fs4 * 2 * (1 + 0.004 * i), 0.25, tau=0.07, seed=s + 30 + i), tm, g)
    out["death"] = (cathedral(place(d,
        (0.0, thump(80, 0.5, tau=0.12, seed=s + 20), 0.8),
        (0.0, whisper(0.6, "a", "u", seed=s + 21) * shape(0.6, [(0, 0), (0.04, 1), (0.6, 0)]), 0.45),
        (0.0, chain(0.6, 60, 2400, seed=s + 22, env_pts=[(0, 1), (0.6, 0)]), 0.35),
        (0.18, ring_clang(Fs4 * 2, 0.6, tau=0.3, seed=s + 23), 0.8),
        (0.0, spin[:N(d)], 0.7),
    ), 0.25), d)
    d = 0.45
    hum = ring_clang(B4, 0.45, tau=0.6, seed=s + 40) * np.minimum(1, t(0.45) / 0.03)
    out["block"] = (space(place(d,
        (0.0, hum, 0.6),
        (0.0, cloth(0.3, 800, 2400, seed=s + 41), 0.35),
        (0.03, thump(130, 0.2, tau=0.04, seed=s + 42), 0.5),
        (0.02, chain(0.25, 60, 2800, seed=s + 43, env_pts=[(0, 1), (0.25, 0)]), 0.25),
    ), 0.15, 1.6), d)
    d = 0.8
    out["cast"] = (space(place(d,
        (0.0, mbell(C5, 0.8, mute=0.3, crack=0.9, seed=s + 50), 0.6),
        (0.04, ring_clang(F5 * 1.5, 0.7, tau=0.4, seed=s + 51), 0.35),
        (0.0, whisper(0.5, "e", "i", seed=s + 52) * shape(0.5, [(0, 0), (0.1, 1), (0.5, 0)]), 0.3),
    ), 0.2, 2.0), d)
    return out


def mute_pilgrim(s):
    out = {}
    d = 0.6
    out["attack"] = (space(place(d,
        (0.0, cloth(0.4, 600, 2000, peak=0.6, seed=s), 0.6),
        (0.28, wood(260, 0.3, 0.07, seed=s + 1), 0.8),
        (0.28, thump(85, 0.3, tau=0.08, seed=s + 2), 0.7),
        (0.3, grains(0.3, 400, lp=2500, hp=300, seed=s + 3, env_pts=[(0, 1), (0.3, 0)]), 0.25),
    ), 0.16, 1.8), d)
    d = 0.35
    out["hurt"] = (space(place(d,
        (0.0, grunt(185, 140, 0.3, "m", 0.25, s + 10), 0.8),
        (0.0, cloth(0.25, 1200, 2800, peak=0.2, seed=s + 11), 0.4),
        (0.0, thump(120, 0.2, tau=0.04, seed=s + 12), 0.5),
        (0.02, grains(0.3, 300, lp=3000, seed=s + 13, env_pts=[(0, 1), (0.3, 0)]), 0.2),
    ), 0.14, 1.5), d)
    d = 1.5
    out["death"] = (cathedral(place(d,
        (0.0, grunt(170, 100, 0.8, "m", 0.4, s + 20), 0.6),
        (0.05, cloth(0.8, 1600, 400, peak=0.5, seed=s + 21), 0.6),
        (0.5, thump(70, 0.5, tau=0.12, seed=s + 22), 0.8),
        (0.5, grains(0.95, 700, lp=2500, hp=250, seed=s + 23, env_pts=[(0, 1), (0.95, 0)]), 0.35),
        toll(D5, 0.9, 0.55, mute=0.85, crack=0.1, seed=s + 24, gain=0.3),
    ), 0.3), d)
    d = 0.45
    out["block"] = (space(place(d,
        (0.0, cloth(0.42, 700, 2200, peak=0.3, seed=s + 30), 0.8),
        (0.05, grains(0.3, 600, lp=5000, hp=900, seed=s + 31, env_pts=[(0, 1), (0.3, 0)]), 0.25),
        (0.25, thump(140, 0.15, tau=0.03, seed=s + 32), 0.3),
    ), 0.12, 1.4), d)
    d = 0.9
    chant = choir([B2, Fs3], 0.85, "m", per_note=2, seed=s + 40, breath=0.12)
    out["cast"] = (space(place(d,
        (0.0, chant * shape(0.85, [(0, 0), (0.25, 1), (0.6, 0.8), (0.85, 0)]), 0.8),
        (0.1, grains(0.7, 250, lp=2500, hp=400, seed=s + 41, env_pts=[(0, 0), (0.3, 1), (0.7, 0)]), 0.2),
    ), 0.22, 2.2), d)
    return out


def knell_effigy(s):
    out = {}
    d = 0.75
    out["attack"] = (space(place(d,
        (0.0, whoosh(0.2, 280, 900, seed=s), 0.5),
        (0.17, thump(58, 0.55, drop=2.6, tau=0.16, seed=s + 1), 1.0),
        (0.17, burst(0.2, lp=1500, hp=120, tau=0.03, seed=s + 2), 0.6),
        toll(B2, 0.58, 0.18, mute=0.7, crack=0.3, seed=s + 3, gain=0.55),
        (0.18, grains(0.4, 900, lp=2200, hp=200, seed=s + 4, env_pts=[(0, 1), (0.4, 0)]), 0.3),
    ), 0.18, 2.0), d)
    d = 0.4
    out["hurt"] = (space(place(d,
        (0.0, burst(0.08, lp=6000, hp=1500, tau=0.008, seed=s + 10), 0.8),
        (0.0, thump(80, 0.3, tau=0.07, seed=s + 11), 0.8),
        (0.01, grains(0.35, 900, lp=3000, hp=300, seed=s + 12, env_pts=[(0, 1), (0.35, 0)]), 0.35),
        toll(B3, 0.38, 0.0, mute=0.85, crack=0.4, seed=s + 13, gain=0.3),
    ), 0.15, 1.8), d)
    d = 2.0
    chunks = [(tm, thump(R(s + 30 + i).uniform(55, 110), 0.4, tau=0.06, seed=s + 30 + i), R(s + 50 + i).uniform(0.3, 0.6))
              for i, tm in enumerate([0.22, 0.4, 0.55, 0.78, 0.95, 1.2])]
    out["death"] = (cathedral(place(d,
        (0.0, burst(0.2, lp=5000, hp=300, tau=0.03, seed=s + 20), 0.9),
        (0.0, thump(48, 0.8, drop=2.4, tau=0.25, seed=s + 21), 1.0),
        toll(B2, 1.9, 0.02, mute=0.4, crack=0.8, length=1.5, seed=s + 22, gain=0.6),
        (0.05, grains(1.8, 1800, lp=2400, hp=150, seed=s + 23, env_pts=[(0, 1), (0.6, 0.6), (1.8, 0)]), 0.45),
        *chunks,
    ), 0.3), d)
    d = 0.55
    grind = al.lowpass(al.noise(0.55, s + 40), 420) * (1 + 0.7 * drift(0.55, 18, s + 41))
    out["block"] = (space(place(d,
        (0.0, unit(grind) * shape(0.55, [(0, 0), (0.1, 1), (0.38, 0.8), (0.42, 0)]), 0.7),
        (0.0, grains(0.42, 900, lp=1400, hp=120, seed=s + 42), 0.4),
        (0.4, thump(66, 0.15, tau=0.06, seed=s + 43), 0.8),
        (0.4, burst(0.1, lp=2000, tau=0.02, seed=s + 44), 0.4),
    ), 0.16, 1.8), d)
    d = 1.0
    rise = mbell(B2, 0.7, mute=0.5, crack=0.3, length=1.3, seed=s + 50)[::-1] * shape(0.7, [(0, 0), (0.7, 1)])
    out["cast"] = (space(place(d,
        (0.0, rise, 0.5),
        toll(B2, 0.32, 0.68, mute=0.65, crack=0.3, seed=s + 51, gain=0.75),
        (0.0, unit(al.lowpass(al.noise(1.0, s + 52), 350)) * shape(1.0, [(0, 0), (0.6, 0.6), (0.75, 0)]), 0.4),
        (0.68, thump(60, 0.3, tau=0.08, seed=s + 53), 0.5),
    ), 0.22, 2.4), d)
    return out


def chain_regent(s):
    out = {}
    d = 0.8
    out["attack"] = (space(place(d,
        (0.0, whoosh(0.28, 700, 4200, q=2.0, peak=0.75, seed=s), 0.7),
        (0.0, chain(0.6, 160, 2300, seed=s + 1, env_pts=[(0, 0.4), (0.2, 1), (0.6, 0)]), 0.6),
        (0.21, clank(C3, 0.5, tau=0.2, seed=s + 2), 0.7),
        toll(Fs3, 0.55, 0.22, mute=0.7, crack=0.25, seed=s + 3, gain=0.5),
        (0.21, thump(70, 0.4, tau=0.1, seed=s + 4), 0.8),
    ), 0.2, 2.2), d)
    d = 0.45
    out["hurt"] = (space(place(d,
        (0.0, chain(0.45, 120, 2200, seed=s + 10, env_pts=[(0, 1), (0.45, 0)]), 0.5),
        toll(F3, 0.45, 0.0, mute=0.85, crack=0.3, seed=s + 11, gain=0.6),
        (0.0, grunt(165, 118, 0.35, "a", 0.5, s + 12), 0.45),
        (0.0, thump(90, 0.25, tau=0.06, seed=s + 13), 0.6),
    ), 0.18, 2.0), d)
    d = 2.4
    out["death"] = (cathedral(place(d,
        (0.0, chain(2.0, 90, 2100, seed=s + 20, env_pts=[(0, 1), (0.8, 0.7), (2.0, 0)]), 0.5),
        (0.4, chain(1.2, 120, 1500, seed=s + 21, env_pts=[(0, 0), (0.3, 1), (1.2, 0)]), 0.4),
        toll(B2, 2.2, 0.1, mute=0.3, crack=0.7, length=1.8, seed=s + 22, gain=0.7),
        (0.0, voice(glide(400, 150, 1.8), 1.8, "a", "u", vib_depth=0.015, breath=0.35, seed=s + 23)
         * shape(1.8, [(0, 0), (0.1, 1), (1.8, 0)]), 0.5),
        (0.1, sub(80, 35, 1.6, tau=0.7), 0.5),
        (1.4, thump(60, 0.5, tau=0.15, seed=s + 24), 0.6),
    ), 0.35, 5.0), d)
    d = 0.6
    tension = creak(0.5, 40, 75, body=(800, 1500, 2600, 3900), band=(1200, 2600), q=3, seed=s + 30)
    out["block"] = (space(place(d,
        (0.0, chain(0.5, 170, 2500, seed=s + 31, env_pts=[(0, 0.2), (0.4, 1), (0.5, 0)]), 0.6),
        (0.0, tension * shape(0.5, [(0, 0), (0.1, 1), (0.45, 1), (0.5, 0)]), 0.35),
        (0.44, clank(240, 0.16, tau=0.12, seed=s + 32), 0.7),
        (0.44, thump(80, 0.16, tau=0.06, seed=s + 33), 0.5),
    ), 0.18, 2.0), d)
    d = 1.1
    out["cast"] = (space(place(d,
        (0.0, choir([B2, F3], 1.05, "o", "a", per_note=2, seed=s + 40) * shape(1.05, [(0, 0), (0.6, 1), (1.05, 0)]), 0.6),
        (0.0, creak(0.8, 18, 34, body=(500, 1100, 2100, 3300), band=(700, 1600), seed=s + 41)
         * shape(0.8, [(0, 0), (0.3, 1), (0.8, 0)]), 0.25),
        (0.0, mbell(Fs3, 0.6, mute=0.5, crack=0.3, seed=s + 42)[::-1], 0.35),
        toll(B2, 0.5, 0.6, mute=0.6, crack=0.3, seed=s + 43, gain=0.55),
        (0.6, chain(0.4, 90, 2400, seed=s + 44, env_pts=[(0, 1), (0.4, 0)]), 0.3),
    ), 0.25, 3.0), d)
    d = 3.2
    out["intro"] = (cathedral(place(d,
        (0.0, chain(1.3, 120, 2300, seed=s + 50, env_pts=[(0, 0), (1.0, 1), (1.3, 0)]), 0.45),
        (0.0, creak(1.2, 14, 40, body=(600, 1300, 2400, 3600), band=(800, 2200), seed=s + 51)
         * shape(1.2, [(0, 0), (0.9, 1), (1.2, 0)]), 0.3),
        toll(B2, 2.6, 0.6, mute=0.6, crack=0.2, length=1.6, seed=s + 52, gain=0.6),
        toll(B2, 1.8, 1.4, mute=0.55, crack=0.35, length=1.6, seed=s + 53, gain=0.65),
        toll(B2, 1.0, 2.2, mute=0.45, crack=0.75, length=1.8, seed=s + 54, gain=0.75),
        (0.8, choir([B2, D3, F3], 2.4, "o", "a", per_note=2, seed=s + 55) * shape(2.4, [(0, 0), (1.6, 1), (2.4, 0.6)]), 0.45),
        (0.6, sub(62, 60, 2.6, tau=3) * shape(2.6, [(0, 0), (1.0, 1), (2.6, 0.5)]), 0.4),
    ), 0.35, 5.0), d)
    return out


# ---------------------------------------------------------------------------
# The Shrouded Duet: an armoured ringer and a veil-loom ward caster
# ---------------------------------------------------------------------------
def knellbearer(s):
    out = {}
    d = 0.7
    out["attack"] = (space(place(d,
        (0.0, whoosh(0.22, 350, 1500, seed=s), 0.6),
        toll(D3, 0.54, 0.16, mute=0.65, crack=0.15, seed=s + 1, gain=0.85),
        (0.16, thump(75, 0.4, tau=0.1, seed=s + 2), 0.8),
        (0.17, clank(520, 0.25, tau=0.07, seed=s + 3), 0.3),
    ), 0.18, 2.0), d)
    d = 0.45
    out["hurt"] = (space(place(d,
        (0.0, clank(400, 0.35, tau=0.1, seed=s + 10), 0.6),
        toll(F3, 0.45, 0.01, mute=0.6, crack=0.7, seed=s + 11, gain=0.5),
        (0.0, thump(95, 0.25, tau=0.06, seed=s + 12), 0.6),
        (0.0, grunt(150, 115, 0.3, "o", 0.45, s + 13), 0.35),
    ), 0.16, 1.8), d)
    d = 2.0
    out["death"] = (cathedral(place(d,
        toll(D3, 1.95, 0.0, mute=0.3, crack=0.9, length=1.5, seed=s + 20, gain=0.8),
        (0.0, grunt(160, 90, 0.7, "a", 0.5, s + 21), 0.4),
        (0.3, clank(330, 0.4, tau=0.12, seed=s + 22), 0.55),
        (0.45, clank(260, 0.4, tau=0.12, seed=s + 23), 0.5),
        (0.6, clank(210, 0.4, tau=0.12, seed=s + 24), 0.45),
        (0.5, thump(60, 0.6, tau=0.15, seed=s + 25), 0.8),
        (0.5, grains(0.8, 500, lp=2000, hp=200, seed=s + 26, env_pts=[(0, 1), (0.8, 0)]), 0.2),
    ), 0.3), d)
    d = 0.5
    skirt = mbell(B2, 0.5, mute=0.5, crack=0.2, thunk=0.0, seed=s + 30) * np.minimum(1, t(0.5) / 0.03)
    out["block"] = (space(place(d,
        (0.0, clank(300, 0.4, tau=0.15, seed=s + 31), 0.7),
        (0.0, skirt, 0.5),
        (0.0, thump(80, 0.3, tau=0.07, seed=s + 32), 0.6),
        (0.0, cloth(0.3, 600, 1800, peak=0.2, seed=s + 33), 0.25),
    ), 0.16, 1.8), d)
    d = 0.9
    out["cast"] = (space(place(d,
        toll(D3, 0.9, 0.0, mute=0.4, crack=0.9, seed=s + 40, gain=0.6),
        toll(207.65, 0.82, 0.08, mute=0.45, crack=0.8, seed=s + 41, gain=0.45),
        (0.05, grunt(130, 120, 0.6, "o", 0.6, s + 42), 0.3),
    ), 0.22, 2.4), d)
    return out


def veilwright(s):
    out = {}
    d = 0.55
    out["attack"] = (space(place(d,
        (0.0, whoosh(0.26, 1200, 5200, q=1.2, peak=0.65, seed=s), 0.8),
        (0.16, burst(0.06, lp=10000, hp=2500, tau=0.006, seed=s + 1), 0.6),
        (0.18, snap(Fs5, 0.3, seed=s + 2), 0.35),
        (0.17, thump(140, 0.2, tau=0.04, seed=s + 3), 0.4),
    ), 0.15, 1.6), d)
    d = 0.35
    out["hurt"] = (space(place(d,
        (0.0, grains(0.2, 5000, lp=8000, hp=1500, grain=0.0012, seed=s + 10, env_pts=[(0, 1), (0.2, 0)]), 0.7),
        (0.0, whisper(0.25, "a", "o", seed=s + 11) * env_swell(0.25, 0.01, 0.07), 0.6),
        (0.0, thump(160, 0.15, tau=0.03, seed=s + 12), 0.4),
    ), 0.14, 1.5), d)
    d = 1.8
    notes = [Fs5, D5, B4, Fs4, D4]
    snaps = [(tm, snap(f, 0.5, seed=s + 20 + i), 0.55 - 0.05 * i) for i, (tm, f) in enumerate(zip([0, 0.15, 0.32, 0.5, 0.7], notes))]
    out["death"] = (cathedral(place(d,
        *snaps,
        (0.1, cloth(1.3, 2200, 450, peak=0.35, seed=s + 30), 0.5),
        (0.3, whisper(1.3, "u", "u", seed=s + 31) * shape(1.3, [(0, 0), (0.2, 1), (1.3, 0)]), 0.35),
        (0.75, harp(B3, 1.0, tau=0.8, seed=s + 32), 0.3),
    ), 0.32), d)
    d = 0.65
    plucks = [(0.03 + 0.07 * i, harp(f, 0.6, pos=0.2, bright=1.2, tau=0.5, seed=s + 40 + i), 0.5) for i, f in enumerate([B4, D5, Fs5, B5])]
    out["block"] = (space(place(d,
        *plucks,
        (0.0, cloth(0.4, 900, 2600, peak=0.3, seed=s + 45), 0.3),
        (0.25, glass(Fs6 * 1.5, 0.4, tau=0.2, seed=s + 46), 0.12),
    ), 0.22, 2.2), d)
    d = 1.0
    plucks = [(0.04 + 0.11 * i, harp(f, 0.9, pos=0.22, tau=0.9, seed=s + 50 + i), 0.45) for i, f in enumerate([B4, D5, Fs5, A5, B5])]
    out["cast"] = (space(place(d,
        *plucks,
        (0.0, choir([B4, Fs5], 0.95, "u", per_note=2, seed=s + 56) * shape(0.95, [(0, 0), (0.5, 1), (0.95, 0)]), 0.35),
        (0.0, cloth(0.6, 500, 2000, peak=0.5, seed=s + 57), 0.2),
    ), 0.28, 2.6), d)
    return out


# ---------------------------------------------------------------------------
# Dirge Mourners: three small hooded mourners, each with a handbell
# ---------------------------------------------------------------------------
MOURNERS = {
    # bell pitch, bell mute, bell crack, voice pitch, vowel, breath, voice low-pass, ash, cloth
    "hollow": dict(bell=Fs5, mute=0.45, crack=0.1, pitch=D5, vowel="o", breath=0.3, lp=None, ash=0.0, cloth=0.3),
    "veiled": dict(bell=D5, mute=0.82, crack=0.0, pitch=B4, vowel="o", breath=0.35, lp=1700, ash=0.0, cloth=0.7),
    "ashen": dict(bell=C5, mute=0.5, crack=0.6, pitch=A4, vowel="a", breath=0.7, lp=None, ash=0.35, cloth=0.3),
}


def mourner(kind, s):
    m = MOURNERS[kind]
    out = {}

    def keen(f0, f1, seconds, seed, depth=0.01):
        v = voice(glide(f0, f1, seconds), seconds, m["vowel"], vib_depth=depth, breath=m["breath"], seed=seed)
        return al.lowpass(v, m["lp"]) if m["lp"] else v

    def ash(seconds, seed):
        return crackle(seconds, 120, 3800, seed) * m["ash"] * 0.5

    d = 0.5
    out["attack"] = (space(place(d,
        (0.0, whoosh(0.22, 900, 3600, seed=s), 0.55),
        toll(m["bell"], 0.38, 0.12, mute=m["mute"], crack=m["crack"], length=0.6, seed=s + 1, gain=0.7),
        (0.12, thump(150, 0.25, tau=0.04, seed=s + 2), 0.55),
        (0.0, cloth(0.3, 1000, 2800, peak=0.4, seed=s + 3), m["cloth"] * 0.5),
        (0.12, ash(0.3, s + 4), 1.0),
    ), 0.18, 2.0), d)
    d = 0.35
    out["hurt"] = (space(place(d,
        (0.0, keen(m["pitch"] * 1.06, m["pitch"] * 0.8, 0.3, s + 10) * env_swell(0.3, 0.02, 0.1), 1.0),
        toll(m["bell"], 0.3, 0.0, mute=m["mute"] + 0.1, crack=m["crack"], length=0.4, seed=s + 11, gain=0.35),
        toll(m["bell"] * 1.02, 0.28, 0.045, mute=m["mute"] + 0.1, crack=m["crack"], length=0.4, seed=s + 12, gain=0.25),
        (0.0, thump(170, 0.15, tau=0.03, seed=s + 13), 0.5),
        (0.0, ash(0.3, s + 14), 0.8),
    ), 0.15, 1.6), d)
    d = 1.4
    drops = bounce_times(0.4, 0.2, 0.6, 6)
    bounces = [(tm, mbell(m["bell"], 0.6, mute=min(0.95, m["mute"] + 0.1 * i), crack=m["crack"], length=0.5, seed=s + 30 + i),
                0.55 * 0.68 ** i) for i, tm in enumerate(drops)]
    out["death"] = (cathedral(place(d,
        (0.0, keen(m["pitch"], m["pitch"] * 0.55, 1.1, s + 20, depth=0.022) * shape(1.1, [(0, 0), (0.06, 1), (0.6, 0.6), (1.1, 0)]), 1.0),
        *bounces,
        (0.25, cloth(0.7, 1800, 500, peak=0.4, seed=s + 21), 0.25 + 0.3 * m["cloth"]),
        (0.35, thump(180, 0.3, tau=0.05, seed=s + 22), 0.3),
        (0.2, ash(1.0, s + 23), 0.7),
    ), 0.32), d)
    d = 0.4
    out["block"] = (space(place(d,
        (0.0, cloth(0.36, 800, 2400, peak=0.3, seed=s + 40), 0.4 + 0.5 * m["cloth"]),
        toll(m["bell"], 0.35, 0.04, mute=min(0.95, m["mute"] + 0.15), crack=m["crack"], length=0.7, seed=s + 41, gain=0.45),
        (0.04, thump(180, 0.12, tau=0.025, seed=s + 42), 0.3),
    ), 0.18, 1.8), d)
    d = 0.9
    sob = 1 + 0.35 * np.sin(TAU * 6.5 * t(0.8)) * shape(0.8, [(0, 0), (0.3, 1), (0.8, 0.4)])
    out["cast"] = (space(place(d,
        toll(m["bell"], 0.9, 0.0, mute=m["mute"], crack=m["crack"], length=1.0, seed=s + 50, gain=0.5),
        (0.08, keen(m["pitch"], m["pitch"] * 0.84, 0.8, s + 51) * sob * shape(0.8, [(0, 0), (0.12, 1), (0.8, 0)]), 0.6),
        (0.1, ash(0.7, s + 52), 0.6),
    ), 0.25, 2.4), d)
    return out


# ---------------------------------------------------------------------------
# Lantern Wake: a drifting caged flame and a hulking pallbearer
# ---------------------------------------------------------------------------
def lull_lantern(s):
    out = {}
    d = 0.6
    out["attack"] = (space(place(d,
        (0.0, flame(0.6, s, bright=1800, crack=0.3) * shape(0.6, [(0, 0.1), (0.22, 1), (0.6, 0)]), 0.7),
        (0.0, whoosh(0.32, 400, 1700, peak=0.6, seed=s + 1), 0.6),
        (0.22, glass(2800, 0.35, tau=0.22, seed=s + 2), 0.45),
        (0.23, clink(3600, s + 3, tau=0.04), 0.35),
        (0.22, thump(170, 0.2, tau=0.03, seed=s + 4), 0.4),
    ), 0.15, 1.6), d)
    d = 0.35
    gutter = flame(0.35, s + 10, bright=1200) * (0.6 + 0.4 * np.sign(np.sin(TAU * 14 * t(0.35))))
    out["hurt"] = (space(place(d,
        (0.004, glass(2600, 0.3, tau=0.09, seed=s + 11), 0.5),
        (0.03, glass(3100, 0.3, tau=0.08, seed=s + 12), 0.4),
        (0.07, glass(2900, 0.25, tau=0.07, seed=s + 13), 0.3),
        (0.0, al.lowpass(gutter, 2000) * env(0.35, 0.12), 0.6),
        (0.0, clank(1900, 0.2, tau=0.04, seed=s + 14), 0.3),
        (0.0, thump(180, 0.15, tau=0.03, seed=s + 15), 0.35),
    ), 0.14, 1.5), d)
    d = 1.6
    blow = sweep_lp(flame(0.6, s + 20, bright=3000, crack=0.4), 2400, 180) * shape(0.6, [(0, 0.3), (0.15, 1), (0.6, 0)])
    hiss = al.highpass(al.noise(1.0, s + 21), 3000) * shape(1.0, [(0, 0), (0.05, 1), (1.0, 0)])
    cage = [(tm, clink(f, s + 30 + i, tau=0.05), g) for i, (tm, f, g) in
            enumerate([(0.72, 3400, 0.5), (0.84, 3100, 0.35), (0.92, 3600, 0.25), (0.97, 3300, 0.15)])]
    out["death"] = (cathedral(place(d,
        (0.0, unit(blow), 0.8),
        (0.42, unit(hiss), 0.3),
        (0.55, shatter(0.8, 14, 2400, 6500, seed=s + 22, spread=0.3, tau=0.1), 0.5),
        *cage,
        (0.5, whisper(1.0, "u", "u", seed=s + 23) * shape(1.0, [(0, 0), (0.3, 1), (1.0, 0)]), 0.25),
    ), 0.3), d)
    d = 0.5
    hum = osc(B3 * (1 + 0.004 * np.sin(TAU * 5 * t(0.5))), 0.5) + 0.3 * osc(B4, 0.5)
    out["block"] = (space(place(d,
        (0.0, flame(0.5, s + 40, bright=500, crack=0.05) * shape(0.5, [(0, 0), (0.08, 1), (0.5, 0.2)]), 0.6),
        (0.0, hum * shape(0.5, [(0, 0), (0.08, 1), (0.5, 0)]), 0.25),
        (0.0, cloth(0.4, 700, 2000, peak=0.3, seed=s + 41), 0.4),
        (0.02, glass(2700, 0.3, tau=0.15, seed=s + 42), 0.15),
    ), 0.18, 1.8), d)
    d = 1.1
    sigh1 = voice(glide(D5, B4, 0.6, tau=0.15), 0.6, "u", vib_depth=0.008, breath=0.25, seed=s + 50) * shape(0.6, [(0, 0), (0.1, 1), (0.6, 0)])
    sigh2 = voice(glide(B4, Fs4, 0.6, tau=0.15), 0.6, "u", vib_depth=0.008, breath=0.25, seed=s + 51) * shape(0.6, [(0, 0), (0.1, 1), (0.6, 0)])
    out["cast"] = (space(place(d,
        (0.0, sigh1, 0.5),
        (0.42, sigh2, 0.45),
        (0.0, flame(1.1, s + 52, bright=700, crack=0.05) * shape(1.1, [(0, 0), (0.5, 1), (1.1, 0)]), 0.35),
        (0.05, glass(Fs6, 0.6, tau=0.35, seed=s + 53), 0.12),
        (0.47, glass(D6 * 2, 0.6, tau=0.35, seed=s + 54), 0.1),
    ), 0.3, 2.8), d)
    return out


def pall_bearer(s):
    out = {}
    d = 0.8
    out["attack"] = (space(place(d,
        (0.0, whoosh(0.42, 200, 900, q=1.2, peak=0.75, seed=s), 0.7),
        (0.38, thump(55, 0.42, drop=2.4, tau=0.2, seed=s + 1), 1.0),
        (0.38, clank(420, 0.3, tau=0.1, seed=s + 2), 0.45),
        (0.38, burst(0.15, lp=1800, hp=150, tau=0.025, seed=s + 3), 0.5),
        (0.41, wood(140, 0.3, tau=0.08, seed=s + 4), 0.45),
    ), 0.18, 2.0), d)
    d = 0.45
    out["hurt"] = (space(place(d,
        (0.0, wood(170, 0.35, tau=0.08, seed=s + 10), 0.8),
        (0.0, chain(0.3, 60, 1800, seed=s + 11, env_pts=[(0, 1), (0.3, 0)]), 0.3),
        (0.0, grunt(112, 88, 0.4, "o", 0.45, s + 12), 0.5),
        (0.0, thump(75, 0.25, tau=0.06, seed=s + 13), 0.6),
    ), 0.16, 1.8), d)
    d = 2.2
    out["death"] = (cathedral(place(d,
        (0.0, creak(0.85, 18, 6, body=(140, 330, 620, 1100), band=(300, 700), seed=s + 20)
         * shape(0.85, [(0, 0), (0.1, 1), (0.8, 1), (0.85, 0)]), 0.5),
        (0.0, grunt(105, 70, 0.8, "o", 0.5, s + 21), 0.35),
        (0.78, wood(95, 0.9, tau=0.28, seed=s + 22), 0.9),
        (0.78, thump(42, 1.0, drop=2.5, tau=0.45, seed=s + 23), 1.0),
        (0.8, chain(0.6, 70, 1700, seed=s + 24, env_pts=[(0, 1), (0.6, 0)]), 0.35),
        (0.85, grains(1.2, 900, lp=2200, hp=200, seed=s + 25, env_pts=[(0, 1), (1.2, 0)]), 0.3),
        (1.1, wood(120, 0.4, tau=0.1, seed=s + 26), 0.3),
    ), 0.3), d)
    d = 0.6
    out["block"] = (space(place(d,
        (0.0, creak(0.42, 25, 45, body=(160, 380, 700, 1250), band=(350, 900), seed=s + 30)
         * shape(0.42, [(0, 0), (0.05, 1), (0.42, 0.6)]), 0.55),
        (0.42, wood(150, 0.18, tau=0.08, seed=s + 31), 0.8),
        (0.42, thump(70, 0.18, tau=0.07, seed=s + 32), 0.7),
    ), 0.16, 1.8), d)
    d = 0.9
    out["cast"] = (space(place(d,
        (0.0, creak(0.7, 30, 12, body=(400, 800, 1500, 2300), band=(600, 1200), seed=s + 40)
         * shape(0.7, [(0, 0), (0.1, 1), (0.7, 0)]), 0.5),
        (0.1, grunt(98, 87, 0.75, "o", 0.45, s + 41), 0.5),
        (0.0, chain(0.5, 40, 1900, seed=s + 42, env_pts=[(0, 1), (0.5, 0)]), 0.2),
    ), 0.22, 2.4), d)
    return out


# ---------------------------------------------------------------------------
# Vesper Thieves: a candle-snuffing pilferer and a clapper-swinging brute
# ---------------------------------------------------------------------------
def candle_pilferer(s):
    out = {}
    d = 0.45
    snuff = al.highpass(al.noise(0.12, s), 4000) * env(0.12, 0.035)
    out["attack"] = (space(place(d,
        (0.0, whoosh(0.18, 1500, 6000, q=2.0, peak=0.7, seed=s + 1), 0.7),
        (0.12, clink(3200, s + 2, tau=0.04), 0.6),
        (0.13, snuff, 0.5),
        (0.12, thump(220, 0.12, tau=0.02, seed=s + 3), 0.35),
    ), 0.12, 1.4), d)
    d = 0.3
    yelp = voice(glide(640, 520, 0.2, tau=0.06), 0.2, "e", vib_depth=0.0, breath=0.35, seed=s + 10) * env_swell(0.2, 0.01, 0.06)
    out["hurt"] = (space(place(d,
        (0.0, yelp, 0.6),
        (0.0, cloth(0.25, 1600, 4000, peak=0.25, seed=s + 11), 0.5),
        (0.0, thump(210, 0.12, tau=0.025, seed=s + 12), 0.45),
    ), 0.12, 1.3), d)
    d = 1.3
    r = R(s + 20)
    glints = [(0.12 + 0.85 * r.random() ** 1.7, glass(r.uniform(3000, 6500), 0.35, tau=0.12, seed=s + 21 + i), r.uniform(0.15, 0.4))
              for i in range(26)]
    out["death"] = (cathedral(place(d,
        (0.0, al.highpass(al.noise(0.35, s + 50), 3000) * env(0.35, 0.1), 0.35),
        (0.0, voice(glide(600, 380, 0.4), 0.4, "e", "a", breath=0.4, seed=s + 51) * env_swell(0.4, 0.02, 0.12), 0.4),
        (0.22, thump(130, 0.4, tau=0.08, seed=s + 52), 0.6),
        (0.2, cloth(0.5, 1800, 600, peak=0.3, seed=s + 53), 0.35),
        *glints,
    ), 0.28), d)
    d = 0.4
    out["block"] = (space(place(d,
        (0.0, cloth(0.35, 1200, 3600, peak=0.4, seed=s + 60), 0.8),
        (0.05, grains(0.3, 1400, lp=6000, hp=1200, grain=0.0015, seed=s + 61, env_pts=[(0, 1), (0.3, 0)]), 0.3),
    ), 0.12, 1.4), d)
    d = 0.8
    r = R(s + 70)
    sparkle = np.zeros(N(0.7))
    for i in range(12):
        al.mix_at(sparkle, glass(r.uniform(3500, 7000), 0.4, tau=0.15, seed=s + 71 + i), r.uniform(0, 0.25), r.uniform(0.3, 1))
    sparkle = space(sparkle, 0.5, 1.2)[::-1]
    out["cast"] = (space(place(d,
        (0.0, whoosh(0.15, 1800, 6000, q=2, peak=0.6, seed=s + 80), 0.6),
        (0.14, creak(0.16, 70, 130, body=(1200, 2100, 3300, 4800), band=(1500, 3200), seed=s + 81), 0.35),
        (0.0, unit(sparkle)[-N(0.55):], 0.35),
        (0.55, thump(160, 0.12, tau=0.04, seed=s + 82), 0.5),
        (0.55, grains(0.12, 1500, lp=5000, hp=1000, seed=s + 83, env_pts=[(0, 1), (0.12, 0)]), 0.3),
    ), 0.15, 1.6), d)
    return out


def clapper_brute(s):
    out = {}
    d = 0.85
    out["attack"] = (space(place(d,
        (0.0, whoosh(0.4, 250, 1100, q=1.3, peak=0.75, seed=s), 0.7),
        (0.0, chain(0.42, 80, 2000, seed=s + 1, env_pts=[(0, 0.3), (0.35, 1), (0.42, 0.2)]), 0.35),
        (0.38, clank(180, 0.47, tau=0.3, seed=s + 2), 0.7),
        toll(D3, 0.47, 0.38, mute=0.55, crack=0.8, seed=s + 3, gain=0.55),
        (0.38, thump(60, 0.4, tau=0.12, seed=s + 4), 0.9),
    ), 0.18, 2.0), d)
    d = 0.4
    out["hurt"] = (space(place(d,
        toll(B3, 0.4, 0.0, mute=0.85, crack=0.5, seed=s + 10, gain=0.7),
        (0.0, grunt(142, 108, 0.32, "a", 0.5, s + 11), 0.4),
        (0.0, thump(85, 0.25, tau=0.06, seed=s + 12), 0.6),
    ), 0.16, 1.8), d)
    d = 2.0
    rolls = [(tm, mbell(B3, 0.5, mute=0.85, crack=0.5, length=0.6, seed=s + 30 + i), 0.5 * 0.75 ** i)
             for i, tm in enumerate([0.5, 0.74, 0.94, 1.1, 1.22, 1.31, 1.38])]
    out["death"] = (cathedral(place(d,
        (0.0, grunt(130, 75, 0.6, "a", 0.55, s + 20), 0.4),
        (0.0, chain(1.0, 90, 1900, seed=s + 21, env_pts=[(0, 1), (0.3, 0.8), (1.0, 0)]), 0.45),
        (0.2, clank(170, 0.6, tau=0.25, seed=s + 22), 0.5),
        (0.2, thump(68, 0.5, tau=0.12, seed=s + 23), 0.7),
        (0.35, thump(48, 0.7, tau=0.2, seed=s + 24), 0.9),
        *rolls,
    ), 0.3), d)
    d = 0.55
    out["block"] = (space(place(d,
        (0.0, creak(0.3, 40, 60, body=(300, 650, 1100, 1800), band=(400, 800), seed=s + 40), 0.4),
        (0.22, clank(600, 0.3, tau=0.1, seed=s + 41), 0.6),
        toll(B3, 0.33, 0.22, mute=0.9, crack=0.3, seed=s + 42, gain=0.4),
        (0.22, thump(90, 0.2, tau=0.05, seed=s + 43), 0.6),
    ), 0.16, 1.8), d)
    d = 0.9
    swings = [(0.28 * i, whoosh(0.3, 260 + 60 * i, 900 + 200 * i, q=1.3, peak=0.6, seed=s + 50 + i), 0.5 + 0.12 * i) for i in range(3)]
    out["cast"] = (space(place(d,
        *swings,
        (0.0, chain(0.9, 110, 2100, seed=s + 55, env_pts=[(0, 0.4), (0.6, 1), (0.9, 0)]), 0.4),
        (0.0, grunt(120, 135, 0.5, "a", 0.5, s + 56), 0.25),
    ), 0.18, 2.0), d)
    return out


# ---------------------------------------------------------------------------
# Knell Echoes: a bell-bodied rope toller and a glass echo shade
# ---------------------------------------------------------------------------
def rope_toller(s):
    out = {}
    d = 0.75
    out["attack"] = (space(place(d,
        (0.0, creak(0.3, 50, 90, body=(300, 700, 1300, 2200), band=(700, 1500), seed=s), 0.35),
        (0.0, whoosh(0.36, 300, 1400, peak=0.75, seed=s + 1), 0.6),
        toll(Fs3, 0.42, 0.33, mute=0.6, crack=0.2, seed=s + 2, gain=0.8),
        (0.33, thump(80, 0.35, tau=0.09, seed=s + 3), 0.7),
    ), 0.2, 2.2), d)
    d = 0.45
    out["hurt"] = (space(place(d,
        toll(B2, 0.45, 0.0, mute=0.55, crack=0.6, seed=s + 10, gain=0.8),
        (0.0, thump(90, 0.25, tau=0.06, seed=s + 11), 0.6),
        (0.0, grunt(140, 112, 0.3, "o", 0.5, s + 12), 0.25),
    ), 0.18, 2.0), d)
    d = 2.3
    out["death"] = (cathedral(place(d,
        toll(B2, 2.3, 0.0, mute=0.25, crack=1.0, length=1.8, seed=s + 20, gain=0.85),
        (0.0, burst(0.15, lp=6000, hp=600, tau=0.02, seed=s + 21), 0.6),
        (0.25, grains(1.3, 1200, lp=2500, hp=300, grain=0.006, seed=s + 22, env_pts=[(0, 0), (0.2, 1), (1.3, 0)]), 0.3),
        (0.3, creak(0.8, 40, 12, body=(300, 700, 1300, 2200), band=(600, 1200), seed=s + 23)
         * shape(0.8, [(0, 0), (0.1, 1), (0.8, 0)]), 0.25),
        (1.25, thump(62, 0.6, tau=0.15, seed=s + 24), 0.7),
        (1.25, mbell(Fs3, 0.6, mute=0.8, crack=0.3, seed=s + 25), 0.35),
    ), 0.35, 5.0), d)
    d = 0.55
    hum = mbell(B2, 0.55, mute=0.9, thunk=0.0, seed=s + 30) * np.minimum(1, t(0.55) / 0.05)
    out["block"] = (space(place(d,
        (0.0, creak(0.5, 30, 55, body=(300, 700, 1300, 2200), band=(500, 1200), seed=s + 31)
         * shape(0.5, [(0, 0), (0.05, 1), (0.45, 0.8), (0.5, 0)]), 0.55),
        (0.0, hum, 0.45),
        (0.3, thump(95, 0.2, tau=0.05, seed=s + 32), 0.4),
    ), 0.18, 2.0), d)
    d = 1.1
    out["cast"] = (space(place(d,
        (0.0, creak(0.32, 20, 40, body=(250, 600, 1100, 1900), band=(400, 1000), seed=s + 40), 0.4),
        (0.0, mbell(B2, 0.3, mute=0.4, crack=0.3, seed=s + 41)[::-1] * shape(0.3, [(0, 0), (0.3, 1)]), 0.3),
        toll(B2, 0.85, 0.25, mute=0.35, crack=0.35, length=1.3, seed=s + 42, gain=0.9),
        (0.25, thump(70, 0.3, tau=0.08, seed=s + 43), 0.5),
    ), 0.28, 3.0), d)
    return out


def echo_shade(s):
    out = {}
    d = 0.7
    out["attack"] = (space(place(d,
        (0.0, whoosh(0.15, 2000, 6000, q=2, peak=0.7, seed=s), 0.5),
        (0.1, echo(np.pad(glass(B5, 0.3, tau=0.18, seed=s + 1), (0, N(0.3))), 0.11, 0.5, 4), 0.8),
        (0.1, echo(np.pad(thump(200, 0.15, tau=0.03, seed=s + 2), (0, N(0.45))), 0.11, 0.4, 3), 0.4),
    ), 0.25, 2.4), d)
    d = 0.35
    r = R(s + 10)
    shiver = [(i * 0.025 + r.uniform(0, 0.01), glass(r.uniform(2200, 3400), 0.3, tau=0.06, seed=s + 11 + i), 0.5 - 0.06 * i) for i in range(5)]
    out["hurt"] = (space(echo(place(d, *shiver, (0.0, thump(220, 0.12, tau=0.03, seed=s + 20), 0.4)), 0.07, 0.35, 3), 0.2, 2.0), d)
    d = 2.0
    out["death"] = (cathedral(echo(place(d,
        (0.004, shatter(1.0, 40, 2000, 7000, seed=s + 30, spread=0.5, tau=0.15), 0.8),
        (0.0, ring_clang(B5, 0.8, tau=0.4, seed=s + 31), 0.4),
        (0.05, voice(glide(D6, B4, 1.0), 1.0, "i", "u", vib_depth=0.015, breath=0.4, seed=s + 32)
         * shape(1.0, [(0, 0), (0.1, 1), (1.0, 0)]), 0.3),
    ), 0.17, 0.55, 6), 0.4), d)
    d = 0.5
    x = t(0.5)
    hum = (np.sin(TAU * B5 * x) + np.sin(TAU * (B5 + 3.2) * x) + 0.5 * np.sin(TAU * D6 * x)) * shape(0.5, [(0, 0), (0.06, 1), (0.5, 0.3)])
    out["block"] = (space(place(d,
        (0.0, unit(hum), 0.5),
        (0.0, glass(B5 * 2, 0.4, tau=0.2, seed=s + 40), 0.4),
        (0.0, whoosh(0.3, 1500, 3500, peak=0.3, seed=s + 41), 0.25),
    ), 0.25, 2.4), d)
    d = 1.0
    swell = space(np.pad(glass(Fs6, 0.5, tau=0.4, seed=s + 50), (0, N(0.6))), 0.8, 1.2)[::-1][-N(0.55):]
    out["cast"] = (space(echo(place(d,
        (0.0, unit(swell) * shape(0.55, [(0, 0), (0.55, 1)]), 0.5),
        (0.55, glass(B5, 0.45, tau=0.25, seed=s + 51), 0.7),
        (0.55, glass(Fs6, 0.45, tau=0.2, seed=s + 52), 0.35),
    ), 0.12, 0.6, 4), 0.25, 2.4), d)
    return out


# ---------------------------------------------------------------------------
# Elites
# ---------------------------------------------------------------------------
def belfry_watchman(s):
    out = {}
    d = 0.75
    out["attack"] = (space(place(d,
        (0.0, whoosh(0.36, 300, 1500, peak=0.78, seed=s), 0.65),
        (0.29, clank(1100, 0.3, tau=0.08, seed=s + 1), 0.6),
        toll(F5, 0.45, 0.3, mute=0.4, crack=0.1, length=0.6, seed=s + 2, gain=0.4),
        (0.29, wood(220, 0.3, tau=0.06, seed=s + 3), 0.6),
        (0.29, thump(85, 0.35, tau=0.09, seed=s + 4), 0.7),
    ), 0.2, 2.2), d)
    d = 0.45
    out["hurt"] = (space(place(d,
        (0.0, glass(2400, 0.3, tau=0.1, seed=s + 10), 0.4),
        (0.02, clink(3000, s + 11, tau=0.05), 0.4),
        (0.0, cloth(0.3, 900, 2400, peak=0.2, seed=s + 12), 0.35),
        (0.0, grunt(150, 118, 0.35, "o", 0.5, s + 13), 0.5),
        (0.0, thump(100, 0.25, tau=0.05, seed=s + 14), 0.6),
    ), 0.18, 2.0), d)
    d = 2.3
    hiss = al.highpass(al.noise(0.9, s + 21), 2800) * shape(0.9, [(0, 0), (0.03, 1), (0.9, 0)])
    out["death"] = (cathedral(place(d,
        (0.0, grunt(150, 85, 0.7, "o", 0.5, s + 20), 0.4),
        (0.0, whoosh(0.42, 1600, 350, peak=0.6, seed=s + 22), 0.45),
        (0.4, shatter(1.0, 30, 2000, 6500, seed=s + 23, spread=0.35, tau=0.12), 0.7),
        (0.45, unit(hiss), 0.3),
        (0.45, flame(0.8, s + 24, bright=900, crack=0.5) * shape(0.8, [(0, 1), (0.8, 0)]), 0.3),
        toll(F5, 1.2, 0.72, mute=0.35, crack=0.1, length=1.0, seed=s + 25, gain=0.35),
        (0.7, wood(230, 0.3, tau=0.07, seed=s + 26), 0.5),
        (0.85, wood(250, 0.3, tau=0.06, seed=s + 27), 0.35),
        (0.95, wood(240, 0.3, tau=0.05, seed=s + 28), 0.2),
        (0.6, thump(62, 0.6, tau=0.15, seed=s + 29), 0.7),
    ), 0.32), d)
    d = 0.55
    out["block"] = (space(place(d,
        (0.0, creak(0.42, 35, 55, body=(900, 1700, 2700, 4000), band=(900, 2000), seed=s + 30)
         * shape(0.42, [(0, 0), (0.05, 1), (0.42, 0.3)]), 0.45),
        (0.05, glass(2700, 0.4, tau=0.2, seed=s + 31), 0.25),
        (0.0, flame(0.55, s + 32, bright=600, crack=0.05) * shape(0.55, [(0, 0), (0.1, 1), (0.55, 0.3)]), 0.4),
        (0.3, thump(110, 0.2, tau=0.04, seed=s + 33), 0.45),
    ), 0.18, 2.0), d)
    d = 1.0
    out["cast"] = (space(place(d,
        toll(Fs4, 0.6, 0.0, mute=0.45, crack=0.1, length=0.8, seed=s + 40, gain=0.6),
        toll(Fs4, 0.6, 0.32, mute=0.45, crack=0.1, length=0.8, seed=s + 41, gain=0.5),
        (0.55, ratchet(0.45, [0.0, 0.17, 0.34], f=3600, seed=s + 42), 0.4),
        (0.0, sub(B2, B2, 1.0, tau=2) * shape(1.0, [(0, 0), (0.3, 1), (1.0, 0)]), 0.15),
    ), 0.25, 2.6), d)
    d = 3.4
    ticks = ratchet(3.4, list(np.arange(0.1, 3.4, 0.5)), f=3400, seed=s + 50,
                    gain_fn=lambda i, tm: 0.5 if i % 2 else 0.8)
    out["intro"] = (cathedral(place(d,
        (0.0, creak(0.7, 20, 45, body=(900, 1700, 2700, 4000), band=(900, 2000), seed=s + 51)
         * shape(0.7, [(0, 0), (0.1, 1), (0.7, 0)]), 0.35),
        toll(B4, 2.0, 0.3, mute=0.45, crack=0.1, length=1.2, seed=s + 52, gain=0.6),
        toll(B4, 2.0, 1.0, mute=0.45, crack=0.1, length=1.2, seed=s + 53, gain=0.55),
        toll(Fs4, 1.7, 1.7, mute=0.4, crack=0.2, length=1.5, seed=s + 54, gain=0.65),
        (0.0, ticks, 0.25),
        (1.2, choir([B3, D4, Fs4], 2.2, "u", "o", per_note=2, seed=s + 55) * shape(2.2, [(0, 0), (1.5, 1), (2.2, 0.5)]), 0.45),
        (0.0, flame(3.4, s + 56, bright=500, crack=0.05) * shape(3.4, [(0, 0), (0.6, 0.5), (3.4, 0.3)]), 0.2),
    ), 0.35, 5.0), d)
    return out


def silent_verger(s):
    out = {}
    d = 0.8
    out["attack"] = (space(place(d,
        (0.0, whoosh(0.34, 260, 1200, peak=0.8, seed=s), 0.6),
        toll(B3, 0.5, 0.3, mute=0.92, crack=0.1, seed=s + 1, gain=0.9),
        (0.3, thump(80, 0.4, tau=0.1, seed=s + 2), 0.8),
        (0.3, wood(180, 0.3, tau=0.06, seed=s + 3), 0.35),
        (0.05, chain(0.6, 50, 2400, seed=s + 4, env_pts=[(0, 0.4), (0.3, 1), (0.6, 0)]), 0.25),
    ), 0.2, 2.2), d)
    d = 0.45
    out["hurt"] = (space(place(d,
        (0.0, grunt(132, 104, 0.4, "m", 0.3, s + 10, lp=900), 0.9),
        (0.0, chain(0.4, 70, 2200, seed=s + 11, env_pts=[(0, 1), (0.4, 0)]), 0.35),
        (0.0, thump(95, 0.25, tau=0.06, seed=s + 12), 0.6),
        (0.01, clank(700, 0.3, tau=0.06, seed=s + 13), 0.25),
    ), 0.18, 2.0), d)
    d = 2.3
    hiss = al.highpass(al.noise(1.3, s + 22), 2500) * shape(1.3, [(0, 0), (0.05, 1), (1.3, 0)])
    out["death"] = (cathedral(place(d,
        (0.0, grunt(130, 80, 0.9, "m", 0.4, s + 20, lp=900), 0.6),
        (0.0, chain(0.5, 120, 2200, seed=s + 21, env_pts=[(0, 1), (0.5, 0)]), 0.4),
        (0.3, clank(700, 0.5, tau=0.15, seed=s + 23), 0.5),
        (0.32, unit(hiss), 0.25),
        (0.32, crackle(1.3, 60, 3000, s + 24, env_pts=[(0, 1), (1.3, 0)]), 0.6),
        toll(B2, 1.7, 0.6, mute=0.8, crack=0.15, length=2.0, seed=s + 25, gain=0.8),
        (0.6, thump(55, 0.6, tau=0.15, seed=s + 26), 0.6),
        (0.55, cloth(0.9, 1400, 350, peak=0.4, seed=s + 27), 0.35),
    ), 0.34), d)
    d = 0.6
    out["block"] = (space(place(d,
        (0.0, whoosh(0.55, 300, 700, q=1.4, peak=0.5, seed=s + 30), 0.6),
        (0.0, creak(0.55, 25, 40, body=(700, 1400, 2300, 3500), band=(900, 1800), seed=s + 31)
         * shape(0.55, [(0, 0), (0.1, 1), (0.5, 0.6), (0.55, 0)]), 0.3),
        (0.52, chain(0.08, 200, 2500, seed=s + 32, env_pts=[(0, 1), (0.08, 0)]), 0.4),
        (0.1, al.highpass(al.noise(0.45, s + 33), 3500) * shape(0.45, [(0, 0), (0.2, 1), (0.45, 0)]), 0.12),
    ), 0.2, 2.2), d)
    d = 1.0
    out["cast"] = (space(place(d,
        (0.0, whoosh(0.45, 300, 800, peak=0.5, seed=s + 40), 0.5),
        (0.45, whoosh(0.45, 320, 850, peak=0.5, seed=s + 41), 0.5),
        (0.4, chain(0.12, 160, 2400, seed=s + 42, env_pts=[(0, 1), (0.12, 0)]), 0.35),
        (0.0, voice(B2, 1.0, "m", vib_depth=0.003, breath=0.1, seed=s + 43) * shape(1.0, [(0, 0), (0.4, 1), (1.0, 0)]), 0.45),
        (0.1, crackle(0.9, 40, 2800, s + 44), 0.5),
    ), 0.25, 2.6), d)
    d = 3.6
    swings = []
    for i in range(4):
        tm = 0.05 + 0.88 * i
        swings.append((tm, whoosh(0.8, 280 + 30 * (i % 2), 700 + 80 * (i % 2), q=1.4, peak=0.5, seed=s + 50 + i), 0.45))
        swings.append((tm + 0.8, chain(0.1, 200, 2500, seed=s + 60 + i, env_pts=[(0, 1), (0.1, 0)]), 0.3))
    smoke = al.highpass(al.noise(3.6, s + 70), 3000)
    out["intro"] = (cathedral(place(d,
        *swings,
        toll(B2, 2.6, 0.5, mute=0.85, crack=0.1, length=2.0, seed=s + 71, gain=0.7),
        toll(B2, 1.8, 1.6, mute=0.85, crack=0.1, length=2.0, seed=s + 72, gain=0.7),
        toll(C3, 0.9, 2.7, mute=0.8, crack=0.2, length=2.0, seed=s + 73, gain=0.8),
        (0.0, unit(smoke) * shape(3.6, [(0, 0), (1.0, 1), (3.6, 0.4)]), 0.06),
        (0.0, choir([B1, Fs2], 3.6, "m", per_note=2, seed=s + 74, breath=0.05) * shape(3.6, [(0, 0), (2.0, 1), (3.6, 0.6)]), 0.4),
    ), 0.35, 5.0), d)
    return out


def belfry_clock(s):
    out = {}

    def spring(f, seconds, seed):
        x = t(seconds)
        freq = f * (1 + 0.25 * np.sin(TAU * 11 * x) * np.exp(-x / 0.15))
        return unit(osc(freq, seconds) * env(seconds, 0.2, 0.002) + 0.3 * osc(freq * 2.7, seconds) * env(seconds, 0.08))

    d = 0.8
    out["attack"] = (space(place(d,
        (0.004, ratchet(0.25, list(np.geomspace(0.02, 0.2, 6) - 0.02), f=3000, seed=s), 0.45),
        toll(D4, 0.55, 0.25, mute=0.3, crack=0.35, length=0.8, seed=s + 1, gain=0.8),
        (0.25, clank(260, 0.4, tau=0.1, seed=s + 2), 0.5),
        (0.25, thump(80, 0.35, tau=0.08, seed=s + 3), 0.6),
    ), 0.2, 2.2), d)
    d = 0.45
    r = R(s + 10)
    out["hurt"] = (space(place(d,
        (0.0, ratchet(0.35, sorted(r.uniform(0, 0.28, 18)), f=2600, seed=s + 11), 0.45),
        (0.0, spring(185, 0.4, s + 12), 0.4),
        (0.0, clank(520, 0.3, tau=0.07, seed=s + 13), 0.45),
        (0.0, thump(100, 0.2, tau=0.05, seed=s + 14), 0.5),
    ), 0.18, 2.0), d)
    d = 2.5
    gaps = np.geomspace(0.12, 0.016, 60)
    times = np.concatenate([[0], np.cumsum(gaps)])
    times = times[times < 1.25]
    unwind = ratchet(1.4, list(times), f=3000, seed=s + 20, gain_fn=lambda i, tm: 0.5 + 0.5 * (1 - tm / 1.3))
    unwind = sweep_lp(unwind, 9000, 2500)
    r = R(s + 30)
    scatter = [(1.0 + r.uniform(0, 0.7), clink(r.uniform(1800, 4200), s + 31 + i, tau=0.05), r.uniform(0.15, 0.45)) for i in range(12)]
    out["death"] = (cathedral(place(d,
        (0.0, unit(unwind), 0.6),
        (0.0, whoosh(1.3, 2500, 500, q=2.5, peak=0.8, seed=s + 21), 0.25),
        *scatter,
        toll(B2, 1.2, 1.3, mute=0.2, crack=0.9, length=1.5, seed=s + 22, gain=0.85),
        (1.3, spring(120, 0.8, s + 23), 0.35),
        (1.3, thump(55, 0.7, tau=0.18, seed=s + 24), 0.7),
    ), 0.32), d)
    d = 0.5
    out["block"] = (space(place(d,
        (0.004, ratchet(0.2, [0.0, 0.06, 0.12], f=2800, seed=s + 40), 0.6),
        (0.18, clank(330, 0.32, tau=0.12, seed=s + 41), 0.7),
        (0.18, thump(85, 0.25, tau=0.06, seed=s + 42), 0.7),
    ), 0.18, 2.0), d)
    d = 0.9
    tt = np.zeros(N(0.9))
    for i, tm in enumerate([0.0, 0.2, 0.4, 0.6]):
        tk = tick(3800 if i % 2 == 0 else 2300, s + 50 + i, body=0.6)
        al.mix_at(tt, tk, tm, 0.8 if i % 2 == 0 else 0.6)
    out["cast"] = (space(place(d,
        (0.0, tt, 0.7),
        toll(Fs5, 0.3, 0.6, mute=0.3, crack=0.1, length=0.8, seed=s + 56, gain=0.45),
    ), 0.25, 2.6), d)
    d = 3.8
    gaps = np.geomspace(0.5, 0.2, 9)
    times = list(0.05 + np.concatenate([[0], np.cumsum(gaps)]))
    times = [x for x in times if x < 2.4]
    esc = np.zeros(N(3.8))
    for i, tm in enumerate(times):
        al.mix_at(esc, tick(3700 if i % 2 == 0 else 2200, s + 60 + i, body=0.6), tm, 0.7)
    chime = [toll(f, 1.6, 1.1 + 0.3 * i, mute=0.35, crack=0.15, length=1.0, seed=s + 70 + i, gain=0.45)
             for i, f in enumerate([C5, B4, F5, D5])]
    out["intro"] = (cathedral(place(d,
        (0.0, esc, 0.6),
        *chime,
        toll(B2, 1.25, 2.55, mute=0.3, crack=0.5, length=1.6, seed=s + 75, gain=1.0),
        toll(B1 * 2, 1.25, 2.55, mute=0.5, crack=0.2, length=1.6, seed=s + 76, gain=0.4),
        (2.55, thump(48, 1.2, tau=0.4, seed=s + 77), 0.7),
        (2.55, clank(200, 0.6, tau=0.2, seed=s + 78), 0.4),
    ), 0.35, 5.0), d)
    return out


def hush_abbess(s):
    out = {}
    halo = [B5, D6, Fs6, C5 * 2, A5, F5 * 2]
    d = 0.8
    out["attack"] = (space(place(d,
        (0.0, cloth(0.4, 600, 2200, peak=0.7, seed=s), 0.6),
        toll(A3, 0.5, 0.3, mute=0.95, crack=0.05, seed=s + 1, gain=0.9),
        (0.3, thump(90, 0.35, tau=0.08, seed=s + 2), 0.6),
        toll(halo[0], 0.4, 0.32, mute=0.9, seed=s + 3, gain=0.2),
        toll(halo[2], 0.4, 0.36, mute=0.9, seed=s + 4, gain=0.15),
    ), 0.22, 2.4), d)
    d = 0.45
    jingle = [toll(f, 0.4, 0.012 * i, mute=0.88, crack=0.05, length=0.5, seed=s + 10 + i, gain=0.25) for i, f in enumerate(halo)]
    out["hurt"] = (space(place(d,
        *jingle,
        (0.0, whisper(0.3, "a", "o", seed=s + 20) * env_swell(0.3, 0.012, 0.08), 0.6),
        (0.0, thump(120, 0.2, tau=0.04, seed=s + 21), 0.5),
    ), 0.2, 2.2), d)
    d = 2.5
    falls = [toll(f, 1.2, tm, mute=0.85, crack=0.1, length=0.8, seed=s + 30 + i, gain=0.4)
             for i, (tm, f) in enumerate(zip([0.2, 0.45, 0.65, 0.85, 1.0, 1.1], sorted(halo, reverse=True)))]
    ch = choir([B3 * glide(1, 0.82, 1.6), D4 * glide(1, 0.82, 1.6), F4 * glide(1, 0.82, 1.6)], 1.6, "a", "u", per_note=2, seed=s + 40)
    out["death"] = (cathedral(place(d,
        (0.0, ch * shape(1.6, [(0, 0), (0.08, 1), (1.6, 0)]), 0.6),
        *falls,
        (1.0, hush(1.4, s + 41) * shape(1.4, [(0, 0), (0.4, 1), (1.4, 0)]), 0.3),
        (0.0, thump(70, 0.6, tau=0.15, seed=s + 42), 0.4),
    ), 0.4), d)
    d = 0.6
    out["block"] = (space(place(d,
        (0.0, cloth(0.55, 500, 2000, peak=0.4, seed=s + 50), 0.6),
        (0.0, voice(B4, 0.55, "u", vib_depth=0.004, breath=0.2, seed=s + 51) * shape(0.55, [(0, 0), (0.2, 1), (0.55, 0)]), 0.4),
        toll(halo[1], 0.45, 0.05, mute=0.9, seed=s + 52, gain=0.15),
    ), 0.25, 2.6), d)
    d = 1.2
    gate = shape(1.2, [(0, 1), (1.0, 1), (1.08, 0), (1.2, 0)])
    out["cast"] = (space(place(d,
        (0.0, hush(1.05, s + 60) * shape(1.05, [(0, 0), (0.65, 1), (1.05, 0.2)]), 0.45),
        (0.45, choir([B3, D4, Fs4], 0.65, "o", per_note=2, seed=s + 61) * shape(0.65, [(0, 0), (0.15, 1), (0.55, 0.8), (0.65, 0)]), 0.6),
        toll(A3, 0.6, 0.48, mute=0.95, seed=s + 62, gain=0.5),
    ) * gate, 0.22, 2.4), d)
    d = 3.8
    r = R(s + 70)
    shimmer = [toll(halo[i % 6], 0.6, r.uniform(0.4, 2.6), mute=0.75, length=0.6, seed=s + 71 + i, gain=r.uniform(0.08, 0.18)) for i in range(10)]
    swell = choir([B2, Fs3, B3, D4], 3.2, "o", "a", per_note=2, seed=s + 80)
    lament = voice(np.where(t(1.6) < 0.8, D4, C4), 1.6, "a", vib_depth=0.008, breath=0.2, seed=s + 81)
    out["intro"] = (cathedral(place(d,
        (0.0, swell * shape(3.2, [(0, 0), (2.4, 1), (2.9, 0.8), (3.2, 0)]), 0.6),
        (1.4, lament * shape(1.6, [(0, 0), (0.4, 1), (1.4, 0.8), (1.6, 0)]), 0.25),
        *shimmer,
        (2.3, hush(1.4, s + 82) * shape(1.4, [(0, 0), (0.6, 1), (1.4, 0)]), 0.4),
    ), 0.42, 5.0), d)
    return out


# ---------------------------------------------------------------------------
# Bosses
# ---------------------------------------------------------------------------
def hollow_crown(s):
    """Final boss: a hovering silk shroud under an open crown of cold silver and void glass."""
    out = {}
    crown = [B4, C5, F5, Fs5, B5]
    d = 1.0
    scrape = sweep_bp(al.noise(0.3, s), 3800, 7200, 6) * shape(0.3, [(0, 0), (0.05, 1), (0.3, 0)])
    out["attack"] = (cathedral(place(d,
        (0.0, whoosh(0.45, 380, 3000, peak=0.85, seed=s + 1), 0.7),
        (0.12, unit(scrape), 0.35),
        toll(Fs2, 0.6, 0.4, mute=0.55, crack=0.45, length=1.2, seed=s + 2, gain=0.9),
        (0.4, thump(44, 0.6, drop=2.8, tau=0.3, seed=s + 3), 1.0),
        (0.37, choir([B2, F3], 0.5, "a", per_note=2, seed=s + 4) * shape(0.5, [(0, 0), (0.04, 1), (0.5, 0)]), 0.35),
        toll(F5, 0.5, 0.42, mute=0.6, crack=0.6, seed=s + 5, gain=0.2),
    ), 0.22, 3.0), d)
    d = 0.55
    cluster = [toll(f, 0.5, 0.012 * i, mute=0.5, crack=0.6, length=0.6, seed=s + 10 + i, gain=0.3) for i, f in enumerate(crown[:4])]
    out["hurt"] = (cathedral(place(d,
        *cluster,
        (0.0, voice(glide(300, 230, 0.45), 0.45, "a", "o", breath=0.5, seed=s + 20) * env_swell(0.45, 0.02, 0.14), 0.5),
        (0.0, thump(60, 0.4, tau=0.1, seed=s + 21), 0.8),
    ), 0.22, 3.0), d)
    d = 2.5
    r = R(s + 30)
    cascade = [toll(crown[i % 5] * 2 ** -(i // 5) * r.uniform(0.97, 1.03), 1.0, 0.12 + 0.11 * i + r.uniform(0, 0.04),
                    mute=0.45, crack=0.7, length=0.7, seed=s + 31 + i, gain=0.35 * (1 - i / 16)) for i in range(13)]
    fall = glide(1, 0.5, 2.2)
    ch = choir([B3 * fall, D4 * fall, F4 * fall], 2.2, "a", "u", per_note=3, seed=s + 50)
    wind = whoosh(0.9, 300, 2500, peak=0.95, seed=s + 51)
    out["death"] = (cathedral(place(d,
        (0.0, wind, 0.3),
        (0.8, shatter(1.0, 30, 2500, 7500, seed=s + 52, spread=0.4, tau=0.2), 0.45),
        *cascade,
        (0.82, ch * shape(2.2, [(0, 0), (0.06, 1), (1.2, 0.6), (1.68, 0)]), 1.0),
        (0.82, sub(70, 28, 1.6, tau=0.8), 0.7),
        (0.82, thump(40, 1.0, drop=3.0, tau=0.5, seed=s + 53), 0.9),
        toll(B1, 1.68, 0.82, mute=0.35, crack=0.6, length=2.4, seed=s + 54, gain=0.9),
    ), 0.45, 6.0), d)
    d = 0.7
    hum = (mbell(B3, 0.7, mute=0.4, thunk=0.0, seed=s + 60) + mbell(F4, 0.7, mute=0.4, thunk=0.0, seed=s + 61)) * np.minimum(1, t(0.7) / 0.05)
    out["block"] = (cathedral(place(d,
        (0.0, cloth(0.5, 400, 1800, peak=0.45, seed=s + 62), 0.6),
        (0.0, unit(hum), 0.5),
        (0.05, thump(70, 0.4, tau=0.1, seed=s + 63), 0.5),
    ), 0.25, 3.0), d)
    d = 1.2
    inhale = choir([B3, F4], 0.85, "a", "o", per_note=3, seed=s + 70)[::-1] * shape(0.85, [(0, 0), (0.85, 1)])
    out["cast"] = (cathedral(place(d,
        (0.0, inhale, 0.6),
        (0.0, sub(38, 58, 0.85, tau=5) * shape(0.85, [(0, 0), (0.85, 1)]), 0.6),
        (0.0, whisper(0.85, "o", "a", seed=s + 71) * shape(0.85, [(0, 0), (0.85, 1)]), 0.35),
        toll(B4, 0.4, 0.82, mute=0.5, crack=0.6, seed=s + 72, gain=0.45),
        toll(D5, 0.4, 0.83, mute=0.5, crack=0.6, seed=s + 73, gain=0.35),
        (0.82, thump(50, 0.38, tau=0.15, seed=s + 74), 0.7),
    ), 0.3, 4.0), d)
    d = 4.0
    r = R(s + 80)
    shimmer = [toll(r.choice([B5, F5 * 2, Fs5, C5 * 2]), 0.8, r.uniform(0.6, 3.2), mute=0.3, crack=0.3, length=0.6,
                    seed=s + 81 + i, gain=r.uniform(0.05, 0.12)) for i in range(12)]
    pad = choir([B2, Fs3, D4], 3.7, "o", "a", per_note=3, seed=s + 95)
    dim = choir([F3], 2.0, "a", per_note=3, seed=s + 96)
    out["intro"] = (cathedral(place(d,
        toll(B1, 3.9, 0.1, mute=0.3, crack=0.5, length=2.5, seed=s + 97, gain=1.0),
        (0.1, thump(40, 1.5, drop=2.0, tau=0.6, seed=s + 98), 0.6),
        toll(C2, 2.0, 2.0, mute=0.3, crack=0.6, length=2.5, seed=s + 99, gain=0.9),
        (2.0, thump(42, 1.5, drop=2.0, tau=0.6, seed=s + 100), 0.6),
        (0.3, pad * shape(3.7, [(0, 0), (2.8, 1), (3.7, 0.7)]), 0.55),
        (2.0, dim * shape(2.0, [(0, 0), (1.2, 1), (2.0, 0.7)]), 0.35),
        (0.0, sub(B1, B1, 4.0, tau=10) * shape(4.0, [(0, 0), (1.0, 1), (4.0, 0.6)]), 0.35),
        *shimmer,
    ), 0.45, 6.0), d)
    return out


def mourning_harp(s):
    """A hovering funerary harp: eight strings, a slate bow, a bell-bone striker, a ribbed shutter."""
    out = {}
    d = 0.9
    strum = [(0.025 * i, harp(f, 0.9, pos=0.15, bright=1.5, tau=0.9, seed=s + i), 0.5) for i, f in enumerate([B4, Fs4, D4, C4, B3])]
    out["attack"] = (cathedral(place(d,
        *strum,
        toll(F4, 0.75, 0.12, mute=0.8, crack=0.2, seed=s + 10, gain=0.6),
        (0.12, thump(70, 0.5, tau=0.12, seed=s + 11), 0.8),
        (0.12, wood(300, 0.3, tau=0.05, seed=s + 12), 0.35),
    ), 0.22, 3.0), d)
    d = 0.5
    r = R(s + 20)
    jangle = [(r.uniform(0, 0.025), harp(f, 0.5, pos=0.1, bright=1.6, tau=0.3, seed=s + 21 + i), 0.3)
              for i, f in enumerate([B3, C4, F4, Fs4, B4, C5, F5])]
    out["hurt"] = (cathedral(place(d,
        (0.0, unit(al.lowpass(al.soft_clip(unit(place(0.5, *jangle)), 1.6), 6000)), 0.8),
        (0.0, wood(180, 0.4, tau=0.07, seed=s + 30), 0.6),
        (0.0, thump(75, 0.3, tau=0.07, seed=s + 31), 0.5),
    ), 0.22, 3.0), d)
    d = 2.5
    snaps = [(tm, snap(f, 0.7, seed=s + 40 + i), 0.55) for i, (tm, f) in
             enumerate(zip([0.0, 0.18, 0.38, 0.6, 0.85, 1.1], [B5, Fs5, D5, B4, Fs4, C4]))]
    out["death"] = (cathedral(place(d,
        *snaps,
        (0.45, creak(1.2, 15, 6, body=(150, 360, 700, 1200), band=(250, 700), seed=s + 50)
         * shape(1.2, [(0, 0), (0.2, 1), (1.2, 0)]), 0.4),
        (1.3, harp(B2, 1.2, pos=0.3, tau=2.0, seed=s + 51), 0.7),
        (1.3, thump(50, 0.8, tau=0.25, seed=s + 52), 0.6),
        (0.2, choir([B3, Fs3], 1.6, "u", per_note=2, seed=s + 53) * shape(1.6, [(0, 0), (0.5, 1), (1.6, 0)]), 0.2),
    ), 0.42, 6.0), d)
    d = 0.6
    damped = [(0.06 + 0.008 * i, harp(f, 0.2, pos=0.3, tau=0.07, seed=s + 60 + i), 0.3) for i, f in enumerate([B3, D4, Fs4, B4, D5])]
    out["block"] = (cathedral(place(d,
        (0.0, creak(0.12, 60, 90, body=(250, 560, 1000, 1700), band=(400, 900), seed=s + 70), 0.35),
        (0.05, wood(240, 0.4, tau=0.06, seed=s + 71), 0.8),
        (0.05, thump(90, 0.3, tau=0.06, seed=s + 72), 0.6),
        *damped,
    ), 0.2, 2.6), d)
    d = 1.2
    arp = [(0.12 * i, harp(f, 1.2, pos=0.25, tau=2.2, seed=s + 80 + i), 0.45) for i, f in enumerate([B3, D4, Fs4, B4, C5])]
    body = place(1.2, *arp)
    out["cast"] = (cathedral(place(d,
        (0.0, echo(body, 0.09, 0.45, 5, darken=0.8), 0.8),
        (0.0, reverse_swell(harp(B4, 0.5, seed=s + 86), seconds=1.0)[-N(0.6):], 0.12),
        (0.3, choir([B3], 0.9, "u", per_note=2, seed=s + 87) * shape(0.9, [(0, 0), (0.4, 1), (0.9, 0)]), 0.15),
    ), 0.35, 4.0), d)
    d = 3.8
    notes = [(0.0, B2), (0.45, Fs3), (0.9, D4), (1.35, C4), (1.9, B3)]
    arp = [(tm, harp(f, 2.0, pos=0.27, tau=2.4, seed=s + 90 + i), 0.55) for i, (tm, f) in enumerate(notes)]
    roll = [(2.5 + 0.06 * i, harp(f, 1.3, pos=0.27, tau=2.4, seed=s + 100 + i), 0.45) for i, f in enumerate([B1 * 2, D3, F3, B3])]
    out["intro"] = (cathedral(place(d,
        *arp,
        *roll,
        (0.5, choir([B2, Fs3], 3.3, "u", "o", per_note=2, seed=s + 110) * shape(3.3, [(0, 0), (2.2, 1), (3.3, 0.6)]), 0.4),
        (2.5, sub(B1, B1, 1.3, tau=1.2), 0.3),
        (2.5, toll(F4, 1.3, 0.0, mute=0.85, seed=s + 111)[1], 0.25),
    ), 0.45, 6.0), d)
    return out


def last_witness(s):
    """A floating stone tribunal with a balance beam and two chained pans."""
    out = {}
    d = 0.95
    out["attack"] = (cathedral(place(d,
        (0.0, whoosh(0.2, 250, 900, peak=0.8, seed=s), 0.5),
        (0.16, wood(110, 0.6, tau=0.12, seed=s + 1), 0.9),
        (0.16, thump(46, 0.75, drop=2.6, tau=0.32, seed=s + 2), 1.0),
        (0.16, burst(0.2, lp=2200, hp=150, tau=0.03, seed=s + 3), 0.6),
        (0.2, chain(0.5, 90, 2600, seed=s + 4, env_pts=[(0, 1), (0.5, 0)]), 0.35),
        toll(C3, 0.75, 0.17, mute=0.75, crack=0.3, seed=s + 5, gain=0.45),
    ), 0.22, 3.0), d)
    d = 0.5
    out["hurt"] = (cathedral(place(d,
        (0.0, burst(0.1, lp=6000, hp=1500, tau=0.008, seed=s + 10), 0.8),
        (0.0, chain(0.45, 160, 2600, seed=s + 11, env_pts=[(0, 1), (0.45, 0)]), 0.45),
        (0.0, grains(0.4, 900, lp=2800, hp=300, seed=s + 12, env_pts=[(0, 1), (0.4, 0)]), 0.3),
        (0.0, thump(65, 0.35, tau=0.08, seed=s + 13), 0.8),
        toll(F4, 0.45, 0.01, mute=0.6, crack=0.7, seed=s + 14, gain=0.25),
    ), 0.22, 3.0), d)
    d = 2.5
    chunks = [(tm, thump(R(s + 30 + i).uniform(45, 95), 0.5, tau=0.08, seed=s + 30 + i), R(s + 50 + i).uniform(0.35, 0.65))
              for i, tm in enumerate([0.15, 0.3, 0.48, 0.7, 0.9, 1.15, 1.4])]
    pans = [(tm, clank(f, 0.4, tau=0.12, seed=s + 60 + i), g)
            for i, (tm, f, g) in enumerate([(0.8, 900, 0.45), (0.95, 1300, 0.35), (1.05, 900, 0.25), (1.12, 1300, 0.15)])]
    out["death"] = (cathedral(place(d,
        (0.0, burst(0.25, lp=5000, hp=250, tau=0.04, seed=s + 20), 0.9),
        (0.0, thump(42, 0.9, drop=2.6, tau=0.35, seed=s + 21), 1.0),
        (0.05, grains(2.3, 2200, lp=2000, hp=120, seed=s + 22, env_pts=[(0, 1), (0.8, 0.7), (2.3, 0)]), 0.45),
        *chunks,
        (0.5, burst(0.06, lp=7000, hp=1200, tau=0.006, seed=s + 23), 0.6),
        (0.5, wood(180, 0.4, tau=0.08, seed=s + 24), 0.6),
        *pans,
        (0.75, chain(0.8, 120, 2300, seed=s + 25, env_pts=[(0, 1), (0.8, 0)]), 0.3),
        toll(B1, 1.5, 1.0, mute=0.5, crack=0.6, length=2.0, seed=s + 26, gain=0.9),
    ), 0.45, 6.0), d)
    d = 0.65
    out["block"] = (cathedral(place(d,
        (0.0, creak(0.3, 22, 40, body=(140, 330, 600, 1000), band=(250, 600), seed=s + 70), 0.4),
        (0.1, thump(58, 0.5, tau=0.14, seed=s + 71), 0.9),
        (0.1, burst(0.1, lp=1400, hp=100, tau=0.025, seed=s + 72), 0.4),
        (0.12, chain(0.4, 120, 2600, seed=s + 73, env_pts=[(0, 1), (0.4, 0)]), 0.35),
    ), 0.22, 3.0), d)
    d = 1.2
    gavel = [(tm, wood(150, 0.35, tau=0.06, seed=s + 80 + i), 0.75) for i, tm in enumerate([0.42, 0.58, 0.74])]
    out["cast"] = (cathedral(place(d,
        (0.0, creak(0.5, 20, 8, body=(150, 360, 680, 1150), band=(300, 700), seed=s + 85)
         * shape(0.5, [(0, 0), (0.1, 1), (0.5, 0)]), 0.45),
        (0.05, chain(0.4, 80, 2500, seed=s + 86, env_pts=[(0, 0.5), (0.2, 1), (0.4, 0)]), 0.25),
        *gavel,
        (0.74, thump(52, 0.45, tau=0.12, seed=s + 87), 0.6),
        (0.76, choir([B2, F3], 0.44, "a", per_note=3, seed=s + 88) * shape(0.44, [(0, 0), (0.05, 1), (0.44, 0)]), 0.45),
    ), 0.3, 4.0), d)
    d = 3.9
    tally = [(0.2 + 0.35 * i, wood(160 + 6 * i, 0.4, tau=0.05, seed=s + 90 + i), 0.55) for i in range(5)]
    tally += [(0.2 + 0.35 * i, thump(90, 0.3, tau=0.05, seed=s + 95 + i), 0.4) for i in range(5)]
    out["intro"] = (cathedral(place(d,
        (0.0, creak(0.45, 16, 30, body=(150, 360, 680, 1150), band=(300, 700), seed=s + 100), 0.3),
        *tally,
        (2.1, wood(100, 0.8, tau=0.15, seed=s + 101), 0.9),
        (2.1, thump(42, 1.2, drop=2.6, tau=0.4, seed=s + 102), 1.0),
        toll(B1, 1.8, 2.1, mute=0.45, crack=0.5, length=2.2, seed=s + 103, gain=0.85),
        (2.12, chain(0.7, 120, 2500, seed=s + 104, env_pts=[(0, 1), (0.7, 0)]), 0.3),
        (1.0, choir([B2, D3, F3, B3], 2.9, "o", "a", per_note=2, seed=s + 105) * shape(2.9, [(0, 0), (1.1, 0.8), (1.3, 1), (2.9, 0.6)]), 0.5),
    ), 0.45, 6.0), d)
    return out


def still_engine(s):
    """The Underworks trial boss: an iron kiln with an open clockwork cavity and an emerald time weight."""
    out = {}
    d = 0.9
    steam = al.highpass(al.noise(0.3, s), 2200) * shape(0.3, [(0, 0), (0.05, 1), (0.3, 0)])
    out["attack"] = (space(place(d,
        (0.0, unit(steam), 0.2),
        (0.0, ratchet(0.28, list(np.cumsum(np.geomspace(0.07, 0.025, 6)) - 0.07), f=2800, seed=s + 1), 0.4),
        (0.28, clank(150, 0.6, tau=0.35, seed=s + 2), 0.8),
        (0.28, thump(50, 0.6, drop=2.5, tau=0.25, seed=s + 3), 1.0),
        toll(D3, 0.6, 0.29, mute=0.6, crack=0.3, seed=s + 4, gain=0.4),
    ), 0.2, 2.6), d)
    d = 0.5
    x = t(0.5)
    wobble = osc(55 * (1 + 0.04 * np.sin(TAU * 7 * x)), 0.5) * (1 + 0.5 * np.sin(TAU * 7 * x)) * env(0.5, 0.18)
    out["hurt"] = (space(place(d,
        (0.0, clank(330, 0.45, tau=0.2, seed=s + 10), 0.6),
        (0.03, clank(470, 0.4, tau=0.15, seed=s + 11), 0.45),
        (0.0, wobble, 0.5),
        (0.0, thump(70, 0.3, tau=0.07, seed=s + 12), 0.6),
    ), 0.2, 2.6), d)
    d = 2.5
    fw = glide(110, 28, 2.2)
    hum = sum(osc(fw * k, 2.2) / k for k in (1, 2, 3, 4, 5)) * shape(2.2, [(0, 1), (2.2, 0)])
    gaps = np.geomspace(0.07, 0.5, 9)
    times = np.concatenate([[0], np.cumsum(gaps)])
    times = [x for x in times if x < 2.0]
    breath = al.lowpass(al.noise(1.6, s + 20), 700) * shape(1.6, [(0, 0), (0.4, 1), (1.6, 0)])
    out["death"] = (cathedral(place(d,
        (0.0, unit(hum), 0.45),
        (0.0, ratchet(2.1, times, f=3000, seed=s + 21, gain_fn=lambda i, tm: 1 - tm / 2.4), 0.45),
        (0.2, unit(breath), 0.4),
        (1.95, clank(140, 0.55, tau=0.3, seed=s + 22), 0.8),
        (1.95, thump(45, 0.55, tau=0.25, seed=s + 23), 0.9),
        toll(B1, 0.55, 1.95, mute=0.5, crack=0.6, length=2.0, seed=s + 24, gain=0.7),
    ), 0.3, 5.0), d)
    d = 0.6
    out["block"] = (space(place(d,
        (0.0, creak(0.26, 40, 80, body=(1000, 1900, 2900, 4200), band=(1000, 2500), seed=s + 30), 0.4),
        (0.25, clank(260, 0.35, tau=0.25, seed=s + 31), 0.8),
        (0.25, thump(65, 0.35, tau=0.09, seed=s + 32), 0.8),
    ), 0.2, 2.6), d)
    d = 1.1
    swell = space(np.pad(glass(B5, 0.4, tau=0.4, seed=s + 40) + glass(Fs6, 0.4, tau=0.3, seed=s + 41), (0, N(0.6))), 0.8, 1.2)[::-1][-N(0.85):]
    out["cast"] = (space(place(d,
        (0.0, wood(130, 0.4, tau=0.09, seed=s + 42), 0.6),
        (0.0, clank(200, 0.3, tau=0.1, seed=s + 43), 0.35),
        (0.45, wood(105, 0.4, tau=0.09, seed=s + 44), 0.55),
        (0.45, clank(160, 0.3, tau=0.1, seed=s + 45), 0.3),
        (0.0, unit(swell) * shape(0.85, [(0, 0), (0.85, 1)]), 0.45),
        (0.85, glass(B5, 0.25, tau=0.3, seed=s + 46), 0.5),
        (0.85, glass(Fs6, 0.25, tau=0.25, seed=s + 47), 0.3),
    ), 0.25, 3.0), d)
    d = 4.0
    # Escapement speeding up from two ticks a second to about sixteen, filling the 3 s spin-up.
    counts = {k: abs(np.sum(np.geomspace(0.48, 0.06, k)) - 3.0) for k in range(8, 60)}
    gaps = np.geomspace(0.48, 0.06, min(counts, key=counts.get))
    times = [x for x in np.concatenate([[0.02], 0.02 + np.cumsum(gaps)]) if x < 3.05]
    fw = glide(34, 92, 3.1)
    spin = sum(osc(fw * k, 3.1) / k ** 1.2 for k in (1, 2, 3, 4, 6)) * shape(3.1, [(0, 0), (3.1, 1)])
    roar = sweep_lp(al.noise(3.1, s + 50), 250, 1600) * shape(3.1, [(0, 0), (3.1, 1)])
    out["intro"] = (cathedral(place(d,
        (0.0, ratchet(3.1, times, f=3000, seed=s + 51, gain_fn=lambda i, tm: 0.4 + 0.6 * tm / 3.1), 0.45),
        (0.0, unit(spin), 0.4),
        (0.0, unit(roar), 0.35),
        (3.1, clank(130, 0.9, tau=0.45, seed=s + 52), 0.9),
        (3.1, thump(42, 0.9, drop=2.6, tau=0.35, seed=s + 53), 1.0),
        toll(B1, 0.9, 3.1, mute=0.4, crack=0.5, length=2.0, seed=s + 54, gain=0.8),
        (3.1, al.highpass(al.noise(0.6, s + 55), 2200) * env(0.6, 0.15), 0.3),
    ), 0.3, 5.0), d)
    return out


# ---------------------------------------------------------------------------
# roster and main
# ---------------------------------------------------------------------------
# (display name, rank, encounter, builder). Size sets the low cut: small enemies stay light.
SIZE_CUT = {"small": 150, "medium": 70, "large": 32}
SIZE = {"Hollow Mourner": "small", "Veiled Mourner": "small", "Ashen Mourner": "small", "Candle Pilferer": "small",
        "Echo Shade": "small", "Latch Wraith": "medium", "Bell-Clasp": "medium", "Mute Pilgrim": "medium",
        "Veilwright": "medium", "Lull Lantern": "medium"}
ROSTER = [
    ("Latch Wraith", "normal", "hollow_watch", latch_wraith),
    ("Bell-Clasp", "normal", "hollow_watch", bell_clasp),
    ("Mute Pilgrim", "normal", "hollow_procession", mute_pilgrim),
    ("Knell Effigy", "normal", "hollow_procession", knell_effigy),
    ("Knellbearer", "normal", "hollow_duet", knellbearer),
    ("Veilwright", "normal", "hollow_duet", veilwright),
    ("Hollow Mourner", "normal", "dirge_mourners", lambda s: mourner("hollow", s)),
    ("Veiled Mourner", "normal", "dirge_mourners", lambda s: mourner("veiled", s)),
    ("Ashen Mourner", "normal", "dirge_mourners", lambda s: mourner("ashen", s)),
    ("Lull Lantern", "normal", "lantern_wake", lull_lantern),
    ("Pall Bearer", "normal", "lantern_wake", pall_bearer),
    ("Candle Pilferer", "normal", "vesper_thieves", candle_pilferer),
    ("Clapper Brute", "normal", "vesper_thieves", clapper_brute),
    ("Rope Toller", "normal", "knell_echoes", rope_toller),
    ("Echo Shade", "normal", "knell_echoes", echo_shade),
    ("Chain Regent", "elite", "hollow_elite", chain_regent),
    ("Belfry Watchman", "elite", "belfry_watchman", belfry_watchman),
    ("Silent Verger", "elite", "silent_verger", silent_verger),
    ("Belfry Clock", "elite", "tower_clock", belfry_clock),
    ("The Hush Abbess", "elite", "hush_abbess", hush_abbess),
    ("Hollow Crown", "boss", "hollow_crown", hollow_crown),
    ("The Mourning Harp", "boss", "mourning_harp", mourning_harp),
    ("The Last Witness", "boss", "last_witness", last_witness),
    ("The Still Engine", "boss", "still_engine (Underworks trial, no act)", still_engine),
]
CUES = ["attack", "hurt", "death", "block", "cast", "intro"]


def main():
    outdir = sys.argv[1] if len(sys.argv) > 1 else "godot/assets/audio/enemies"
    only = set(sys.argv[2:])
    rows, bad = [], []
    for name, rank, enc, build in ROSTER:
        sl = slug(name)
        if only and sl not in only:
            continue
        seed = zlib.crc32(sl.encode()) % 100000
        cues = build(seed)
        expected = CUES if rank != "normal" else CUES[:5]
        assert sorted(cues) == sorted(expected), (name, sorted(cues))
        for cue in expected:
            sig, seconds = cues[cue]
            final = master(sig, cue, seconds, SIZE_CUT[SIZE.get(name, "large")])
            path = os.path.join(outdir, sl, cue + ".ogg")
            write_ogg(path, final, quality=6)
            dec = decode(path)[:len(final)]
            peak, rms, jump, issues = check(dec)
            rows.append((sl, cue, len(dec) / RATE, peak, rms, centroid(dec), issues))
            if issues:
                bad.append((sl, cue, issues))
    print(f"{'slug':22s} {'cue':7s} {'len s':>6s} {'peak':>6s} {'rms':>6s} {'centroid':>8s} issues")
    for sl, cue, length, peak, rms, cent, issues in rows:
        print(f"{sl:22s} {cue:7s} {length:6.2f} {peak:6.1f} {rms:6.1f} {cent:8.0f} {','.join(issues)}")
    print(f"{len(rows)} files, {len(bad)} with issues")
    for item in bad:
        print("ISSUE", item)


if __name__ == "__main__":
    main()
