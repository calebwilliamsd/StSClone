"""Shared numpy toolkit for Bellwrought's generated music and sound effects.

Run with the Blender venv's Python (it has numpy):
    /home/claude/bpyenv/bin/python art/audio/<script>.py <outdir>

Everything is synthesized from oscillators, noise, filters and envelopes,
so no recorded or third-party audio is used. Files are written as Ogg Vorbis
through ffmpeg (libvorbis).
"""
import os
import subprocess
import tempfile
import wave

import numpy as np

RATE = 44100
# Inharmonic partials of a cast bell: (ratio, amplitude, decay seconds).
BELL = [(0.5, 0.55, 1.6), (1.0, 1.0, 1.0), (1.19, 0.45, 0.9), (1.5, 0.35, 0.75), (2.0, 0.6, 0.6),
        (2.52, 0.25, 0.45), (2.66, 0.2, 0.4), (3.01, 0.18, 0.35), (4.1, 0.12, 0.25), (5.4, 0.08, 0.18)]


def t(seconds):
    return np.arange(int(RATE * seconds)) / RATE


def silence(seconds, channels=1):
    n = int(RATE * seconds)
    return np.zeros(n) if channels == 1 else np.zeros((n, channels))


def midi(note):
    return 440.0 * 2 ** ((note - 69) / 12)


# ---- oscillators -------------------------------------------------------
def sine(freq, seconds, phase=0.0):
    return np.sin(2 * np.pi * np.cumsum(np.broadcast_to(freq, int(RATE * seconds)) / RATE) + phase)


def saw(freq, seconds, harmonics=24):
    """Band-limited saw from additive sines (freq may be a scalar)."""
    x = t(seconds)
    out = np.zeros_like(x)
    for k in range(1, harmonics + 1):
        if freq * k > RATE / 2.2:
            break
        out += np.sin(2 * np.pi * freq * k * x) / k
    return out * 0.6


def square(freq, seconds, harmonics=24):
    x = t(seconds)
    out = np.zeros_like(x)
    for k in range(1, harmonics * 2, 2):
        if freq * k > RATE / 2.2:
            break
        out += np.sin(2 * np.pi * freq * k * x) / k
    return out * 0.8


def supersaw(freq, seconds, voices=5, spread=0.012, harmonics=16, seed=0):
    rng = np.random.default_rng(seed)
    out = np.zeros(int(RATE * seconds))
    for v in range(voices):
        d = 1.0 + spread * (v - (voices - 1) / 2) / max(1, voices - 1) * 2
        s = saw(freq * d, seconds, harmonics)
        out += np.roll(s, rng.integers(0, 2000))
    return out / voices


def noise(seconds, seed=0):
    return np.random.default_rng(seed).uniform(-1, 1, int(RATE * seconds))


def bell(freq, seconds, decay=1.0, brightness=1.0, seed=0):
    rng = np.random.default_rng(seed)
    x = t(seconds)
    out = np.zeros_like(x)
    for ratio, amp, life in BELL:
        a = amp * (brightness if ratio > 2 else 1.0)
        out += a * np.sin(2 * np.pi * freq * ratio * x + rng.random() * 6.28) * np.exp(-x / (life * decay))
    return out * np.minimum(1, x * 400)


def pluck(freq, seconds, damping=0.996, seed=0):
    """Karplus-Strong string."""
    n = int(RATE * seconds)
    period = max(2, int(RATE / freq))
    buf = np.random.default_rng(seed).uniform(-1, 1, period)
    out = np.empty(n)
    for i in range(n):
        j = i % period
        out[i] = buf[j]
        buf[j] = damping * 0.5 * (buf[j] + buf[(j + 1) % period])
    return out


# ---- envelopes ---------------------------------------------------------
def adsr(seconds, a=0.01, d=0.1, s=0.7, r=0.2):
    n = int(RATE * seconds)
    env = np.full(n, s, dtype=float)
    na, nd, nr = int(RATE * a), int(RATE * d), int(RATE * r)
    na = min(na, n)
    env[:na] = np.linspace(0, 1, na, endpoint=False)
    nd = min(nd, n - na)
    env[na:na + nd] = np.linspace(1, s, nd, endpoint=False)
    if nr > 0 and nr < n:
        env[n - nr:] *= np.linspace(1, 0, nr)
    return env


def decay(seconds, tau, attack=0.002):
    x = t(seconds)
    return np.exp(-x / tau) * np.minimum(1, x / max(attack, 1e-5))


# ---- filters (FFT domain, zero phase) ----------------------------------
def _spectral(sig, gain_fn):
    n = len(sig)
    spec = np.fft.rfft(sig, n)
    f = np.fft.rfftfreq(n, 1 / RATE)
    return np.fft.irfft(spec * gain_fn(f), n)


def lowpass(sig, cutoff, order=2):
    return _spectral(sig, lambda f: 1 / np.sqrt(1 + (f / cutoff) ** (2 * order)))


def highpass(sig, cutoff, order=2):
    return _spectral(sig, lambda f: 1 / np.sqrt(1 + (cutoff / np.maximum(f, 1e-3)) ** (2 * order)))


def bandpass(sig, center, q=2.0):
    bw = center / q
    return _spectral(sig, lambda f: 1 / np.sqrt(1 + ((f - center) / (bw / 2)) ** 4))


