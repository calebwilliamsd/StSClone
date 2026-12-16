"""Synthesize a sound set for every enemy that can appear in act 1, the Tideworks.

Usage (from the repo root):
    /home/claude/bpyenv/bin/python art/audio/enemies_act1.py godot/assets/audio/enemies

Writes <outdir>/<slug>/<cue>.ogg (mono, 44.1 kHz, Vorbis q6), where slug is the
enemy's display name lower-cased with every run of non-alphanumerics turned into
an underscore. Cues: attack, hurt, death, block, cast, plus intro for elites and
bosses.

Everything is built from oscillators, filtered noise and simple physical models:
- struck metal, glass, wood and bone are sums of exponentially damped modes
  (inharmonic plate, bell and free-bar ratios, with beating doublets),
- splashes are shaped noise bursts through falling filters plus Minnaert bubbles
  (short rising sine chirps),
- creaks and hull groans are stick-slip impulse trains exciting body resonances,
- growls and moans are jittered band-limited saws through vowel formants,
- gurgles are filtered noise gated by a slow random envelope, with bubble trains,
- chains are clusters of tiny high metal ticks.
The Tideworks direction is D minor, wet and dark, so bells are tuned around D and
the rooms are long, low-passed synthetic halls. All seeds are fixed.
"""
import os
import re
import subprocess
import sys
import tempfile
import zlib

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import audiolib as A  # noqa: E402

R = A.RATE
TAU = 2 * np.pi

CUE_RANGE = {
    "attack": (0.4, 1.0), "hurt": (0.25, 0.6), "death": (0.8, 2.5),
    "block": (0.3, 0.7), "cast": (0.5, 1.2), "intro": (1.5, 4.0),
}
CUE_RMS = {"attack": -15.0, "hurt": -15.0, "block": -15.5, "cast": -16.5, "death": -17.0, "intro": -17.0}


def slug(name):
    return re.sub(r"[^a-z0-9]+", "_", name.lower()).strip("_")


def seed_of(*parts):
    return zlib.crc32("/".join(str(p) for p in parts).encode()) & 0x7FFFFFFF


# ---- basics -------------------------------------------------------------
def n_of(sec):
    return int(round(sec * R))


def tt(sec):
    return np.arange(n_of(sec)) / R


def wn(sec, seed=0):
    return np.random.default_rng(seed).uniform(-1, 1, n_of(sec))


def buf(sec):
    return np.zeros(n_of(sec))


def put(target, src, at, gain=1.0):
    """Add src into target at `at` seconds; the added part always ends with a short fade, so a
    source cut by its own buffer or by the end of the target never leaves a step."""
    i = int(round(at * R))
    if i >= len(target):
        return target
    seg = np.array(src[:len(target) - i], dtype=float) * gain
    k = min(len(seg), n_of(0.008))
    seg[len(seg) - k:] *= np.linspace(1, 0, k)
    target[i:i + len(seg)] += seg
    return target


def expenv(sec, tau, att=0.002):
    x = tt(sec)
    return np.exp(-x / tau) * np.minimum(1.0, x / max(att, 1e-5))


def smooth_noise(sec, rate, seed):
    """Band-limited random control signal around zero, unit RMS."""
    s = A.lowpass(wn(sec + 0.05, seed), rate, order=2)[:n_of(sec)]
    return s / (np.sqrt(np.mean(s ** 2)) + 1e-9)


def hp(sig, f, order=2):
    return A.highpass(sig, f, order)


def lp(sig, f, order=2):
    return A.lowpass(sig, f, order)


def bp(sig, f, q=2.0):
    return A.bandpass(sig, f, q)


def band(sig, lo, hi):
    return A.lowpass(A.highpass(sig, lo, 2), hi, 2)


def geo(f0, f1, sec, shape=1.0):
    x = np.linspace(0, 1, n_of(sec)) ** shape
    return f0 * (f1 / f0) ** x


def osc(freq):
    return np.sin(TAU * np.cumsum(freq) / R)


def tvfilter(sig, fcurve, kind="lp", q=2.0, block=1024):
    """Time-varying FFT filter by overlapped windowed blocks."""
    hop = block // 2
    win = 0.5 - 0.5 * np.cos(TAU * np.arange(block) / block)
    n = len(sig)
    padded = np.concatenate([np.zeros(hop), sig, np.zeros(block)])
    out = np.zeros(len(padded))
    f = np.fft.rfftfreq(block, 1 / R)
    for i in range(0, n + hop, hop):
        seg = padded[i:i + block]
        if len(seg) < block:
            break
        fc = float(fcurve[min(max(i - hop + hop, 0), n - 1)])
        if kind == "lp":
            g = 1 / np.sqrt(1 + (f / fc) ** 4)
        elif kind == "hp":
            g = 1 / np.sqrt(1 + (fc / np.maximum(f, 1e-3)) ** 4)
        else:
            bw = fc / q
            g = 1 / np.sqrt(1 + ((f - fc) / (bw / 2)) ** 4)
        out[i:i + block] += np.fft.irfft(np.fft.rfft(seg * win) * g, block)
    return out[hop:hop + n]


def room(sig, sec=1.4, damping=2200, mix=0.25, seed=11, predelay=0.0):
    """Mono convolution reverb from the shared synthetic hall IR."""
    sig = np.array(sig, dtype=float)
    k = min(len(sig), n_of(0.01))
    sig[len(sig) - k:] *= np.linspace(1, 0, k)
    ir = A.reverb_ir(sec, damping, seed, stereo=False)
    if predelay:
        ir = np.concatenate([np.zeros(n_of(predelay)), ir])
    wet = A.convolve(sig, ir)
    out = wet * mix
    out[:len(sig)] += sig * (1 - mix)
    return out


# ---- sources ------------------------------------------------------------
def modes(spec, sec, seed=0, att=0.0006):
    x = tt(sec)
    r = np.random.default_rng(seed)
    out = np.zeros_like(x)
    for f, a, tau in spec:
        if f <= 0 or f >= R / 2.1:
            continue
        out += a * np.sin(TAU * f * x + r.random() * TAU) * np.exp(-x / tau)
    return out * np.minimum(1.0, x / att)


def click(sec=0.006, hpf=2500, seed=0):
    return hp(wn(sec, seed) * expenv(sec, sec / 4, 0.0002), hpf)


PLATE = [1.0, 1.59, 2.14, 2.30, 2.65, 2.92, 3.16, 3.50, 4.10, 4.62, 5.12, 5.93]
BAR = [1.0, 2.756, 5.404, 8.933, 13.34]
WOOD = [1.0, 2.57, 4.1, 5.9]
BELLR = [(0.5, 0.55, 1.6), (1.0, 1.0, 1.0), (1.19, 0.5, 0.9), (1.5, 0.35, 0.75), (2.0, 0.6, 0.6),
         (2.52, 0.25, 0.45), (2.66, 0.22, 0.4), (3.01, 0.18, 0.35), (4.1, 0.12, 0.25), (5.4, 0.08, 0.18),
         (6.8, 0.05, 0.12)]


def metal(f0, sec, tau=0.4, bright=0.7, ratios=PLATE, seed=0, doublet=0.0, grit=0.0, hit=0.5, spread=0.008):
    """Struck metal: damped inharmonic modes plus an impact click and optional rust grit."""
    r = np.random.default_rng(seed)
    spec = []
    for i, q in enumerate(ratios):
        f = f0 * q * (1 + r.uniform(-spread, spread))
        a = r.uniform(0.55, 1.0) * bright ** i
        ti = tau / (1 + 0.32 * i)
        spec.append((f, a, ti))
        if doublet:
            spec.append((f + r.uniform(0.3, doublet), a * 0.7, ti * 1.1))
    s = modes(spec, sec, seed)
    s /= np.max(np.abs(s)) + 1e-9
    s = s + hit * pad(click(0.008, min(6000, f0 * 6), seed + 1), sec)
    if grit:
        g = band(wn(sec, seed + 2), 1800, 7000) * expenv(sec, tau * 0.25, 0.001)
        s = s + grit * g
    return s


def bellsig(f0, sec, decay=1.0, bright=1.0, seed=0, doublet=1.2, crack=0.0, crack_rate=37.0):
    """Cast bell with beating partial doublets; crack adds a buzzing rattle to the upper partials."""
    r = np.random.default_rng(seed)
    x = tt(sec)
    low = np.zeros_like(x)
    high = np.zeros_like(x)
    for ratio, amp, life in BELLR:
        a = amp * (bright if ratio > 2 else 1.0)
        f = f0 * ratio
        if f >= R / 2.1:
            continue
        env = np.exp(-x / (life * decay))
        tone = np.sin(TAU * f * x + r.random() * TAU) + 0.6 * np.sin(TAU * (f + r.uniform(0.2, doublet)) * x + r.random() * TAU)
        (high if ratio > 1.6 else low)[:] += a * tone * env / 1.6
    if crack:
        rattle = np.clip(np.sin(TAU * crack_rate * x + 0.3 * smooth_noise(sec, 8, seed + 3)) * 3, -1, 1)
        high = high * (1 - crack + crack * (0.5 + 0.5 * rattle))
    s = (low + high) * np.minimum(1.0, x * 600)
    return s / (np.max(np.abs(s)) + 1e-9)


def glass(f0, sec, tau=0.8, seed=0, bright=0.8):
    r = np.random.default_rng(seed)
    spec = []
    for i, q in enumerate(BAR):
        f = f0 * q * (1 + r.uniform(-0.004, 0.004))
        spec.append((f, bright ** i, tau / (1 + 0.8 * i)))
        spec.append((f * 1.0012 + 0.7, 0.5 * bright ** i, tau / (1 + 0.8 * i)))
    s = modes(spec, sec, seed, att=0.0002)
    s /= np.max(np.abs(s)) + 1e-9
    return s + 0.25 * pad(click(0.004, 5000, seed + 1), sec)


def knock(f0, sec=0.25, tau=0.05, seed=0, ratios=WOOD, hit=0.6):
    r = np.random.default_rng(seed)
    spec = [(f0 * q * (1 + r.uniform(-0.02, 0.02)), r.uniform(0.6, 1) * 0.7 ** i, tau / (1 + 0.6 * i))
            for i, q in enumerate(ratios)]
    s = modes(spec, sec, seed)
    s /= np.max(np.abs(s)) + 1e-9
    return s + hit * pad(lp(click(0.01, 600, seed + 1), 5000), sec)


def thump(sec=0.4, f0=120, f1=42, tau=0.10, seed=0, noise_lp=500):
    x = tt(sec)
    f = f1 + (f0 - f1) * np.exp(-x / 0.035)
    s = osc(f) * np.exp(-x / tau) * np.minimum(1.0, x / 0.0015)
    nz = lp(wn(sec, seed) * expenv(sec, 0.018, 0.0005), noise_lp)
    return s + 0.6 * nz / (np.max(np.abs(nz)) + 1e-9)


def sub(sec, f0, f1, tau, att=0.01):
    x = tt(sec)
    f = f1 + (f0 - f1) * np.exp(-x / (sec * 0.35))
    return osc(f) * np.exp(-x / tau) * np.minimum(1.0, x / att)


def pad(sig, sec):
    out = np.zeros(n_of(sec))
    m = min(len(sig), len(out))
    out[:m] = sig[:m]
    return out


def bubble(f, tau=None, rise=0.5):
    tau = tau if tau else 0.012 * (700 / f) ** 0.6
    sec = tau * 6
    x = tt(sec)
    freq = f * (1 + rise * (1 - np.exp(-x / (tau * 1.5))))
    return osc(freq) * np.exp(-x / tau) * np.minimum(1.0, x / 0.0006)


def bubbles(sec, count, flo, fhi, seed, start=0.0, gain_decay=None, amp=0.5):
    r = np.random.default_rng(seed)
    out = buf(sec)
    for k in range(count):
        at = start + r.uniform(0, max(1e-3, sec - start)) ** 1.0
        if gain_decay:
            g = np.exp(-(at - start) / gain_decay)
        else:
            g = 1.0
        f = np.exp(r.uniform(np.log(flo), np.log(fhi)))
        put(out, bubble(f, rise=r.uniform(0.2, 0.9)), at, amp * g * r.uniform(0.3, 1.0))
    return out


def splash(sec, size=1.0, seed=0, bright=3500, drops=10):
    """Water impact: a broadband slap that darkens as it falls, plus droplets and bubbles."""
    x = tt(sec)
    body = wn(sec, seed)
    env = (1 - np.exp(-x / 0.003)) * (np.exp(-x / (0.06 * size)) + 0.25 * np.exp(-x / (0.25 * size)))
    s = tvfilter(body * env, geo(bright * 1.6, bright * 0.25, sec, 0.5), "lp")
    s = hp(s, 120)
    s /= np.max(np.abs(s)) + 1e-9
    s += bubbles(sec, drops, 500 / size, 2600 / size, seed + 5, start=0.02, gain_decay=0.3 * size, amp=0.35)
    return s


def gurgle(sec, center=450, rate=11, seed=0, depth=1.0, bub=20, flo=250, fhi=1100):
    x = tt(sec)
    nz = bp(wn(sec, seed), center, 1.4)
    gate = np.maximum(0, smooth_noise(sec, rate, seed + 1)) ** 1.6
    s = nz / (np.max(np.abs(nz)) + 1e-9) * (1 - depth + depth * gate / (gate.max() + 1e-9))
    s = s + bubbles(sec, bub, flo, fhi, seed + 2, amp=0.6)
    return s * np.minimum(1.0, x / 0.01)


def whoosh(sec, f0, f1, seed=0, q=1.6, peak=0.6, shape=2.0):
    x = np.linspace(0, 1, n_of(sec))
    env = (x / peak) ** shape * np.exp(shape * (1 - x / peak))
    env /= env.max()
    s = tvfilter(wn(sec, seed) * env, geo(f0, f1, sec), "bp", q)
    return s / (np.max(np.abs(s)) + 1e-9)


def creak(sec, rate0, rate1, res, seed=0, jitter=0.25, amp_env=None):
    """Stick-slip: an irregular impulse train exciting short body resonances."""
    r = np.random.default_rng(seed)
    n = n_of(sec)
    imp = np.zeros(n)
    tcur = 0.0
    while True:
        frac = tcur / sec
        rate = rate0 * (rate1 / rate0) ** frac
        tcur += (1.0 / rate) * (1 + jitter * r.uniform(-1, 1))
        i = int(tcur * R)
        if i >= n:
            break
        imp[i] += r.uniform(0.5, 1.0)
    if amp_env is not None:
        imp *= amp_env[:n]
    ir = modes(res, 0.08, seed + 1, att=0.0001)
    s = A.convolve(imp, ir)[:n]
    return s / (np.max(np.abs(s)) + 1e-9)


