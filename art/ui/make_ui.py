"""Draw the bronze and lacquer interface textures.

Usage: blender -b --factory-startup -P art/ui/make_ui.py
Blender is used only for its bundled numpy. Every texture is computed here from
distance fields and noise, so nothing comes from an outside source. The results
go to godot/assets/ui and are stretched as nine-patches.
"""
import os
import struct
import zlib

import numpy as np

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "godot", "assets", "ui")
BRONZE_DARK = np.array([0.20, 0.125, 0.065])
BRONZE = np.array([0.58, 0.40, 0.20])
BRONZE_LIGHT = np.array([0.98, 0.82, 0.52])


def save(name, rgba):
    data = (np.clip(rgba, 0, 1) * 255 + .5).astype(np.uint8)
    h, w = data.shape[:2]
    raw = b"".join(b"\0" + data[y].tobytes() for y in range(h))

    def chunk(kind, body):
        return struct.pack(">I", len(body)) + kind + body + struct.pack(">I", zlib.crc32(kind + body))
    os.makedirs(OUT, exist_ok=True)
    with open(os.path.join(OUT, name + ".png"), "wb") as out:
        out.write(b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", w, h, 8, 6, 0, 0, 0))
                  + chunk(b"IDAT", zlib.compress(raw, 9)) + chunk(b"IEND", b""))


def grid(w, h):
    y, x = np.mgrid[0:h, 0:w].astype(float) + .5
    return x, y


def noise(w, h, cell, seed):
    rng = np.random.default_rng(seed)
    gx, gy = int(w / cell) + 3, int(h / cell) + 3
    table = rng.random((gy, gx))
    x, y = grid(w, h)
    fx, fy = x / cell, y / cell
    ix, iy = fx.astype(int), fy.astype(int)
    u, v = fx - ix, fy - iy
    u, v = u * u * (3 - 2 * u), v * v * (3 - 2 * v)
    return ((table[iy, ix] * (1 - u) + table[iy, ix + 1] * u) * (1 - v)
            + (table[iy + 1, ix] * (1 - u) + table[iy + 1, ix + 1] * u) * v)


def box(x, y, w, h, inset, cut):
    """Distance to a rectangle with its corners cut at 45 degrees and slightly eased."""
    px, py = np.abs(x - w / 2) - (w / 2 - inset), np.abs(y - h / 2) - (h / 2 - inset)
    flat = np.maximum(px, py)
    return np.maximum(flat, (px + py + cut) * .7071)


def rounded(x, y, w, h, inset, radius):
    px, py = np.abs(x - w / 2) - (w / 2 - inset) + radius, np.abs(y - h / 2) - (h / 2 - inset) + radius
    return np.hypot(np.maximum(px, 0), np.maximum(py, 0)) + np.minimum(np.maximum(px, py), 0) - radius


def cover(d):
    return np.clip(.5 - d, 0, 1)[..., None]


def mix(a, b, t):
    return a * (1 - t) + b * t


def bronze(x, y, w, h, level):
    """Level 0..1 from shadow to polished light, as an RGB field."""
    level = np.clip(level, 0, 1)[..., None]
    return np.where(level < .5, mix(BRONZE_DARK, BRONZE, level * 2), mix(BRONZE, BRONZE_LIGHT, level * 2 - 1))


