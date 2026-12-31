#!/usr/bin/env python3
"""Paints the prop kit: the textures the code-drawn props share (world/props.gd), the ones the vessel kit
(make_vessels.py) has not: pine bark, silvered deadwood, pine needles, stone, tyre rubber, wicker, painted steel
(blue, red, olive), rusted steel, furniture oak, painted boards, linen, cigarette paper and its cork filter.
Each is an albedo, a normal and an ORM (R occlusion, G roughness, B metal), at about 512 px per metre (art bible,
section 4: props within reach). The needles carry their cut-out in the albedo's alpha.

Usage: python3 tools/make_props.py
Writes assets/textures/props/. Same seed, same pictures. Painted in code, so Brelm's own (no licence to log).

Layout: u runs along a picture's columns, v down its rows. Bark, deadwood, rubber and the papers are laid on a
drawn piece's own UVs (u round it, v along it); the rest tile in the piece's own space (WProps.mat).
"""
import os
import sys

import numpy as np
from PIL import Image

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import make_town_kit as kit  # noqa: E402
from make_town_kit import noise, smooth, hexc, mix, blur_wrap, cavity, save  # noqa: E402
import make_vessels as ves  # noqa: E402

OUT = os.path.join(kit.ROOT, "assets", "textures", "props")


def normal(hgt, strength, px):
    kit.PX = px
    return kit.normal_from(hgt, strength)


def grid(h, w):
    return np.arange(h)[:, None] * np.ones((1, w)), np.arange(w)[None, :] * np.ones((h, 1))


def cells(h, w, rng, n, sx=1.0, sy=1.0):
    """Tileable cells (Worley): distance to the nearest and second nearest of n points, with the cell's id.
    sx, sy stretch the cells (sy > 1: tall cells, as bark plates are)."""
    pts = np.stack([rng.uniform(0, h, n), rng.uniform(0, w, n)], 1)
    y, x = grid(h, w)
    d1 = np.full((h, w), 1e9, np.float32)
    d2 = np.full((h, w), 1e9, np.float32)
    ids = np.zeros((h, w), np.int32)
    for i, (py, px) in enumerate(pts):
        dy = np.abs(y - py)
        dy = np.minimum(dy, h - dy) / sy
        dx = np.abs(x - px)
        dx = np.minimum(dx, w - dx) / sx
        d = np.sqrt(dx * dx + dy * dy).astype(np.float32)
        closer = d < d1
        d2 = np.where(closer, d1, np.minimum(d2, d))
        ids = np.where(closer, i, ids)
        d1 = np.where(closer, d, d1)
    return d1, d2, ids


# ------------------------------------------------------------------ bark: a pine's plated bark, u round, v up (1 m a tile)

def bark(rng):
    S, px = 512, 512
    d1, d2, ids = cells(S, S, rng, 150, sx=1.0, sy=4.0)
    wid = 2.0 + 7.0 * noise(S, S, rng, 1.8)   # the fissures open and close along their run
    fiss = smooth(d2 - d1, 0.0, wid)          # 0 in the fissures between plates, 1 on a plate
    plate_tone = (ids * 7919 % 97) / 97.0
    flake = noise(S, S, rng, 1.4, sx=1.0, sy=3.0)
    scale = smooth(noise(S, S, rng, 0.7), 0.55, 0.75)   # thin scales flaking off each plate
    drift = noise(S, S, rng, 2.4)
    deep = hexc("#2B221C")
    a = hexc("#6A4E3C")
    b = hexc("#8A6248")   # the warm, reddish plates of a pine's upper bark
    c = hexc("#706A62")   # grey weathered plates
    col = mix(a, b, plate_tone)
    col = mix(col, c, smooth(drift, 0.45, 0.85) * 0.6)
    col = col * (0.82 + 0.3 * flake)[..., None] * (0.9 + 0.2 * scale)[..., None]
    col = mix(col, col * 0.7, smooth(d1, 6, 30) * 0.4)   # each plate rounded, darker toward its edge
    col = mix(deep, col, fiss)
    # Lichen: pale grey-green flecks on the plates, more on one side of the tile
    lich = noise(S, S, rng, 1.8)
    lk = smooth(lich, 0.72, 0.8) * fiss * (0.4 + 0.6 * drift)
    col = mix(col, hexc("#8E9A7C"), lk * 0.75)
    hgt = fiss * 0.006 + (flake - 0.5) * 0.0015 + lk * 0.0004
    ao = cavity(hgt, 5) * (0.55 + 0.45 * fiss)
    rough = 0.88 + 0.1 * flake
    save(OUT, "bark", col * ao[..., None] ** 0.4, normal(hgt, 1.0, px), ao, rough)


