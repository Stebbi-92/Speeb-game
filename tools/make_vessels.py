#!/usr/bin/env python3
"""Paints the vessel kit: the textures the boats, the Lamp-Horse and the Rag-Bag share (planks, sailcloth,
rope, scrap iron, red-painted iron, hide, brass, sackcloth and tar), and the Rag-Bag's own bag. Each is an
albedo, a normal and an ORM (R occlusion, G roughness, B metal), at about 512 px per metre (art bible,
section 4: props within reach). The Rag-Bag's bag is one picture round the whole envelope.

Usage: python3 tools/make_vessels.py
Writes assets/textures/vessels/. Same seed, same pictures. Painted in code, so Brelm's own (no licence to log).

The tiles are laid on in each piece's own space (WVessels in world/vessels.gd), so they move with the craft.
"""
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import make_town_kit as kit  # noqa: E402
from make_town_kit import noise, smooth, hexc, mix, blur_wrap, cavity, save  # noqa: E402

OUT = os.path.join(kit.ROOT, "assets", "textures", "vessels")


def normal(hgt, strength, px):
    kit.PX = px
    return kit.normal_from(hgt, strength)


def ring_dist(xx, yy, cx, cy, w, h):
    dx = np.minimum(np.abs(xx - cx), w - np.abs(xx - cx))
    dy = np.minimum(np.abs(yy - cy), h - np.abs(yy - cy))
    return dx, dy


def nails(col, hgt, rng, pts, r, tone):
    h, w = hgt.shape
    yy, xx = np.ogrid[:h, :w]
    for (cx, cy) in pts:
        dx, dy = ring_dist(xx, yy, cx, cy, w, h)
        d = np.sqrt(dx * dx + dy * dy)
        k = smooth(r - d, 0, 1.5)
        rust = smooth(r * 2.6 - d, 0, r * 1.5) * (1 - k)
        col[:] = mix(col, col * np.array([0.75, 0.55, 0.4], np.float32), rust * 0.6)
        col[:] = mix(col, tone, k)
        hgt += k * 0.0015


# ------------------------------------------------------------------ planks: weathered boards along x, 2 m a tile