def sweep_filter(sig, start, end, block=1024):
    """Time-varying low-pass: cutoff moves exponentially from start to end Hz."""
    out = np.zeros(len(sig))
    hop = block // 2
    win = np.hanning(block)
    steps = max(1, (len(sig) - block) // hop + 1)
    for i in range(steps):
        cut = start * (end / start) ** (i / max(1, steps - 1))
        seg = sig[i * hop:i * hop + block]
        if len(seg) < block:
            seg = np.pad(seg, (0, block - len(seg)))
        out[i * hop:i * hop + block] += lowpass(seg * win, cut)[:len(out[i * hop:i * hop + block])]
    return out


# ---- space and dynamics -----------------------------------------------
def reverb_ir(seconds=2.4, damping=3000, seed=7, stereo=True):
    """Synthetic hall impulse response: early reflections plus a dark tail."""
    rng = np.random.default_rng(seed)
    x = t(seconds)
    chans = []
    for c in range(2 if stereo else 1):
        tail = rng.normal(0, 1, len(x)) * np.exp(-x * 6.9 / seconds)
        tail = lowpass(tail, damping)
        for k in range(8):
            pos = int(RATE * rng.uniform(0.005, 0.06))
            tail[pos] += rng.uniform(0.3, 0.8) * (1 if rng.random() > 0.5 else -1)
        tail /= np.sqrt(np.sum(tail ** 2)) + 1e-9
        chans.append(tail)
    return np.stack(chans, axis=1) if stereo else chans[0]


def convolve(sig, ir):
    n = len(sig) + len(ir) - 1
    size = 1 << (n - 1).bit_length()
    return np.fft.irfft(np.fft.rfft(sig, size) * np.fft.rfft(ir, size), size)[:n]


def reverb(sig, mix=0.25, seconds=2.4, damping=3000, seed=7):
    """Mono or stereo in, stereo out, length grows by the tail."""
    ir = reverb_ir(seconds, damping, seed)
    st = to_stereo(sig)
    wet = np.stack([convolve(st[:, c], ir[:, c]) for c in range(2)], axis=1)
    dry = np.zeros_like(wet)
    dry[:len(st)] = st
    return dry * (1 - mix) + wet * mix


def to_stereo(sig, pan=0.0):
    if sig.ndim == 2:
        return sig
    left = np.cos((pan + 1) * np.pi / 4)
    right = np.sin((pan + 1) * np.pi / 4)
    return np.stack([sig * left * 1.414, sig * right * 1.414], axis=1)


def mix_at(target, source, start, gain=1.0):
    """Add source into target at start seconds (both mono or both stereo)."""
    i = int(start * RATE)
    if i >= len(target):
        return target
    end = min(len(target), i + len(source))
    target[i:end] += source[:end - i] * gain
    return target


def soft_clip(sig, drive=1.0):
    return np.tanh(sig * drive) / np.tanh(drive)


def compress(sig, threshold=0.5, ratio=3.0, window=0.01):
    mono = np.abs(sig) if sig.ndim == 1 else np.max(np.abs(sig), axis=1)
    k = max(1, int(RATE * window))
    env = np.convolve(mono, np.ones(k) / k, mode="same")
    gain = np.where(env > threshold, (threshold + (env - threshold) / ratio) / np.maximum(env, 1e-9), 1.0)
    return sig * (gain if sig.ndim == 1 else gain[:, None])


def normalize(sig, peak_db=-1.0):
    peak = np.max(np.abs(sig)) + 1e-12
    return sig * (10 ** (peak_db / 20) / peak)


def rms_db(sig):
    return 20 * np.log10(np.sqrt(np.mean(sig ** 2)) + 1e-12)


def fade(sig, fade_in=0.005, fade_out=0.02):
    sig = sig.copy()
    a, b = int(RATE * fade_in), int(RATE * fade_out)
    if a:
        ramp = np.linspace(0, 1, a)
        sig[:a] *= ramp if sig.ndim == 1 else ramp[:, None]
    if b:
        ramp = np.linspace(1, 0, b)
        sig[-b:] *= ramp if sig.ndim == 1 else ramp[:, None]
    return sig


def loop_seam(sig, crossfade=1.5):
    """Fold the tail of a track onto its head so it loops without a click."""
    n = int(RATE * crossfade)
    head, body, tail = sig[:n], sig[n:-n] if n else sig, sig[-n:]
    ramp = np.linspace(0, 1, n)
    if sig.ndim == 2:
        ramp = ramp[:, None]
    return np.concatenate([head * ramp + tail * (1 - ramp), body])


# ---- output ------------------------------------------------------------
def write_wav(path, sig):
    sig = np.clip(sig, -1, 1)
    channels = 1 if sig.ndim == 1 else sig.shape[1]
    data = (sig * 32767).astype("<i2").tobytes()
    with wave.open(path, "wb") as w:
        w.setnchannels(channels)
        w.setsampwidth(2)
        w.setframerate(RATE)
        w.writeframes(data)


def write_ogg(path, sig, quality=6):
    """Write Ogg Vorbis through ffmpeg. Creates parent folders."""
    os.makedirs(os.path.dirname(os.path.abspath(path)), exist_ok=True)
    with tempfile.NamedTemporaryFile(suffix=".wav", delete=False) as tmp:
        write_wav(tmp.name, sig)
    try:
        subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", tmp.name, "-c:a", "libvorbis",
                        "-q:a", str(quality), path], check=True)
    finally:
        os.unlink(tmp.name)