def chain(sec, count, seed=0, f_lo=2000, f_hi=5500, start=0.0, spread=None, tau=0.035, amp_curve=None):
    r = np.random.default_rng(seed)
    out = buf(sec)
    span = spread if spread else sec - start
    times = np.sort(start + r.uniform(0, 1, count) ** 1.3 * span)
    for k, at in enumerate(times):
        f = np.exp(r.uniform(np.log(f_lo), np.log(f_hi)))
        link = modes([(f, 1, tau), (f * 1.53, 0.6, tau * 0.7), (f * 2.41, 0.35, tau * 0.5)], tau * 5, seed + 10 + k, att=0.0002)
        g = r.uniform(0.3, 1.0) * (amp_curve(at) if amp_curve else 1.0)
        put(out, link, at, g)
    return out


def crackle(sec, density, lo, hi, seed=0, grain=0.004, env=None):
    """Sparse random impulses through a short noise grain: shell, barnacle and stone crunch."""
    r = np.random.default_rng(seed)
    n = n_of(sec)
    imp = np.zeros(n)
    count = max(1, int(density * sec))
    pos = r.integers(0, n, count)
    amp = r.uniform(0.15, 1.0, count) ** 2 * r.choice([-1.0, 1.0], count)
    if env is not None:
        amp *= env[pos]
    np.add.at(imp, pos, amp)
    g = wn(grain, seed + 1) * expenv(grain, grain / 4, 0.0001)
    s = band(A.convolve(imp, g)[:n], lo, hi)
    return s / (np.max(np.abs(s)) + 1e-9)


def growl(sec, f0, formants, seed=0, jitter=0.04, rough=0.35, breath=0.15, fcurve=None, rough_rate=45):
    """Voice-like source: jittered band-limited saw plus breath through vowel formants."""
    n = n_of(sec)
    base = fcurve if fcurve is not None else np.full(n, float(f0))
    f = base * (1 + jitter * smooth_noise(sec, 18, seed))
    ph = TAU * np.cumsum(f) / R
    top = int(min(90, (R / 2.3) / max(f.max(), 1)))
    src = np.zeros(n)
    for k in range(1, top + 1):
        src += np.sin(k * ph) / k
    src += breath * wn(sec, seed + 1) * 3
    am = 1 + rough * smooth_noise(sec, rough_rate, seed + 2) * 0.5
    src *= np.clip(am, 0, None)
    out = np.zeros(n)
    for fc, g, q in formants:
        out += g * bp(src, fc, q)
    return out / (np.max(np.abs(out)) + 1e-9)


def env_ar(sec, a, r_tau, hold=0.0):
    x = tt(sec)
    up = np.minimum(1.0, x / max(a, 1e-4))
    down = np.where(x > a + hold, np.exp(-(x - a - hold) / r_tau), 1.0)
    return up * down


def swell(sec, peak_at, shape=2.0):
    x = np.linspace(0, 1, n_of(sec))
    p = peak_at / sec
    env = (x / p) ** shape * np.exp(shape * (1 - x / p))
    return env / env.max()


def fadeout(sig, sec):
    sig = sig.copy()
    k = min(len(sig), n_of(sec))
    sig[-k:] *= np.linspace(1, 0, k) ** 1.5
    return sig


def mix(parts, sec):
    out = buf(sec)
    for sig, at, g in parts:
        put(out, sig, at, g)
    return out


def norm(sig):
    return sig / (np.max(np.abs(sig)) + 1e-9)


# Vowel formant sets (center Hz, gain, q) used by growls and moans.
VOWEL_OO = [(320, 1.0, 3.0), (800, 0.45, 4.0), (2400, 0.12, 5.0)]
VOWEL_OH = [(450, 1.0, 3.0), (850, 0.6, 4.0), (2500, 0.12, 5.0)]
VOWEL_AH = [(700, 1.0, 3.0), (1150, 0.7, 4.0), (2600, 0.18, 5.0)]
VOWEL_UH = [(560, 1.0, 3.0), (1000, 0.5, 4.0), (2400, 0.12, 5.0)]


# ---- finishing ----------------------------------------------------------
def limiter(sig, ceiling=1.0, window=0.008):
    """Look-ahead peak limiter: block peak envelope, gain smoothed so no sample exceeds the ceiling."""
    w = max(2, n_of(window))
    n = len(sig)
    nb = -(-n // w)
    a = np.pad(np.abs(sig), (0, nb * w - n)).reshape(nb, w).max(axis=1)
    pkb = np.maximum(a, np.maximum(np.r_[0.0, a[:-1]], np.r_[a[1:], 0.0]))
    g = np.minimum(1.0, ceiling / np.maximum(np.repeat(pkb, w)[:n], 1e-12))
    h = w // 2
    g = np.convolve(np.pad(g, (h, h), mode="edge"), np.ones(2 * h + 1) / (2 * h + 1), mode="valid")
    return sig * g


def finish(sig, cue, rms_target=None, peak_db=-1.2):
    lo, hi = CUE_RANGE[cue]
    sig = np.asarray(sig, dtype=float)
    sig = hp(sig, 28, order=2)
    sig -= np.mean(sig)
    peak = np.max(np.abs(sig)) + 1e-12
    k = n_of(0.01)
    env = np.convolve(np.abs(sig), np.ones(k) / k, mode="same")
    loud = np.nonzero(env > peak * 10 ** (-50 / 20))[0]
    end = (loud[-1] + n_of(0.02)) if len(loud) else len(sig)
    end = int(np.clip(end, n_of(lo + 0.01), n_of(hi - 0.012)))
    sig = pad(sig, end / R)
    tail = min(0.35, max(0.03, 0.22 * end / R))
    sig = fadeout(sig, tail)
    k = n_of(0.003)
    sig[:k] *= np.linspace(0, 1, k) ** 2
    target = CUE_RMS[cue] if rms_target is None else rms_target
    base = A.normalize(sig, peak_db)
    ceiling = 10 ** (peak_db / 20)
    for drive in np.arange(0.0, 8.01, 0.5):
        sig = limiter(base * 10 ** (drive / 20), ceiling)
        if A.rms_db(sig) >= target - 0.5:
            break
    sig = A.normalize(sig, peak_db)
    over = A.rms_db(sig) - (target + 1.5)
    if over > 0:
        sig *= 10 ** (-min(over, peak_db + 2.6) / 20)
    sig[0] = 0.0
    sig[-1] = 0.0
    return sig


def decode(path):
    raw = subprocess.run(["ffmpeg", "-loglevel", "error", "-i", path, "-f", "f32le", "-ac", "1", "-ar", str(R), "-"],
                         check=True, capture_output=True).stdout
    return np.frombuffer(raw, dtype="<f4").astype(float)


def write_ogg(path, sig, quality=6):
    """Like audiolib.write_ogg, but bit-exact so reruns give byte-identical files (no random Ogg serial)."""
    os.makedirs(os.path.dirname(os.path.abspath(path)), exist_ok=True)
    with tempfile.NamedTemporaryFile(suffix=".wav", delete=False) as tmp:
        A.write_wav(tmp.name, sig)
    try:
        subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", tmp.name, "-c:a", "libvorbis", "-q:a", str(quality),
                        "-fflags", "+bitexact", "-flags:a", "+bitexact", path], check=True)
    finally:
        os.unlink(tmp.name)


def write_cue(path, sig):
    write_ogg(path, sig, quality=6)
    dec = decode(path)
    peak = 20 * np.log10(np.max(np.abs(dec)) + 1e-12)
    if peak > -0.6:
        write_ogg(path, sig * 10 ** ((-1.0 - peak) / 20), quality=6)
        dec = decode(path)
    return dec


# ==== the enemies =========================================================
# Each builder returns {cue: raw signal}. finish() trims, fades and levels.

# -- Sentinels: Corroded Beadle (rusted bronze and stone), Sexton of Glass ---
def corroded_beadle(s):
    out = {}
    hit = metal(196, 0.9, tau=0.22, bright=0.62, seed=s + 1, grit=0.5, doublet=1.5)
    out["attack"] = room(mix([
        (whoosh(0.26, 300, 1400, s + 2, q=1.3, peak=0.75), 0.0, 0.5),
        (hit, 0.24, 0.85),
        (thump(0.4, 140, 48, 0.08, s + 3), 0.24, 0.9),
        (crackle(0.3, 260, 1500, 6000, s + 4, env=expenv(0.3, 0.06)), 0.25, 0.25),
    ], 0.9), 0.9, 2000, 0.16, s + 5)
    out["hurt"] = room(mix([
        (metal(262, 0.4, tau=0.11, bright=0.55, seed=s + 6, grit=0.8, doublet=2.0), 0.0, 0.8),
        (thump(0.3, 110, 55, 0.06, s + 7), 0.0, 0.6),
        (growl(0.28, 85, VOWEL_UH, s + 8, rough=0.8) * env_ar(0.28, 0.02, 0.07), 0.02, 0.35),
        (crackle(0.25, 400, 2000, 7000, s + 9, env=expenv(0.25, 0.05)), 0.0, 0.3),
    ], 0.45), 0.6, 2000, 0.14, s + 10)
    death = mix([
        (metal(196, 1.2, tau=0.35, bright=0.6, seed=s + 11, grit=0.6, doublet=1.5), 0.0, 0.8),
        (thump(0.5, 120, 40, 0.12, s + 12), 0.0, 0.8),
        (metal(233, 0.8, tau=0.2, bright=0.55, seed=s + 13, grit=0.6), 0.34, 0.55),
        (metal(174, 0.8, tau=0.18, bright=0.5, seed=s + 14, grit=0.6), 0.52, 0.5),
        (crackle(1.4, 180, 400, 4000, s + 15, env=swell(1.4, 0.55, 1.5)), 0.2, 0.45),
        (thump(0.7, 90, 32, 0.22, s + 16, noise_lp=300), 0.78, 1.0),
        (bellsig(147, 1.6, decay=0.6, bright=0.4, seed=s + 17, crack=0.5) * env_ar(1.6, 0.25, 0.4), 0.05, 0.25),
    ], 2.0)
    out["death"] = room(death, 1.6, 1900, 0.28, s + 18)
    out["block"] = room(mix([
        (tvfilter(wn(0.25, s + 19) * swell(0.25, 0.18), geo(700, 2600, 0.25), "bp", 3), 0.0, 0.35),
        (metal(220, 0.45, tau=0.15, bright=0.5, seed=s + 20, grit=0.4, hit=0.8), 0.2, 0.8),
        (thump(0.3, 100, 50, 0.05, s + 21), 0.2, 0.7),
    ], 0.6), 0.6, 2000, 0.14, s + 22)
    hum = bellsig(147, 1.0, decay=0.55, bright=0.5, seed=s + 23, crack=0.6)
    out["cast"] = room(mix([
        (hum, 0.0, 0.7),
        (tvfilter(wn(1.0, s + 24) * env_ar(1.0, 0.15, 0.2), geo(500, 1800, 1.0), "bp", 6), 0.0, 0.2),
        (metal(392, 0.4, tau=0.12, bright=0.5, seed=s + 25, grit=0.4), 0.0, 0.45),
    ], 1.0), 1.0, 2100, 0.2, s + 26)
    return out


def sexton_of_glass(s):
    out = {}
    out["attack"] = room(mix([
        (whoosh(0.3, 400, 2600, s + 1, q=1.4, peak=0.8), 0.0, 0.45),
        (glass(1174.7, 0.8, tau=0.45, seed=s + 2), 0.27, 0.65),
        (glass(1760, 0.6, tau=0.3, seed=s + 3), 0.275, 0.35),
        (thump(0.4, 130, 46, 0.08, s + 4), 0.27, 0.8),
        (crackle(0.2, 500, 3000, 9000, s + 5, env=expenv(0.2, 0.03)), 0.27, 0.3),
    ], 1.0), 1.1, 2600, 0.2, s + 6)
    out["hurt"] = room(mix([
        (crackle(0.2, 900, 2500, 10000, s + 7, env=expenv(0.2, 0.03)), 0.0, 0.6),
        (glass(1396.9, 0.5, tau=0.2, seed=s + 8), 0.0, 0.5),
        (glass(2093, 0.45, tau=0.15, seed=s + 9), 0.03, 0.35),
        (glass(1661, 0.4, tau=0.12, seed=s + 10), 0.07, 0.25),
        (thump(0.25, 120, 60, 0.05, s + 11), 0.0, 0.5),
    ], 0.5), 0.8, 2600, 0.16, s + 12)
    sec = 2.6
    shards = buf(sec)
    r = np.random.default_rng(s + 13)
    for k in range(34):
        at = 0.05 + r.uniform(0, 1) ** 1.7 * 1.6
        f = np.exp(r.uniform(np.log(1300), np.log(5200)))
        put(shards, glass(f, 0.4, tau=r.uniform(0.05, 0.18), seed=s + 100 + k), at, r.uniform(0.15, 0.6) * np.exp(-at / 0.9))
    out["death"] = room(mix([
        (crackle(0.35, 1400, 2000, 11000, s + 14, env=expenv(0.35, 0.08)), 0.0, 0.7),
        (shards, 0.0, 0.8),
        (thump(0.6, 110, 36, 0.16, s + 15), 0.0, 0.9),
        (crackle(1.0, 150, 300, 3000, s + 16, env=expenv(1.0, 0.3)), 0.45, 0.4),
        (thump(0.6, 80, 32, 0.2, s + 17, noise_lp=300), 0.6, 0.8),
        (glass(587.3, 2.0, tau=1.0, seed=s + 18) * env_ar(2.0, 0.002, 0.7), 0.04, 0.3),
    ], sec), 2.2, 2400, 0.3, s + 19)
    x = tt(0.6)
    shimmer = sum(np.sin(TAU * f * x + 0.15 * np.sin(TAU * 6.5 * x)) for f in (1174.7, 1760.0, 2349.3)) * swell(0.6, 0.12, 1.4)
    out["block"] = room(mix([
        (norm(shimmer), 0.0, 0.35),
        (glass(1567, 0.5, tau=0.3, seed=s + 20), 0.08, 0.5),
        (thump(0.35, 110, 50, 0.06, s + 21), 0.08, 0.8),
        (metal(311, 0.35, tau=0.08, bright=0.4, seed=s + 22, hit=0.9), 0.08, 0.35),
    ], 0.65), 0.8, 2600, 0.18, s + 23)
    out["cast"] = room(glass_harmonica(1.15, [587.3, 880.0, 1174.7, 1396.9], s + 24) * 0.8
                       + pad(glass(2349.3, 1.15, tau=0.5, seed=s + 25), 1.15) * 0.15, 1.6, 2800, 0.3, s + 26)
    sec = 3.6
    intro = mix([
        (glass_harmonica(3.2, [293.7, 440.0, 587.3, 698.5, 1174.7], s + 27, rise=1.4), 0.0, 0.7),
        (bellsig(293.7, 2.4, decay=1.3, bright=0.9, seed=s + 28, doublet=2.0), 1.35, 0.45),
        (glass(1174.7, 2.0, tau=0.9, seed=s + 29), 1.35, 0.4),
        (thump(0.8, 90, 30, 0.25, s + 30, noise_lp=250), 1.35, 0.9),
        (crackle(1.4, 90, 300, 2500, s + 31, env=swell(1.4, 0.5)), 0.0, 0.25),
    ], sec)
    out["intro"] = room(intro, 2.6, 2500, 0.35, s + 32)
    return out


