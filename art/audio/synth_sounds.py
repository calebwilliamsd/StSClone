"""Synthesize the vertical slice's sound effects and ambience.

Usage: python art/audio/synth_sounds.py godot/assets/slice/audio

Every sound is generated from sine partials, filtered noise and envelopes,
so the slice ships no recorded or third-party audio. Bell tones use the
inharmonic partial ratios of a cast bell (hum, prime, tierce, quint, nominal).
"""
import array
import math
import os
import random
import sys
import wave

RATE = 44100
BELL = [(0.5, 0.55, 1.6), (1.0, 1.0, 1.0), (1.19, 0.45, 0.9), (1.5, 0.35, 0.75), (2.0, 0.6, 0.6),
        (2.52, 0.25, 0.45), (2.66, 0.2, 0.4), (3.01, 0.18, 0.35), (4.1, 0.12, 0.25), (5.4, 0.08, 0.18)]


def buffer(seconds):
    return [0.0] * int(RATE * seconds)


def add(target, source, start=0.0, gain=1.0):
    offset = int(start * RATE)
    for i, value in enumerate(source):
        if 0 <= offset + i < len(target):
            target[offset + i] += value * gain
    return target


def bell(frequency, seconds, decay=1.0, brightness=1.0, detune=0.0):
    out = buffer(seconds)
    for ratio, amplitude, life in BELL:
        freq = frequency * ratio * (1.0 + random.uniform(-detune, detune))
        amp = amplitude * (brightness if ratio > 2 else 1.0)
        tau = life * decay
        phase = random.random() * math.tau
        step = math.tau * freq / RATE
        beat = math.tau * 0.9 / RATE
        for i in range(len(out)):
            t = i / RATE
            envelope = math.exp(-t / tau) * min(1.0, t * 400.0)
            out[i] += math.sin(phase + step * i) * amp * envelope * (1.0 + 0.08 * math.sin(beat * i))
    return out


def noise(seconds, seed=0):
    random.seed(seed)
    return [random.uniform(-1.0, 1.0) for _ in range(int(RATE * seconds))]


def lowpass(samples, cutoff):
    out, last = [], 0.0
    alpha = 1.0 - math.exp(-math.tau * cutoff / RATE)
    for value in samples:
        last += alpha * (value - last)
        out.append(last)
    return out


def highpass(samples, cutoff):
    low = lowpass(samples, cutoff)
    return [a - b for a, b in zip(samples, low)]


def bandpass(samples, low, high):
    return lowpass(highpass(samples, low), high)


def envelope(samples, attack, release, hold=0.0):
    out = []
    for i, value in enumerate(samples):
        t = i / RATE
        if t < attack:
            gain = t / attack
        elif t < attack + hold:
            gain = 1.0
        else:
            gain = math.exp(-(t - attack - hold) / max(release, 1e-4))
        out.append(value * gain)
    return out


def sweep(start, end, seconds, shape=1.0):
    out, phase = [], 0.0
    count = int(RATE * seconds)
    for i in range(count):
        t = i / count
        frequency = start + (end - start) * (t ** shape)
        phase += math.tau * frequency / RATE
        out.append(math.sin(phase))
    return out


def normalize(samples, peak=0.9):
    top = max(1e-6, max(abs(v) for v in samples))
    return [v * peak / top for v in samples]


def write(path, samples):
    data = array.array("h", [int(max(-1.0, min(1.0, v)) * 32767) for v in samples])
    with wave.open(path, "wb") as handle:
        handle.setnchannels(1)
        handle.setsampwidth(2)
        handle.setframerate(RATE)
        handle.writeframes(data.tobytes())


# --- Sounds ----------------------------------------------------------------

def card_draw():
    return normalize(envelope(bandpass(noise(0.16, 1), 1800, 6000), 0.05, 0.04), 0.7)


def card_hover():
    return normalize(envelope(bandpass(noise(0.03, 2), 3000, 9000), 0.002, 0.008), 0.5)


def card_play():
    swish = envelope(bandpass(noise(0.28, 3), 900, 4500), 0.09, 0.07)
    slap = envelope(lowpass(noise(0.08, 4), 2500), 0.001, 0.02)
    return normalize(add(swish, slap, 0.12, 0.8), 0.8)


def thud(seconds, top, bottom, seed):
    body = envelope(sweep(top, bottom, seconds, 0.5), 0.002, seconds * 0.35)
    crack = envelope(lowpass(noise(seconds, seed), 3000), 0.001, 0.03)
    return add(body, crack, 0, 0.6)


def hit_light():
    out = thud(0.35, 160, 55, 5)
    add(out, bell(820, 0.35, 0.18, 1.2), 0, 0.25)
    return normalize(out, 0.85)


def hit_heavy():
    out = thud(0.9, 120, 38, 6)
    add(out, envelope(lowpass(noise(0.9, 7), 600), 0.003, 0.25), 0, 0.8)
    add(out, bell(310, 0.9, 0.5, 1.4, 0.01), 0.01, 0.45)
    return normalize(out, 0.95)


def block_gain():
    out = add(bell(1240, 0.6, 0.28, 0.8), bell(1660, 0.6, 0.22, 0.6), 0.04, 0.6)
    return normalize(add(out, envelope(bandpass(noise(0.4, 8), 4000, 10000), 0.05, 0.1), 0, 0.15), 0.6)


def block_hit():
    out = bell(980, 0.5, 0.16, 1.6, 0.02)
    add(out, envelope(bandpass(noise(0.12, 9), 2000, 8000), 0.001, 0.02), 0, 0.7)
    add(out, thud(0.2, 140, 70, 10), 0, 0.4)
    return normalize(out, 0.85)