def planks(rng):
    S, px = 1024, 512
    col = np.zeros((S, S, 3), np.float32)
    hgt = np.zeros((S, S), np.float32)
    ao_extra = np.ones((S, S), np.float32)
    wear = np.zeros((S, S), np.float32)
    tones = [hexc("#8C6B4A"), hexc("#7E6349"), hexc("#94765A"), hexc("#735A43"), hexc("#86705C")]
    grain = noise(S, S, rng, 1.5, sx=22.0, sy=1.0, lo=2.0)
    fine = noise(S, S, rng, 0.9, sx=12.0, sy=1.0)
    brushy = noise(S, S, rng, 1.6, sx=6.0, sy=1.0, lo=3.0)
    y0 = 0
    nail_pts = []
    while y0 < S:
        bh = int(rng.integers(64, 104))
        if S - y0 - bh < 64:
            bh = S - y0
        rows = slice(y0, y0 + bh)
        # Butt joints: each board is two or three lengths, each its own tone
        cuts = sorted(rng.choice(np.arange(80, S - 80), size=int(rng.integers(1, 3)), replace=False).tolist())
        xs = [0] + cuts + [S]
        for i in range(len(xs) - 1):
            a, b = xs[i], xs[i + 1]
            t = tones[int(rng.integers(0, len(tones)))] * rng.uniform(0.92, 1.06)
            col[rows, a:b] = t
            nail_pts += [((a + 10) % S, y0 + bh // 3), ((a + 10) % S, y0 + 2 * bh // 3)]
        yy = np.arange(bh)[:, None]
        edge = np.minimum(yy, bh - 1 - yy).astype(np.float32)
        seam = smooth(edge, 0, 4.0) * np.ones((1, S))
        for c in cuts:
            xx = np.arange(S)[None, :]
            seam = np.minimum(seam, smooth(np.abs(xx - c).astype(np.float32), 0, 3.0))
        hgt[rows] += seam * 0.003 + (np.sin(yy / bh * np.pi) * 0.0015)
        ao_extra[rows] = 0.55 + 0.45 * seam
        # Edges worn paler where feet and hands go
        wear[rows] = (1 - smooth(edge, 0, 10.0)) * np.ones((1, S))
        y0 += bh
    col *= (0.82 + 0.3 * grain)[..., None]
    col *= (0.94 + 0.12 * fine)[..., None]
    col *= (0.93 + 0.12 * brushy)[..., None]
    hgt += (grain - 0.5) * 0.0025
    # Weather: silvered drift, darker damp patches
    drift = noise(S, S, rng, 2.4)
    col = mix(col, col.mean(-1, keepdims=True) * np.array([1.05, 1.03, 1.0], np.float32) * 1.1, smooth(drift, 0.55, 0.9) * 0.45)
    damp = noise(S, S, rng, 2.2)
    col = mix(col, col * 0.7, smooth(damp, 0.62, 0.85) * 0.5)
    col = mix(col, col * 1.25 + 0.03, wear * (0.4 + 0.6 * noise(S, S, rng, 1.2)) * 0.5)
    # Knots
    yy, xx = np.ogrid[:S, :S]
    for _ in range(14):
        kx, ky = rng.integers(0, S), rng.integers(0, S)
        r = rng.uniform(6, 13)
        dx, dy = ring_dist(xx, yy, kx, ky, S, S)
        d = np.sqrt((dx / 1.8) ** 2 + dy ** 2)
        k = np.exp(-(d / r) ** 2)
        col = mix(col, col * 0.5, k * 0.85)
        hgt -= k * 0.002
    nails(col, hgt, rng, nail_pts, 4.0, hexc("#3A3633"))
    ao = cavity(hgt, 6) * ao_extra
    rough = 0.82 + 0.12 * fine - 0.12 * wear
    save(OUT, "planks", col * ao[..., None] ** 0.5, normal(hgt, 1.2, px), ao, rough)


# ------------------------------------------------------------------ sailcloth: woven canvas, sewn in panels, 2 m a tile

def weave(S, period, rng):
    x = np.arange(S)[None, :] * np.ones((S, 1))
    y = np.arange(S)[:, None] * np.ones((1, S))
    wx = np.sin(x / period * np.pi * 2)
    wy = np.sin(y / period * np.pi * 2)
    over = (np.floor(x / period) + np.floor(y / period)) % 2
    return (np.where(over > 0, wx, wy) * 0.5 + 0.5).astype(np.float32)


def sailcloth(rng, S=1024, px=512, panel=256, tone="#BDB19A", name="sailcloth", stitch=True):
    w8 = weave(S, 3.0, rng)
    slub = noise(S, S, rng, 1.0, sx=1.0, sy=30.0)
    drift = noise(S, S, rng, 2.2)
    base = hexc(tone)
    col = mix(base * 0.86, base * 1.06, drift)
    col = col * (0.9 + 0.12 * w8)[..., None] * (0.95 + 0.08 * slub)[..., None]
    hgt = w8 * 0.0006 + (slub - 0.5) * 0.0004
    x = np.arange(S)[None, :] * np.ones((S, 1))
    y = np.arange(S)[:, None] * np.ones((1, S))
    ao_extra = np.ones((S, S), np.float32)
    if panel:
        # Each panel a slightly different bolt; the seams are a doubled fold with two rows of stitches
        for i in range(S // panel):
            m = (x >= i * panel) & (x < (i + 1) * panel)
            col[m] *= rng.uniform(0.93, 1.05)
        rel = x % panel
        d = np.minimum(rel, panel - rel)
        fold = smooth(12 - d, 0, 4)
        hgt += fold * 0.0012
        col *= (1 - 0.08 * fold)[..., None]
        ao_extra *= 1 - 0.25 * smooth(2.5 - np.abs(d - 12), 0, 1.5)
        if stitch:
            for off in (5, 19):
                line = np.maximum(smooth(1.3 - np.abs(rel - off), 0, 1.0), smooth(1.3 - np.abs(panel - rel - off), 0, 1.0))
                dash = ((y // 7) % 2).astype(np.float32)
                col = mix(col, hexc("#5E5444"), line * dash * 0.7)
                hgt -= line * dash * 0.0004
    # Old stains: tide and tar
    stain = noise(S, S, rng, 2.6)
    ring = np.abs(stain - 0.68)
    col = mix(col, col * np.array([0.8, 0.74, 0.64], np.float32), smooth(stain, 0.62, 0.8) * 0.35)
    col = mix(col, col * 0.72, smooth(0.012 - ring, 0, 0.01) * 0.5)
    ao = cavity(hgt, 3) * ao_extra
    rough = 0.9 + 0.08 * slub
    save(OUT, name, col * ao[..., None] ** 0.4, normal(hgt, 1.0, px), ao, rough)


# ------------------------------------------------------------------ rope: three strands laid round, on a cylinder's UVs

def rope(rng):
    W, H = 128, 512
    u = np.arange(W)[None, :] / W * np.ones((H, 1))
    v = np.arange(H)[:, None] / H * np.ones((1, W))
    turns = 8.0
    ph = (u * 3.0 + v * turns * 3.0) % 1.0
    strand = np.sin(ph * np.pi)
    fib = noise(H, W, rng, 1.0, sx=1.0, sy=1.0)
    hair = (np.sin((u * 30 + v * turns * 30 * 1.0) * np.pi * 2) * 0.5 + 0.5)
    base = hexc("#9A8463")
    col = mix(base * 0.55, base * 1.08, strand)[...] * (0.9 + 0.12 * fib)[..., None] * (0.94 + 0.08 * hair)[..., None]
    grime = noise(H, W, rng, 2.0)
    col = mix(col, col * 0.7, smooth(grime, 0.6, 0.9) * 0.5)
    hgt = strand * 0.004 + hair * 0.0003
    ao = np.clip(0.5 + 0.5 * strand, 0, 1)
    save(OUT, "rope", col, normal(hgt, 1.0, 512), ao, 0.95 - 0.05 * strand)


# ------------------------------------------------------------------ iron: hammered scrap plate with rivets and rust, 1 m a tile

def iron_base(rng, S, px):
    dents = np.zeros((S, S), np.float32)
    yy, xx = np.ogrid[:S, :S]
    for _ in range(160):
        cx, cy = rng.integers(0, S), rng.integers(0, S)
        r = rng.uniform(6, 16)
        dx, dy = ring_dist(xx, yy, cx, cy, S, S)
        dents -= np.exp(-((dx * dx + dy * dy) / (r * r))) * rng.uniform(0.3, 1.0)
    hgt = dents * 0.0008 + (noise(S, S, rng, 2.0) - 0.5) * 0.001
    return hgt


def rivet_rows(col, hgt, rng, S, every, tone):
    pts = []
    for y in range(S // 8, S, S // 2):
        for x in range(0, S, every):
            pts.append((x + int(rng.integers(-2, 3)), y + int(rng.integers(-2, 3))))
    h, w = hgt.shape
    yy, xx = np.ogrid[:h, :w]
    for (cx, cy) in pts:
        dx, dy = ring_dist(xx, yy, cx, cy, w, h)
        d = np.sqrt(dx * dx + dy * dy)
        k = smooth(6 - d, 0, 3)
        hgt += k * 0.0025
        col[:] = mix(col, tone, k * 0.5)
    # The plate's lapped seam along the rivets
    y = np.arange(S)[:, None] * np.ones((1, S))
    for yl in range(S // 8 + 12, S, S // 2):
        e = smooth(2.5 - np.abs(y - yl), 0, 2)
        hgt -= e * 0.002
        col[:] = col * (1 - 0.4 * e)[..., None]


def rust_over(col, rng, S, amt):
    r1 = noise(S, S, rng, 2.2)
    r2 = noise(S, S, rng, 1.2)
    m = smooth(r1 * 0.8 + r2 * 0.3, 0.8 - amt, 1.0 - amt * 0.6)
    rust = mix(hexc("#6E3A1E"), hexc("#A4582A"), r2)
    return mix(col, rust, m * 0.9), m


def iron(rng):
    S, px = 512, 512
    hgt = iron_base(rng, S, px)
    drift = noise(S, S, rng, 2.0)
    col = mix(hexc("#3E3B38"), hexc("#5A5550"), drift)
    col = col * (0.9 + 0.2 * noise(S, S, rng, 1.0, sx=4.0))[..., None]
    rivet_rows(col, hgt, rng, S, 48, hexc("#6A645C"))
    col, rm = rust_over(col, rng, S, 0.25)
    ao = cavity(hgt, 4)
    # Bright where rubbed: the high spots
    col = mix(col, col * 1.35, smooth(hgt - blur_wrap(hgt, 4), 0.0002, 0.001) * (1 - rm))
    rough = 0.5 + 0.35 * rm + 0.1 * drift
    metal = 0.75 * (1 - rm)
    save(OUT, "iron", col * ao[..., None] ** 0.5, normal(hgt, 1.2, px), ao, rough, metal)


def painted(rng):
    """Red paint over iron, chipped to the metal at edges and knocks (the Lamp-Horse's frame)."""
    S, px = 512, 512
    hgt = iron_base(rng, S, px) * 0.6
    paint = hexc("#9A3524")
    drift = noise(S, S, rng, 2.0)
    stroke = noise(S, S, rng, 1.6, sx=6.0, lo=3.0)
    col = mix(paint * 0.85, paint * 1.12, drift) * (0.93 + 0.12 * stroke)[..., None]
    chip_n = noise(S, S, rng, 1.6)
    chip = smooth(chip_n, 0.72, 0.76)
    metal_col = mix(hexc("#4A4642"), hexc("#7E4A2A"), noise(S, S, rng, 1.2))
    col = mix(col, metal_col, chip)
    hgt -= chip * 0.0006
    fade = noise(S, S, rng, 2.6)
    col = mix(col, col * np.array([1.1, 1.05, 1.0], np.float32) + 0.04, smooth(fade, 0.6, 0.9) * 0.35)
    ao = cavity(hgt, 4)
    rough = 0.6 + 0.2 * stroke - 0.1 * chip
    metal = chip * 0.7
    save(OUT, "painted", col * ao[..., None] ** 0.5, normal(hgt, 1.0, px), ao, rough, metal)


def brass(rng):
    S, px = 256, 512
    hgt = iron_base(rng, S, px) * 0.5
    col = mix(hexc("#9C7A3E"), hexc("#C49A52"), noise(S, S, rng, 2.0))
    cav = cavity(hgt, 3)
    green = smooth(1 - cav, 0.02, 0.12) * 0.8 + smooth(noise(S, S, rng, 2.4), 0.7, 0.9) * 0.4
    col = mix(col, hexc("#4E7A62"), np.clip(green, 0, 1) * 0.6)
    rough = 0.35 + 0.4 * np.clip(green, 0, 1)
    save(OUT, "brass", col * cav[..., None] ** 0.5, normal(hgt, 1.0, px), cav, rough, 0.85 * (1 - np.clip(green, 0, 1)))


# ------------------------------------------------------------------ hide, sackcloth, tar

def hide(rng):
    S, px = 512, 1024
    pores = noise(S, S, rng, 0.6)
    crease = noise(S, S, rng, 1.8)
    cr = smooth(0.02 - np.abs(crease - 0.5), 0, 0.015)
    hgt = (pores - 0.5) * 0.0003 - cr * 0.0006
    drift = noise(S, S, rng, 2.2)
    col = mix(hexc("#5E3F27"), hexc("#7E5836"), drift)
    col = col * (0.92 + 0.1 * pores)[..., None]
    col = mix(col, col * 0.6, cr * 0.6)
    worn = smooth(noise(S, S, rng, 2.0), 0.6, 0.9)
    col = mix(col, col * 1.3 + 0.03, worn * 0.4)
    ao = cavity(hgt, 3)
    save(OUT, "hide", col, normal(hgt, 1.0, px), ao, 0.7 - 0.2 * worn + 0.1 * pores)


def sack(rng):
    sailcloth(rng, S=512, px=1024, panel=0, tone="#A89270", name="sack")


def tar(rng):
    S, px = 256, 512
    drip = noise(S, S, rng, 2.0, sx=1.0, sy=8.0)
    blob = noise(S, S, rng, 2.4)
    hgt = (blob - 0.5) * 0.002 + (drip - 0.5) * 0.001
    col = mix(hexc("#151210"), hexc("#2A221C"), blob) * (0.9 + 0.2 * drip)[..., None]
    save(OUT, "tar", col, normal(hgt, 1.0, px), cavity(hgt, 3), 0.25 + 0.4 * smooth(blob, 0.3, 0.8))


# ------------------------------------------------------------------ the Rag-Bag's bag: one picture round the envelope

def ragbag_bag(rng):
    """u round the bag (0..1, wraps), v crown (0) to mouth (1), on a SphereMesh's UVs: twelve gores sewn from old
    sails of every grey and buff, patched over tears with stitched squares, sooted toward the mouth, the crown
    sun-bleached."""
    W, H = 2048, 1024
    gores = 12
    x = np.arange(W)[None, :] * np.ones((H, 1))
    y = np.arange(H)[:, None] * np.ones((1, W))
    w8 = weave(max(W, H), 2.0, rng)[:H, :W]
    slub = noise(H, W, rng, 1.0, sx=1.0, sy=24.0)
    tones = [hexc("#B9AE98"), hexc("#A69E8F"), hexc("#C4B694"), hexc("#9C9384"), hexc("#B3A07E"), hexc("#ADA89E")]
    col = np.zeros((H, W, 3), np.float32)
    gw = W // gores
    for g in range(gores):
        t = tones[g % len(tones)] * rng.uniform(0.94, 1.04)
        col[:, g * gw:(g + 1) * gw] = t
        # A gore pieced from two sails: a cross seam at a height of its own
        cut = int(rng.integers(H // 4, 3 * H // 4))
        col[cut:, g * gw:(g + 1) * gw] *= rng.uniform(0.9, 1.06)
    drift = noise(H, W, rng, 2.2)
    col *= (0.9 + 0.16 * drift)[..., None]
    col *= (0.92 + 0.1 * w8)[..., None] * (0.95 + 0.08 * slub)[..., None]
    hgt = w8 * 0.0005 + (slub - 0.5) * 0.0004
    ao = np.ones((H, W), np.float32)
    rel = x % gw
    d = np.minimum(rel, gw - rel)
    seam = smooth(8 - d, 0, 3)
    hgt += seam * 0.0015
    col *= (1 - 0.1 * seam)[..., None]
    stitch = np.maximum(smooth(1.2 - np.abs(d - 4), 0, 1), smooth(1.2 - np.abs(d - 11), 0, 1)) * ((y // 6) % 2)
    col = mix(col, hexc("#4A4034"), stitch * 0.7)
    # Patches: squares of other cloth, a darker hem, stitched round
    yy, xx = np.ogrid[:H, :W]
    ptones = [hexc("#7A6450"), hexc("#5E5A55"), hexc("#A68A60"), hexc("#C4BAA6"), hexc("#857262"), hexc("#8A5444")]
    for i in range(34):
        cx, cy = int(rng.integers(0, W)), int(rng.integers(int(H * 0.1), int(H * 0.88)))
        hw, hh = int(rng.integers(18, 46)), int(rng.integers(22, 60))
        ang = rng.uniform(-0.25, 0.25)
        dx = np.minimum(np.abs(xx - cx), W - np.abs(xx - cx)) * np.sign(((xx - cx + W // 2) % W) - W // 2)
        dy = yy - cy
        rx = dx * np.cos(ang) + dy * np.sin(ang)
        ry = -dx * np.sin(ang) + dy * np.cos(ang)
        inside = np.maximum(np.abs(rx) - hw, np.abs(ry) - hh)
        m = smooth(-inside, -1, 1)
        if not m.any():
            continue
        t = ptones[i % len(ptones)] * rng.uniform(0.9, 1.08)
        pc = t * (0.9 + 0.12 * w8[..., None]) * (0.92 + 0.12 * drift[..., None])
        col = mix(col, mix(pc, col, 0.25), m)
        hem = smooth(3.5 - np.abs(inside + 3), 0, 2)
        col = mix(col, col * 0.7, hem * 0.7)
        st = smooth(1.2 - np.abs(inside + 7), 0, 1) * (((rx + ry).astype(int) // 5) % 2)
        col = mix(col, hexc("#2E2820"), st * 0.75)
        hgt += m * 0.0008 + hem * 0.0006
        ao *= 1 - 0.25 * smooth(2 - np.abs(inside), 0, 2)
    # Light from above: the crown bleached, the lower bag darker, soot rising from the mouth in tongues
    v = y / H
    col = mix(col, col.mean(-1, keepdims=True) * 1.15 + 0.03, smooth(0.25 - v, 0, 0.25)[..., None] * 0.5)
    col *= (1.05 - 0.2 * smooth(v, 0.4, 1.0))[..., None]
    tongues = noise(H, W, rng, 1.6, sx=1.0, sy=6.0)
    soot = np.clip(smooth(v, 0.62, 1.0) * 1.2 + (tongues - 0.5) * 0.6 * smooth(v, 0.5, 0.9), 0, 1)
    col = mix(col, hexc("#1E1A17"), soot * 0.85)
    # Rain streaks down the gores
    streak = noise(H, W, rng, 1.4, sx=1.0, sy=20.0)
    col = mix(col, col * 0.82, smooth(streak, 0.62, 0.8) * 0.35)
    ao *= cavity(hgt, 3)
    kit.PX = 80
    nrm = kit.normal_from(hgt, 6.0)
    save(OUT, "ragbag_bag", col * ao[..., None] ** 0.4, nrm, ao, 0.92 - 0.05 * seam + 0.04 * soot)


def main():
    rng = np.random.default_rng(1913)
    planks(rng)
    sailcloth(rng)
    rope(rng)
    iron(rng)
    painted(rng)
    brass(rng)
    hide(rng)
    sack(rng)
    tar(rng)
    ragbag_bag(rng)
    print("wrote", OUT)


if __name__ == "__main__":
    main()