def glass_harmonica(sec, freqs, seed, rise=0.4):
    """Bowed-glass tone: pure partials with slow tremolo and a breathy edge, swelling in."""
    r = np.random.default_rng(seed)
    x = tt(sec)
    out = np.zeros_like(x)
    for i, f in enumerate(freqs):
        trem = 1 + 0.25 * np.sin(TAU * r.uniform(3.5, 6.0) * x + r.random() * TAU)
        out += np.sin(TAU * f * x + 0.002 * f * np.sin(TAU * 4.7 * x)) * trem * (0.8 ** i)
        out += 0.3 * np.sin(TAU * f * 2.0 * x) * (0.7 ** i)
    out = norm(out) + 0.08 * bp(wn(sec, seed + 1), freqs[0] * 2, 4)
    return out * swell(sec, rise, 1.3)


# -- Rooks: Gutter Chime (light bronze wing-blades), Lead Talon (heavy lead) --
def flutter(sec, rate, seed, center=1200, q=1.0):
    x = tt(sec)
    beat = (0.5 + 0.5 * np.sin(TAU * rate * x + 0.6 * smooth_noise(sec, 6, seed))) ** 3
    return norm(bp(wn(sec, seed + 1), center, q) * beat)


def gutter_chime(s):
    out = {}
    out["attack"] = room(mix([
        (flutter(0.3, 24, s + 1, 1800) * swell(0.3, 0.2), 0.0, 0.4),
        (whoosh(0.16, 1500, 5000, s + 2, q=2.5, peak=0.8), 0.14, 0.5),
        (metal(1318.5, 0.4, tau=0.12, bright=0.8, ratios=BAR, seed=s + 3, hit=0.4), 0.27, 0.55),
        (bellsig(1760, 0.45, decay=0.25, bright=1.0, seed=s + 4), 0.28, 0.35),
        (thump(0.15, 260, 120, 0.03, s + 5, noise_lp=2000), 0.27, 0.35),
    ], 0.6), 0.7, 3000, 0.14, s + 6)
    out["hurt"] = room(mix([
        (bellsig(1975.5, 0.35, decay=0.15, seed=s + 7), 0.0, 0.4),
        (bellsig(2349.3, 0.35, decay=0.12, seed=s + 8), 0.025, 0.35),
        (bellsig(1661.2, 0.35, decay=0.14, seed=s + 9), 0.05, 0.3),
        (growl(0.22, 560, [(1400, 1, 4), (2900, 0.6, 5)], s + 10, jitter=0.08,
               fcurve=geo(620, 480, 0.22)) * env_ar(0.22, 0.01, 0.06), 0.0, 0.5),
        (flutter(0.3, 30, s + 11, 2000) * expenv(0.3, 0.1), 0.0, 0.25),
    ], 0.42), 0.6, 3000, 0.12, s + 12)
    sec = 1.4
    jangle = buf(sec)
    r = np.random.default_rng(s + 13)
    for k in range(12):
        at = r.uniform(0, 0.9) ** 1.4
        put(jangle, bellsig(np.exp(r.uniform(np.log(1400), np.log(3200))), 0.5, decay=0.18, seed=s + 200 + k),
            at, 0.4 * np.exp(-at / 0.5))
    out["death"] = room(mix([
        (growl(0.45, 600, [(1300, 1, 4), (2800, 0.5, 5)], s + 14, jitter=0.1,
               fcurve=geo(700, 300, 0.45)) * env_ar(0.45, 0.01, 0.15), 0.0, 0.45),
        (flutter(0.6, 22, s + 15, 1600) * expenv(0.6, 0.25), 0.0, 0.3),
        (jangle, 0.05, 0.8),
        (metal(880, 0.5, tau=0.1, bright=0.7, seed=s + 16, hit=0.7), 0.55, 0.5),
        (thump(0.3, 200, 90, 0.05, s + 17, noise_lp=1500), 0.55, 0.4),
        (bellsig(1174.7, 0.8, decay=0.4, seed=s + 18), 0.75, 0.25),
    ], sec), 1.2, 3000, 0.22, s + 19)
    out["block"] = room(mix([
        (flutter(0.25, 28, s + 20, 1900) * swell(0.25, 0.1), 0.0, 0.45),
        (tvfilter(wn(0.18, s + 21) * swell(0.18, 0.12), geo(3000, 7000, 0.18), "bp", 4), 0.1, 0.4),
        (metal(1046.5, 0.3, tau=0.08, bright=0.8, ratios=BAR, seed=s + 22), 0.2, 0.45),
    ], 0.5), 0.6, 3000, 0.12, s + 23)
    cast = mix([(bellsig(f, 0.6, decay=0.35, seed=s + 24 + i), 0.12 * i, 0.4) for i, f in
                enumerate([1760.0, 1396.9, 1174.7, 880.0])], 1.0)
    cast += pad(flutter(1.0, 20, s + 30, 1500) * swell(1.0, 0.3), 1.0) * 0.2
    out["cast"] = room(cast, 1.4, 2800, 0.25, s + 31)
    return out


def lead_talon(s):
    out = {}
    rake = mix([(whoosh(0.09, 3000, 900, s + 40 + k, q=3, peak=0.4), 0.07 * k, 0.5) for k in range(3)], 0.4)
    lead = lp(metal(150, 0.5, tau=0.07, bright=0.45, seed=s + 1, hit=0.9), 1800)
    out["attack"] = room(mix([
        (flutter(0.35, 13, s + 2, 900) * swell(0.35, 0.25), 0.0, 0.45),
        (rake, 0.24, 0.55),
        (lead, 0.26, 0.7),
        (thump(0.35, 130, 50, 0.07, s + 3), 0.26, 0.8),
    ], 0.75), 0.8, 2400, 0.14, s + 4)
    out["hurt"] = room(mix([
        (lp(metal(170, 0.35, tau=0.06, bright=0.4, seed=s + 5, hit=1.0), 1600), 0.0, 0.7),
        (thump(0.3, 120, 55, 0.06, s + 6), 0.0, 0.6),
        (growl(0.3, 300, [(900, 1, 4), (2100, 0.5, 5)], s + 7, jitter=0.07, rough=0.8,
               fcurve=geo(340, 250, 0.3)) * env_ar(0.3, 0.015, 0.08), 0.02, 0.55),
    ], 0.45), 0.6, 2400, 0.12, s + 8)
    out["death"] = room(mix([
        (growl(0.7, 300, [(850, 1, 4), (2000, 0.5, 5)], s + 9, jitter=0.1, rough=0.9,
               fcurve=geo(360, 120, 0.7)) * env_ar(0.7, 0.02, 0.22), 0.0, 0.5),
        (flutter(0.8, 10, s + 10, 800) * expenv(0.8, 0.35), 0.0, 0.35),
        (lp(metal(130, 0.6, tau=0.12, bright=0.4, seed=s + 11, hit=1.0), 1500), 0.55, 0.7),
        (thump(0.6, 100, 34, 0.14, s + 12), 0.55, 1.0),
        (lp(metal(185, 0.4, tau=0.08, bright=0.4, seed=s + 13, hit=1.0), 1500), 0.78, 0.45),
        (thump(0.4, 110, 45, 0.08, s + 14), 0.78, 0.5),
    ], 1.5), 1.3, 2200, 0.22, s + 15)
    out["block"] = room(mix([
        (flutter(0.3, 14, s + 16, 900) * swell(0.3, 0.12), 0.0, 0.5),
        (lp(metal(160, 0.35, tau=0.07, bright=0.45, seed=s + 17, hit=1.0), 1800), 0.17, 0.7),
        (thump(0.3, 110, 55, 0.05, s + 18), 0.17, 0.6),
    ], 0.55), 0.6, 2400, 0.12, s + 19)
    hone = buf(1.0)
    for k, at in enumerate([0.05, 0.42]):
        x = tt(0.32)
        scrape = tvfilter(wn(0.32, s + 50 + k) * swell(0.32, 0.18), geo(1800, 4200, 0.32), "bp", 6)
        ring = metal(1250 + 180 * k, 0.32, tau=0.15, bright=0.6, ratios=BAR, seed=s + 60 + k, hit=0.0) * np.minimum(1, x / 0.15)
        put(hone, norm(scrape) * 0.6 + ring * 0.35, at)
    hone += pad(growl(0.8, 220, [(800, 1, 4), (1900, 0.5, 5)], s + 20, rough=0.9) * swell(0.8, 0.55, 2.5), 1.0) * 0.4
    out["cast"] = room(hone, 1.0, 2400, 0.2, s + 21)
    return out


# -- Reef: Shellback (reef shell, coral, shell clubs), Reef Darter (needle fish) --
def shellback(s):
    out = {}
    out["attack"] = room(mix([
        (whoosh(0.25, 250, 900, s + 1, q=1.2, peak=0.8), 0.0, 0.4),
        (thump(0.45, 110, 38, 0.11, s + 2), 0.22, 1.0),
        (crackle(0.25, 1200, 1500, 7000, s + 3, env=expenv(0.25, 0.04)), 0.22, 0.5),
        (knock(520, 0.2, 0.03, s + 4, ratios=[1, 1.9, 3.3, 4.7]), 0.22, 0.4),
        (splash(0.5, 0.7, s + 5, 2500, 8), 0.23, 0.35),
    ], 0.8), 0.9, 1900, 0.16, s + 6)
    out["hurt"] = room(mix([
        (crackle(0.2, 1500, 1500, 8000, s + 7, env=expenv(0.2, 0.03)), 0.0, 0.6),
        (knock(610, 0.2, 0.025, s + 8, ratios=[1, 1.9, 3.3, 4.7]), 0.0, 0.5),
        (growl(0.3, 105, VOWEL_UH, s + 9, rough=0.7, breath=0.3) * env_ar(0.3, 0.02, 0.08), 0.02, 0.55),
        (thump(0.25, 100, 55, 0.05, s + 10), 0.0, 0.5),
    ], 0.45), 0.6, 1900, 0.14, s + 11)
    out["death"] = room(mix([
        (crackle(0.9, 700, 800, 7000, s + 12, env=expenv(0.9, 0.3)), 0.0, 0.6),
        (growl(0.7, 100, VOWEL_OH, s + 13, rough=0.8, breath=0.3, fcurve=geo(115, 70, 0.7)) * env_ar(0.7, 0.03, 0.25), 0.0, 0.55),
        (knock(480, 0.3, 0.04, s + 14, ratios=[1, 1.9, 3.3, 4.7]), 0.35, 0.45),
        (knock(390, 0.3, 0.04, s + 15, ratios=[1, 1.9, 3.3, 4.7]), 0.52, 0.4),
        (thump(0.6, 90, 32, 0.16, s + 16), 0.6, 0.9),
        (splash(1.0, 1.4, s + 17, 1800, 16), 0.6, 0.6),
    ], 1.9), 1.5, 1800, 0.26, s + 18)
    out["block"] = room(mix([
        (crackle(0.3, 500, 400, 2500, s + 19, env=swell(0.3, 0.18)), 0.0, 0.5),
        (knock(440, 0.25, 0.04, s + 20, ratios=[1, 1.9, 3.3, 4.7]), 0.2, 0.6),
        (thump(0.3, 95, 48, 0.06, s + 21), 0.2, 0.7),
    ], 0.55), 0.6, 1900, 0.13, s + 22)
    rattle = buf(1.0)
    r = np.random.default_rng(s + 23)
    for k in range(26):
        at = 0.05 + r.uniform(0, 0.65)
        put(rattle, knock(np.exp(r.uniform(np.log(800), np.log(1900))), 0.08, 0.012, s + 300 + k,
                          ratios=[1, 2.2, 3.6], hit=0.3), at, r.uniform(0.2, 0.6))
    out["cast"] = room(rattle * pad(swell(1.0, 0.45, 1.3), 1.0)
                       + pad(gurgle(1.0, 380, 9, s + 24, bub=12), 1.0) * 0.35, 1.2, 1900, 0.2, s + 25)
    return out


def reef_darter(s):
    out = {}
    out["attack"] = room(mix([
        (whoosh(0.16, 900, 5200, s + 1, q=2.2, peak=0.85, shape=3), 0.0, 0.6),
        (click(0.004, 3500, s + 2), 0.15, 0.6),
        (knock(1900, 0.1, 0.012, s + 3, ratios=[1, 2.4, 3.9], hit=0.5), 0.15, 0.45),
        (splash(0.35, 0.45, s + 4, 4200, 6), 0.16, 0.35),
    ], 0.5), 0.6, 2600, 0.12, s + 5)
    x = tt(0.25)
    squeal = osc(geo(1350, 820, 0.25) * (1 + 0.03 * np.sin(TAU * 28 * x))) * env_ar(0.25, 0.01, 0.06)
    out["hurt"] = room(mix([
        (squeal, 0.0, 0.4),
        (splash(0.3, 0.35, s + 6, 3800, 5), 0.0, 0.6),
        (thump(0.15, 260, 140, 0.03, s + 7, noise_lp=2500), 0.0, 0.4),
    ], 0.35), 0.6, 2600, 0.12, s + 8)
    flops = mix([(splash(0.3, 0.35, s + 9 + k, 3500 - 500 * k, 4), at, g) for k, (at, g) in
                 enumerate([(0.0, 0.9), (0.2, 0.7), (0.38, 0.5), (0.58, 0.3)])], 1.1)
    out["death"] = room(flops + pad(bubbles(1.1, 18, 700, 2600, s + 15, start=0.3, amp=0.3), 1.1)
                        + pad(osc(geo(1100, 500, 0.4)) * env_ar(0.4, 0.01, 0.1), 1.1) * 0.25, 1.1, 2400, 0.22, s + 16)
    x = tt(0.45)
    swish = lp(wn(0.45, s + 17), 1400) * (0.5 + 0.5 * np.sin(TAU * 9 * x)) * swell(0.45, 0.15)
    out["block"] = room(mix([
        (norm(swish), 0.0, 0.5),
        (whoosh(0.2, 4000, 1200, s + 18, q=2.0, peak=0.3), 0.15, 0.5),
    ], 0.5), 0.6, 2400, 0.12, s + 19)
    clicks = buf(0.8)
    r = np.random.default_rng(s + 20)
    at = 0.02
    while at < 0.6:
        put(clicks, knock(r.uniform(2400, 3600), 0.03, 0.004, s + 400 + int(at * 1000), ratios=[1, 1.7], hit=0.6), at, r.uniform(0.4, 1.0))
        at += r.uniform(0.025, 0.06)
    out["cast"] = room(clicks + pad(bubbles(0.8, 22, 900, 3000, s + 21, amp=0.35), 0.8), 0.9, 2600, 0.18, s + 22)
    return out