def framed(name, w, h, body_top, body_bottom, rim=5.0, pad=7.0, cut=9.0, shine=.0, polish=.0, glow=None, sunk=False,
           rivets=False, alpha=1.0, seed=1, drop=3.0):
    """A lacquer plate in a beveled bronze frame with a soft drop shadow."""
    x, y = grid(w, h)
    outer = box(x, y, w, h, pad, cut)
    inner = box(x, y, w, h, pad + rim, max(cut - rim * .55, 1))
    out = np.zeros((h, w, 4))
    shadow = np.clip(1 - np.maximum(box(x, y - drop, w, h, pad, cut), 0) / pad, 0, 1) ** 2 * .62
    out[..., 3] = shadow * alpha
    if glow is not None:
        halo = (np.clip(1 - np.maximum(outer, 0) / pad, 0, 1) ** 1.6)[..., None]
        out[..., :3] = np.array(glow)
        out[..., 3] = np.maximum(out[..., 3], halo[..., 0] * .85)
    t = (y / h)[..., None]
    body = mix(np.array(body_top), np.array(body_bottom), t)
    grain = noise(w, h, 5, seed) * .5 + noise(w, h, 2, seed + 9) * .5
    body = body * (.93 + .14 * grain[..., None])
    edge = np.clip(-inner / 9, 0, 1)[..., None]
    body = body * (.55 + .45 * edge if not sunk else .35 + .65 * edge ** .7)
    if shine:
        gloss = np.clip(1 - np.abs(y - (pad + rim + 5)) / 6, 0, 1)
        body = body + gloss[..., None] * shine * np.array([1, .92, .8])
    # The frame is a rounded bar: lit on its upper and left sides, dark where it meets the plate.
    across = np.clip(-outer / rim, 0, 1)
    facing = np.sign(h / 2 - y) * (np.abs(y - h / 2) / (h / 2) > np.abs(x - w / 2) / (w / 2)) + \
        .55 * np.sign(w / 2 - x) * (np.abs(y - h / 2) / (h / 2) <= np.abs(x - w / 2) / (w / 2))
    bar = np.sin(across * np.pi)
    level = .24 + .34 * bar + .24 * facing * np.cos(across * np.pi) + .09 * (grain - .5) + polish
    frame = bronze(x, y, w, h, level)
    color = mix(frame, body, cover(inner))
    line = np.clip(1 - np.abs(inner) / 1.1, 0, 1)[..., None]
    color = mix(color, np.array([.035, .025, .02]), line * .85)
    rim_line = np.clip(1 - np.abs(outer + .6) / 1.0, 0, 1)[..., None]
    color = mix(color, np.array([.05, .032, .02]), rim_line * .8)
    if rivets:
        for cx in (pad + rim + 7, w - pad - rim - 7):
            for cy in (pad + rim + 7, h - pad - rim - 7):
                d = np.hypot(x - cx, y - cy)
                lit = .45 + .42 * np.clip((cx - x + cy - y) / 6, -1, 1)
                color = mix(color, np.array([.02, .015, .012]), np.clip(4.6 - d, 0, 1)[..., None] * .8)
                color = mix(color, bronze(x, y, w, h, lit), np.clip(3.6 - d, 0, 1)[..., None])
    mask = cover(outer)
    plate = cover(inner)[..., 0]
    out[..., :3] = mix(out[..., :3], color, mask)
    solid = mask[..., 0] * np.where(plate > 0, mix(1.0, alpha, plate), 1.0)
    out[..., 3] = solid + out[..., 3] * (1 - mask[..., 0])
    save(name, out)


def soft(name, w, h, color, border, alpha, radius=9.0, pad=7.0):
    """A quiet translucent plate with a hairline for floating readouts and tooltips."""
    x, y = grid(w, h)
    d = rounded(x, y, w, h, pad, radius)
    out = np.zeros((h, w, 4))
    out[..., 3] = np.clip(1 - np.maximum(rounded(x, y - 2, w, h, pad, radius), 0) / pad, 0, 1) ** 2 * .5
    t = (y / h)[..., None]
    body = np.array(color) * (1.12 - .3 * t)
    line = np.clip(1.2 - np.abs(d + 1.2), 0, 1)[..., None]
    body = mix(body, np.array(border) * (1.2 - .5 * t), line)
    mask = cover(d)
    out[..., :3] = mix(out[..., :3], body, mask)
    out[..., 3] = mask[..., 0] * np.maximum(alpha, line[..., 0] * .95) + out[..., 3] * (1 - mask[..., 0])
    save(name, out)


def knob(out, x, y, cx, cy, r):
    """A domed bronze stud laid over a texture."""
    d = np.hypot(x - cx, y - cy) - r
    light = np.clip(.62 - ((x - cx) * .35 + (y - cy) * .8) / (r * 2), 0, 1)[..., None]
    body = mix(BRONZE, BRONZE_LIGHT, light)
    body = mix(body, BRONZE_DARK * .6, np.clip(1.6 - np.abs(d + .6), 0, 1)[..., None])
    mask = cover(d)
    out[..., :3] = mix(out[..., :3], body, mask)
    out[..., 3] = mask[..., 0] + out[..., 3] * (1 - mask[..., 0])