# ------------------------------------------------------------------ deadwood: silvered, checked along the grain (1 m a tile)

def deadwood(rng):
    S, px = 512, 512
    grain = noise(S, S, rng, 1.5, sx=1.0, sy=24.0, lo=2.0)
    fine = noise(S, S, rng, 0.9, sx=1.0, sy=14.0)
    drift = noise(S, S, rng, 2.4)
    col = mix(hexc("#5E584F"), hexc("#8C867A"), grain)
    col = mix(col, hexc("#6A5442"), smooth(drift, 0.45, 0.85) * 0.6)   # brown where it is less weathered
    col = col * (0.9 + 0.14 * fine)[..., None]
    # Checks: long dark cracks along the grain
    y, x = grid(S, S)
    hgt = (grain - 0.5) * 0.003
    ck = np.zeros((S, S), np.float32)
    for _ in range(22):
        cx = rng.uniform(0, S)
        y0 = rng.uniform(0, S)
        ln = rng.uniform(60, 260)
        wob = noise(S, 1, rng, 2.0)[:, 0] * 10
        dv = (y - y0) % S
        along = smooth(dv, 0, 20) * smooth(ln - dv, 0, 20)
        dx = np.abs(x - cx - wob[y.astype(int)])
        dx = np.minimum(dx, S - dx)
        ck = np.maximum(ck, smooth(2.2 - dx, 0, 1.6) * along)
    col = mix(col, hexc("#2E2620"), ck * 0.85)
    hgt -= ck * 0.004
    # Scraps of dark bark left in places
    br = smooth(noise(S, S, rng, 2.0), 0.78, 0.82)
    col = mix(col, hexc("#3B2E25") * (0.8 + 0.4 * fine)[..., None], br)
    hgt += br * 0.002
    ao = cavity(hgt, 4)
    rough = 0.86 + 0.1 * fine
    save(OUT, "deadwood", col * ao[..., None] ** 0.5, normal(hgt, 1.2, px), ao, rough)


# ------------------------------------------------------------------ needles: sprays of pine needles on a cut-out card