# -- Mimic Pool: Brine Mimic (mirror-shelled crab), Kelp Lurker -------------
def chitin(f=2600, seed=0):
    return knock(f, 0.06, 0.008, seed, ratios=[1, 1.43, 2.1], hit=0.9)


def brine_mimic(s):
    out = {}
    out["attack"] = room(mix([
        (chain(0.25, 9, s + 1, 1800, 3500, tau=0.01), 0.0, 0.3),
        (chitin(2500, s + 2), 0.2, 0.8),
        (chitin(3100, s + 3), 0.27, 0.7),
        (metal(620, 0.45, tau=0.18, bright=0.75, seed=s + 4, doublet=3.0), 0.27, 0.45),
        (thump(0.2, 220, 110, 0.03, s + 5, noise_lp=2000), 0.27, 0.35),
    ], 0.75), 0.7, 2600, 0.14, s + 6)
    out["hurt"] = room(mix([
        (metal(700, 0.35, tau=0.1, bright=0.75, seed=s + 7, doublet=3.0), 0.0, 0.55),
        (chain(0.3, 14, s + 8, 2200, 4200, tau=0.008), 0.0, 0.5),
        (splash(0.25, 0.3, s + 9, 3500, 4), 0.0, 0.3),
    ], 0.4), 0.6, 2600, 0.12, s + 10)
    scrabble = chain(0.9, 30, s + 11, 1800, 3600, tau=0.01, amp_curve=lambda a: np.exp(-a / 0.4))
    out["death"] = room(mix([
        (scrabble, 0.0, 0.5),
        (crackle(0.3, 1200, 2500, 10000, s + 12, env=expenv(0.3, 0.06)), 0.1, 0.5),
        (metal(523, 1.2, tau=0.45, bright=0.7, seed=s + 13, doublet=2.5) * env_ar(1.2, 0.002, 0.35), 0.1, 0.4),
        (gurgle(1.0, 350, 12, s + 14, bub=24, flo=200, fhi=900) * swell(1.0, 0.4), 0.45, 0.55),
    ], 1.6), 1.4, 2200, 0.24, s + 15)
    out["block"] = room(mix([
        (chitin(2000, s + 16), 0.0, 0.7),
        (thump(0.25, 180, 90, 0.04, s + 17, noise_lp=1500), 0.0, 0.6),
        (metal(830, 0.4, tau=0.2, bright=0.7, seed=s + 18, doublet=3.0), 0.01, 0.4),
        (shimmer_chord(0.4, [1174.7, 1760.0], s + 19) * expenv(0.4, 0.15, 0.03), 0.02, 0.25),
    ], 0.5), 0.6, 2600, 0.13, s + 20)
    copy = shimmer_chord(1.1, [880.0, 1046.5, 1318.5], s + 21) * swell(1.1, 0.75, 2.0)
    echo = shimmer_chord(1.1, [932.3, 1108.7, 1396.9], s + 22) * swell(1.1, 0.95, 3.0)
    out["cast"] = room(copy * 0.6 + echo * 0.35 + gurgle(1.1, 600, 7, s + 23, depth=0.6, bub=10) * 0.15,
                       1.6, 2800, 0.3, s + 24)
    return out


def shimmer_chord(sec, freqs, seed):
    """Detuned sine cluster with a phasing warble: a mirror catching light."""
    r = np.random.default_rng(seed)
    x = tt(sec)
    out = np.zeros_like(x)
    for f in freqs:
        for d in (-1.0, 0.0, 1.0):
            vib = 1 + 0.004 * np.sin(TAU * r.uniform(4, 7) * x + r.random() * TAU)
            out += np.sin(TAU * np.cumsum(np.full(len(x), f * (1 + d * 0.0035)) * vib) / R + r.random() * TAU)
    return norm(out)


def kelp_lurker(s):
    out = {}
    slap = norm(lp(wn(0.12, s + 1) * expenv(0.12, 0.02, 0.001), 2400))
    out["attack"] = room(mix([
        (whoosh(0.3, 300, 1300, s + 2, q=1.2, peak=0.75), 0.0, 0.5),
        (slap, 0.27, 0.5),
        (knock(720, 0.2, 0.03, s + 3, ratios=[1, 2.3, 3.7, 5.3]), 0.28, 0.7),
        (splash(0.4, 0.5, s + 4, 2500, 6), 0.28, 0.35),
    ], 0.8), 0.9, 1900, 0.18, s + 5)
    out["hurt"] = room(mix([
        (gurgle(0.35, 500, 20, s + 6, bub=12, flo=300, fhi=1200) * expenv(0.35, 0.12, 0.005), 0.0, 0.6),
        (growl(0.35, 95, VOWEL_OO, s + 7, breath=0.5, rough=0.6) * env_ar(0.35, 0.03, 0.1), 0.02, 0.6),
        (slap, 0.0, 0.4),
    ], 0.45), 0.6, 1900, 0.16, s + 8)
    sq = mix([(gurgle(0.4, 420 - 60 * k, 18, s + 9 + k, bub=10) * expenv(0.4, 0.12, 0.005), 0.25 * k, 0.6 - 0.12 * k)
              for k in range(4)], 1.8)
    out["death"] = room(mix([
        (growl(1.3, 90, VOWEL_OO, s + 14, breath=0.6, rough=0.6, fcurve=geo(100, 60, 1.3)) * env_ar(1.3, 0.08, 0.45), 0.0, 0.55),
        (sq, 0.05, 0.6),
        (knock(640, 0.2, 0.03, s + 15, ratios=[1, 2.3, 3.7, 5.3]), 0.7, 0.45),
        (bubbles(1.0, 30, 250, 1200, s + 16, amp=0.3), 0.6, 0.6),
    ], 1.9), 1.6, 1800, 0.28, s + 17)
    x = tt(0.5)
    rustle = band(wn(0.5, s + 18), 700, 3200) * np.maximum(0, smooth_noise(0.5, 60, s + 19)) ** 2 * swell(0.5, 0.2)
    out["block"] = room(norm(rustle) * 0.6 + pad(gurgle(0.5, 300, 12, s + 20, bub=6), 0.5) * 0.3,
                        0.8, 1900, 0.16, s + 21)
    x = tt(1.1)
    glow = sum(np.sin(TAU * f * x) * (1 + 0.5 * np.sin(TAU * 3.2 * x + i)) for i, f in enumerate([293.7, 349.2, 440.0]))
    out["cast"] = room(norm(glow) * swell(1.1, 0.5, 1.3) * 0.55 + bubbles(1.1, 26, 500, 2000, s + 22, amp=0.35)
                       + gurgle(1.1, 260, 6, s + 23, bub=0) * 0.15, 1.6, 1900, 0.3, s + 24)
    return out


# -- Brine Leeches: Brine Leech (rusted-ring eel), Wrack Drudge (salvage diver) --
def slurp(sec, seed, f0=280, f1=1400):
    x = tt(sec)
    nz = tvfilter(wn(sec, seed), geo(f0, f1, sec, 0.8), "bp", 5)
    gate = 0.4 + 0.6 * np.maximum(0, np.sin(TAU * 16 * x + smooth_noise(sec, 10, seed + 1)))
    return norm(nz * gate * swell(sec, sec * 0.55, 1.5))


def brine_leech(s):
    out = {}
    out["attack"] = room(mix([
        (whoosh(0.22, 400, 1600, s + 1, q=1.5, peak=0.8), 0.0, 0.45),
        (splash(0.3, 0.45, s + 2, 2800, 5), 0.19, 0.5),
        (slurp(0.55, s + 3), 0.22, 0.6),
        (gurgle(0.5, 420, 16, s + 4, bub=12), 0.25, 0.3),
    ], 0.85), 0.9, 1900, 0.15, s + 5)
    x = tt(0.35)
    hiss = hp(wn(0.35, s + 6), 3500) * env_ar(0.35, 0.01, 0.08)
    out["hurt"] = room(mix([
        (metal(410, 0.3, tau=0.07, bright=0.55, seed=s + 7, grit=0.9), 0.0, 0.5),
        (norm(hiss), 0.0, 0.45),
        (osc(geo(900, 600, 0.2)) * env_ar(0.2, 0.01, 0.05), 0.02, 0.25),
        (splash(0.25, 0.3, s + 8, 3000, 3), 0.0, 0.3),
    ], 0.42), 0.6, 1900, 0.13, s + 9)
    out["death"] = room(mix([
        (mix([(splash(0.4, 0.5, s + 10 + k, 2500, 5), at, g) for k, (at, g) in
              enumerate([(0.0, 0.8), (0.17, 0.6), (0.36, 0.5)])], 0.9), 0.0, 0.6),
        (chain(1.0, 14, s + 14, 900, 2200, tau=0.05, amp_curve=lambda a: np.exp(-a / 0.4)), 0.0, 0.4),
        (norm(hp(wn(0.8, s + 15), 3000)) * env_ar(0.8, 0.01, 0.25), 0.0, 0.25),
        (gurgle(1.2, 300, 9, s + 16, bub=30, flo=180, fhi=800) * swell(1.2, 0.5), 0.35, 0.55),
    ], 1.7), 1.5, 1800, 0.25, s + 17)
    x = tt(0.55)
    slither = band(wn(0.55, s + 18), 400, 2500) * (0.6 + 0.4 * np.abs(smooth_noise(0.55, 25, s + 19))) * swell(0.55, 0.3)
    out["block"] = room(mix([
        (norm(slither), 0.0, 0.4),
        (creak(0.45, 60, 110, [(1450, 1, 0.006), (2900, 0.5, 0.004)], s + 20), 0.05, 0.35),
        (metal(380, 0.3, tau=0.08, bright=0.5, seed=s + 21, grit=0.7), 0.35, 0.45),
    ], 0.65), 0.6, 1900, 0.13, s + 22)
    x = tt(1.0)
    vent = hp(wn(1.0, s + 23), 2200) * (0.6 + 0.4 * np.sin(TAU * 3 * x)) * swell(1.0, 0.45)
    out["cast"] = room(norm(vent) * 0.45 + bubbles(1.0, 40, 350, 1600, s + 24, amp=0.4)
                       + norm(lp(wn(1.0, s + 25), 300)) * swell(1.0, 0.4) * 0.25, 1.2, 1900, 0.22, s + 26)
    return out


def helmet_breath(sec, seed, rate=1.4):
    x = tt(sec)
    nz = band(wn(sec, seed), 500, 2800)
    cyc = np.maximum(0, np.sin(TAU * rate * x - 0.4)) ** 1.5
    return norm(nz * cyc + 0.0)


def wrack_drudge(s):
    out = {}
    hook = metal(330, 0.6, tau=0.2, bright=0.55, seed=s + 1, grit=0.5)
    out["attack"] = room(mix([
        (whoosh(0.34, 200, 900, s + 2, q=1.2, peak=0.8), 0.0, 0.5),
        (chain(0.4, 8, s + 3, 1500, 3200, tau=0.03), 0.05, 0.25),
        (hook, 0.31, 0.75),
        (thump(0.4, 120, 45, 0.09, s + 4), 0.31, 0.8),
    ], 0.95), 1.0, 1900, 0.16, s + 5)
    dome = metal(440, 0.4, tau=0.12, bright=0.65, ratios=[1, 1.68, 2.45, 3.1, 3.9], seed=s + 6, doublet=2.0, hit=0.7)
    out["hurt"] = room(mix([
        (dome, 0.0, 0.7),
        (thump(0.3, 110, 50, 0.06, s + 7), 0.0, 0.5),
        (bubbles(0.4, 14, 300, 1100, s + 8, start=0.05, amp=0.5), 0.0, 0.5),
    ], 0.5), 0.6, 1800, 0.14, s + 9)
    out["death"] = room(mix([
        (helmet_breath(0.6, s + 10, 2.5) * env_ar(0.6, 0.05, 0.2), 0.0, 0.3),
        (metal(240, 1.0, tau=0.3, bright=0.55, seed=s + 11, grit=0.5), 0.35, 0.75),
        (thump(0.6, 100, 32, 0.16, s + 12), 0.35, 1.0),
        (metal(440, 1.2, tau=0.45, bright=0.6, ratios=[1, 1.68, 2.45, 3.1, 3.9], seed=s + 13, doublet=1.5), 0.6, 0.45),
        (chain(0.8, 12, s + 14, 1500, 3500, tau=0.03, amp_curve=lambda a: np.exp(-a / 0.3)), 0.4, 0.3),
        (bubbles(1.5, 50, 200, 900, s + 15, gain_decay=0.8, amp=0.4), 0.55, 0.7),
    ], 2.2), 2.0, 1800, 0.28, s + 16)
    out["block"] = room(mix([
        (thump(0.35, 90, 40, 0.08, s + 17), 0.0, 0.9),
        (metal(290, 0.4, tau=0.1, bright=0.5, seed=s + 18, grit=0.6), 0.0, 0.5),
        (chain(0.35, 7, s + 19, 1600, 3200, tau=0.025), 0.0, 0.3),
        (helmet_breath(0.45, s + 20, 1.2) * expenv(0.45, 0.3, 0.05), 0.08, 0.25),
    ], 0.6), 0.7, 1800, 0.14, s + 21)
    out["cast"] = room(mix([
        (helmet_breath(1.1, s + 22, 1.6), 0.0, 0.5),
        (bubbles(1.1, 30, 250, 1000, s + 23, start=0.35, amp=0.5), 0.0, 0.6),
        (chain(0.5, 10, s + 24, 1500, 3200, tau=0.03), 0.55, 0.3),
    ], 1.15), 1.2, 1800, 0.18, s + 25)
    return out