def turn_bell():
    return normalize(bell(392, 2.6, 1.0, 0.9, 0.003), 0.7)


def enemy_turn():
    out = bell(196, 2.8, 1.2, 0.7, 0.004)
    return normalize(add(out, envelope(lowpass(noise(2.8, 11), 180), 0.3, 1.0), 0, 0.3), 0.75)


def shuffle():
    out = buffer(0.6)
    for i in range(9):
        add(out, envelope(bandpass(noise(0.05, 20 + i), 2000, 7000), 0.004, 0.012), i * 0.055, 0.8)
    return normalize(out, 0.6)


def exhaust():
    out = envelope(bandpass(noise(0.8, 12), 300, 3000), 0.05, 0.3)
    random.seed(13)
    for i in range(30):
        add(out, envelope(highpass(noise(0.01, 30 + i), 3000), 0.0005, 0.003), random.uniform(0.0, 0.7), random.uniform(0.3, 1.0))
    return normalize(out, 0.6)


def victory():
    out = buffer(4.0)
    for index, frequency in enumerate((392, 494, 587, 784)):
        add(out, bell(frequency, 3.6, 0.9, 0.8, 0.002), index * 0.22, 0.5)
    return normalize(out, 0.8)


def defeat():
    out = buffer(4.0)
    for index, frequency in enumerate((220, 196, 147)):
        add(out, bell(frequency, 3.0, 0.9, 0.5, 0.003), index * 0.7, 0.6)
    return normalize(out, 0.75)


def button():
    return normalize(envelope(add(bandpass(noise(0.05, 14), 1500, 5000), sweep(900, 600, 0.05), 0, 0.3), 0.002, 0.015), 0.5)


def deny():
    tone = add(sweep(180, 140, 0.22), sweep(190, 150, 0.22), 0, 0.8)
    return normalize(envelope(tone, 0.005, 0.07), 0.5)


def power():
    out = envelope(sweep(300, 1200, 0.9, 2.0), 0.4, 0.3, 0.3)
    add(out, bell(784, 1.2, 0.5, 1.0), 0.6, 0.6)
    return normalize(out, 0.6)


def buff():
    out = add(bell(659, 0.8, 0.35), bell(988, 0.8, 0.3), 0.08, 0.8)
    return normalize(out, 0.55)


def debuff():
    out = envelope(sweep(600, 220, 0.5), 0.01, 0.2)
    add(out, bell(311, 0.6, 0.3, 0.6), 0, 0.5)
    return normalize(out, 0.55)


def heal():
    out = buffer(1.0)
    for index, frequency in enumerate((523, 659, 784)):
        add(out, bell(frequency, 0.8, 0.35, 0.6), index * 0.07, 0.6)
    return normalize(out, 0.55)


def boss_intro():
    out = bell(98, 5.0, 2.2, 1.2, 0.004)
    add(out, envelope(lowpass(noise(5.0, 15), 120), 0.6, 1.6, 0.6), 0, 0.6)
    add(out, bell(147, 4.0, 1.6, 0.8, 0.004), 0.05, 0.4)
    return normalize(out, 0.9)


def ambience():
    seconds = 24.0
    count = int(RATE * seconds)
    out = [0.0] * count
    for frequency, gain, rate in ((55.0, 0.35, 0.07), (82.4, 0.22, 0.05), (110.3, 0.12, 0.09)):
        step = math.tau * frequency / RATE
        wobble = math.tau * rate / RATE
        for i in range(count):
            out[i] += math.sin(step * i) * gain * (0.7 + 0.3 * math.sin(wobble * i))
    wind = lowpass(lowpass(noise(seconds, 16), 400), 300)
    swell = math.tau / seconds / RATE * 2
    for i in range(count):
        out[i] += wind[i] * 2.2 * (0.6 + 0.4 * math.sin(swell * i))
    random.seed(17)
    for start in (3.0, 11.5, 18.0):
        add(out, bell(random.choice((147, 165, 131)), 5.0, 1.6, 0.4, 0.004), start, 0.10)
    for start in [random.uniform(0.5, 22.5) for _ in range(9)]:
        drip = envelope(sweep(random.uniform(900, 1400), random.uniform(1800, 2600), 0.06, 0.5), 0.001, 0.03)
        add(out, drip, start, 0.12)
    fade = int(RATE * 1.5)
    for i in range(fade):
        mix = i / fade
        out[i] = out[i] * mix + out[count - fade + i] * (1.0 - mix)
    out = out[:count - fade]
    return normalize(out, 0.6)


SOUNDS = {
    "card_draw": card_draw, "card_hover": card_hover, "card_play": card_play, "hit_light": hit_light,
    "hit_heavy": hit_heavy, "block_gain": block_gain, "block_hit": block_hit, "turn_bell": turn_bell,
    "enemy_turn": enemy_turn, "shuffle": shuffle, "exhaust": exhaust, "victory": victory, "defeat": defeat,
    "button": button, "deny": deny, "power": power, "buff": buff, "debuff": debuff, "heal": heal,
    "boss_intro": boss_intro, "ambience": ambience,
}


def main():
    out_dir = sys.argv[1]
    os.makedirs(out_dir, exist_ok=True)
    for name, build in SOUNDS.items():
        random.seed(name)
        write(os.path.join(out_dir, name + ".wav"), build())
        print("wrote", name)


if __name__ == "__main__":
    main()