def needles(rng):
    """Four sprays across the card, each a twig down the middle (v) with needles off both sides, painted dark at the
    heart and lighter at the tips where the light catches them. Alpha is the cut-out (the card's edge is clear)."""
    S = 512
    col = np.zeros((S, S, 3), np.float32)
    alpha = np.zeros((S, S), np.float32)
    hgt = np.zeros((S, S), np.float32)
    y, x = grid(S, S)
    dark = hexc("#22361F")
    mid = hexc("#3B5A2C")
    tip = hexc("#7A9446")
    for k in range(3):
        cx = S * (0.17 + 0.33 * k) + rng.uniform(-8, 8)
        bend = rng.uniform(-18, 18)
        top, bot = rng.uniform(10, 30), S - rng.uniform(10, 30)
        # the twig
        t = np.clip((y - top) / (bot - top), 0, 1)
        tx = cx + bend * (t - 0.5) ** 2 * 4
        dx = np.abs(x - tx)
        twig = smooth(3.0 - dx, 0, 1.5) * ((y > top) & (y < bot))
        col = mix(col, hexc("#4A3626"), twig)
        alpha = np.maximum(alpha, twig)
        # the needles: many short strokes, angled up and out, in tufts along the twig
        for i in range(520):
            ty = rng.uniform(top + 6, bot - 4)
            tt = (ty - top) / (bot - top)
            sx = cx + bend * (tt - 0.5) ** 2 * 4
            side = -1 if i % 2 else 1
            ln = rng.uniform(34, 70) * (0.6 + 0.4 * np.sin(np.pi * min(max(tt, 0.05), 0.95)))
            ang = np.radians(rng.uniform(28, 80))
            ex = sx + side * np.sin(ang) * ln
            ey = ty - np.cos(ang) * ln
            # distance from (x,y) to the stroke from (sx,ty) to (ex,ey)
            vx, vy = ex - sx, ey - ty
            ll = vx * vx + vy * vy
            x0, x1 = int(max(min(sx, ex) - 3, 0)), int(min(max(sx, ex) + 3, S - 1))
            y0, y1 = int(max(min(ty, ey) - 3, 0)), int(min(max(ty, ey) + 3, S - 1))
            if x1 <= x0 or y1 <= y0:
                continue
            yy = y[y0:y1 + 1, x0:x1 + 1]
            xx = x[y0:y1 + 1, x0:x1 + 1]
            h = np.clip(((xx - sx) * vx + (yy - ty) * vy) / ll, 0, 1)
            d = np.sqrt((xx - sx - h * vx) ** 2 + (yy - ty - h * vy) ** 2)
            a = smooth(1.6 - d, 0, 1.1)
            shade = mix(mix(dark, mid, np.clip(h * 1.6, 0, 1)), tip, np.clip(h * 1.4 - 0.5, 0, 1) * rng.uniform(0.6, 1.0))
            shade = shade * rng.uniform(0.85, 1.12)
            sub = col[y0:y1 + 1, x0:x1 + 1]
            col[y0:y1 + 1, x0:x1 + 1] = mix(sub, shade, a)
            alpha[y0:y1 + 1, x0:x1 + 1] = np.maximum(alpha[y0:y1 + 1, x0:x1 + 1], a)
            hgt[y0:y1 + 1, x0:x1 + 1] = np.maximum(hgt[y0:y1 + 1, x0:x1 + 1], a * (1 - np.abs(h - 0.5)) * 0.002)
    # under the cut-out, the colour runs on (so the mip levels do not bleed black into the edges)
    fill = blur_wrap(col * alpha[..., None], 12) / np.maximum(blur_wrap(alpha, 12), 1e-3)[..., None]
    col = np.where(alpha[..., None] > 0.02, col, fill)
    os.makedirs(OUT, exist_ok=True)
    u8 = lambda a: (np.clip(a, 0, 1) * 255 + 0.5).astype(np.uint8)
    Image.fromarray(u8(np.concatenate([col, alpha[..., None]], -1)), "RGBA").save(os.path.join(OUT, "needles_albedo.png"))
    Image.fromarray(u8(normal(hgt, 1.0, 512))).save(os.path.join(OUT, "needles_normal.png"))
    ao = np.clip(0.6 + 0.4 * alpha, 0, 1)
    Image.fromarray(u8(np.stack([ao, np.full_like(ao, 0.8), np.zeros_like(ao)], -1))).save(os.path.join(OUT, "needles_orm.png"))


# ------------------------------------------------------------------ stone: grained grey stone, tinted by each land (2 m a tile)