# -- Tideglass Patrol: Tideglass Crawler (sea-glass carapace), Silt Lantern ---
def tideglass_crawler(s):
    out = {}
    scuttle = chain(0.3, 10, s + 1, 1600, 2800, tau=0.008)
    out["attack"] = room(mix([
        (scuttle, 0.0, 0.35),
        (chitin(2200, s + 2), 0.24, 0.6),
        (glass(2093, 0.5, tau=0.12, seed=s + 3), 0.24, 0.5),
        (glass(2637, 0.5, tau=0.09, seed=s + 4), 0.26, 0.35),
        (thump(0.25, 200, 90, 0.04, s + 5, noise_lp=1800), 0.24, 0.5),
    ], 0.7), 0.8, 2800, 0.14, s + 6)
    out["hurt"] = room(mix([
        (glass(1760, 0.4, tau=0.1, seed=s + 7), 0.0, 0.5),
        (glass(2217, 0.4, tau=0.08, seed=s + 8), 0.03, 0.4),
        (glass(2794, 0.4, tau=0.06, seed=s + 9), 0.06, 0.3),
        (crackle(0.15, 900, 3000, 10000, s + 10, env=expenv(0.15, 0.025)), 0.0, 0.4),
    ], 0.4), 0.6, 2800, 0.12, s + 11)
    shards = buf(1.5)
    r = np.random.default_rng(s + 12)
    for k in range(24):
        at = 0.02 + r.uniform(0, 1) ** 1.8 * 0.9
        put(shards, glass(np.exp(r.uniform(np.log(1700), np.log(4800))), 0.3, tau=r.uniform(0.04, 0.12), seed=s + 500 + k),
            at, r.uniform(0.2, 0.6) * np.exp(-at / 0.6))
    out["death"] = room(mix([
        (crackle(0.3, 1500, 2500, 11000, s + 13, env=expenv(0.3, 0.07)), 0.0, 0.55),
        (shards, 0.0, 0.8),
        (chain(1.0, 22, s + 14, 1400, 2600, tau=0.008, amp_curve=lambda a: np.exp(-a / 0.35)), 0.1, 0.35),
        (thump(0.4, 150, 60, 0.08, s + 15, noise_lp=1200), 0.0, 0.6),
    ], 1.5), 1.4, 2600, 0.22, s + 16)
    out["block"] = room(mix([
        (glass(1567, 0.45, tau=0.25, seed=s + 17), 0.0, 0.45),
        (glass(2349, 0.45, tau=0.2, seed=s + 18), 0.02, 0.35),
        (chitin(1800, s + 19), 0.0, 0.6),
        (thump(0.25, 170, 85, 0.04, s + 20, noise_lp=1500), 0.0, 0.5),
    ], 0.5), 0.6, 2800, 0.14, s + 21)
    sec = 1.1
    x = tt(sec)
    drag = tvfilter(wn(sec, s + 22), geo(1800, 220, sec, 0.7), "lp") * swell(sec, 0.45, 1.6)
    suck = tvfilter(wn(sec, s + 23), geo(300, 1500, sec), "bp", 5) * swell(sec, 0.7, 2.5)
    out["cast"] = room(mix([
        (norm(drag), 0.0, 0.7),
        (norm(suck), 0.0, 0.3),
        (chain(sec, 14, s + 24, 1800, 4200, tau=0.015, start=0.2), 0.0, 0.25),
        (bubbles(sec, 16, 250, 900, s + 25, start=0.4, amp=0.3), 0.0, 1.0),
    ], sec), 1.3, 1900, 0.22, s + 26)
    return out


def flame(sec, seed, puff=True):
    x = tt(sec)
    roar = band(wn(sec, seed), 300, 2200) * (0.7 + 0.3 * smooth_noise(sec, 12, seed + 1))
    out = norm(roar) * 0.6 + crackle(sec, 60, 1500, 7000, seed + 2) * 0.4
    return out


def silt_lantern(s):
    out = {}
    out["attack"] = room(mix([
        (whoosh(0.3, 350, 1400, s + 1, q=1.4, peak=0.7), 0.0, 0.5),
        (flame(0.35, s + 2) * swell(0.35, 0.1), 0.1, 0.3),
        (bellsig(880, 0.6, decay=0.3, bright=0.8, seed=s + 3), 0.26, 0.5),
        (glass(1760, 0.4, tau=0.15, seed=s + 4), 0.26, 0.3),
        (thump(0.3, 150, 60, 0.06, s + 5, noise_lp=1200), 0.26, 0.6),
    ], 0.85), 0.9, 2300, 0.18, s + 6)
    out["hurt"] = room(mix([
        (glass(1975, 0.35, tau=0.1, seed=s + 7), 0.0, 0.45),
        (bellsig(932, 0.35, decay=0.12, seed=s + 8), 0.0, 0.35),
        (crackle(0.35, 220, 1500, 8000, s + 9, env=expenv(0.35, 0.12)), 0.0, 0.45),
        (thump(0.2, 160, 80, 0.04, s + 10, noise_lp=1500), 0.0, 0.35),
    ], 0.42), 0.6, 2300, 0.14, s + 11)
    sec = 1.7
    out["death"] = room(mix([
        (crackle(0.25, 1300, 2500, 11000, s + 12, env=expenv(0.25, 0.05)), 0.0, 0.6),
        (glass(1396.9, 0.6, tau=0.15, seed=s + 13), 0.0, 0.45),
        (glass(2093, 0.5, tau=0.1, seed=s + 14), 0.04, 0.3),
        (flame(1.2, s + 15) * env_ar(1.2, 0.01, 0.35) * np.linspace(1, 0.2, n_of(1.2)), 0.0, 0.45),
        (norm(hp(wn(1.4, s + 16), 4000)) * swell(1.4, 0.6, 1.2), 0.25, 0.18),
        (bellsig(587.3, 1.2, decay=0.6, bright=0.5, seed=s + 17) * env_ar(1.2, 0.002, 0.4), 0.05, 0.3),
    ], sec), 1.4, 2300, 0.26, s + 18)
    x = tt(0.65)
    hum = sum(np.sin(TAU * f * x) for f in (293.7, 440.0, 587.3)) * env_ar(0.65, 0.08, 0.12)
    out["block"] = room(mix([
        (norm(hum), 0.0, 0.5),
        (flame(0.65, s + 19) * swell(0.65, 0.3), 0.0, 0.3),
        (glass(1174.7, 0.5, tau=0.25, seed=s + 20), 0.18, 0.4),
    ], 0.7), 0.9, 2300, 0.18, s + 21)
    out["cast"] = room(mix([
        (shimmer_chord(1.15, [587.3, 698.5, 880.0], s + 22) * swell(1.15, 0.6, 1.4), 0.0, 0.55),
        (norm(tvfilter(wn(1.15, s + 23), geo(800, 3500, 1.15), "bp", 3)) * swell(1.15, 0.5, 1.2), 0.0, 0.25),
        (bellsig(1174.7, 0.8, decay=0.4, seed=s + 24), 0.1, 0.2),
    ], 1.15), 1.6, 2400, 0.3, s + 25)
    return out


# -- Elites -----------------------------------------------------------------
def drowned_anchorite(s):
    out = {}
    anchor = metal(98, 1.2, tau=0.45, bright=0.6, seed=s + 1, grit=0.4, doublet=0.8)
    out["attack"] = room(mix([
        (whoosh(0.4, 150, 700, s + 2, q=1.1, peak=0.8), 0.0, 0.55),
        (chain(0.45, 16, s + 3, 1600, 3800, tau=0.03), 0.0, 0.35),
        (anchor, 0.38, 0.75),
        (thump(0.5, 110, 34, 0.14, s + 4), 0.38, 1.0),
        (splash(0.5, 0.8, s + 5, 2200, 8), 0.39, 0.3),
    ], 1.0), 1.4, 1800, 0.2, s + 6)
    muffled = lp(thump(0.35, 100, 50, 0.07, s + 7), 600)
    out["hurt"] = room(mix([
        (norm(muffled), 0.0, 0.8),
        (splash(0.3, 0.45, s + 8, 2000, 5), 0.0, 0.4),
        (chain(0.3, 9, s + 9, 1800, 3800, tau=0.025), 0.01, 0.35),
        (growl(0.4, 78, VOWEL_OO, s + 10, rough=0.7, breath=0.4) * env_ar(0.4, 0.03, 0.12), 0.03, 0.55),
    ], 0.55), 0.8, 1800, 0.16, s + 11)
    sec = 2.6
    out["death"] = room(mix([
        (growl(1.4, 82, VOWEL_OO, s + 12, rough=0.7, breath=0.5, fcurve=geo(90, 48, 1.4)) * env_ar(1.4, 0.06, 0.5), 0.0, 0.55),
        (chain(1.1, 40, s + 13, 1400, 3800, tau=0.03, spread=1.0, amp_curve=lambda a: 0.4 + a), 0.3, 0.45),
        (metal(82, 1.4, tau=0.6, bright=0.6, seed=s + 14, grit=0.4, doublet=0.6), 1.15, 0.85),
        (thump(0.9, 90, 26, 0.3, s + 15, noise_lp=250), 1.15, 1.0),
        (splash(1.2, 1.8, s + 16, 1600, 24), 1.17, 0.7),
    ], sec), 2.4, 1700, 0.3, s + 17)
    taut = creak(0.55, 25, 70, [(260, 1, 0.02), (640, 0.6, 0.012), (1300, 0.3, 0.006)], s + 18)
    out["block"] = room(mix([
        (chain(0.4, 18, s + 19, 1500, 3600, tau=0.025, spread=0.3), 0.0, 0.5),
        (taut * swell(0.55, 0.35), 0.05, 0.45),
        (metal(147, 0.4, tau=0.12, bright=0.5, seed=s + 20, grit=0.3), 0.28, 0.55),
    ], 0.7), 0.9, 1800, 0.16, s + 21)
    out["cast"] = room(mix([
        (growl(1.15, 73.4, VOWEL_OO, s + 22, rough=0.4, breath=0.5, jitter=0.02) * swell(1.15, 0.6, 1.4), 0.0, 0.6),
        (growl(1.15, 110, VOWEL_OH, s + 23, rough=0.3, breath=0.4, jitter=0.02) * swell(1.15, 0.7, 1.8), 0.0, 0.3),
        (chain(1.1, 20, s + 24, 1800, 4200, tau=0.02, amp_curve=lambda a: a), 0.0, 0.25),
        (bubbles(1.15, 16, 200, 800, s + 25, amp=0.35), 0.0, 1.0),
    ], 1.2), 1.8, 1800, 0.3, s + 26)
    sec = 3.8
    drag = buf(sec)
    for k, at in enumerate([0.1, 0.48, 0.82, 1.12, 1.38]):
        put(drag, chain(0.3, 10, s + 600 + k, 1300, 3200, tau=0.035, spread=0.12), at, 0.5 + 0.1 * k)
        put(drag, metal(196 + 23 * k, 0.3, tau=0.07, bright=0.5, seed=s + 650 + k, grit=0.5), at, 0.3)
    out["intro"] = room(mix([
        (drag, 0.0, 0.8),
        (norm(lp(wn(1.7, s + 27), 500)) * swell(1.7, 1.4, 2.0), 0.0, 0.3),
        (metal(73.4, 2.2, tau=0.9, bright=0.6, seed=s + 28, grit=0.3, doublet=0.5), 1.7, 0.85),
        (thump(1.2, 85, 24, 0.4, s + 29, noise_lp=220), 1.7, 1.0),
        (sub(2.0, 60, 30, 0.6), 1.7, 0.6),
        (splash(1.5, 2.0, s + 30, 1500, 28), 1.72, 0.6),
        (growl(1.6, 73.4, VOWEL_OO, s + 31, rough=0.5, breath=0.5, fcurve=geo(78, 62, 1.6)) * swell(1.6, 0.6, 1.2), 2.05, 0.5),
    ], sec), 2.8, 1700, 0.34, s + 32)
    return out


def hull_groan(sec, seed, r0=18, r1=42, low=150):
    res = [(low, 1, 0.03), (low * 2.3, 0.6, 0.02), (low * 4.1, 0.35, 0.01), (low * 7.4, 0.15, 0.006)]
    env = swell(sec, sec * 0.55, 1.4)
    return creak(sec, r0, r1, res, seed, jitter=0.18, amp_env=env) * env


def barnacle_hulk(s):
    out = {}
    out["attack"] = room(mix([
        (whoosh(0.4, 140, 600, s + 1, q=1.0, peak=0.8), 0.0, 0.5),
        (metal(68, 1.0, tau=0.35, bright=0.55, seed=s + 2, grit=0.5), 0.37, 0.7),
        (thump(0.6, 95, 28, 0.18, s + 3), 0.37, 1.0),
        (crackle(0.3, 1600, 1500, 7000, s + 4, env=expenv(0.3, 0.06)), 0.37, 0.45),
        (splash(0.6, 1.0, s + 5, 2000, 10), 0.38, 0.4),
    ], 1.0), 1.3, 1700, 0.18, s + 6)
    out["hurt"] = room(mix([
        (metal(92, 0.5, tau=0.14, bright=0.5, seed=s + 7, grit=0.6), 0.0, 0.7),
        (crackle(0.25, 1800, 1200, 7000, s + 8, env=expenv(0.25, 0.05)), 0.0, 0.5),
        (growl(0.45, 62, VOWEL_UH, s + 9, rough=1.0, breath=0.3) * env_ar(0.45, 0.03, 0.13), 0.03, 0.6),
        (thump(0.35, 90, 40, 0.08, s + 10), 0.0, 0.6),
    ], 0.6), 0.9, 1700, 0.16, s + 11)
    sec = 2.6
    out["death"] = room(mix([
        (hull_groan(1.4, s + 12, 14, 30, 120), 0.0, 0.6),
        (growl(1.1, 60, VOWEL_OH, s + 13, rough=1.0, fcurve=geo(70, 38, 1.1)) * env_ar(1.1, 0.05, 0.4), 0.05, 0.5),
        (metal(55, 1.5, tau=0.55, bright=0.55, seed=s + 14, grit=0.5), 1.05, 0.75),
        (thump(1.0, 80, 24, 0.35, s + 15, noise_lp=220), 1.05, 1.0),
        (crackle(1.2, 900, 700, 6000, s + 16, env=expenv(1.2, 0.35)), 1.05, 0.5),
        (splash(1.3, 2.0, s + 17, 1500, 26), 1.07, 0.6),
        (sub(1.4, 55, 28, 0.5), 1.05, 0.5),
    ], sec), 2.4, 1600, 0.3, s + 18)
    out["block"] = room(mix([
        (hull_groan(0.5, s + 19, 30, 60, 210), 0.0, 0.5),
        (crackle(0.5, 900, 800, 5000, s + 20, env=swell(0.5, 0.3)), 0.0, 0.4),
        (metal(110, 0.45, tau=0.12, bright=0.5, seed=s + 21, grit=0.5), 0.32, 0.6),
        (thump(0.35, 90, 42, 0.07, s + 22), 0.32, 0.7),
    ], 0.7), 1.0, 1700, 0.15, s + 23)
    out["cast"] = room(mix([
        (crackle(1.15, 1400, 900, 7000, s + 24, env=np.linspace(0.15, 1, n_of(1.15)) ** 1.5), 0.0, 0.55),
        (hull_groan(1.15, s + 25, 20, 40, 170), 0.0, 0.5),
        (bubbles(1.15, 10, 200, 700, s + 26, amp=0.25), 0.0, 1.0),
    ], 1.2), 1.4, 1700, 0.22, s + 27)
    sec = 3.9
    x = tt(sec)
    eye = np.sin(TAU * 55 * x) * 0.6 + np.sin(TAU * 82.4 * x) * 0.4
    eye = eye * swell(sec, 1.2, 1.2) * (1 + 0.2 * np.sin(TAU * 0.9 * x))
    out["intro"] = room(mix([
        (hull_groan(2.2, s + 28, 10, 28, 105), 0.0, 0.7),
        (lp(eye, 400), 0.0, 0.3),
        (thump(0.9, 75, 25, 0.3, s + 29, noise_lp=220), 1.9, 1.0),
        (metal(65, 1.2, tau=0.35, bright=0.5, seed=s + 30, grit=0.6), 1.9, 0.5),
        (crackle(0.6, 800, 900, 6000, s + 31, env=expenv(0.6, 0.15)), 1.9, 0.35),
        (thump(0.9, 70, 24, 0.3, s + 32, noise_lp=220), 2.6, 1.0),
        (metal(58, 1.2, tau=0.4, bright=0.5, seed=s + 33, grit=0.6), 2.6, 0.5),
        (splash(1.0, 1.4, s + 34, 1600, 18), 2.62, 0.45),
        (bubbles(1.8, 14, 300, 1400, s + 35, amp=0.3), 0.3, 1.0),
    ], sec), 2.8, 1600, 0.32, s + 36)
    return out