def switch(name, on, dim=1.0):
    w, h = 54, 28
    x, y = grid(w, h)
    d = rounded(x, y, w, h, 2, 12)
    out = np.zeros((h, w, 4))
    color = np.array([.78, .34, .12] if on else [.075, .088, .12])
    out[..., :3] = mix(color * (.75 + .45 * (y / h))[..., None], BRONZE, np.clip(1.6 - np.abs(d + 1), 0, 1)[..., None])
    out[..., 3] = cover(d)[..., 0]
    knob(out, x, y, 39 if on else 15, 14, 10)
    out[..., :3] *= dim
    save(name, out)


def stud(name, r, dim=1.0):
    w = h = int(r * 2 + 4)
    x, y = grid(w, h)
    out = np.zeros((h, w, 4))
    knob(out, x, y, w / 2, h / 2, r)
    out[..., :3] *= dim
    save(name, out)


LACQUER = ((.135, .165, .225), (.065, .080, .115))
framed("panel", 120, 120, *LACQUER, rim=7, pad=9, cut=15, rivets=True, shine=.02, alpha=.97, seed=2)
framed("button", 84, 56, (.235, .275, .365), (.095, .115, .165), rim=4, cut=10, shine=.09, seed=3)
framed("button_hover", 84, 56, (.335, .375, .475), (.145, .165, .225), rim=4, cut=10, shine=.14, polish=.22, glow=(1, .72, .32), seed=3)
framed("button_pressed", 84, 56, (.080, .095, .135), (.150, .175, .235), rim=4, cut=10, polish=.08, sunk=True, seed=3)
framed("button_disabled", 84, 56, (.125, .130, .145), (.085, .090, .100), rim=4, cut=10, polish=-.16, seed=3)
framed("ember", 84, 56, (.74, .31, .12), (.33, .095, .045), rim=4, cut=10, shine=.16, polish=.08, seed=4)
framed("ember_hover", 84, 56, (.93, .46, .18), (.48, .15, .06), rim=4, cut=10, shine=.2, polish=.28, glow=(1, .62, .22), seed=4)
framed("ember_pressed", 84, 56, (.30, .09, .04), (.55, .20, .08), rim=4, cut=10, polish=.08, sunk=True, seed=4)
framed("field", 72, 48, (.045, .052, .070), (.075, .088, .115), rim=3, cut=7, polish=-.08, sunk=True, seed=5, drop=1)
framed("choice", 120, 84, (.170, .195, .260), (.080, .095, .135), rim=4, cut=13, shine=.05, seed=6)
framed("choice_hover", 120, 84, (.265, .270, .320), (.120, .125, .165), rim=4, cut=13, shine=.1, polish=.24, glow=(1, .72, .32), seed=6)
framed("choice_pressed", 120, 84, (.075, .085, .120), (.130, .145, .195), rim=4, cut=13, sunk=True, seed=6)
framed("choice_disabled", 120, 84, (.115, .120, .135), (.080, .085, .095), rim=4, cut=13, polish=-.18, seed=6)
soft("plate", 64, 64, (.055, .065, .092), (.62, .46, .27), .80)
# Tooltips get a slim beveled frame of their own, darker and warmer than a panel, so text reads on any backdrop.
framed("tooltip", 72, 72, (.115, .092, .084), (.052, .044, .052), rim=4, pad=6, cut=9, shine=.04, polish=.22, alpha=.97, seed=7, drop=2)
soft("bar", 64, 40, (.050, .058, .082), (.40, .30, .19), .88, radius=3)
switch("switch_on", True)
switch("switch_off", False)
switch("switch_on_disabled", True, .5)
switch("switch_off_disabled", False, .5)
stud("grabber", 10)
stud("grabber_hover", 12, 1.15)
print("UI textures written")