def stone(rng):
    S, px = 1024, 512
    big = noise(S, S, rng, 2.6)
    mid = noise(S, S, rng, 1.8)
    fine = noise(S, S, rng, 0.8)
    bed = noise(S, S, rng, 1.6, sx=10.0)
    col = mix(hexc("#4E4A44"), hexc("#8A8478"), smooth(big, 0.15, 0.85))
    col = mix(col, hexc("#7A6A56"), smooth(mid, 0.45, 0.8) * 0.55)
    col = mix(col, hexc("#9C968A"), smooth(fine * 0.5 + big * 0.5, 0.72, 0.9) * 0.5)   # paler where the weather has scoured it
    col = col * (0.88 + 0.16 * fine)[..., None] * (0.94 + 0.1 * bed)[..., None]
    # Cracks and their dark lines
    d1, d2, _ = cells(S, S, rng, 14)
    crack = smooth(1.6 - (d2 - d1) - (noise(S, S, rng, 1.6) - 0.5) * 3, 0, 1.2) * smooth(noise(S, S, rng, 2.2), 0.5, 0.7)
    col = mix(col, hexc("#3A3630"), crack * 0.8)
    # Speckle: grains of darker and paler mineral
    sp = noise(S, S, rng, 0.2)
    col = mix(col, col * 0.6, smooth(sp, 0.78, 0.84) * 0.6)
    col = mix(col, col * 1.25, smooth(1 - sp, 0.8, 0.86) * 0.4)
    hgt = (big - 0.5) * 0.01 + (mid - 0.5) * 0.004 + (fine - 0.5) * 0.001 - crack * 0.004
    ao = cavity(hgt, 8)
    rough = 0.8 + 0.15 * fine
    save(OUT, "stone", col * ao[..., None] ** 0.5, normal(hgt, 1.5, px), ao, rough)


# ------------------------------------------------------------------ rubber: a worn tyre's tread, u round the tyre, v across it