# Wreck Crew family: drowned sailors share a bubbling, water-choked voice.
def drowned_voice(sec, f0, vowel, seed, fcurve=None, rough=0.7):
    v = growl(sec, f0, vowel, seed, rough=rough, breath=0.35, jitter=0.05, fcurve=fcurve)
    gate = 0.55 + 0.45 * np.maximum(0, smooth_noise(sec, 22, seed + 7)) / 2.5
    return norm(v * np.clip(gate, 0, 1) + 0.25 * gurgle(sec, f0 * 4, 16, seed + 8, bub=int(sec * 18)))


def drowned_deckhand(s):
    out = {}
    out["attack"] = room(mix([
        (whoosh(0.28, 300, 1500, s + 1, q=1.3, peak=0.8), 0.0, 0.5),
        (knock(330, 0.3, 0.05, s + 2), 0.25, 0.8),
        (metal(1180, 0.3, tau=0.08, bright=0.6, seed=s + 3, grit=0.4, hit=0.2), 0.26, 0.3),
        (drowned_voice(0.3, 150, VOWEL_AH, s + 4) * env_ar(0.3, 0.02, 0.08), 0.05, 0.35),
    ], 0.7), 0.8, 1900, 0.15, s + 5)
    out["hurt"] = room(mix([
        (drowned_voice(0.35, 145, VOWEL_UH, s + 6, fcurve=geo(165, 120, 0.35)) * env_ar(0.35, 0.02, 0.1), 0.0, 0.7),
        (splash(0.3, 0.4, s + 7, 2600, 4), 0.0, 0.5),
        (thump(0.25, 140, 60, 0.04, s + 8), 0.0, 0.4),
    ], 0.45), 0.6, 1900, 0.14, s + 9)
    out["death"] = room(mix([
        (drowned_voice(0.9, 140, VOWEL_OH, s + 10, fcurve=geo(170, 80, 0.9)) * env_ar(0.9, 0.03, 0.3), 0.0, 0.65),
        (splash(0.7, 1.1, s + 11, 2000, 12), 0.5, 0.6),
        (knock(300, 0.3, 0.05, s + 12), 0.62, 0.55),
        (knock(360, 0.3, 0.04, s + 13), 0.75, 0.35),
        (metal(1100, 0.4, tau=0.1, bright=0.6, seed=s + 14, grit=0.4, hit=0.2), 0.63, 0.25),
    ], 1.4), 1.3, 1900, 0.24, s + 15)
    out["block"] = room(mix([
        (knock(300, 0.3, 0.06, s + 16), 0.0, 0.8),
        (creak(0.3, 45, 70, [(600, 1, 0.012), (1300, 0.5, 0.006)], s + 17) * swell(0.3, 0.15), 0.04, 0.35),
        (thump(0.3, 120, 50, 0.05, s + 18), 0.0, 0.5),
    ], 0.45), 0.6, 1900, 0.13, s + 19)
    out["cast"] = room(mix([
        (drowned_voice(0.7, 160, VOWEL_AH, s + 20, fcurve=geo(150, 190, 0.7)) * env_ar(0.7, 0.05, 0.2, 0.2), 0.0, 0.75),
        (knock(340, 0.2, 0.04, s + 21), 0.05, 0.35),
    ], 0.85), 1.1, 1900, 0.2, s + 22)
    out["intro"] = room(mix([
        (knock(320, 0.3, 0.05, s + 23), 0.0, 0.6),
        (knock(320, 0.3, 0.05, s + 24), 0.32, 0.6),
        (drowned_voice(0.9, 150, VOWEL_AH, s + 25, fcurve=geo(140, 185, 0.9)) * env_ar(0.9, 0.08, 0.25, 0.3), 0.55, 0.8),
        (splash(0.5, 0.7, s + 26, 2200, 6), 0.55, 0.3),
    ], 1.8), 2.0, 1800, 0.28, s + 27)
    return out


def bosun_pipe(sec, seed):
    """A bosun's call heard through water: a warbling whistle with a bubbling edge."""
    x = tt(sec)
    contour = np.interp(x, [0, 0.12, 0.3, sec * 0.8, sec], [1700, 2250, 2250, 2200, 1900])
    trill = np.where(x > 0.3, 1 + 0.05 * (0.5 + 0.5 * np.sin(TAU * 13 * x)), 1.0)
    tone = osc(contour * trill * (1 + 0.004 * smooth_noise(sec, 8, seed)))
    tone += 0.15 * osc(contour * trill * 2)
    gate = 0.45 + 0.55 * np.maximum(0, smooth_noise(sec, 25, seed + 1)) / 2.5
    air = band(wn(sec, seed + 2), 1500, 4000) * 0.15
    return norm((tone + air) * np.clip(gate, 0, 1) * env_ar(sec, 0.04, 0.12, sec - 0.25))


def drowned_bosun(s):
    out = {}
    out["attack"] = room(mix([
        (whoosh(0.3, 250, 1300, s + 1, q=1.2, peak=0.85), 0.0, 0.45),
        (chain(0.35, 18, s + 2, 1500, 3500, tau=0.03, spread=0.12), 0.25, 0.6),
        (metal(260, 0.4, tau=0.1, bright=0.55, seed=s + 3, grit=0.5), 0.27, 0.5),
        (thump(0.35, 120, 50, 0.07, s + 4), 0.27, 0.7),
    ], 0.75), 0.9, 1900, 0.15, s + 5)
    out["hurt"] = room(mix([
        (drowned_voice(0.35, 115, VOWEL_UH, s + 6, fcurve=geo(130, 95, 0.35)) * env_ar(0.35, 0.02, 0.1), 0.0, 0.7),
        (chain(0.3, 10, s + 7, 1600, 3600, tau=0.025, spread=0.1), 0.0, 0.4),
        (splash(0.3, 0.45, s + 8, 2400, 4), 0.0, 0.35),
    ], 0.45), 0.6, 1900, 0.14, s + 9)
    out["death"] = room(mix([
        (drowned_voice(1.0, 115, VOWEL_OH, s + 10, fcurve=geo(130, 65, 1.0)) * env_ar(1.0, 0.03, 0.35), 0.0, 0.65),
        (chain(0.9, 34, s + 11, 1400, 3600, tau=0.03, start=0.45, spread=0.6), 0.0, 0.5),
        (splash(0.8, 1.2, s + 12, 1900, 14), 0.55, 0.6),
        (thump(0.5, 100, 38, 0.12, s + 13), 0.55, 0.6),
    ], 1.6), 1.5, 1900, 0.25, s + 14)
    out["block"] = room(mix([
        (chain(0.35, 20, s + 15, 1500, 3500, tau=0.025, spread=0.22), 0.0, 0.6),
        (metal(230, 0.35, tau=0.09, bright=0.5, seed=s + 16, grit=0.5), 0.22, 0.55),
        (thump(0.3, 110, 50, 0.05, s + 17), 0.22, 0.5),
    ], 0.55), 0.7, 1900, 0.13, s + 18)
    out["cast"] = room(mix([
        (bosun_pipe(0.95, s + 19), 0.0, 0.55),
        (bubbles(1.0, 14, 400, 1500, s + 20, amp=0.3), 0.0, 1.0),
    ], 1.05), 1.4, 2100, 0.25, s + 21)
    out["intro"] = room(mix([
        (bosun_pipe(1.3, s + 22), 0.0, 0.55),
        (chain(0.6, 26, s + 23, 1400, 3500, tau=0.03, spread=0.5), 1.25, 0.55),
        (drowned_voice(0.5, 118, VOWEL_AH, s + 24) * env_ar(0.5, 0.04, 0.15, 0.1), 1.3, 0.5),
    ], 2.0), 2.0, 1900, 0.28, s + 25)
    return out


def ships_bell(at_list, sec, seed, f0=587.3, gain=0.7):
    out = buf(sec)
    for k, at in enumerate(at_list):
        put(out, bellsig(f0, sec - at, decay=0.9, bright=0.9, seed=seed + k, doublet=1.8), at, gain)
        put(out, metal(f0 * 3.1, 0.05, tau=0.01, seed=seed + 20 + k, hit=0.3), at, 0.12)
    return out


def wreck_captain(s):
    out = {}
    steel = metal(1850, 0.6, tau=0.25, bright=0.75, ratios=BAR, seed=s + 1, hit=0.6, doublet=4.0)
    out["attack"] = room(mix([
        (whoosh(0.25, 900, 4500, s + 2, q=2.0, peak=0.8), 0.0, 0.55),
        (steel, 0.22, 0.45),
        (thump(0.35, 150, 55, 0.06, s + 3), 0.22, 0.6),
        (drowned_voice(0.35, 82, VOWEL_AH, s + 4) * env_ar(0.35, 0.03, 0.1), 0.0, 0.3),
    ], 0.75), 1.0, 1900, 0.16, s + 5)
    out["hurt"] = room(mix([
        (drowned_voice(0.45, 82, VOWEL_UH, s + 6, fcurve=geo(95, 70, 0.45), rough=0.9) * env_ar(0.45, 0.02, 0.12), 0.0, 0.75),
        (norm(lp(wn(0.1, s + 7) * expenv(0.1, 0.02, 0.001), 1800)), 0.0, 0.4),
        (bellsig(587.3, 0.4, decay=0.2, seed=s + 8), 0.02, 0.2),
    ], 0.55), 0.8, 1900, 0.16, s + 9)
    sec = 2.5
    out["death"] = room(mix([
        (drowned_voice(1.4, 82, VOWEL_OH, s + 10, fcurve=geo(95, 45, 1.4)) * env_ar(1.4, 0.05, 0.5), 0.0, 0.65),
        (metal(1650, 0.6, tau=0.2, bright=0.7, ratios=BAR, seed=s + 11, hit=0.8), 0.8, 0.35),
        (thump(0.4, 140, 60, 0.06, s + 12, noise_lp=1500), 0.8, 0.35),
        (bellsig(587.3, 1.4, decay=0.8, seed=s + 13) * env_ar(1.4, 0.002, 0.45), 1.0, 0.5),
        (thump(0.7, 90, 30, 0.2, s + 14), 1.0, 0.7),
        (splash(1.0, 1.5, s + 15, 1800, 20), 1.02, 0.55),
        (gurgle(1.0, 320, 9, s + 16, bub=26), 1.3, 0.35),
    ], sec), 2.4, 1800, 0.3, s + 17)
    out["block"] = room(mix([
        (metal(2100, 0.55, tau=0.22, bright=0.75, ratios=BAR, seed=s + 18, hit=0.9, doublet=5.0), 0.0, 0.6),
        (metal(1500, 0.5, tau=0.18, bright=0.7, ratios=BAR, seed=s + 19, hit=0.5), 0.004, 0.4),
        (thump(0.25, 180, 80, 0.04, s + 20, noise_lp=2000), 0.0, 0.4),
    ], 0.6), 0.9, 2000, 0.16, s + 21)
    out["cast"] = room(mix([
        (ships_bell([0.0, 0.3], 1.15, s + 22), 0.0, 0.7),
        (drowned_voice(0.5, 85, VOWEL_AH, s + 23) * env_ar(0.5, 0.05, 0.12, 0.15), 0.6, 0.5),
    ], 1.2), 1.4, 2000, 0.25, s + 24)
    sec = 3.4
    shing = tvfilter(wn(0.5, s + 25) * swell(0.5, 0.35, 2.0), geo(2500, 6500, 0.5), "bp", 5)
    out["intro"] = room(mix([
        (ships_bell([0.0, 0.32, 1.0, 1.32], 3.2, s + 26, gain=0.6), 0.0, 0.7),
        (drowned_voice(1.2, 80, VOWEL_AH, s + 27, fcurve=geo(72, 95, 1.2), rough=0.9) * env_ar(1.2, 0.12, 0.3, 0.5), 1.75, 0.8),
        (norm(shing) * 0.6 + metal(2300, 0.5, tau=0.3, bright=0.8, ratios=BAR, seed=s + 28, hit=0.0) * swell(0.5, 0.4, 3.0), 2.75, 0.4),
    ], sec), 2.4, 1800, 0.3, s + 29)
    return out


def ratchet(sec, rate, seed, f=3200, accel=1.0):
    out = buf(sec)
    at, k = 0.0, 0
    while at < sec - 0.03:
        put(out, metal(f * (1 + 0.03 * ((k % 2) - 0.5)), 0.04, tau=0.006, ratios=[1, 1.6, 2.3], seed=seed + k, hit=1.0), at, 1.0)
        at += 1.0 / (rate * accel ** (at / sec))
        k += 1
    return out


def the_lockwarden(s):
    out = {}
    out["attack"] = room(mix([
        (whoosh(0.35, 180, 800, s + 1, q=1.1, peak=0.8), 0.0, 0.5),
        (thump(0.5, 110, 32, 0.14, s + 2), 0.32, 1.0),
        (metal(147, 0.6, tau=0.2, bright=0.55, seed=s + 3, grit=0.4), 0.32, 0.55),
        (crackle(0.3, 700, 300, 3500, s + 4, env=expenv(0.3, 0.07)), 0.32, 0.45),
        (chain(0.3, 8, s + 5, 1600, 3200, tau=0.03, spread=0.15), 0.34, 0.3),
    ], 0.9), 1.0, 1900, 0.16, s + 6)
    out["hurt"] = room(mix([
        (crackle(0.25, 900, 400, 4500, s + 7, env=expenv(0.25, 0.05)), 0.0, 0.6),
        (metal(210, 0.4, tau=0.1, bright=0.55, seed=s + 8, grit=0.4), 0.0, 0.5),
        (chain(0.3, 12, s + 9, 1500, 3000, tau=0.02, spread=0.15), 0.01, 0.4),
        (thump(0.3, 100, 50, 0.06, s + 10), 0.0, 0.6),
    ], 0.45), 0.6, 1900, 0.14, s + 11)
    sec = 2.6
    bars = buf(sec)
    r = np.random.default_rng(s + 12)
    for k in range(7):
        at = 0.45 + k * r.uniform(0.07, 0.13)
        put(bars, metal(np.exp(r.uniform(np.log(160), np.log(420))), 0.6, tau=0.2, bright=0.55, ratios=BAR,
                        seed=s + 700 + k, grit=0.3), at, r.uniform(0.35, 0.7))
    out["death"] = room(mix([
        (ratchet(0.4, 28, s + 13, 2600), 0.0, 0.35),
        (metal(98, 1.4, tau=0.5, bright=0.55, seed=s + 14, grit=0.4), 0.42, 0.7),
        (thump(1.0, 95, 26, 0.32, s + 15, noise_lp=250), 0.42, 1.0),
        (bars, 0.0, 0.7),
        (crackle(1.5, 600, 250, 3500, s + 16, env=expenv(1.5, 0.45)), 0.45, 0.5),
        (splash(1.0, 1.6, s + 17, 1500, 16), 0.5, 0.35),
        (sub(1.4, 60, 28, 0.5), 0.42, 0.45),
    ], sec), 2.4, 1700, 0.3, s + 18)
    out["block"] = room(mix([
        (ratchet(0.3, 22, s + 19, 3000), 0.0, 0.45),
        (metal(185, 0.45, tau=0.14, bright=0.55, seed=s + 20, grit=0.3, hit=0.9), 0.3, 0.7),
        (thump(0.35, 110, 46, 0.07, s + 21), 0.3, 0.8),
    ], 0.7), 0.9, 1900, 0.15, s + 22)
    sec = 1.2
    rush = tvfilter(wn(0.8, s + 23), geo(2500, 500, 0.8), "lp") * env_ar(0.8, 0.02, 0.25)
    out["cast"] = room(mix([
        (ratchet(0.45, 18, s + 24, 2400, accel=4.0), 0.0, 0.45),
        (metal(110, 0.8, tau=0.3, bright=0.55, ratios=PLATE, seed=s + 25, grit=0.4), 0.45, 0.65),
        (thump(0.7, 100, 28, 0.2, s + 26), 0.45, 1.0),
        (norm(rush), 0.47, 0.35),
    ], sec), 1.4, 1800, 0.22, s + 27)
    sec = 3.9
    out["intro"] = room(mix([
        (ratchet(1.2, 5, s + 28, 1900), 0.0, 0.5),
        (metal(392, 0.3, tau=0.08, bright=0.5, seed=s + 29, hit=1.0), 1.2, 0.5),
        (thump(0.3, 160, 70, 0.04, s + 30, noise_lp=1500), 1.2, 0.5),
        (hull_groan(1.2, s + 31, 30, 55, 240), 1.35, 0.45),
        (chain(1.2, 30, s + 32, 1300, 3200, tau=0.03, spread=1.1), 1.35, 0.4),
        (metal(82, 1.8, tau=0.6, bright=0.55, seed=s + 33, grit=0.4), 2.55, 0.75),
        (thump(1.2, 90, 24, 0.4, s + 34, noise_lp=220), 2.55, 1.0),
        (crackle(0.8, 500, 300, 3500, s + 35, env=expenv(0.8, 0.2)), 2.55, 0.35),
        (sub(1.3, 55, 30, 0.5), 2.55, 0.4),
    ], sec), 2.8, 1700, 0.32, s + 36)
    return out


# -- Bosses -----------------------------------------------------------------
D2, A2, D3, F3, A3, D4 = 73.42, 110.0, 146.83, 174.61, 220.0, 293.66


def underwater(sig, f0, f1):
    return tvfilter(sig, geo(f0, f1, len(sig) / R, 0.7), "lp")


def the_drowned_carillon(s):
    out = {}
    toll = bellsig(D3, 1.6, decay=1.1, bright=0.85, seed=s + 1, crack=0.45, doublet=2.2)
    out["attack"] = room(mix([
        (whoosh(0.45, 90, 450, s + 2, q=0.9, peak=0.85), 0.0, 0.55),
        (toll, 0.42, 0.75),
        (thump(0.6, 90, 28, 0.2, s + 3, noise_lp=250), 0.42, 0.9),
        (sub(0.6, 70, 36, 0.25), 0.42, 0.6),
        (bubbles(0.6, 14, 250, 1000, s + 4, amp=0.3), 0.45, 1.0),
    ], 1.2), 2.2, 1800, 0.3, s + 5)
    out["hurt"] = room(mix([
        (bellsig(D4 * 1.06, 0.6, decay=0.25, bright=1.2, seed=s + 6, crack=0.7, crack_rate=53), 0.0, 0.6),
        (metal(620, 0.4, tau=0.1, bright=0.7, seed=s + 7, grit=0.5, hit=1.0), 0.0, 0.5),
        (thump(0.35, 110, 45, 0.08, s + 8), 0.0, 0.6),
    ], 0.6), 1.4, 1900, 0.2, s + 9)
    sec = 2.9
    frag = buf(sec)
    r = np.random.default_rng(s + 10)
    for k in range(20):
        at = 0.25 + r.uniform(0, 1) ** 1.5 * 1.4
        put(frag, metal(np.exp(r.uniform(np.log(300), np.log(1400))), 0.5, tau=r.uniform(0.06, 0.16), bright=0.6,
                        seed=s + 800 + k, grit=0.4), at, r.uniform(0.15, 0.45) * np.exp(-(at - 0.25) / 0.8))
    big = bellsig(D3, 2.8, decay=1.3, bright=1.0, seed=s + 11, crack=0.9, crack_rate=31)
    big *= np.clip(1 - np.linspace(0, 1, len(big)) * 1.2, 0, 1) ** 0.5
    out["death"] = room(mix([
        (big, 0.0, 0.7),
        (crackle(0.5, 1200, 1500, 9000, s + 12, env=expenv(0.5, 0.12)), 0.2, 0.55),
        (frag, 0.0, 0.7),
        (thump(1.2, 85, 22, 0.45, s + 13, noise_lp=200), 0.0, 1.0),
        (sub(2.2, 75, 25, 0.8, att=0.05), 0.15, 0.7),
        (underwater(norm(wn(2.0, s + 14)) * swell(2.0, 0.6, 1.4), 300, 1600), 0.3, 0.25),
        (bubbles(2.0, 50, 150, 900, s + 15, gain_decay=1.2, amp=0.35), 0.4, 1.0),
    ], sec), 2.8, 1700, 0.34, s + 16)
    x = tt(0.75)
    hum = (np.sin(TAU * D2 * x) + 0.5 * np.sin(TAU * D3 * x) + 0.25 * np.sin(TAU * D3 * 1.19 * x)) * env_ar(0.75, 0.06, 0.18)
    out["block"] = room(mix([
        (lp(thump(0.4, 80, 35, 0.12, s + 17), 900), 0.0, 0.9),
        (metal(D3 * 2, 0.5, tau=0.12, bright=0.5, ratios=PLATE, seed=s + 70, hit=1.0), 0.0, 0.35),
        (norm(hum), 0.0, 0.3),
        (lp(bellsig(D3, 0.7, decay=0.4, bright=0.4, seed=s + 18, crack=0.3), 1200), 0.0, 0.4),
    ], 0.75), 1.6, 1700, 0.22, s + 19)
    sec = 1.25
    x = tt(sec)
    rev = bellsig(D3, sec, decay=0.7, bright=0.8, seed=s + 20, crack=0.4)[::-1] * swell(sec, 1.0, 1.0)
    throb = (np.sin(TAU * D2 * x) * (0.6 + 0.4 * np.sin(TAU * 5 * x * (1 + x)))) * swell(sec, 0.9, 1.5)
    out["cast"] = room(mix([
        (underwater(norm(rev), 400, 3500), 0.0, 0.6),
        (norm(throb), 0.0, 0.55),
        (bubbles(sec, 26, 250, 1400, s + 21, amp=0.3), 0.0, 1.0),
    ], sec), 1.8, 1800, 0.28, s + 22)
    sec = 4.0
    intro_toll = bellsig(D3, 3.6, decay=1.8, bright=1.0, seed=s + 23, crack=0.5, doublet=2.5)
    swell_in = underwater(norm(wn(1.3, s + 24)) * swell(1.3, 1.1, 2.0), 200, 1400)
    out["intro"] = room(mix([
        (swell_in, 0.0, 0.35),
        (bubbles(1.3, 30, 200, 1200, s + 25, amp=0.3), 0.0, 1.0),
        (underwater(intro_toll, 900, 7000), 1.1, 0.85),
        (bellsig(D2, 3.0, decay=1.6, bright=0.3, seed=s + 26), 1.1, 0.35),
        (thump(1.5, 80, 20, 0.6, s + 27, noise_lp=180), 1.1, 1.0),
        (sub(2.8, 70, 24, 1.1, att=0.04), 1.1, 0.75),
        (crackle(1.6, 140, 700, 5000, s + 28, env=expenv(1.6, 0.5)), 1.15, 0.3),
        (chain(1.6, 14, s + 29, 900, 2600, tau=0.06, start=0.1), 1.15, 0.25),
    ], sec), 3.4, 1700, 0.38, s + 30)
    return out


def overflow_horn(sec, seed, notes=(D2, A2), bright=600):
    x = tt(sec)
    vib = 1 + 0.004 * np.sin(TAU * 5.2 * x) + 0.003 * smooth_noise(sec, 6, seed)
    tone = np.zeros_like(x)
    for f in notes:
        ph = TAU * np.cumsum(f * vib) / R
        for k in range(1, 30):
            if f * k > 5000:
                break
            tone += np.sin(k * ph) / k
    tone = tvfilter(tone, np.interp(x, [0, 0.25, sec], [bright * 0.4, bright, bright * 0.6]), "lp")
    tone += 0.12 * norm(band(wn(sec, seed + 1), 300, 1500))
    return norm(tone) * env_ar(sec, 0.15, 0.25, sec - 0.55)


def torrent(sec, seed, lo=200, hi=3000):
    nz = band(wn(sec, seed), lo, hi) * (0.8 + 0.2 * smooth_noise(sec, 6, seed + 1))
    return norm(nz + 0.3 * bubbles(sec, int(sec * 40), 200, 1500, seed + 2, amp=0.5))


def the_sluiceheart(s):
    out = {}
    x = tt(0.4)
    steam = hp(wn(0.4, s + 1), 2500) * swell(0.4, 0.3, 2.0)
    out["attack"] = room(mix([
        (norm(steam), 0.0, 0.45),
        (metal(82, 1.0, tau=0.35, bright=0.55, seed=s + 2, grit=0.4), 0.37, 0.65),
        (thump(0.6, 100, 26, 0.2, s + 3, noise_lp=250), 0.37, 1.0),
        (splash(0.6, 1.0, s + 4, 2200, 10), 0.38, 0.45),
        (sub(0.6, 65, 32, 0.25), 0.37, 0.5),
    ], 1.0), 1.8, 1700, 0.24, s + 5)
    out["hurt"] = room(mix([
        (metal(196, 0.5, tau=0.15, bright=0.6, ratios=BAR, seed=s + 6, grit=0.3), 0.0, 0.55),
        (metal(311, 0.4, tau=0.1, bright=0.55, ratios=BAR, seed=s + 7), 0.01, 0.35),
        (splash(0.45, 0.8, s + 8, 2200, 8), 0.0, 0.5),
        (ratchet(0.2, 45, s + 9, 3500), 0.03, 0.25),
        (thump(0.35, 110, 45, 0.08, s + 10), 0.0, 0.6),
    ], 0.6), 1.4, 1800, 0.2, s + 11)
    sec = 2.9
    out["death"] = room(mix([
        (hull_groan(0.9, s + 12, 22, 50, 170), 0.0, 0.5),
        (metal(65, 1.6, tau=0.5, bright=0.6, seed=s + 13, grit=0.5), 0.8, 0.75),
        (thump(1.2, 100, 22, 0.45, s + 14, noise_lp=220), 0.8, 1.0),
        (torrent(1.9, s + 15) * env_ar(1.9, 0.04, 0.6), 0.82, 0.6),
        (overflow_horn(1.3, s + 16, notes=(D2, A2 * 0.97), bright=500) * np.linspace(1, 0.1, n_of(1.3)), 0.85, 0.4),
        (chain(1.4, 18, s + 17, 700, 2200, tau=0.06, start=0.0), 0.85, 0.35),
        (sub(1.8, 70, 24, 0.7, att=0.03), 0.8, 0.6),
    ], sec), 2.8, 1700, 0.32, s + 18)
    out["block"] = room(mix([
        (metal(73, 0.8, tau=0.25, bright=0.5, seed=s + 19, grit=0.4, hit=1.0), 0.0, 0.6),
        (thump(0.6, 90, 28, 0.18, s + 20, noise_lp=250), 0.0, 1.0),
        (splash(0.5, 0.9, s + 21, 2000, 8), 0.02, 0.45),
    ], 0.75), 1.5, 1700, 0.2, s + 22)
    sec = 1.25
    x = tt(sec)
    whine = osc(geo(220, 660, sec, 1.4)) * swell(sec, 0.95, 1.6) * 0.5 + norm(hp(wn(sec, s + 23), 3000)) * swell(sec, 0.9, 2.0) * 0.4
    out["cast"] = room(mix([
        (ratchet(0.8, 9, s + 24, 2200, accel=1.6), 0.0, 0.4),
        (whine, 0.0, 0.7),
        (overflow_horn(0.5, s + 25, notes=(A2,), bright=900), 0.75, 0.55),
    ], sec), 1.6, 1800, 0.24, s + 26)
    sec = 4.0
    x = tt(2.0)
    wheel = band(wn(2.0, s + 27), 300, 2500) * (0.5 + 0.5 * np.sin(TAU * np.cumsum(geo(2, 14, 2.0)) / R)) ** 2
    out["intro"] = room(mix([
        (overflow_horn(2.0, s + 28), 0.0, 0.8),
        (torrent(2.4, s + 29) * swell(2.4, 1.6, 1.5), 0.2, 0.35),
        (norm(wheel) * swell(2.0, 1.6, 2.0), 0.9, 0.35),
        (metal(65, 1.6, tau=0.55, bright=0.55, seed=s + 30, grit=0.4), 2.6, 0.7),
        (thump(1.3, 95, 22, 0.5, s + 31, noise_lp=220), 2.6, 1.0),
        (sub(1.4, 60, 26, 0.6), 2.6, 0.6),
        (splash(1.3, 1.8, s + 32, 1800, 20), 2.62, 0.45),
    ], sec), 3.2, 1700, 0.34, s + 33)
    return out