def rubber(rng):
    W, H = 1024, 128
    y, x = grid(H, W)
    v = y / H
    # Tread blocks across the crown (the middle half of v), the sidewall plain with moulded rings
    crown = smooth(0.32 - np.abs(v - 0.5), 0, 0.04)
    blk = ((x // 24) % 2 == 0).astype(np.float32)
    zig = ((x + (np.abs(v - 0.5) * 60).astype(int)) // 24 % 2).astype(np.float32)
    groove = crown * np.where(np.abs(v - 0.5) < 0.05, 1.0, zig)
    wear = noise(H, W, rng, 2.0)
    col = mix(hexc("#2A2826"), hexc("#1A1918"), groove)
    col = mix(col, hexc("#55504A"), (1 - groove) * crown * smooth(wear, 0.4, 0.9) * 0.5)   # worn smooth and grey
    rings = smooth(0.012 - np.abs(np.abs(v - 0.5) - 0.42), 0, 0.008)
    col = mix(col, col * 1.4, rings)
    dust = noise(H, W, rng, 1.6)
    col = mix(col, hexc("#7A6E60"), smooth(dust, 0.6, 0.9) * 0.35 * (1 - crown * 0.5))
    hgt = (1 - groove) * crown * 0.004 + rings * 0.0008
    ao = cavity(hgt, 3)
    save(OUT, "rubber", col, normal(hgt, 1.0, 512), ao, 0.85 + 0.1 * groove)


# ------------------------------------------------------------------ wicker: willow woven over and under (0.5 m a tile)

def wicker(rng):
    S, px = 512, 1024
    y, x = grid(S, S)
    p = 12.0
    sx = (np.sin(x / p * np.pi) * 0.5 + 0.5)
    sy = (np.sin(y / p * np.pi) * 0.5 + 0.5)
    over = ((np.floor(x / p) + np.floor(y / p)) % 2).astype(np.float32)
    rod_h = np.where(over > 0, sy, sx)      # each rod rounded across itself
    fib = noise(S, S, rng, 1.0, sx=1.0, sy=1.0)
    tone = noise(S, S, rng, 2.2)
    col = mix(hexc("#6E5232"), hexc("#9A7A4A"), tone)
    col = col * (0.6 + 0.45 * rod_h)[..., None] * (0.92 + 0.1 * fib)[..., None]
    gap = smooth(0.12 - np.minimum(sx, sy), 0, 0.1)
    col = mix(col, hexc("#2A2018"), gap * 0.8)
    hgt = rod_h * 0.003 - gap * 0.002
    ao = cavity(hgt, 3)
    save(OUT, "wicker", col * ao[..., None] ** 0.5, normal(hgt, 1.0, px), ao, 0.82 + 0.1 * fib)


# ------------------------------------------------------------------ painted steel: a drum's or a can's paint, chipped to rust

def paint_steel(rng, tone, name):
    S, px = 512, 512
    hgt = ves.iron_base(rng, S, px) * 0.6
    paint = hexc(tone)
    drift = noise(S, S, rng, 2.0)
    stroke = noise(S, S, rng, 1.6, sx=6.0, lo=3.0)
    col = mix(paint * 0.82, paint * 1.1, drift) * (0.93 + 0.12 * stroke)[..., None]
    chip = smooth(noise(S, S, rng, 1.6) + (noise(S, S, rng, 0.8) - 0.5) * 0.25, 0.68, 0.72)
    rust = mix(hexc("#5E331C"), hexc("#9A5228"), noise(S, S, rng, 1.2))
    col = mix(col, rust, chip)
    # Rust runs down from the chips, and the sun has faded the paint in patches
    run = blur_wrap(chip, 2)
    run = np.maximum(run, np.roll(run, 6, 0) * 0.8)
    run = np.maximum(run, np.roll(run, 14, 0) * 0.6)
    col = mix(col, rust * 0.9, smooth(run, 0.1, 0.6) * 0.35 * (1 - chip))
    fade = noise(S, S, rng, 2.6)
    col = mix(col, col * 0.85 + 0.12, smooth(fade, 0.6, 0.9) * 0.4)
    hgt -= chip * 0.0006
    ao = cavity(hgt, 4)
    rough = 0.55 + 0.2 * stroke + 0.2 * chip
    save(OUT, name, col * ao[..., None] ** 0.5, normal(hgt, 1.0, px), ao, rough, chip * 0.4)


def rust(rng):
    S, px = 512, 512
    hgt = ves.iron_base(rng, S, px)
    a = noise(S, S, rng, 2.2)
    b = noise(S, S, rng, 1.0)
    pit = smooth(noise(S, S, rng, 0.6), 0.75, 0.85)
    col = mix(hexc("#4E2A18"), hexc("#A0582C"), a) * (0.85 + 0.25 * b)[..., None]
    col = mix(col, hexc("#3A3633"), smooth(1 - a, 0.75, 0.9) * 0.6)   # bare dark steel where it is rubbed
    col = mix(col, col * 0.5, pit)
    hgt -= pit * 0.0008
    ao = cavity(hgt, 3)
    save(OUT, "rust", col * ao[..., None] ** 0.5, normal(hgt, 1.4, px), ao, 0.85 + 0.1 * b, 0.15 * smooth(1 - a, 0.75, 0.9))


# ------------------------------------------------------------------ oak and painted boards: the homes' furniture (1 m a tile)

def oak(rng):
    S, px = 512, 512
    grain = noise(S, S, rng, 1.4, sx=26.0, sy=1.0, lo=2.0)
    fine = noise(S, S, rng, 0.8, sx=14.0, sy=1.0)
    ray = smooth(noise(S, S, rng, 0.9, sx=3.0, sy=1.0), 0.78, 0.85)
    drift = noise(S, S, rng, 2.4)
    y, x = grid(S, S)
    # Figure: the growth rings swing across the board in long arcs
    ring = np.sin((y / S * 8 + (noise(S, S, rng, 2.4, sx=4.0) - 0.5) * 3) * np.pi * 2) * 0.5 + 0.5
    col = mix(hexc("#5A3E28"), hexc("#8A6440"), ring * 0.6 + grain * 0.4)
    col = col * (0.9 + 0.14 * fine)[..., None]
    col = mix(col, col * 1.18, ray * 0.5)
    col = mix(col, col * 0.78, smooth(drift, 0.6, 0.9) * 0.4)   # darker where hands and years have oiled it
    hgt = (grain - 0.5) * 0.0012 + (ring - 0.5) * 0.0006
    ao = cavity(hgt, 4)
    rough = 0.6 + 0.2 * fine - 0.15 * smooth(drift, 0.6, 0.9)
    save(OUT, "oak", col * ao[..., None] ** 0.5, normal(hgt, 1.0, px), ao, rough)


def paintwood(rng):
    """Boards under old paint, worn through to the grain at the edges (the homes' painted chairs and chests). The
    paint is a near-white, tinted by each piece (WProps.mat's tint)."""
    S, px = 512, 512
    grain = noise(S, S, rng, 1.4, sx=26.0, sy=1.0, lo=2.0)
    stroke = noise(S, S, rng, 1.6, sx=8.0, lo=3.0)
    paint = hexc("#E6DFD0")
    col = paint * (0.88 + 0.1 * stroke)[..., None] * (0.95 + 0.06 * grain)[..., None]
    worn = smooth(noise(S, S, rng, 1.8) + (grain - 0.5) * 0.4, 0.7, 0.76)
    wood = mix(hexc("#5E4430"), hexc("#86643F"), grain)
    col = mix(col, wood, worn)
    hgt = (grain - 0.5) * 0.001 + (1 - worn) * 0.0003
    ao = cavity(hgt, 4)
    save(OUT, "paintwood", col * ao[..., None] ** 0.5, normal(hgt, 1.0, px), ao, 0.7 + 0.15 * worn)


def linen(rng):
    ves.OUT = OUT
    ves.sailcloth(rng, S=512, px=1024, panel=0, tone="#D6CDB8", name="linen", stitch=False)


# ------------------------------------------------------------------ a cigarette's paper and its filter, on its own UVs

def paper(rng):
    W, H = 128, 256
    y, x = grid(H, W)
    laid = (np.sin(y / 3.0 * np.pi) * 0.5 + 0.5)
    fib = noise(H, W, rng, 1.0)
    col = hexc("#ECE7DC") * (0.96 + 0.03 * laid + 0.03 * fib)[..., None]
    seam = smooth(2.0 - np.abs(x - W * 0.5), 0, 1.5)   # the glued seam along its length
    col = mix(col, col * 0.9, seam)
    hgt = np.zeros((H, W), np.float32)   # (flat: a ripple this fine only shimmers at a cigarette's size)
    save(OUT, "paper", col, normal(hgt, 1.0, 4096), np.ones((H, W), np.float32), 0.9 + 0.05 * fib)
    speck = noise(H, W, rng, 0.4)
    col = mix(hexc("#B87A40"), hexc("#D9A064"), noise(H, W, rng, 1.6)) * (0.92 + 0.1 * fib)[..., None]
    col = mix(col, hexc("#6E4222"), smooth(speck, 0.8, 0.86) * 0.7)   # the cork paper's flecks
    save(OUT, "cork", col, normal(hgt, 1.0, 4096), np.ones((H, W), np.float32), 0.75 + 0.1 * fib)


def main():
    rng = np.random.default_rng(3141)
    bark(rng)
    deadwood(rng)
    needles(rng)
    stone(rng)
    rubber(rng)
    wicker(rng)
    paint_steel(rng, "#34558A", "paint_blue")
    paint_steel(rng, "#A23A26", "paint_red")
    paint_steel(rng, "#5C603C", "paint_olive")
    rust(rng)
    oak(rng)
    paintwood(rng)
    linen(rng)
    paper(rng)
    print("wrote", OUT)


if __name__ == "__main__":
    main()