def sounding_ping(sec, seed, f=440.0, echoes=4, gap=0.27):
    out = buf(sec)
    for k in range(echoes):
        x = tt(min(0.6, sec))
        p = osc(np.full(len(x), f) * (1 - 0.03 * x)) * np.exp(-x / 0.18) * np.minimum(1, x / 0.003)
        p += 0.3 * np.sin(TAU * f * 2.01 * x) * np.exp(-x / 0.08)
        if k:
            p = lp(p, 4000 / (k + 1))
        put(out, p, k * gap, 0.55 ** k)
    return out


def scale_slither(sec, seed):
    x = tt(sec)
    nz = band(wn(sec, seed), 600, 4000)
    scales = crackle(sec, 900, 1500, 6000, seed + 1)
    return norm(norm(nz) * (0.5 + 0.5 * np.abs(smooth_noise(sec, 18, seed + 2))) + 0.5 * scales)


def the_saltcoil(s):
    out = {}
    out["attack"] = room(mix([
        (whoosh(0.45, 120, 900, s + 1, q=0.9, peak=0.85), 0.0, 0.6),
        (splash(0.7, 1.3, s + 2, 2400, 14), 0.4, 0.7),
        (thump(0.6, 95, 28, 0.18, s + 3), 0.4, 1.0),
        (metal(330, 0.5, tau=0.14, bright=0.6, ratios=PLATE, seed=s + 4, grit=0.2), 0.41, 0.35),
        (growl(0.45, 70, VOWEL_AH, s + 5, rough=1.0, breath=0.6) * env_ar(0.45, 0.05, 0.1), 0.0, 0.35),
    ], 1.1), 1.6, 1800, 0.24, s + 6)
    out["hurt"] = room(mix([
        (norm(hp(wn(0.4, s + 7), 2800)) * env_ar(0.4, 0.005, 0.12), 0.0, 0.5),
        (norm(lp(wn(0.12, s + 8) * expenv(0.12, 0.02, 0.001), 1500)), 0.0, 0.6),
        (metal(370, 0.35, tau=0.1, bright=0.6, seed=s + 9), 0.0, 0.35),
        (growl(0.4, 85, VOWEL_UH, s + 10, rough=1.0, breath=0.7, fcurve=geo(100, 70, 0.4)) * env_ar(0.4, 0.02, 0.1), 0.02, 0.55),
    ], 0.55), 1.3, 1800, 0.2, s + 11)
    sec = 2.9
    out["death"] = room(mix([
        (growl(1.8, 90, VOWEL_AH, s + 12, rough=1.0, breath=0.8, fcurve=geo(140, 40, 1.8, 0.7)) * env_ar(1.8, 0.04, 0.6), 0.0, 0.7),
        (norm(hp(wn(1.5, s + 13), 2500)) * env_ar(1.5, 0.01, 0.5) * (0.6 + 0.4 * np.abs(smooth_noise(1.5, 14, s + 14))), 0.0, 0.35),
        (splash(0.8, 1.4, s + 15, 2000, 12), 0.7, 0.6),
        (splash(0.8, 1.6, s + 16, 1700, 14), 1.05, 0.6),
        (thump(1.0, 85, 24, 0.35, s + 17, noise_lp=220), 1.05, 1.0),
        (sub(1.6, 60, 24, 0.6), 1.05, 0.6),
        (bubbles(1.6, 46, 150, 900, s + 18, gain_decay=1.0, amp=0.35), 1.15, 1.0),
        (metal(300, 0.6, tau=0.15, bright=0.6, seed=s + 19), 1.07, 0.3),
    ], sec), 2.8, 1700, 0.32, s + 20)
    out["block"] = room(mix([
        (scale_slither(0.55, s + 21) * swell(0.55, 0.3), 0.0, 0.5),
        (metal(260, 0.5, tau=0.18, bright=0.6, seed=s + 22, doublet=1.5, hit=0.8), 0.33, 0.6),
        (thump(0.35, 100, 45, 0.08, s + 23), 0.33, 0.6),
    ], 0.75), 1.4, 1800, 0.2, s + 24)
    sec = 1.25
    out["cast"] = room(mix([
        (sounding_ping(sec, s + 25, f=A3 * 2, echoes=4, gap=0.26), 0.0, 0.65),
        (underwater(norm(wn(sec, s + 26)) * swell(sec, 0.6, 1.4), 200, 900), 0.0, 0.18),
        (sub(sec, 55, 45, 0.35, att=0.1), 0.0, 0.25),
    ], sec), 2.0, 1900, 0.28, s + 27)
    sec = 4.0
    out["intro"] = room(mix([
        (underwater(norm(wn(1.6, s + 28)) * swell(1.6, 1.3, 1.6), 250, 2200), 0.0, 0.45),
        (bubbles(1.6, 40, 150, 1100, s + 29, amp=0.3), 0.0, 1.0),
        (splash(1.4, 2.2, s + 30, 2200, 26), 1.25, 0.6),
        (growl(1.9, 62, VOWEL_AH, s + 31, rough=1.0, breath=0.6, fcurve=geo(55, 82, 1.9, 0.6)) * env_ar(1.9, 0.25, 0.45, 0.9), 1.3, 0.85),
        (chain(1.2, 22, s + 32, 900, 2400, tau=0.05, spread=1.0), 1.35, 0.3),
        (sub(2.0, 58, 30, 0.8, att=0.15), 1.3, 0.55),
        (sounding_ping(1.1, s + 33, f=A3 * 2, echoes=3, gap=0.28), 2.85, 0.45),
    ], sec), 3.0, 1700, 0.34, s + 34)
    return out


def tide_anchor(s):
    out = {}
    out["attack"] = room(mix([
        (whoosh(0.3, 200, 1000, s + 1, q=1.2, peak=0.8), 0.0, 0.5),
        (chain(0.3, 10, s + 2, 1500, 3400, tau=0.03, spread=0.25), 0.0, 0.3),
        (metal(240, 0.6, tau=0.18, bright=0.55, seed=s + 3, grit=0.4), 0.27, 0.65),
        (thump(0.4, 120, 45, 0.09, s + 4), 0.27, 0.8),
    ], 0.8), 1.0, 1800, 0.16, s + 5)
    out["hurt"] = room(mix([
        (bellsig(523.3, 0.4, decay=0.15, bright=0.7, seed=s + 6), 0.0, 0.45),
        (metal(280, 0.35, tau=0.08, bright=0.5, seed=s + 7, grit=0.5), 0.0, 0.5),
        (thump(0.25, 120, 55, 0.05, s + 8), 0.0, 0.5),
    ], 0.45), 0.7, 1800, 0.14, s + 9)
    out["death"] = room(mix([
        (bellsig(523.3, 1.5, decay=0.9, bright=0.7, seed=s + 10), 0.0, 0.5),
        (metal(220, 0.8, tau=0.25, bright=0.55, seed=s + 11, grit=0.4), 0.0, 0.5),
        (thump(0.5, 110, 36, 0.12, s + 12), 0.0, 0.8),
        (splash(0.7, 1.1, s + 13, 2000, 10), 0.3, 0.5),
        (bubbles(1.2, 34, 200, 900, s + 14, gain_decay=0.7, amp=0.4), 0.35, 1.0),
    ], 1.7), 1.6, 1800, 0.26, s + 15)
    x = tt(0.6)
    lap = norm(lp(wn(0.6, s + 16), 900)) * (0.5 + 0.5 * np.sin(TAU * 2.2 * x - 1.2)) ** 2
    out["block"] = room(mix([
        (bellsig(523.3, 0.6, decay=0.35, bright=0.6, seed=s + 17), 0.0, 0.45),
        (lap, 0.0, 0.5),
        (metal(250, 0.35, tau=0.08, bright=0.5, seed=s + 18, grit=0.4), 0.0, 0.4),
    ], 0.65), 0.9, 1800, 0.16, s + 19)
    x = tt(1.1)
    glow = norm(np.sin(TAU * 261.6 * x) + 0.5 * np.sin(TAU * 392 * x)) * swell(1.1, 0.5) * 0.3
    out["cast"] = room(mix([
        (bellsig(523.3, 1.1, decay=0.3, bright=0.8, seed=s + 20), 0.0, 0.55),
        (bellsig(523.3, 0.8, decay=0.25, bright=0.8, seed=s + 21), 0.35, 0.5),
        (glow, 0.0, 0.5),
    ], 1.15), 1.4, 1900, 0.24, s + 22)
    sec = 2.2
    out["intro"] = room(mix([
        (bellsig(523.3, 1.8, decay=0.8, bright=0.7, seed=s + 23), 0.0, 0.5),
        (bellsig(523.3, 1.4, decay=0.7, bright=0.7, seed=s + 24), 0.75, 0.45),
        (norm(lp(wn(sec, s + 25), 800)) * (0.5 + 0.5 * np.sin(TAU * 1.3 * tt(sec) - 1.4)) ** 2, 0.0, 0.35),
        (chain(0.6, 10, s + 26, 1300, 3000, tau=0.035, spread=0.4), 1.3, 0.35),
    ], sec), 1.8, 1800, 0.28, s + 27)
    return out


# (display name, rank, builder, encounters it appears in)
ENEMIES = [
    ("Corroded Beadle", "normal", corroded_beadle, "corroded, bell_escort"),
    ("Gutter Chime", "normal", gutter_chime, "rookery, bell_escort"),
    ("Lead Talon", "normal", lead_talon, "rookery"),
    ("Shellback", "normal", shellback, "reef_shellbacks"),
    ("Reef Darter", "normal", reef_darter, "reef_shellbacks"),
    ("Brine Mimic", "normal", brine_mimic, "mimic_pool"),
    ("Kelp Lurker", "normal", kelp_lurker, "mimic_pool"),
    ("Brine Leech", "normal", brine_leech, "brine_leeches"),
    ("Wrack Drudge", "normal", wrack_drudge, "brine_leeches"),
    ("Tideglass Crawler", "normal", tideglass_crawler, "tideglass_patrol"),
    ("Silt Lantern", "normal", silt_lantern, "tideglass_patrol"),
    ("Sexton of Glass", "elite", sexton_of_glass, "sexton"),
    ("Drowned Anchorite", "elite", drowned_anchorite, "drowned_anchorite"),
    ("Barnacle Hulk", "elite", barnacle_hulk, "barnacle_hulk"),
    ("Drowned Deckhand", "elite", drowned_deckhand, "wreck_crew"),
    ("Drowned Bosun", "elite", drowned_bosun, "wreck_crew"),
    ("Wreck Captain", "elite", wreck_captain, "wreck_crew"),
    ("The Lockwarden", "elite", the_lockwarden, "lockwarden"),
    ("The Drowned Carillon", "boss", the_drowned_carillon, "carillon_trial (and lab carillon)"),
    ("The Sluiceheart", "boss", the_sluiceheart, "sluiceheart"),
    ("The Saltcoil", "boss", the_saltcoil, "saltcoil"),
    ("Tide Anchor", "boss", tide_anchor, "saltcoil (boss minion)"),
]


def main():
    outdir = sys.argv[1] if len(sys.argv) > 1 else "godot/assets/audio/enemies"
    only = set(sys.argv[2:])
    rows = []
    for name, rank, builder, _enc in ENEMIES:
        sl = slug(name)
        if only and sl not in only:
            continue
        raw = builder(seed_of(sl) % 100000)
        cues = ["attack", "hurt", "death", "block", "cast"] + (["intro"] if rank != "normal" else [])
        for cue in cues:
            target = None
            if rank == "boss":
                target = CUE_RMS[cue] + 0.8
            sig = finish(raw[cue], cue, target)
            dec = write_cue(os.path.join(outdir, sl, cue + ".ogg"), sig)
            rows.append((sl, cue, len(dec) / R, 20 * np.log10(np.max(np.abs(dec)) + 1e-12), A.rms_db(dec),
                         float(np.mean(dec)), float(np.max(np.abs(dec[:16]))), float(np.max(np.abs(dec[-16:]))),
                         float(np.max(np.abs(np.diff(dec[:64])))), float(np.max(np.abs(np.diff(dec[-64:]))))))
        print(f"done {sl}", flush=True)
    print(f"{'slug':24s} {'cue':7s} {'len s':>6s} {'peak':>6s} {'rms':>6s} {'dc':>8s} {'head':>6s} {'tail':>6s} {'jmpH':>6s} {'jmpT':>6s}")
    bad = 0
    for r in rows:
        sl, cue, ln, pk, rms, dc, head, tail, jh, jt = r
        lo, hi = CUE_RANGE[cue]
        flags = []
        if not (-3.0 <= pk <= -0.5):
            flags.append("PEAK")
        if not (lo - 0.01 <= ln <= hi + 0.02):
            flags.append("LEN")
        if abs(dc) > 5e-3:
            flags.append("DC")
        if head > 0.05 or tail > 0.02:
            flags.append("CLICK")
        if rms < -30:
            flags.append("QUIET")
        bad += bool(flags)
        print(f"{sl:24s} {cue:7s} {ln:6.2f} {pk:6.2f} {rms:6.1f} {dc:8.5f} {head:6.3f} {tail:6.3f} {jh:6.3f} {jt:6.3f} {' '.join(flags)}")
    print(f"{len(rows)} files, {bad} flagged")


if __name__ == "__main__":
    main()
