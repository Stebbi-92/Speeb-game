#!/usr/bin/env python3
"""Paints a town kit's textures: the wall, the roof and the trim sheet, each as albedo, normal and ORM
(R occlusion, G roughness, B metal), at about 256 px per metre (art bible, section 4).

Usage: python3 tools/make_town_kit.py [town]     (cinderwick, hesk, lanternwell; rugs for the homes' rugs)
Writes assets/textures/towns/<town>/. Same seed, same pictures.

Everything here is painted in code, so it is Brelm's own (no licence to log).
"""
import os
import sys

import numpy as np
from PIL import Image

PX = 256  # pixels per metre
ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")


# ------------------------------------------------------------------ noise and helpers

def noise(h, w, rng, beta=2.0, sx=1.0, sy=1.0, lo=1.0):
    """Tileable fractal noise from a 1/f^beta spectrum, in 0..1. sx/sy stretch it (sx > 1: streaks along x)."""
    ky = np.fft.fftfreq(h)[:, None] * h
    kx = np.fft.rfftfreq(w)[None, :] * w
    k = np.sqrt((kx * sx) ** 2 + (ky * sy) ** 2)
    k[0, 0] = 1.0
    amp = 1.0 / np.maximum(k, lo) ** (beta * 0.5)
    amp[0, 0] = 0.0
    ph = rng.uniform(0, 2 * np.pi, amp.shape)
    f = np.fft.irfft2(amp * np.exp(1j * ph), s=(h, w)).astype(np.float32)
    f -= f.min()
    f /= max(f.max(), 1e-6)
    return f


def smooth(a, e0, e1):
    t = np.clip((a - e0) / (e1 - e0), 0.0, 1.0)
    return t * t * (3 - 2 * t)


def hexc(s):
    s = s.lstrip("#")
    return np.array([int(s[i:i + 2], 16) / 255.0 for i in (0, 2, 4)], np.float32)


def mix(a, b, t):
    t = t[..., None] if np.ndim(t) == 2 else t
    return a * (1 - t) + b * t


def blur_wrap(a, r):
    """A box blur of radius r that wraps (the pictures tile)."""
    if r < 1:
        return a
    out = a.copy()
    for ax in (0, 1):
        c = np.cumsum(np.concatenate([out.take(range(-r - 1, 0), axis=ax), out, out.take(range(0, r), axis=ax)], axis=ax), axis=ax)
        n = out.shape[ax]
        hi = c.take(range(2 * r + 1, 2 * r + 1 + n), axis=ax)
        lo = c.take(range(0, n), axis=ax)
        out = (hi - lo) / (2 * r + 1)
    return out


def normal_from(hgt, strength):
    """A tangent-space normal map (OpenGL style, +Y up, as Godot takes it) from a height map in metres."""
    dx = (np.roll(hgt, -1, 1) - np.roll(hgt, 1, 1)) * 0.5 * PX
    dy = (np.roll(hgt, -1, 0) - np.roll(hgt, 1, 0)) * 0.5 * PX
    nx = -dx * strength
    ny = dy * strength
    nz = np.ones_like(hgt)
    ln = np.sqrt(nx * nx + ny * ny + nz * nz)
    n = np.stack([nx / ln, ny / ln, nz / ln], -1)
    return n * 0.5 + 0.5


def cavity(hgt, r):
    """Occlusion from the height: what sits below its neighbourhood is darker."""
    d = blur_wrap(hgt, r) - hgt
    return np.clip(1.0 - d * 9.0, 0.45, 1.0)


def save(folder, name, albedo, nrm, ao, rough, metal=None):
    os.makedirs(folder, exist_ok=True)
    u8 = lambda a: (np.clip(a, 0, 1) * 255 + 0.5).astype(np.uint8)
    Image.fromarray(u8(albedo)).save(os.path.join(folder, name + "_albedo.png"))
    Image.fromarray(u8(nrm)).save(os.path.join(folder, name + "_normal.png"))
    if metal is None:
        metal = np.zeros_like(ao)
    Image.fromarray(u8(np.stack([ao, rough, metal], -1))).save(os.path.join(folder, name + "_orm.png"))


def brush(h, w, rng, sx=6.0):
    """Painted strokes: soft streaks along x, for the visible brushwork the bible asks of every surface."""
    return noise(h, w, rng, 1.6, sx=sx, sy=1.0, lo=3.0)


# ------------------------------------------------------------------ Cinderwick

# Salt block: warm off-white going buff and grey, never pure white (that is for the crust)
SALT = [hexc("#B3AB9A"), hexc("#A39A88"), hexc("#BDB5A5"), hexc("#999282")]
MORTAR = hexc("#6F665B")
CRUST = hexc("#DDD8CC")
ASH = hexc("#8A7F72")       # the Ash Plains' ruling hue, the grime along the foot of every wall
TIMBER = [hexc("#5A4434"), hexc("#4B382B"), hexc("#665040")]
MADDER = hexc("#B8432F")    # Cinderwick's red doors (art bible: the one accent the town owns)
IRON = hexc("#3B3936")


def courses(rng, height_px, lo_m, hi_m, tile=False):
    rows = []
    y = 0
    while y < height_px:
        hgt = int(rng.uniform(lo_m, hi_m) * PX)
        rows.append((y, min(y + hgt, height_px)))
        y += hgt
    if tile and len(rows) > 1:
        # stretched to fill the height exactly, so the courses run on over the picture's top edge
        k = height_px / float(rows[-1][0] + int(rng.uniform(lo_m, hi_m) * PX))
        cuts = [int(round(r[0] * k)) for r in rows] + [height_px]
        rows = [(cuts[i], cuts[i + 1]) for i in range(len(rows))]
    return rows


def masonry(h, w, rng, course_lo, course_hi, len_lo, len_hi, joint_px, tile=False):
    """Blocks laid in courses, wrapping across x. Returns per-pixel block id, the distance (px) to the block's
    edge, and each block's place within its course (0..1 up the block)."""
    bid = np.zeros((h, w), np.int32)
    edge = np.zeros((h, w), np.float32)
    up = np.zeros((h, w), np.float32)
    xs = np.arange(w)
    n = 0
    for (y0, y1) in courses(rng, h, course_lo, course_hi, tile):
        cuts = []
        x = rng.uniform(0, len_hi * PX)
        while x < w + len_hi * PX:
            cuts.append(x)
            x += rng.uniform(len_lo, len_hi) * PX
        cuts = np.array(cuts)
        # the blocks wrap: x is taken mod w, the first and last blocks are one
        span = cuts[-1] - cuts[0]
        cuts = cuts[0] + (cuts - cuts[0]) * (w / span)
        cuts = cuts[:-1]
        xx = (xs - cuts[0]) % w
        rel = cuts - cuts[0]
        idx = np.searchsorted(rel, xx, side="right") - 1
        left = xx - rel[idx]
        right = np.append(rel[1:], w)[idx] - xx
        dx = np.minimum(left, right)
        for y in range(y0, y1):
            dy = min(y - y0, y1 - 1 - y)
            edge[y] = np.minimum(dx, dy)
            up[y] = 1.0 - (y - y0) / max(y1 - y0 - 1, 1)
            bid[y] = n + idx
        n += len(cuts)
    return bid, edge, up, n


def cinder_wall(out):
    """Salt-block wall, 4 m wide (tiles along x) by 5 m tall, the ground at the bottom row."""
    rng = np.random.default_rng(11)
    h, w = 5 * PX, 4 * PX
    bid, edge, up, n = masonry(h, w, rng, 0.26, 0.36, 0.4, 0.9, 3)
    # rough-cut edges: the joint wanders and the corners are knocked off
    chip = (noise(h, w, rng, 1.9) - 0.5) * 3.0 + smooth(noise(h, w, rng, 1.0), 0.62, 0.85) * 5.0
    e = edge - chip
    joint = 1.5
    inside = smooth(e, joint, joint + 3.0)          # 0 in the mortar, 1 on the block's face
    # the block's own colour, and its drift across the face
    hue = rng.integers(0, len(SALT), n)
    shade = rng.uniform(-0.07, 0.05, n).astype(np.float32)
    pal = np.stack(SALT)
    base = pal[hue[bid]]
    drift = noise(h, w, rng, 2.4)
    strokes = brush(h, w, rng, 5.0)
    base = mix(base, pal[(hue[bid] + 1) % len(SALT)], drift * 0.5)
    base = base * (1.0 + shade[bid][..., None] + (strokes[..., None] - 0.5) * 0.1)
    # the salt's own beds: faint bands along each block, and crystal speckle
    beds = noise(h, w, rng, 1.6, sx=12.0, sy=1.0, lo=2.0)
    speck = noise(h, w, rng, 0.4)
    base *= (0.95 + 0.08 * beds + 0.05 * (speck - 0.5))[..., None]
    # light from above: each block lighter at its top, darker at its foot
    base *= (0.93 + 0.1 * up)[..., None]
    # chipped edges lighter, where the salt is fresh; a darker line just inside the joint where dirt sits
    rim = smooth(e, joint + 1.0, joint + 3.0) * (1.0 - smooth(e, joint + 3.0, joint + 8.0))
    base = mix(base, SALT[2] * 1.08, rim * 0.4)
    alb = mix(MORTAR * (0.85 + 0.25 * drift[..., None]), base, inside)
    # pits and knocks in the face
    pits = smooth(noise(h, w, rng, 0.9), 0.8, 0.92)
    alb = mix(alb, alb * 0.75, pits * inside * 0.6)
    yy = (h - 1 - np.arange(h))[:, None] / PX + np.zeros((1, w), np.float32)   # metres up from the ground
    # salt rising up the foot of the wall in a ragged white bloom, patchy, thickest in the joints
    ragged = noise(h, w, rng, 2.2, sx=2.0) * 0.35
    rise = 1.0 - smooth(yy, 0.12 + ragged, 0.5 + ragged)
    bloom = smooth(noise(h, w, rng, 1.7) + (1 - inside) * 0.25, 0.35, 0.75)
    crust = rise * bloom
    alb = mix(alb, CRUST, np.clip(crust * 0.85, 0, 1))
    # ash splashed up the lowest hand of it, and dust on the lower third
    grime = (1.0 - smooth(yy, 0.0, 0.18 + 0.12 * noise(h, w, rng, 1.5))) * 0.45
    alb = mix(alb, ASH * 0.85, grime)
    alb *= (0.94 + 0.06 * smooth(yy, 0.0, 1.6))[..., None]
    # rain streaks from the eaves down
    streak = noise(h, w, rng, 1.4, sx=0.08, sy=1.0, lo=2.0)
    alb *= (1.0 - smooth(streak, 0.6, 0.85) * 0.14 * smooth(yy, 0.8, 2.6))[..., None]
    # height: the blocks proud of the mortar by 1.5 cm, their edges rounded off, a rough face
    face = smooth(e, joint, joint + 10.0)
    hgt = face * 0.015 + (noise(h, w, rng, 1.6) * 0.004 + beds * 0.001 - pits * 0.003) * inside + crust * 0.002 * speck
    nrm = normal_from(hgt, 1.8)
    ao = cavity(hgt, 6) * (0.8 + 0.2 * inside)
    rough = np.clip(0.86 + 0.08 * noise(h, w, rng, 1.2) - 0.05 * rim + 0.05 * crust, 0, 1)
    save(out, "wall", alb, nrm, ao, rough)


def cinder_roof(out):
    """The roof: planks and packed earth under a thick white salt crust, 4 m by 4 m, tiling both ways. v runs
    down the slope."""
    rng = np.random.default_rng(23)
    h = w = 4 * PX
    # under it: boards running down the slope
    bw = 0.22 * PX
    xs = np.arange(w)
    board = (xs // bw).astype(np.int32) % 9
    bshade = rng.uniform(-0.08, 0.06, 9).astype(np.float32)[board][None, :]
    gap = smooth(np.minimum(xs % bw, bw - xs % bw), 0.0, 3.0)[None, :] * np.ones((h, 1))
    grain = noise(h, w, rng, 1.4, sx=0.06, sy=1.0, lo=2.0)
    wood = mix(TIMBER[1], TIMBER[2], grain) * (1.0 + bshade[..., None]) * (0.75 + 0.25 * gap[..., None])
    # the crust over it, thick in the middle of each board's run and broken where water runs
    cn = noise(h, w, rng, 2.3, lo=3.0) * 0.7 + noise(h, w, rng, 1.6) * 0.3
    runs = noise(h, w, rng, 2.2, sx=0.1, sy=1.0, lo=2.0)
    cover = smooth(cn - smooth(runs, 0.5, 0.85) * 0.35, 0.3, 0.4)
    lumps = noise(h, w, rng, 1.8)
    cr = mix(CRUST * 0.93, CRUST, lumps) * (0.97 + 0.06 * brush(h, w, rng, 4.0)[..., None])
    # greyed where the ash settles in the crust, and darker streaks where rain ran down
    cr = mix(cr, ASH * 1.15, smooth(noise(h, w, rng, 2.2), 0.55, 0.9) * 0.35)
    alb = mix(wood, cr, cover)
    alb *= (1.0 - smooth(runs, 0.6, 0.85) * 0.16)[..., None]
    hgt = cover * 0.015 + lumps * cover * 0.006 + (1 - gap) * -0.004
    nrm = normal_from(hgt, 1.4)
    ao = cavity(hgt, 8)
    rough = np.clip(0.8 + 0.15 * cover + 0.04 * (lumps - 0.5), 0, 1)
    save(out, "roof", alb, nrm, ao, rough)


def wood_strip(h, w, rng, tone, boards=None, knots=True):
    """Timber with grain along x, knots, chipped lighter edges; boards: their height in px (boards stacked
    up the strip), or None for one beam."""
    grain = noise(h, w, rng, 1.5, sx=18.0, sy=1.0, lo=2.0)
    fine = noise(h, w, rng, 0.8, sx=10.0, sy=1.0)
    col = mix(tone * 0.82, tone * 1.12, grain)[...]
    col *= (0.94 + 0.12 * fine)[..., None]
    hgt = (grain - 0.5) * 0.002
    y = np.arange(h)[:, None] * np.ones((1, w))
    if boards:
        rel = y % boards
        edge = np.minimum(rel, boards - 1 - rel)
        bi = (y // boards).astype(int)
        bs = rng.uniform(-0.07, 0.07, int(h // boards) + 2).astype(np.float32)
        col *= (1.0 + bs[bi])[..., None]
        seam = smooth(edge, 0, 3.0)
        col *= (0.6 + 0.4 * seam)[..., None]
        hgt = hgt + seam * 0.004
    else:
        edge = np.minimum(y, h - 1 - y)
        seam = smooth(edge, 0, 6.0)
        col = mix(col * 1.15, col, seam)
        hgt = hgt + seam * 0.003
    if knots:
        for _ in range(int(w * h / 60000)):
            kx, ky = rng.integers(0, w), rng.integers(0, h)
            r = rng.uniform(4, 9)
            yy, xx = np.ogrid[:h, :w]
            dxw = np.minimum(np.abs(xx - kx), w - np.abs(xx - kx))
            d = np.sqrt((dxw / 1.6) ** 2 + (yy - ky) ** 2)
            k = np.exp(-(d / r) ** 2)
            col = mix(col, col * 0.55, k * 0.8)
            hgt = hgt - k * 0.002
    return col, hgt, seam


def cinder_trim(out):
    """The trim sheet, 2048 x 2048 (8 m by 8 m). Every strip tiles along x:
       rows    0-255  four beams, 0.25 m each (frames, lintels, ridge, posts)
       rows  256-767  weathered boards, 0.16 m (shutters, fascia, steps, lean-to)
       rows  768-1023 dressed salt quoins, 1 m (corners, the chimney's courses)
       rows 1024-1599 the red door, 2.25 m (boards 0.15 m wide running up, iron straps)
       rows 1600-1791 hammered iron, 0.75 m (bands, straps, hinges, the pans)
       rows 1792-2047 crusted eave edge, 1 m (salt hanging from the roof's edge)
    """
    rng = np.random.default_rng(37)
    W = 8 * PX
    alb = np.zeros((W, W, 3), np.float32)
    hgt = np.zeros((W, W), np.float32)
    rough = np.zeros((W, W), np.float32)
    metal = np.zeros((W, W), np.float32)
    # beams
    for i in range(4):
        c, hh, seam = wood_strip(64, W, rng, TIMBER[i % 3] * (1.0 - 0.06 * i))
        alb[i * 64:(i + 1) * 64] = c
        hgt[i * 64:(i + 1) * 64] = hh
        rough[i * 64:(i + 1) * 64] = 0.78 + 0.1 * noise(64, W, rng, 1.0)
    # weathered boards, greyed by the sun on the outside
    c, hh, seam = wood_strip(512, W, rng, TIMBER[2] * 1.12, boards=41)
    sun = noise(512, W, rng, 2.0)
    c = mix(c, ASH * 0.95, smooth(sun, 0.35, 0.8) * 0.45)
    alb[256:768] = c
    hgt[256:768] = hh
    rough[256:768] = 0.85 + 0.08 * sun
    # quoins: large dressed salt blocks, 0.5 m tall, faces bevelled (the quoin's own edge comes from the mesh)
    q = 256
    qb = noise(q, W, rng, 2.2)
    qstrokes = brush(q, W, rng, 4.0)
    col = mix(SALT[2], SALT[0], qb)[...] * (0.95 + 0.1 * qstrokes[..., None])
    y = np.arange(q)[:, None] * np.ones((1, W))
    up = 1.0 - (y % 128) / 127.0
    col *= (0.93 + 0.1 * up)[..., None]
    chip = noise(q, W, rng, 1.0)
    rim = 1.0 - smooth(np.minimum(y % 128, 127 - y % 128), 0, 6 + chip * 6)
    col = mix(col, MORTAR, rim * 0.7)
    alb[768:1024] = col
    hgt[768:1024] = (1 - rim) * 0.01 + chip * 0.003
    rough[768:1024] = 0.84 + 0.08 * chip
    # the red door: boards up the door (so along y), madder paint worn back to the wood where hands and feet go
    dh = 576
    dw = W
    grain = noise(dh, dw, rng, 1.5, sx=1.0, sy=18.0, lo=2.0)
    xs = np.arange(dw)[None, :] * np.ones((dh, 1))
    bwid = 0.15 * PX
    rel = xs % bwid
    seam = smooth(np.minimum(rel, bwid - rel), 0, 3)
    wood = mix(TIMBER[0] * 0.9, TIMBER[2] * 1.1, grain)
    wear = noise(dh, dw, rng, 1.6)
    yy = np.arange(dh)[:, None] / PX * np.ones((1, dw))    # 0 at the top of the strip, 2.25 at its foot
    up_m = 2.25 - yy
    # worn: at the foot (kicks and scuffs), at the edges of boards, at hand height
    worn = smooth(wear + (1 - seam) * 0.25 + (1 - smooth(up_m, 0.0, 0.35)) * 0.6 + np.exp(-((up_m - 1.05) / 0.18) ** 2) * 0.25, 0.72, 0.86)
    paint = MADDER * (0.88 + 0.18 * noise(dh, dw, rng, 2.0)[..., None]) * (0.95 + 0.1 * brush(dh, dw, rng, 0.2)[..., None])
    paint = mix(paint, paint * 0.8, grain * 0.3)
    col = mix(paint, wood, worn)
    col *= (0.55 + 0.45 * seam)[..., None]
    # iron straps across it, at 0.35 m and 1.75 m from the foot
    strap = np.zeros((dh, dw), np.float32)
    for at in (0.35, 1.75):
        strap = np.maximum(strap, 1.0 - smooth(np.abs(up_m - at), 0.04, 0.05))
    inoise = noise(dh, dw, rng, 1.2)
    col = mix(col, IRON * (0.85 + 0.3 * inoise[..., None]), strap)
    # soot and grime low on it, and the dark of many hands at the latch side's middle
    col *= (0.85 + 0.15 * smooth(up_m, 0.0, 0.5))[..., None]
    alb[1024:1600] = col
    hgt[1024:1600] = seam * 0.003 + strap * 0.004 + (1 - worn) * 0.0008
    rough[1024:1600] = np.clip(0.7 + 0.15 * worn - 0.15 * strap + 0.05 * wear, 0, 1)
    metal[1024:1600] = strap * 0.7
    # hammered iron
    ih = 192
    dents = noise(ih, W, rng, 0.7)
    rust = smooth(noise(ih, W, rng, 2.0), 0.55, 0.8)
    col = IRON * (0.8 + 0.4 * dents[..., None])
    col = mix(col, hexc("#7A4A2E"), rust * 0.6)
    alb[1600:1792] = col
    hgt[1600:1792] = dents * 0.003
    rough[1600:1792] = 0.45 + 0.4 * rust + 0.1 * dents
    metal[1600:1792] = 0.8 * (1 - rust)
    # crusted eave edge: the top 0.35 m is the board's edge, then salt hanging down in teeth
    eh = 256
    c, hh, _ = wood_strip(eh, W, rng, TIMBER[1], boards=None, knots=False)
    teeth = noise(eh, W, rng, 1.8, sx=0.15) * 0.5 + noise(eh, W, rng, 1.0) * 0.2
    y = np.arange(eh)[:, None] / PX * np.ones((1, W))
    hang = 1.0 - smooth(y, 0.18 + teeth * 0.6, 0.24 + teeth * 0.6)
    cr = CRUST * (0.92 + 0.1 * noise(eh, W, rng, 0.9)[..., None])
    alb[1792:] = mix(c, cr, hang)
    hgt[1792:] = hh + hang * 0.01
    rough[1792:] = 0.8 + 0.12 * hang
    nrm = normal_from(hgt, 1.4)
    ao = cavity(hgt, 5)
    save(out, "trim", alb, nrm, ao, rough, metal)


# ------------------------------------------------------------------ Saint Hesk's Crossing

ASHLAR = [hexc("#7A766F"), hexc("#6C6862"), hexc("#847F77"), hexc("#736E68")]   # dressed grey stone
LIME = [hexc("#D6CDBA"), hexc("#CDBFA4"), hexc("#DCD4C4")]                       # limewash, warm white to cream
SLATE = [hexc("#4A4E56"), hexc("#41454C"), hexc("#555960"), hexc("#3C3F45")]
OAK = [hexc("#4A3626"), hexc("#3E2D20"), hexc("#574130")]
INDIGO = hexc("#2B3550")    # the Guild's indigo (art bible: Hesk's own paint), with gold
GOLD = hexc("#C9A13E")
LEAD = hexc("#6E7176")


def hesk_stone(out):
    """Dressed grey ashlar, 4 m by 4 m, tiling both ways: the ground storeys, the citadel, plinths and quoins."""
    rng = np.random.default_rng(51)
    h = w = 4 * PX
    bid, edge, up, n = masonry(h, w, rng, 0.38, 0.5, 0.6, 1.15, 2, tile=True)
    chip = (noise(h, w, rng, 1.9) - 0.5) * 2.0 + smooth(noise(h, w, rng, 1.0), 0.7, 0.9) * 4.0
    e = edge - chip
    joint = 1.2
    inside = smooth(e, joint, joint + 2.5)
    pal = np.stack(ASHLAR)
    hue = rng.integers(0, len(ASHLAR), n)
    shade = rng.uniform(-0.06, 0.06, n).astype(np.float32)
    drift = noise(h, w, rng, 2.4)
    base = mix(pal[hue[bid]], pal[(hue[bid] + 1) % len(ASHLAR)], drift * 0.5) * (1.0 + shade[bid][..., None])
    # tooled faces: fine strokes across each block, and a drafted margin round it
    tool = noise(h, w, rng, 0.8, sx=1.0, sy=10.0, lo=4.0)
    base *= (0.95 + 0.08 * tool + 0.05 * (brush(h, w, rng, 4.0) - 0.5))[..., None]
    margin = smooth(e, joint + 2.0, joint + 3.5) * (1.0 - smooth(e, joint + 9.0, joint + 11.0))
    base *= (1.0 - 0.05 * margin)[..., None]
    base *= (0.95 + 0.08 * up)[..., None]
    alb = mix(hexc("#6A665F") * (0.9 + 0.2 * drift[..., None]), base, inside)
    # soot and rain streaks down the face, lichen in patches
    streak = noise(h, w, rng, 1.4, sx=0.08, sy=1.0, lo=2.0)
    alb *= (1.0 - smooth(streak, 0.6, 0.85) * 0.18)[..., None]
    lichen = smooth(noise(h, w, rng, 2.0) * 0.7 + noise(h, w, rng, 0.8) * 0.3, 0.62, 0.72)
    alb = mix(alb, hexc("#8C8A5A"), lichen * 0.35)
    hgt = smooth(e, joint, joint + 6.0) * 0.012 + tool * 0.002 * inside - margin * 0.001
    save(out, "stone", alb, normal_from(hgt, 1.6), cavity(hgt, 5) * (0.8 + 0.2 * inside),
         np.clip(0.82 + 0.08 * noise(h, w, rng, 1.2) - 0.06 * lichen, 0, 1))


def hesk_lime(out):
    """Limewash over render, 4 m by 4 m, tiling both ways: the upper storeys. Coats of different ages, brushed on,
    flaking where the weather gets in to show the stone beneath."""
    rng = np.random.default_rng(53)
    h = w = 4 * PX
    coats = noise(h, w, rng, 2.6)
    col = mix(LIME[0], LIME[1], smooth(coats, 0.3, 0.7))
    col = mix(col, LIME[2], smooth(noise(h, w, rng, 2.2), 0.55, 0.8) * 0.6)
    strokes = noise(h, w, rng, 1.2, sx=3.0, sy=0.6, lo=4.0)
    col *= (0.95 + 0.08 * strokes)[..., None]
    # flaking: the render gone in patches, rough stone beneath
    flake = smooth(noise(h, w, rng, 2.4) * 0.8 + noise(h, w, rng, 0.9) * 0.2, 0.74, 0.78)
    under = mix(ASHLAR[1] * 0.9, ASHLAR[0], noise(h, w, rng, 1.0))
    col = mix(col, under, flake)
    # dirt and rain under sills and down from the eaves, and a faint green of damp
    streak = noise(h, w, rng, 1.3, sx=0.07, sy=1.0, lo=2.0)
    col *= (1.0 - smooth(streak, 0.58, 0.86) * 0.16)[..., None]
    col = mix(col, hexc("#9A9C7E"), smooth(noise(h, w, rng, 2.0), 0.7, 0.85) * 0.25)
    hgt = (1 - flake) * 0.004 + noise(h, w, rng, 0.9) * 0.0015 + strokes * 0.0008
    save(out, "lime", col, normal_from(hgt, 1.4), cavity(hgt, 6),
         np.clip(0.9 + 0.05 * noise(h, w, rng, 1.0) - 0.05 * flake, 0, 1))


def hesk_roof(out):
    """Slate, 4 m by 4 m, tiling both ways: courses showing 0.22 m, slates of every width, staggered, each a
    shade of its own, their lower edges lifting a little; v runs down the slope."""
    rng = np.random.default_rng(57)
    h = w = 4 * PX
    bid, edge, up, n = masonry(h, w, rng, 0.21, 0.23, 0.26, 0.45, 1, tile=True)
    pal = np.stack(SLATE)
    hue = rng.integers(0, len(SLATE), n)
    shade = rng.uniform(-0.08, 0.08, n).astype(np.float32)
    inside = smooth(edge - (noise(h, w, rng, 1.6) - 0.5) * 2.0, 0.8, 2.0)
    col = pal[hue[bid]] * (1.0 + shade[bid][..., None])
    col *= (0.93 + 0.1 * noise(h, w, rng, 0.7, sx=6.0)[..., None])
    # each slate's foot (the bottom of its course) darker where the next laps it, its face lighter up top
    col *= (0.86 + 0.18 * up)[..., None]
    col = mix(col * 0.55, col, inside)
    # lichen and a pale bloom of dried rain
    col = mix(col, hexc("#8F8C62"), smooth(noise(h, w, rng, 2.1), 0.7, 0.82) * 0.4)
    col = mix(col, col * 1.25, smooth(noise(h, w, rng, 1.5, sx=0.1, sy=1.0, lo=2.0), 0.65, 0.9) * 0.3)
    hgt = (1.0 - up) * 0.006 + inside * 0.002
    save(out, "roof", col, normal_from(hgt, 1.8), cavity(hgt, 4),
         np.clip(0.55 + 0.25 * noise(h, w, rng, 1.2), 0, 1))


def hesk_trim(out):
    """The trim sheet, laid out as Cinderwick's (see cinder_trim), in Hesk's own: dark oak, shutters in Guild
    indigo, dressed pale stone, an indigo door with brass studs and a gold line, iron, and lead flashing."""
    rng = np.random.default_rng(59)
    W = 8 * PX
    alb = np.zeros((W, W, 3), np.float32)
    hgt = np.zeros((W, W), np.float32)
    rough = np.zeros((W, W), np.float32)
    metal = np.zeros((W, W), np.float32)
    for i in range(4):
        c, hh, _ = wood_strip(64, W, rng, OAK[i % 3] * (1.0 - 0.05 * i))
        alb[i * 64:(i + 1) * 64] = c
        hgt[i * 64:(i + 1) * 64] = hh
        rough[i * 64:(i + 1) * 64] = 0.7 + 0.1 * noise(64, W, rng, 1.0)
    # "boards_a": shutters, boards painted indigo, worn to the oak at the edges; "boards_b": plain oak boards,
    # for floors, the eaves' soffits and stairs
    c, hh, seam = wood_strip(256, W, rng, OAK[2] * 1.1, boards=41)
    wear = smooth(noise(256, W, rng, 1.7) + (1 - seam) * 0.3, 0.7, 0.85)
    paint = INDIGO * (0.9 + 0.2 * noise(256, W, rng, 2.0)[..., None])
    alb[256:512] = mix(paint, c, wear)
    hgt[256:512] = hh
    rough[256:512] = 0.6 + 0.2 * wear
    c, hh, _ = wood_strip(256, W, rng, OAK[0] * 1.15, boards=33)
    alb[512:768] = c
    hgt[512:768] = hh
    rough[512:768] = 0.72 + 0.1 * noise(256, W, rng, 1.0)
    # dressed pale stone, two blocks of 0.5 m
    q = 256
    y = np.arange(q)[:, None] * np.ones((1, W))
    chip = noise(q, W, rng, 1.0)
    rim = 1.0 - smooth(np.minimum(y % 128, 127 - y % 128), 0, 4 + chip * 4)
    col = mix(ASHLAR[2] * 1.12, ASHLAR[0] * 1.08, noise(q, W, rng, 2.2)) * (0.95 + 0.08 * noise(q, W, rng, 0.8, sx=1.0, sy=10.0, lo=4.0)[..., None])
    alb[768:1024] = mix(col, hexc("#6A665F"), rim * 0.7)
    hgt[768:1024] = (1 - rim) * 0.01
    rough[768:1024] = 0.8 + 0.08 * chip
    # the door: indigo boards, a gold line round its panels, brass studs in rows
    dh = 576
    grain = noise(dh, W, rng, 1.5, sx=1.0, sy=18.0, lo=2.0)
    xs = np.arange(W)[None, :] * np.ones((dh, 1))
    rel = xs % (0.15 * PX)
    seam = smooth(np.minimum(rel, 0.15 * PX - rel), 0, 3)
    up_m = 2.25 - np.arange(dh)[:, None] / PX * np.ones((1, W))
    wear = smooth(noise(dh, W, rng, 1.6) + (1 - smooth(up_m, 0.0, 0.3)) * 0.6, 0.75, 0.88)
    wood = mix(OAK[0], OAK[2], grain)
    col = mix(INDIGO * (0.88 + 0.2 * noise(dh, W, rng, 2.0)[..., None]), wood, wear) * (0.6 + 0.4 * seam)[..., None]
    gold = np.zeros((dh, W), np.float32)
    for at in (0.3, 1.0, 1.9):
        gold = np.maximum(gold, 1.0 - smooth(np.abs(up_m - at), 0.012, 0.02))
    studs = np.zeros((dh, W), np.float32)
    for at in (0.45, 1.75):
        d = np.sqrt(((xs % (0.15 * PX)) - 0.075 * PX) ** 2 + ((up_m - at) * PX) ** 2)
        studs = np.maximum(studs, 1.0 - smooth(d, 3.0, 4.5))
    col = mix(col, GOLD, gold)
    col = mix(col, GOLD * 0.9, studs)
    alb[1024:1600] = col
    hgt[1024:1600] = seam * 0.003 + studs * 0.004 + gold * 0.001
    rough[1024:1600] = np.clip(0.55 + 0.2 * wear - 0.3 * np.maximum(gold, studs), 0, 1)
    metal[1024:1600] = np.maximum(gold, studs) * 0.9
    # iron
    ih = 192
    dents = noise(ih, W, rng, 0.7)
    rust = smooth(noise(ih, W, rng, 2.0), 0.6, 0.85)
    alb[1600:1792] = mix(IRON * (0.8 + 0.4 * dents[..., None]), hexc("#7A4A2E"), rust * 0.5)
    hgt[1600:1792] = dents * 0.003
    rough[1600:1792] = 0.45 + 0.4 * rust
    metal[1600:1792] = 0.8 * (1 - rust)
    # the eave: an oak fascia board over lead flashing turned down
    eh = 256
    c, hh, _ = wood_strip(eh, W, rng, OAK[1], knots=False)
    y = np.arange(eh)[:, None] / PX * np.ones((1, W))
    lead = smooth(y, 0.2, 0.22)
    lc = LEAD * (0.85 + 0.25 * noise(eh, W, rng, 1.2)[..., None])
    lc = mix(lc, hexc("#C9CBC4"), smooth(noise(eh, W, rng, 1.4, sx=0.15), 0.6, 0.8) * 0.4)
    alb[1792:] = mix(c, lc, lead)
    hgt[1792:] = hh + lead * 0.004
    rough[1792:] = 0.75 - 0.25 * lead
    metal[1792:] = lead * 0.5
    save(out, "trim", alb, normal_from(hgt, 1.4), cavity(hgt, 5), rough, metal)


# ------------------------------------------------------------------ The Lantern Well

TAR = [hexc("#2E2925"), hexc("#26221F"), hexc("#35302A")]     # black-tarred boards, brown in the grain
RUBBLE = [hexc("#77706A"), hexc("#6A635C"), hexc("#82796F"), hexc("#5F5953")]
SHINGLE = [hexc("#4A3B2E"), hexc("#3E3127"), hexc("#55443A"), hexc("#34291F")]
OCHRE = hexc("#8A6834")     # the Lantern Well's shutters and doors (art bible: ochre shutters)
BRASS = hexc("#A8843A")
OIL = hexc("#141210")


def boards_v(h, w, rng, tone, board_px):
    """Upright boards, grain running up them: wood_strip laid on its side."""
    c, hh, seam = wood_strip(w, h, rng, tone, boards=board_px)
    return np.transpose(c, (1, 0, 2)).copy(), hh.T.copy(), seam.T.copy()


def lantern_wall(out):
    """Tarred timber boards, upright, on a rubble footing: 4 m wide (tiles along x) by 8 m tall (a gable's
    height), the ground at the bottom row. Oil stains and drips run down it; hands have wiped it by the door."""
    rng = np.random.default_rng(71)
    h, w = 8 * PX, 4 * PX
    col, hgt, seam = boards_v(h, w, rng, TAR[0] * 1.4, 56)
    yy = (h - 1 - np.arange(h))[:, None] / PX + np.zeros((1, w), np.float32)
    # the tar: near black, glossy where fresh, brown where the sun has had it; each board its own coat
    bi = (np.arange(w) // 56)[None, :] + np.zeros((h, 1), np.int32)
    coat = rng.uniform(0.75, 1.15, int(w // 56) + 2).astype(np.float32)
    col = mix(col * 0.55, TAR[1], 0.55) * coat[bi][..., None]
    sunned = smooth(noise(h, w, rng, 2.0) * 0.7 + smooth(yy, 1.0, 5.0) * 0.3, 0.45, 0.8)
    col = mix(col, col * 1.6 + hexc("#2A1C10") * 0.3, sunned * 0.5)
    # oil: long dark runs from the top down, and pools of stain lower down
    runs = noise(h, w, rng, 1.3, sx=0.05, sy=1.0, lo=2.0)
    run = smooth(runs, 0.62, 0.8)
    stain = smooth(noise(h, w, rng, 2.1), 0.6, 0.75) * (1 - smooth(yy, 0.6, 2.2))
    oil = np.clip(run * 0.8 + stain, 0, 1)
    col = mix(col, OIL, oil * 0.7)
    # hand-wiped marks at hand height: paler, where a rag has taken the tar's grime off
    hands = smooth(noise(h, w, rng, 1.6), 0.7, 0.82) * smooth(yy, 0.85, 1.0) * (1 - smooth(yy, 1.5, 1.7))
    col = mix(col, col * 1.7, hands * 0.6)
    rough = np.clip(0.62 - 0.35 * oil + 0.2 * sunned + 0.05 * noise(h, w, rng, 1.0), 0.1, 1)
    # the rubble footing, 0.6 m with a ragged top
    fh = int(0.75 * PX)
    bid, edge, up, n = masonry(fh, w, rng, 0.14, 0.24, 0.18, 0.42, 2)
    chip = (noise(fh, w, rng, 1.8) - 0.5) * 6.0
    e = edge - chip
    inside = smooth(e, 1.0, 4.0)
    pal = np.stack(RUBBLE)
    hue = rng.integers(0, len(RUBBLE), n)
    st = pal[hue[bid]] * (0.85 + 0.25 * noise(fh, w, rng, 1.2)[..., None]) * (0.92 + 0.1 * up[..., None])
    st = mix(hexc("#3E3934") * (0.8 + 0.3 * noise(fh, w, rng, 1.5)[..., None]), st, inside)
    top = np.arange(fh)[:, None] + np.zeros((1, w))
    ragged = (0.62 + 0.08 * (noise(1, w, rng, 1.5)[0][None, :] - 0.5)) * PX
    foot = (fh - 1 - top) < ragged   # rows below the ragged line are stone
    band = slice(h - fh, h)
    fcol = col[band].copy()
    fcol[foot] = st[foot]
    # oil and ash splashed on its stones
    fcol = mix(fcol, OIL, (stain[band] * 0.5 + 0.1) * foot)
    col[band] = fcol
    fh_h = hgt[band].copy()
    fh_h[foot] = (smooth(e, 1.0, 8.0) * 0.02)[foot]
    hgt[band] = fh_h
    fr = rough[band].copy()
    fr[foot] = 0.88
    rough[band] = fr
    # the boards' shadow line over the footing's top
    col *= (1.0 - 0.3 * ((yy > 0.58) & (yy < 0.68)).astype(np.float32) * 0)[..., None]
    save(out, "wall", col, normal_from(hgt, 1.6), cavity(hgt, 5), rough)


def lantern_roof(out):
    """Wooden shingles, oil-darkened, 4 m by 4 m tiling both ways: courses of 0.18 m, staggered, grain down
    the slope, each shingle its own shade, mossed and black with soot and oil in patches; v runs down the slope."""
    rng = np.random.default_rng(73)
    h = w = 4 * PX
    bid, edge, up, n = masonry(h, w, rng, 0.17, 0.19, 0.1, 0.24, 1, tile=True)
    pal = np.stack(SHINGLE)
    hue = rng.integers(0, len(SHINGLE), n)
    shade = rng.uniform(-0.12, 0.1, n).astype(np.float32)
    grain = noise(h, w, rng, 1.4, sx=1.0, sy=14.0, lo=2.0)
    col = pal[hue[bid]] * (1.0 + shade[bid][..., None]) * (0.85 + 0.25 * grain[..., None])
    inside = smooth(edge - (noise(h, w, rng, 1.5) - 0.5) * 2.0, 0.6, 1.8)
    col *= (0.78 + 0.26 * up)[..., None]
    col = mix(col * 0.4, col, inside)
    oil = smooth(noise(h, w, rng, 2.0), 0.6, 0.78)
    col = mix(col, OIL, oil * 0.5)
    col = mix(col, hexc("#4F5A34"), smooth(noise(h, w, rng, 2.2), 0.72, 0.85) * 0.35)
    hgt = (1.0 - up) * 0.008 + inside * 0.002 + grain * 0.001
    save(out, "roof", col, normal_from(hgt, 1.8), cavity(hgt, 4), np.clip(0.75 - 0.3 * oil + 0.1 * noise(h, w, rng, 1.2), 0, 1))


def lantern_trim(out):
    """The trim sheet, laid out as Cinderwick's: tarred beams, ochre shutters and plain dark boards, rubble
    stones, an ochre door with brass strap hinges, brass, and a tarred fascia dripping oil."""
    rng = np.random.default_rng(79)
    W = 8 * PX
    alb = np.zeros((W, W, 3), np.float32)
    hgt = np.zeros((W, W), np.float32)
    rough = np.zeros((W, W), np.float32)
    metal = np.zeros((W, W), np.float32)
    for i in range(4):
        c, hh, _ = wood_strip(64, W, rng, TAR[i % 3] * 1.5)
        alb[i * 64:(i + 1) * 64] = mix(c * 0.6, TAR[1], 0.4)
        hgt[i * 64:(i + 1) * 64] = hh
        rough[i * 64:(i + 1) * 64] = 0.55 + 0.15 * noise(64, W, rng, 1.0)
    c, hh, seam = wood_strip(256, W, rng, TIMBER[2], boards=41)
    wear = smooth(noise(256, W, rng, 1.7) + (1 - seam) * 0.3, 0.68, 0.85)
    alb[256:512] = mix(OCHRE * (0.85 + 0.25 * noise(256, W, rng, 2.0)[..., None]), c, wear)
    hgt[256:512] = hh
    rough[256:512] = 0.6 + 0.2 * wear
    c, hh, _ = wood_strip(256, W, rng, TAR[2] * 1.6, boards=33)
    alb[512:768] = c * 0.8
    hgt[512:768] = hh
    rough[512:768] = 0.65
    q = 256
    bid, edge, up, n = masonry(q, W, rng, 0.24, 0.26, 0.25, 0.5, 2)
    pal = np.stack(RUBBLE)
    hue = rng.integers(0, len(RUBBLE), n)
    e = edge - (noise(q, W, rng, 1.8) - 0.5) * 6.0
    inside = smooth(e, 1.0, 4.0)
    st = pal[hue[bid]] * (0.85 + 0.25 * noise(q, W, rng, 1.2)[..., None])
    alb[768:1024] = mix(hexc("#3E3934"), st, inside)
    hgt[768:1024] = smooth(e, 1.0, 8.0) * 0.015
    rough[768:1024] = 0.88
    dh = 576
    xs = np.arange(W)[None, :] * np.ones((dh, 1))
    rel = xs % (0.15 * PX)
    seam = smooth(np.minimum(rel, 0.15 * PX - rel), 0, 3)
    grain = noise(dh, W, rng, 1.5, sx=1.0, sy=18.0, lo=2.0)
    up_m = 2.25 - np.arange(dh)[:, None] / PX * np.ones((1, W))
    wear = smooth(noise(dh, W, rng, 1.6) + (1 - smooth(up_m, 0.0, 0.3)) * 0.6, 0.72, 0.88)
    wood = mix(TIMBER[0], TIMBER[2], grain)
    col = mix(OCHRE * (0.82 + 0.25 * noise(dh, W, rng, 2.0)[..., None]), wood, wear) * (0.6 + 0.4 * seam)[..., None]
    strap = np.zeros((dh, W), np.float32)
    for at in (0.35, 1.7):
        strap = np.maximum(strap, 1.0 - smooth(np.abs(up_m - at), 0.03, 0.04))
    col = mix(col, BRASS * (0.8 + 0.3 * noise(dh, W, rng, 1.0)[..., None]), strap)
    alb[1024:1600] = col
    hgt[1024:1600] = seam * 0.003 + strap * 0.004
    rough[1024:1600] = np.clip(0.6 + 0.2 * wear - 0.35 * strap, 0, 1)
    metal[1024:1600] = strap * 0.9
    ih = 192
    tarn = smooth(noise(ih, W, rng, 2.0), 0.55, 0.85)
    alb[1600:1792] = mix(BRASS * (0.85 + 0.3 * noise(ih, W, rng, 0.7)[..., None]), hexc("#4A5A3C"), tarn * 0.45)
    hgt[1600:1792] = noise(ih, W, rng, 0.7) * 0.002
    rough[1600:1792] = 0.35 + 0.4 * tarn
    metal[1600:1792] = 0.9 * (1 - tarn * 0.6)
    eh = 256
    c, hh, _ = wood_strip(eh, W, rng, TAR[0] * 1.5, knots=False)
    drip = smooth(noise(eh, W, rng, 1.3, sx=0.05, sy=1.0, lo=2.0), 0.6, 0.8)
    alb[1792:] = mix(mix(c * 0.6, TAR[1], 0.4), OIL, drip * 0.6)
    hgt[1792:] = hh
    rough[1792:] = 0.5 - 0.3 * drip
    save(out, "trim", alb, normal_from(hgt, 1.4), cavity(hgt, 5), rough, metal)


# ------------------------------------------------------------------ the Quiet Kiln

BRICK = [hexc("#76352A"), hexc("#6A2E24"), hexc("#82412F"), hexc("#5C2A22"), hexc("#874A35")]
KMORTAR = hexc("#9A8B78")
PANTILE = [hexc("#94492C"), hexc("#A15535"), hexc("#843F27"), hexc("#9A5032")]
GLAZE = hexc("#3F7A4E")     # the Quiet Kiln's green glaze (art bible: green-glazed jars on every shelf and sill)
CLAYDUST = hexc("#B8A48A")
SOOT = hexc("#1E1A17")


def kiln_wall(out):
    """Kiln-fired red brick, 4 m wide (tiles along x) by 5 m tall, the ground at the bottom row: courses of
    0.075 m a little uneven, bricks of 0.2 to 0.26 m, each fired its own shade, some over-fired dark; the brick
    heat-blackened in drifts from above, green glaze run down it in places, clay dust about the foot."""
    rng = np.random.default_rng(81)
    h, w = 5 * PX, 4 * PX
    bid, edge, up, n = masonry(h, w, rng, 0.07, 0.085, 0.2, 0.26, 2)
    e = edge - (noise(h, w, rng, 1.8) - 0.5) * 2.5
    inside = smooth(e, 1.0, 3.0)
    pal = np.stack(BRICK)
    hue = rng.integers(0, len(BRICK), n)
    burnt = (rng.uniform(0, 1, n) < 0.12).astype(np.float32)   # clinkers: over-fired, near purple-black
    shade = rng.uniform(-0.1, 0.1, n).astype(np.float32)
    col = pal[hue[bid]] * (1.0 + shade[bid][..., None]) * (0.86 + 0.22 * noise(h, w, rng, 1.4)[..., None])
    col = mix(col, hexc("#3A2224"), burnt[bid] * 0.65)
    mort = KMORTAR * (0.8 + 0.3 * noise(h, w, rng, 1.6)[..., None])
    col = mix(mort, col, inside)
    yy = (h - 1 - np.arange(h))[:, None] / PX + np.zeros((1, w), np.float32)
    heat = smooth(noise(h, w, rng, 2.2, sy=0.6) * 0.75 + smooth(yy, 1.5, 4.5) * 0.35, 0.5, 0.8)
    col = mix(col, SOOT, heat * 0.65)
    runs = smooth(noise(h, w, rng, 1.3, sx=0.05, sy=1.0, lo=2.0), 0.7, 0.82) * smooth(noise(h, w, rng, 2.0), 0.55, 0.7)
    col = mix(col, GLAZE * (0.8 + 0.4 * noise(h, w, rng, 1.0)[..., None]), runs * 0.75)
    dust = smooth(noise(h, w, rng, 1.8) * 0.5 + (1 - smooth(yy, 0.0, 0.9)) * 0.7, 0.45, 0.85)
    col = mix(col, CLAYDUST, dust * 0.5)
    hgt = smooth(e, 1.0, 4.0) * 0.008 + noise(h, w, rng, 1.0) * 0.0008 + runs * 0.001
    rough = np.clip(0.85 - 0.55 * runs + 0.05 * dust, 0, 1)
    save(out, "wall", col, normal_from(hgt, 1.6), cavity(hgt, 4), rough)


def kiln_roof(out):
    """Clay pantiles, 4 m by 4 m tiling both ways, v down the slope: columns of 0.25 m, each tile an S rolled
    across it, courses of 0.33 m lapped over the one below; fired orange to red-brown, each its own, black with
    the kiln's smoke in drifts and lichen at the laps."""
    rng = np.random.default_rng(83)
    h = w = 4 * PX
    x = np.ones((h, 1)) * np.arange(w)[None, :]
    y = np.arange(h)[:, None] * np.ones((1, w))
    cw, ch = int(0.25 * PX), int(0.3333 * PX) + 1
    col_i = (x // cw).astype(int)
    row_i = (y // ch).astype(int)
    rel_x = (x % cw) / cw
    rel_y = (y % ch) / ch
    roll = np.sin(rel_x * 2 * np.pi - np.pi / 2) * 0.5 + 0.5          # the S: a pan and a roll
    tid = row_i * 64 + col_i
    nt = int(tid.max()) + 1
    pal = np.stack(PANTILE)
    hue = rng.integers(0, len(PANTILE), nt)
    shade = rng.uniform(-0.1, 0.1, nt).astype(np.float32)
    col = pal[hue[tid]] * (1.0 + shade[tid][..., None]) * (0.75 + 0.35 * roll[..., None])
    lap = smooth(rel_y, 0.86, 1.0)                                      # the course below shows under its edge
    col *= (1.0 - 0.45 * lap)[..., None]
    col *= (0.9 + 0.15 * noise(h, w, rng, 1.6)[..., None])
    smoke = smooth(noise(h, w, rng, 2.2), 0.55, 0.8)
    col = mix(col, SOOT, smoke * 0.5)
    col = mix(col, hexc("#7C8452"), smooth(noise(h, w, rng, 1.8), 0.7, 0.85) * lap * 0.6)
    hgt = roll * 0.03 + (1 - rel_y) * 0.006
    save(out, "roof", col, normal_from(hgt, 1.2), cavity(hgt, 6), np.clip(0.8 - 0.1 * roll + 0.05 * noise(h, w, rng, 1.0), 0, 1))


def kiln_trim(out):
    """The trim sheet, laid out as Cinderwick's: beams grey with clay dust and scorched, shutters and boards of
    the same plain timber (the town's colour is in its glaze, not its paint), brick for quoins and sills, a
    plain plank door with iron straps, green glaze in place of iron (the pots and jars), a scorched fascia."""
    rng = np.random.default_rng(89)
    W = 8 * PX
    alb = np.zeros((W, W, 3), np.float32)
    hgt = np.zeros((W, W), np.float32)
    rough = np.zeros((W, W), np.float32)
    metal = np.zeros((W, W), np.float32)
    for i in range(4):
        c, hh, _ = wood_strip(64, W, rng, TIMBER[i % 3] * 1.05)
        dust = smooth(noise(64, W, rng, 1.8), 0.5, 0.8)
        alb[i * 64:(i + 1) * 64] = mix(c, CLAYDUST * 0.8, dust * 0.4)
        hgt[i * 64:(i + 1) * 64] = hh
        rough[i * 64:(i + 1) * 64] = 0.8
    for y0, tone, bh in ((256, TIMBER[2] * 1.1, 41), (512, TIMBER[0] * 1.15, 33)):
        c, hh, seam = wood_strip(256, W, rng, tone, boards=bh)
        dust = smooth(noise(256, W, rng, 1.8), 0.55, 0.8)
        alb[y0:y0 + 256] = mix(c, CLAYDUST * 0.85, dust * 0.35)
        hgt[y0:y0 + 256] = hh
        rough[y0:y0 + 256] = 0.8
    for y0, q in ((768, 128), (896, 128)):
        bid, edge, up, n = masonry(q, W, rng, 0.07, 0.085, 0.2, 0.26, 2)
        e = edge - (noise(q, W, rng, 1.8) - 0.5) * 2.0
        inside = smooth(e, 1.0, 3.0)
        pal = np.stack(BRICK)
        hue = rng.integers(0, len(BRICK), n)
        st = pal[hue[bid]] * (0.85 + 0.25 * noise(q, W, rng, 1.2)[..., None]) * (0.92 if y0 == 896 else 1.0)
        alb[y0:y0 + q] = mix(KMORTAR, st, inside)
        hgt[y0:y0 + q] = smooth(e, 1.0, 4.0) * 0.008
        rough[y0:y0 + q] = 0.85
    dh = 576
    xs = np.arange(W)[None, :] * np.ones((dh, 1))
    rel = xs % (0.15 * PX)
    seam = smooth(np.minimum(rel, 0.15 * PX - rel), 0, 3)
    grain = noise(dh, W, rng, 1.5, sx=1.0, sy=18.0, lo=2.0)
    up_m = 2.25 - np.arange(dh)[:, None] / PX * np.ones((1, W))
    wood = mix(TIMBER[0], TIMBER[2], grain) * 1.1
    dust = smooth(noise(dh, W, rng, 1.6) + (1 - smooth(up_m, 0.0, 0.5)) * 0.5, 0.6, 0.9)
    col = mix(wood, CLAYDUST * 0.85, dust * 0.4) * (0.6 + 0.4 * seam)[..., None]
    strap = np.zeros((dh, W), np.float32)
    for at in (0.35, 1.7):
        strap = np.maximum(strap, 1.0 - smooth(np.abs(up_m - at), 0.03, 0.04))
    col = mix(col, IRON * (0.8 + 0.3 * noise(dh, W, rng, 1.0)[..., None]), strap)
    alb[1024:1600] = col
    hgt[1024:1600] = seam * 0.003 + strap * 0.004
    rough[1024:1600] = np.clip(0.8 - 0.3 * strap, 0, 1)
    metal[1024:1600] = strap * 0.7
    ih = 192
    pool = noise(ih, W, rng, 1.6)
    alb[1600:1792] = GLAZE * (0.7 + 0.5 * pool[..., None]) + hexc("#1A2A1E") * smooth(pool, 0.0, 0.3)[..., None] * 0.2
    hgt[1600:1792] = pool * 0.001
    rough[1600:1792] = 0.12 + 0.15 * noise(ih, W, rng, 1.0)
    eh = 256
    c, hh, _ = wood_strip(eh, W, rng, TIMBER[1], knots=False)
    scorch = smooth(noise(eh, W, rng, 1.8), 0.4, 0.8)
    alb[1792:] = mix(c, SOOT, scorch * 0.6)
    hgt[1792:] = hh
    rough[1792:] = 0.85
    save(out, "trim", alb, normal_from(hgt, 1.4), cavity(hgt, 5), rough, metal)


# ------------------------------------------------------------------ Mourner's Rest

LIMEW = [hexc("#CFCBC2"), hexc("#C4C0B6"), hexc("#D8D5CE")]   # pale limewash, cool and grey, not Hesk's warm cream
FIELD = [hexc("#8A867E"), hexc("#7A766F"), hexc("#958F86")]   # the fieldstone under it
LICHEN = hexc("#8C9466")
DAMP = hexc("#5C5C52")
THATCH = [hexc("#6E6250"), hexc("#615645"), hexc("#7A6D58"), hexc("#544B3E")]   # old straw, gone grey-brown
MCLOTH = [hexc("#5A5A5E"), hexc("#2A2A2E")]                    # mourning grey and black


def mourn_wall(out):
    """Pale limewash on low fieldstone walls, 4 m wide (tiles along x) by 5 m tall, the ground at the bottom
    row: the stones show through where the wash has worn thin, it runs grey where rain comes off the thatch, and
    damp and lichen climb the foot."""
    rng = np.random.default_rng(91)
    h, w = 5 * PX, 4 * PX
    bid, edge, up, n = masonry(h, w, rng, 0.14, 0.34, 0.18, 0.5, 3)
    e = edge - (noise(h, w, rng, 1.6) - 0.5) * 14.0
    stone_h = smooth(e, 1.0, 9.0)
    pal = np.stack(FIELD)
    hue = rng.integers(0, len(FIELD), n)
    stone = pal[hue[bid]] * (0.85 + 0.25 * noise(h, w, rng, 1.3)[..., None])
    stone = mix(hexc("#5E5A54"), stone, stone_h)
    wpal = np.stack(LIMEW)
    coats = noise(h, w, rng, 2.4)
    wash = mix(wpal[0], wpal[2], coats) * (0.94 + 0.08 * brush(h, w, rng)[..., None])
    thin = smooth(noise(h, w, rng, 1.9) * 0.85 + stone_h * 0.2, 0.68, 0.84)   # worn through on the stones' faces
    # the wash fills the joints, so the stones show only as soft swells under it, and bare where it has worn
    col = mix(wash * (0.95 + 0.05 * stone_h[..., None]), stone, thin * 0.85)
    yy = (h - 1 - np.arange(h))[:, None] / PX + np.zeros((1, w), np.float32)
    rain = smooth(noise(h, w, rng, 1.3, sx=0.06, sy=1.0, lo=2.0), 0.6, 0.8) * smooth(yy, 1.0, 2.8)
    col = mix(col, col * 0.7 + DAMP * 0.3, rain * 0.6)
    damp = smooth(noise(h, w, rng, 2.0) * 0.4 + (1 - smooth(yy, 0.0, 0.8)) * 0.8, 0.45, 0.85)
    col = mix(col, DAMP, damp * 0.55)
    lich = smooth(noise(h, w, rng, 1.5), 0.68, 0.78) * (1 - smooth(yy, 0.3, 1.4))
    col = mix(col, LICHEN, lich * 0.7)
    hgt = stone_h * 0.01 * (0.4 + 0.6 * thin) + coats * 0.001
    save(out, "wall", col, normal_from(hgt, 1.6), cavity(hgt, 6), np.clip(0.9 - 0.1 * thin, 0, 1))


def mourn_roof(out):
    """Thatch, 4 m by 4 m tiling both ways, v down the slope: straw in long streaks down it, laid in courses
    whose butts show as soft steps, grey-gold where weathered, darker and greener in the wet hollows."""
    rng = np.random.default_rng(93)
    h = w = 4 * PX
    straw = noise(h, w, rng, 1.2, sx=1.0, sy=40.0, lo=4.0)
    fine = noise(h, w, rng, 0.8, sx=1.0, sy=25.0, lo=8.0)
    y = np.arange(h)[:, None] * np.ones((1, w))
    course = (y % (0.3 * PX)) / (0.3 * PX)
    pal = np.stack(THATCH)
    col = mix(pal[3], pal[2], straw) * (0.85 + 0.25 * fine[..., None])
    col *= (0.84 + 0.2 * course)[..., None]           # each course's butts in the shadow of the one above
    weather = noise(h, w, rng, 2.2)
    col = mix(col, hexc("#8C877A"), smooth(weather, 0.5, 0.8) * 0.45)
    col = mix(col, hexc("#4F5638"), smooth(noise(h, w, rng, 2.0), 0.7, 0.85) * 0.4)
    hgt = course * 0.03 + straw * 0.006 + fine * 0.003
    save(out, "roof", col, normal_from(hgt, 1.0), cavity(hgt, 6), np.clip(0.92 + 0.05 * fine, 0, 1))


def mourn_trim(out):
    """The trim sheet, laid out as Cinderwick's: grey weathered oak beams, shutters of bare silvered boards
    and plain dark boards, fieldstone, a door stained black, iron, the fascia; and across the bottom a band of
    mourning cloth (rows 1904 to 2048), grey with a black border, for the drapes over the doors."""
    rng = np.random.default_rng(97)
    W = 8 * PX
    alb = np.zeros((W, W, 3), np.float32)
    hgt = np.zeros((W, W), np.float32)
    rough = np.zeros((W, W), np.float32)
    metal = np.zeros((W, W), np.float32)
    silver = hexc("#8A847A")
    for i in range(4):
        c, hh, _ = wood_strip(64, W, rng, silver * (0.8 + 0.08 * i))
        alb[i * 64:(i + 1) * 64] = c
        hgt[i * 64:(i + 1) * 64] = hh
        rough[i * 64:(i + 1) * 64] = 0.85
    c, hh, seam = wood_strip(256, W, rng, silver * 0.95, boards=41)
    alb[256:512] = mix(c, LICHEN, smooth(noise(256, W, rng, 1.8), 0.72, 0.85) * 0.35)
    hgt[256:512] = hh
    rough[256:512] = 0.85
    c, hh, _ = wood_strip(256, W, rng, TIMBER[1] * 0.9, boards=33)
    alb[512:768] = c
    hgt[512:768] = hh
    rough[512:768] = 0.8
    for y0, q in ((768, 128), (896, 128)):
        bid, edge, up, n = masonry(q, W, rng, 0.2, 0.26, 0.3, 0.55, 3)
        e = edge - (noise(q, W, rng, 1.8) - 0.5) * 5.0
        pal = np.stack(FIELD)
        hue = rng.integers(0, len(FIELD), n)
        st = pal[hue[bid]] * (0.85 + 0.25 * noise(q, W, rng, 1.2)[..., None]) * (0.9 if y0 == 896 else 1.0)
        alb[y0:y0 + q] = mix(hexc("#55514B"), mix(st, LIMEW[0], 0.25), smooth(e, 1.0, 4.0))
        hgt[y0:y0 + q] = smooth(e, 1.0, 7.0) * 0.012
        rough[y0:y0 + q] = 0.88
    dh = 576
    xs = np.arange(W)[None, :] * np.ones((dh, 1))
    rel = xs % (0.15 * PX)
    seam = smooth(np.minimum(rel, 0.15 * PX - rel), 0, 3)
    grain = noise(dh, W, rng, 1.5, sx=1.0, sy=18.0, lo=2.0)
    up_m = 2.25 - np.arange(dh)[:, None] / PX * np.ones((1, W))
    col = mix(hexc("#1E1C1B"), hexc("#3A3633"), grain) * (0.6 + 0.4 * seam)[..., None]
    worn = smooth(noise(dh, W, rng, 1.6) + (1 - smooth(up_m, 0.0, 0.3)) * 0.5, 0.75, 0.9)
    col = mix(col, silver * 0.7, worn * 0.5)
    strap = np.zeros((dh, W), np.float32)
    for at in (0.35, 1.7):
        strap = np.maximum(strap, 1.0 - smooth(np.abs(up_m - at), 0.03, 0.04))
    col = mix(col, IRON * (0.8 + 0.3 * noise(dh, W, rng, 1.0)[..., None]), strap)
    alb[1024:1600] = col
    hgt[1024:1600] = seam * 0.003 + strap * 0.004
    rough[1024:1600] = np.clip(0.75 - 0.3 * strap, 0, 1)
    metal[1024:1600] = strap * 0.7
    ih = 192
    rust = smooth(noise(ih, W, rng, 2.0), 0.5, 0.8)
    alb[1600:1792] = mix(IRON * (0.85 + 0.3 * noise(ih, W, rng, 0.7)[..., None]), hexc("#6A4A36"), rust * 0.5)
    rough[1600:1792] = 0.6 + 0.3 * rust
    metal[1600:1792] = 0.8 * (1 - rust)
    c, hh, _ = wood_strip(112, W, rng, silver * 0.75, knots=False)
    alb[1792:1904] = c
    hgt[1792:1904] = hh
    rough[1792:1904] = 0.85
    ch = W - 1904
    yy = np.arange(ch)[:, None] * np.ones((1, W))
    weave = (np.sin(np.arange(W)[None, :] * np.pi / 1.5) * 0.5 + 0.5) * 0.5 + (np.sin(yy * np.pi / 1.5) * 0.5 + 0.5) * 0.5
    border = (yy < 18) | (yy > ch - 22)
    cl = np.where(border[..., None], MCLOTH[1], MCLOTH[0]) * (0.88 + 0.12 * weave[..., None]) * (0.9 + 0.15 * noise(ch, W, rng, 1.8, sx=6.0)[..., None])
    alb[1904:] = cl
    hgt[1904:] = weave * 0.0006
    rough[1904:] = 0.95
    save(out, "trim", alb, normal_from(hgt, 1.4), cavity(hgt, 5), rough, metal)


# ------------------------------------------------------------------ Gallowmere

BASALT = [hexc("#3A3936"), hexc("#2F2E2C"), hexc("#45433F"), hexc("#34322F")]
DSLATE = [hexc("#2E3033"), hexc("#272A2D"), hexc("#35373A"), hexc("#2B2C2E")]
MUD = hexc("#6B5E4C")
TIDE = hexc("#A8A08E")      # the dried tide-line: a pale crust of silt and salt


def tide_and_mud(col, hgt, rng, line_m):
    """The mere's old waterline on a wall (rows from the bottom in metres): a pale crust band at line_m, silt
    stained below it, cracked dried mud splashed up the foot."""
    h, w = hgt.shape
    yy = (h - 1 - np.arange(h))[:, None] / PX + np.zeros((1, w), np.float32)
    wob = (noise(1, w, rng, 1.6)[0][None, :] - 0.5) * 0.12
    band = (1.0 - smooth(np.abs(yy - line_m - wob), 0.0, 0.14)) * (0.5 + 0.6 * noise(h, w, rng, 1.4))
    below = 1.0 - smooth(yy, line_m + wob - 0.05, line_m + wob + 0.02)
    col = mix(col, col * 0.75 + MUD * 0.25, below * 0.6)
    col = mix(col, TIDE * (0.85 + 0.2 * noise(h, w, rng, 1.0)[..., None]), np.clip(band, 0, 1) * 0.5)
    foot = 1.0 - smooth(yy, 0.15, 0.55 + 0.15 * noise(h, w, rng, 1.8))
    cell = noise(h, w, rng, 0.6)
    crack = smooth(np.abs(np.sin(cell * 40.0)), 0.0, 0.12)
    col = mix(col, MUD * (0.6 + 0.4 * crack[..., None]), foot * 0.85)
    hgt = hgt + foot * crack * 0.003 + band * 0.001
    return col, hgt


def gallow_wall(out):
    """Dark basalt rubble, 4 m wide (tiles along x) by 5 m tall, the ground at the bottom row: rough blocks in
    rough courses, dark joints, the dried tide-line of the mere across it at 1.1 m, cracked mud at the foot."""
    rng = np.random.default_rng(101)
    h, w = 5 * PX, 4 * PX
    bid, edge, up, n = masonry(h, w, rng, 0.16, 0.32, 0.22, 0.5, 3)
    e = edge - (noise(h, w, rng, 1.6) - 0.5) * 12.0
    inside = smooth(e, 1.0, 5.0)
    pal = np.stack(BASALT)
    hue = rng.integers(0, len(BASALT), n)
    shade = rng.uniform(-0.12, 0.12, n).astype(np.float32)
    pits = smooth(noise(h, w, rng, 0.6), 0.6, 0.75)        # the basalt's vesicles
    col = pal[hue[bid]] * (1.0 + shade[bid][..., None]) * (0.85 + 0.25 * noise(h, w, rng, 1.2)[..., None]) * (1 - 0.3 * pits[..., None])
    col = mix(hexc("#1C1B1A"), col, inside)
    hgt = smooth(e, 1.0, 9.0) * 0.02 - pits * 0.002
    col, hgt = tide_and_mud(col, hgt, rng, 1.1)
    save(out, "wall", col, normal_from(hgt, 1.6), cavity(hgt, 5), np.clip(0.85 + 0.1 * pits, 0, 1))


def gallow_roof(out):
    """Dark slate, 4 m by 4 m tiling both ways, laid as Hesk's but near black and blue-grey, no lichen, a grey
    bloom of dried silt where the rain has run."""
    rng = np.random.default_rng(103)
    h = w = 4 * PX
    bid, edge, up, n = masonry(h, w, rng, 0.21, 0.23, 0.24, 0.42, 1, tile=True)
    pal = np.stack(DSLATE)
    hue = rng.integers(0, len(DSLATE), n)
    shade = rng.uniform(-0.1, 0.1, n).astype(np.float32)
    inside = smooth(edge - (noise(h, w, rng, 1.6) - 0.5) * 2.0, 0.8, 2.0)
    col = pal[hue[bid]] * (1.0 + shade[bid][..., None]) * (0.92 + 0.12 * noise(h, w, rng, 0.7, sx=6.0)[..., None])
    col *= (0.86 + 0.18 * up)[..., None]
    col = mix(col * 0.55, col, inside)
    col = mix(col, TIDE * 0.7, smooth(noise(h, w, rng, 1.5, sx=0.1, sy=1.0, lo=2.0), 0.65, 0.9) * 0.3)
    hgt = (1.0 - up) * 0.006 + inside * 0.002
    save(out, "roof", col, normal_from(hgt, 1.8), cavity(hgt, 4), np.clip(0.5 + 0.25 * noise(h, w, rng, 1.2), 0, 1))


def gallow_trim(out):
    """The trim sheet, laid out as Cinderwick's, all without colour: tar-sealed beams, tarred shutter boards and
    plain dark boards, basalt, a tarred door with iron straps, iron, a tarred fascia; silt crusted on the low
    edges."""
    rng = np.random.default_rng(107)
    W = 8 * PX
    alb = np.zeros((W, W, 3), np.float32)
    hgt = np.zeros((W, W), np.float32)
    rough = np.zeros((W, W), np.float32)
    metal = np.zeros((W, W), np.float32)
    for i in range(4):
        c, hh, _ = wood_strip(64, W, rng, TAR[i % 3] * 1.5)
        alb[i * 64:(i + 1) * 64] = mix(c * 0.6, TAR[1], 0.45)
        hgt[i * 64:(i + 1) * 64] = hh
        rough[i * 64:(i + 1) * 64] = 0.5 + 0.2 * noise(64, W, rng, 1.0)
    for y0, bh in ((256, 41), (512, 33)):
        c, hh, seam = wood_strip(256, W, rng, TAR[2] * 1.7, boards=bh)
        silt = smooth(noise(256, W, rng, 1.8), 0.65, 0.85)
        alb[y0:y0 + 256] = mix(mix(c * 0.6, TAR[1], 0.35), TIDE * 0.8, silt * 0.35)
        hgt[y0:y0 + 256] = hh
        rough[y0:y0 + 256] = 0.55 + 0.3 * silt
    for y0, q in ((768, 128), (896, 128)):
        bid, edge, up, n = masonry(q, W, rng, 0.2, 0.26, 0.25, 0.5, 3)
        e = edge - (noise(q, W, rng, 1.8) - 0.5) * 6.0
        pal = np.stack(BASALT)
        hue = rng.integers(0, len(BASALT), n)
        st = pal[hue[bid]] * (0.85 + 0.3 * noise(q, W, rng, 1.2)[..., None]) * (0.9 if y0 == 896 else 1.05)
        alb[y0:y0 + q] = mix(hexc("#1C1B1A"), st, smooth(e, 1.0, 4.0))
        hgt[y0:y0 + q] = smooth(e, 1.0, 8.0) * 0.015
        rough[y0:y0 + q] = 0.88
    dh = 576
    xs = np.arange(W)[None, :] * np.ones((dh, 1))
    rel = xs % (0.15 * PX)
    seam = smooth(np.minimum(rel, 0.15 * PX - rel), 0, 3)
    grain = noise(dh, W, rng, 1.5, sx=1.0, sy=18.0, lo=2.0)
    up_m = 2.25 - np.arange(dh)[:, None] / PX * np.ones((1, W))
    col = mix(TAR[1], TAR[0] * 1.6, grain) * (0.6 + 0.4 * seam)[..., None]
    silt = (1 - smooth(up_m, 0.0, 0.45)) * smooth(noise(dh, W, rng, 1.6), 0.3, 0.7)
    col = mix(col, TIDE * 0.75, silt * 0.6)
    strap = np.zeros((dh, W), np.float32)
    for at in (0.35, 1.7):
        strap = np.maximum(strap, 1.0 - smooth(np.abs(up_m - at), 0.03, 0.04))
    col = mix(col, IRON * (0.8 + 0.3 * noise(dh, W, rng, 1.0)[..., None]), strap)
    alb[1024:1600] = col
    hgt[1024:1600] = seam * 0.003 + strap * 0.004
    rough[1024:1600] = np.clip(0.55 + 0.3 * silt - 0.2 * strap, 0, 1)
    metal[1024:1600] = strap * 0.7
    ih = 192
    rust = smooth(noise(ih, W, rng, 2.0), 0.5, 0.8)
    alb[1600:1792] = mix(IRON * (0.85 + 0.3 * noise(ih, W, rng, 0.7)[..., None]), hexc("#5A4436"), rust * 0.4)
    rough[1600:1792] = 0.6 + 0.3 * rust
    metal[1600:1792] = 0.8 * (1 - rust)
    eh = 256
    c, hh, _ = wood_strip(eh, W, rng, TAR[0] * 1.5, knots=False)
    alb[1792:] = mix(c * 0.6, TAR[1], 0.45)
    hgt[1792:] = hh
    rough[1792:] = 0.5
    save(out, "trim", alb, normal_from(hgt, 1.4), cavity(hgt, 5), rough, metal)


# ------------------------------------------------------------------ Ember Hollow

COAL = [hexc("#2A2826"), hexc("#232120"), hexc("#312E2B"), hexc("#1E1D1C")]
RUST = [hexc("#6E3A22"), hexc("#7E4628"), hexc("#5A3020"), hexc("#7A4A2C")]
SHEET = hexc("#5A5A58")
EMBER = hexc("#E07A2A")     # Ember Hollow's lamp glass (art bible: ember-orange)


def corrugated(h, w, rng, pitch_m, panel_m, axis_u=True):
    """Corrugated iron in panels: ridges every pitch_m along u (running along v), panels of panel_m lapped."""
    x = np.ones((h, 1)) * np.arange(w)[None, :]
    wave = np.sin(x / (pitch_m * PX) * 2 * np.pi) * 0.5 + 0.5
    pid = (x // (panel_m * PX)).astype(int)
    lap = smooth(np.abs((x % (panel_m * PX)) - 1), 0, 4)
    return wave, pid, lap


def ember_wall(out):
    """Coal-black stone, 4 m wide (tiles along x) by 5 m tall, the ground at the bottom row: squared blocks of
    a black, faintly glinting stone, coal dust thick in every joint and drifted up the foot, scorched brown
    where heat has licked it, rust run down from the iron above."""
    rng = np.random.default_rng(111)
    h, w = 5 * PX, 4 * PX
    bid, edge, up, n = masonry(h, w, rng, 0.2, 0.3, 0.3, 0.6, 2)
    e = edge - (noise(h, w, rng, 1.6) - 0.5) * 6.0
    inside = smooth(e, 1.0, 4.0)
    pal = np.stack(COAL)
    hue = rng.integers(0, len(COAL), n)
    shade = rng.uniform(-0.15, 0.15, n).astype(np.float32)
    col = pal[hue[bid]] * (1.0 + shade[bid][..., None]) * (0.85 + 0.3 * noise(h, w, rng, 1.0)[..., None])
    col = mix(hexc("#111010"), col, inside)
    yy = (h - 1 - np.arange(h))[:, None] / PX + np.zeros((1, w), np.float32)
    scorch = smooth(noise(h, w, rng, 2.2), 0.6, 0.8)
    col = mix(col, hexc("#4A3424"), scorch * 0.4)
    rust = smooth(noise(h, w, rng, 1.3, sx=0.05, sy=1.0, lo=2.0), 0.68, 0.82) * smooth(yy, 2.0, 4.5)
    col = mix(col, RUST[0], rust * 0.6)
    dust = smooth(noise(h, w, rng, 1.8) * 0.4 + (1 - smooth(yy, 0.0, 0.7)) * 0.8, 0.5, 0.85)
    col = mix(col, hexc("#0E0D0D"), dust * 0.6)
    glint = (noise(h, w, rng, 0.3) > 0.82).astype(np.float32) * inside
    hgt = smooth(e, 1.0, 6.0) * 0.012
    rough = np.clip(0.8 - 0.35 * glint, 0, 1)
    save(out, "wall", col, normal_from(hgt, 1.6), cavity(hgt, 5), rough, glint * 0.3)


def ember_roof(out):
    """Corrugated iron, 4 m by 4 m tiling both ways, v down the slope: ridges every 76 mm running down it,
    sheets of 0.8 m lapped side by side and 2 m down, each sheet rusted its own way, rust running down the
    troughs from the nail rows, black with coal smoke in drifts."""
    rng = np.random.default_rng(113)
    h = w = 4 * PX
    wave, pid, lap = corrugated(h, w, rng, 0.076, 0.8)
    y = np.arange(h)[:, None] * np.ones((1, w))
    rowlap = smooth(np.abs((y % (2.0 * PX)) - 1), 0, 5)
    sid = pid + 16 * (y // (2.0 * PX)).astype(int)
    ns = int(sid.max()) + 1
    age = rng.uniform(0.3, 1.0, ns).astype(np.float32)
    rpal = np.stack(RUST)
    rh = rng.integers(0, len(RUST), ns)
    rust = smooth(noise(h, w, rng, 2.0) * 0.6 + age[sid] * 0.5, 0.45, 0.85)
    runs = smooth(noise(h, w, rng, 1.2, sx=0.04, sy=1.0, lo=2.0), 0.6, 0.8) * (1 - wave)   # rust down the troughs
    col = mix(SHEET * (0.85 + 0.2 * noise(h, w, rng, 1.0)[..., None]), rpal[rh[sid]], np.clip(rust + runs * 0.6, 0, 1))
    col *= (0.7 + 0.4 * wave)[..., None]
    col *= (0.6 + 0.4 * lap * rowlap)[..., None]
    col = mix(col, COAL[3], smooth(noise(h, w, rng, 2.2), 0.6, 0.8) * 0.45)
    hgt = wave * 0.018
    rough = np.clip(0.45 + 0.45 * rust, 0, 1)
    save(out, "roof", col, normal_from(hgt, 1.0), cavity(hgt, 3), rough, (1 - rust) * 0.7)


def ember_trim(out):
    """The trim sheet, laid out as Cinderwick's: sooted timber beams, shutters of riveted iron sheet and plain
    sooty boards, coal-black stone, an iron-sheet door with straps and rivets, ember-orange lamp glass in place of
    iron (its lead lines dark), a sooted fascia."""
    rng = np.random.default_rng(117)
    W = 8 * PX
    alb = np.zeros((W, W, 3), np.float32)
    hgt = np.zeros((W, W), np.float32)
    rough = np.zeros((W, W), np.float32)
    metal = np.zeros((W, W), np.float32)
    for i in range(4):
        c, hh, _ = wood_strip(64, W, rng, TIMBER[i % 3] * 0.8)
        alb[i * 64:(i + 1) * 64] = mix(c, COAL[1], smooth(noise(64, W, rng, 1.8), 0.3, 0.8) * 0.6)
        hgt[i * 64:(i + 1) * 64] = hh
        rough[i * 64:(i + 1) * 64] = 0.85
    x = np.ones((256, 1)) * np.arange(W)[None, :]
    yy = np.arange(256)[:, None] * np.ones((1, W))
    rivets = (((x % 64) - 32) ** 2 + ((yy % 64) - 8) ** 2 < 16).astype(np.float32)
    rust = smooth(noise(256, W, rng, 2.0), 0.4, 0.8)
    alb[256:512] = mix(SHEET * 0.8, RUST[2], rust * 0.7) * (0.9 + 0.15 * noise(256, W, rng, 1.0)[..., None]) * (1 + 0.3 * rivets[..., None])
    hgt[256:512] = rivets * 0.003
    rough[256:512] = 0.5 + 0.4 * rust
    metal[256:512] = 0.7 * (1 - rust)
    c, hh, _ = wood_strip(256, W, rng, TIMBER[1] * 0.85, boards=33)
    alb[512:768] = mix(c, COAL[1], 0.4)
    hgt[512:768] = hh
    rough[512:768] = 0.85
    for y0, q in ((768, 128), (896, 128)):
        bid, edge, up, n = masonry(q, W, rng, 0.2, 0.26, 0.3, 0.55, 2)
        e = edge - (noise(q, W, rng, 1.8) - 0.5) * 4.0
        pal = np.stack(COAL)
        hue = rng.integers(0, len(COAL), n)
        st = pal[hue[bid]] * (0.9 + 0.35 * noise(q, W, rng, 1.0)[..., None]) * (0.9 if y0 == 896 else 1.1)
        alb[y0:y0 + q] = mix(hexc("#111010"), st, smooth(e, 1.0, 4.0))
        hgt[y0:y0 + q] = smooth(e, 1.0, 6.0) * 0.012
        rough[y0:y0 + q] = 0.8
    dh = 576
    xs = np.arange(W)[None, :] * np.ones((dh, 1))
    up_m = 2.25 - np.arange(dh)[:, None] / PX * np.ones((1, W))
    rust = smooth(noise(dh, W, rng, 2.0) + (1 - smooth(up_m, 0.0, 0.5)) * 0.4, 0.5, 0.9)
    col = mix(SHEET * 0.75, RUST[1], rust * 0.75) * (0.9 + 0.15 * noise(dh, W, rng, 1.0)[..., None])
    strap = np.zeros((dh, W), np.float32)
    for at in (0.35, 1.1, 1.7):
        strap = np.maximum(strap, 1.0 - smooth(np.abs(up_m - at), 0.03, 0.045))
    riv = ((((xs % 38) - 19) ** 2 + 0) < 9).astype(np.float32) * strap
    col = mix(col, IRON * 0.9, strap * 0.8) * (1 + 0.4 * riv[..., None])
    alb[1024:1600] = col
    hgt[1024:1600] = strap * 0.004 + riv * 0.002
    rough[1024:1600] = 0.5 + 0.4 * rust
    metal[1024:1600] = 0.75 * (1 - rust)
    ih = 192
    xg = np.arange(W)[None, :] * np.ones((ih, 1))
    yg = np.arange(ih)[:, None] * np.ones((1, W))
    lead = ((xg % 48) < 3) | ((yg % 48) < 3)
    glass = EMBER * (0.8 + 0.4 * noise(ih, W, rng, 1.4)[..., None])
    alb[1600:1792] = np.where(lead[..., None], IRON * 0.6, glass)
    rough[1600:1792] = np.where(lead, 0.6, 0.1)
    metal[1600:1792] = np.where(lead, 0.6, 0.0)
    eh = 256
    c, hh, _ = wood_strip(eh, W, rng, TIMBER[1] * 0.8, knots=False)
    alb[1792:] = mix(c, COAL[1], 0.55)
    hgt[1792:] = hh
    rough[1792:] = 0.85
    save(out, "trim", alb, normal_from(hgt, 1.4), cavity(hgt, 5), rough, metal)


# ------------------------------------------------------------------ Last Light

PALE = [hexc("#A8A090"), hexc("#9D9583"), hexc("#B2AA9A"), hexc("#938B7A")]
LEAD = hexc("#6E7378")
PATINA = hexc("#C9CCC6")
SAND = hexc("#C8B48E")


def light_wall(out):
    """Pale weathered stone, 4 m wide (tiles along x) by 5 m tall, the ground at the bottom row: big blocks
    whose edges the wind has rounded off, their faces polished smooth and pale on the windward, sand gathered in
    the joints and drifted against the foot."""
    rng = np.random.default_rng(121)
    h, w = 5 * PX, 4 * PX
    bid, edge, up, n = masonry(h, w, rng, 0.3, 0.45, 0.45, 0.9, 3)
    e = edge - (noise(h, w, rng, 1.5) - 0.5) * 8.0
    round_ = smooth(e, 0.5, 22.0)                         # wide soft shoulders: the wind's rounding
    pal = np.stack(PALE)
    hue = rng.integers(0, len(PALE), n)
    shade = rng.uniform(-0.07, 0.07, n).astype(np.float32)
    scour = noise(h, w, rng, 1.2, sx=8.0)                # streaked along the wind
    col = pal[hue[bid]] * (1.0 + shade[bid][..., None]) * (0.9 + 0.14 * scour[..., None])
    col = mix(SAND * 0.8, col, smooth(e, 0.5, 3.0))
    col *= (0.8 + 0.2 * round_)[..., None]
    yy = (h - 1 - np.arange(h))[:, None] / PX + np.zeros((1, w), np.float32)
    drift = 1.0 - smooth(yy, 0.05, 0.25 + 0.2 * noise(h, w, rng, 1.8))
    col = mix(col, SAND, drift * 0.8)
    hgt = round_ * 0.012 + scour * 0.001
    save(out, "wall", col * 0.82, normal_from(hgt, 0.7), cavity(hgt, 8), np.clip(0.75 - 0.2 * scour, 0, 1))


def light_roof(out):
    """Lead sheet, 4 m by 4 m tiling both ways, v down the slope: bays of 0.6 m between standing seams, drips
    (steps) every 2 m down, dull blue-grey with a white bloom of oxide run down from each seam and sand-polished
    pale patches."""
    rng = np.random.default_rng(123)
    h = w = 4 * PX
    x = np.ones((h, 1)) * np.arange(w)[None, :]
    y = np.arange(h)[:, None] * np.ones((1, w))
    bay = 0.5 * PX
    d = np.abs((x % bay) - bay * 0.5)
    seam = 1.0 - smooth(bay * 0.5 - d, 2.0, 6.0)          # the raised roll at each bay's edge
    step = smooth((y % (2.0 * PX)), 0, 6)
    bid = (x // bay).astype(int) + 16 * (y // (2.0 * PX)).astype(int)
    tone = rng.uniform(0.9, 1.08, int(bid.max()) + 1).astype(np.float32)
    col = LEAD * tone[bid][..., None] * (0.9 + 0.12 * noise(h, w, rng, 1.2)[..., None])
    bloom = smooth(noise(h, w, rng, 1.3, sx=0.06, sy=1.0, lo=2.0), 0.55, 0.85) * (0.5 + 0.5 * seam)
    col = mix(col, PATINA, bloom * 0.55)
    polish = smooth(noise(h, w, rng, 2.0, sx=6.0), 0.6, 0.8)
    col = mix(col, col * 1.2, polish * 0.4)
    col *= (0.8 + 0.2 * step)[..., None]
    roll = 1.0 - smooth(bay * 0.5 - d, 0.0, 3.0)
    col *= (1.0 - 0.3 * (seam - roll) + 0.15 * roll)[..., None]   # each roll lit on top, shadowed at its foot
    hgt = seam * 0.02 + step * 0.003 + noise(h, w, rng, 1.6) * 0.002
    save(out, "roof", col, normal_from(hgt, 1.2), cavity(hgt, 4), np.clip(0.55 - 0.15 * polish + 0.2 * bloom, 0, 1), np.clip(0.6 - 0.4 * bloom, 0, 1))


def light_trim(out):
    """The trim sheet, laid out as Cinderwick's: beams and boards silvered by sand and wind, pale stone with
    rounded edges, a bleached door with brass straps, brass (the lamp's), a lead fascia."""
    rng = np.random.default_rng(127)
    W = 8 * PX
    alb = np.zeros((W, W, 3), np.float32)
    hgt = np.zeros((W, W), np.float32)
    rough = np.zeros((W, W), np.float32)
    metal = np.zeros((W, W), np.float32)
    grey = hexc("#948C80")
    for i in range(4):
        c, hh, _ = wood_strip(64, W, rng, grey * (0.85 + 0.06 * i))
        alb[i * 64:(i + 1) * 64] = c
        hgt[i * 64:(i + 1) * 64] = hh * 1.5
        rough[i * 64:(i + 1) * 64] = 0.8
    for y0, bh, tone in ((256, 41, grey * 1.05), (512, 33, grey * 0.8)):
        c, hh, _ = wood_strip(256, W, rng, tone, boards=bh)
        alb[y0:y0 + 256] = c
        hgt[y0:y0 + 256] = hh * 1.5
        rough[y0:y0 + 256] = 0.8
    for y0, q in ((768, 128), (896, 128)):
        bid, edge, up, n = masonry(q, W, rng, 0.24, 0.26, 0.4, 0.7, 3)
        e = edge - (noise(q, W, rng, 1.8) - 0.5) * 5.0
        pal = np.stack(PALE)
        hue = rng.integers(0, len(PALE), n)
        st = pal[hue[bid]] * (0.9 + 0.15 * noise(q, W, rng, 1.2)[..., None]) * (0.92 if y0 == 896 else 1.0)
        r = smooth(e, 0.5, 14.0)
        alb[y0:y0 + q] = mix(SAND * 0.8, st * (0.8 + 0.2 * r[..., None]), smooth(e, 0.5, 3.0))
        hgt[y0:y0 + q] = r * 0.02
        rough[y0:y0 + q] = 0.7
    dh = 576
    xs = np.arange(W)[None, :] * np.ones((dh, 1))
    rel = xs % (0.15 * PX)
    seam = smooth(np.minimum(rel, 0.15 * PX - rel), 0, 3)
    grain = noise(dh, W, rng, 1.5, sx=1.0, sy=18.0, lo=2.0)
    up_m = 2.25 - np.arange(dh)[:, None] / PX * np.ones((1, W))
    col = mix(grey * 0.8, grey * 1.1, grain) * (0.65 + 0.35 * seam)[..., None]
    strap = np.zeros((dh, W), np.float32)
    for at in (0.35, 1.7):
        strap = np.maximum(strap, 1.0 - smooth(np.abs(up_m - at), 0.03, 0.04))
    col = mix(col, BRASS * (0.8 + 0.3 * noise(dh, W, rng, 1.0)[..., None]), strap)
    alb[1024:1600] = col
    hgt[1024:1600] = seam * 0.003 + strap * 0.004
    rough[1024:1600] = np.clip(0.8 - 0.45 * strap, 0, 1)
    metal[1024:1600] = strap * 0.9
    ih = 192
    tarn = smooth(noise(ih, W, rng, 2.0), 0.6, 0.85)
    alb[1600:1792] = mix(BRASS * (0.9 + 0.3 * noise(ih, W, rng, 0.7)[..., None]), hexc("#5A6A4C"), tarn * 0.35)
    rough[1600:1792] = 0.3 + 0.3 * tarn
    metal[1600:1792] = 0.9
    eh = 256
    alb[1792:] = LEAD * (0.9 + 0.15 * noise(eh, W, rng, 1.2)[..., None])
    hgt[1792:] = noise(eh, W, rng, 1.0) * 0.002
    rough[1792:] = 0.55
    metal[1792:] = 0.5
    save(out, "trim", alb, normal_from(hgt, 1.4), cavity(hgt, 5), rough, metal)


# ------------------------------------------------------------------ Hearthholm and Rimefold (turf towns)

TURF = [hexc("#5A4A36"), hexc("#4E4030"), hexc("#64533C")]
GRASS = [hexc("#4E5C32"), hexc("#5A663A"), hexc("#42502C"), hexc("#66663E")]
SAFFRON = hexc("#E2A93B")   # Hearthholm's paint (art bible)
WOAD = hexc("#355E9E")      # Rimefold's (art bible)
LAVA = [hexc("#2A2827"), hexc("#332F2C"), hexc("#242221"), hexc("#3A3430")]
FROST = hexc("#DDE4EA")
GREYSTONE = [hexc("#6E6A62"), hexc("#7A756C"), hexc("#625E57")]


def turf_band(h, w, rng, slant=0.9):
    """Cut turf laid in courses: earth blocks 0.25 m high, slanting alternately (a herringbone), grass
    roots matted along each block's top, tufts hanging from the joints. Returns colour and height."""
    y = np.arange(h)[:, None] * np.ones((1, w))
    x = np.ones((h, 1)) * np.arange(w)[None, :]
    ch = 0.25 * PX
    row = (y // ch).astype(int)
    lean = np.where(row % 2 == 0, 1.0, -1.0) * slant / 0.9
    u = (x + lean * (y % ch) * 0.9) % (0.35 * PX)
    rel = (y % ch) / ch
    bid = row * 64 + ((x + lean * (y % ch) * 0.9) // (0.35 * PX)).astype(int)
    tone = rng.uniform(0.85, 1.12, int(bid.max()) + 2).astype(np.float32)
    pal = np.stack(TURF)
    hue = rng.integers(0, len(TURF), int(bid.max()) + 2)
    col = pal[hue[np.clip(bid, 0, None)]] * tone[np.clip(bid, 0, None)][..., None] * (0.85 + 0.3 * noise(h, w, rng, 1.0)[..., None])
    seam = smooth(np.minimum(u, 0.35 * PX - u), 0, 4)
    col *= (0.7 + 0.3 * seam)[..., None]
    roots = smooth(1.0 - rel, 0.75, 0.95)          # the grass side of each sod, matted at its top
    g = np.stack(GRASS)[rng.integers(0, len(GRASS), int(bid.max()) + 2)][np.clip(bid, 0, None)]
    col = mix(col, g * 0.8, roots * (0.5 + 0.5 * noise(h, w, rng, 0.8)))
    tufts = smooth(noise(h, w, rng, 1.0, sx=0.2, sy=1.0), 0.6, 0.75) * smooth(rel, 0.0, 0.3) * (rel < 0.35)
    col = mix(col, g, tufts * 0.7)
    hgt = (1 - rel) * 0.02 + seam * 0.006 + roots * 0.004
    return col, hgt


def turf_roof(out, seed, stony=False):
    """(stony: Rimefold's, thin dun turf over lava slabs, frost in the hollows)"""
    """A turf roof, 4 m by 4 m tiling both ways, v down the slope: grass grown long and combed down the slope
    by rain, dun and green, bare earth and moss in the wet hollows; stony: the edges of lava slabs showing
    through where the turf is thin."""
    rng = np.random.default_rng(seed)
    h = w = 4 * PX
    blades = noise(h, w, rng, 1.0, sx=1.0, sy=12.0, lo=6.0)
    clumps = noise(h, w, rng, 2.0)
    pal = np.stack(GRASS)
    col = mix(pal[2], pal[3], clumps) * (0.75 + 0.4 * blades[..., None])
    dun = smooth(noise(h, w, rng, 2.2), 0.5, 0.75)
    col = mix(col, hexc("#8A7A56"), dun * 0.5)
    bare = smooth(noise(h, w, rng, 1.8), 0.72, 0.85)
    col = mix(col, TURF[1], bare * 0.7)
    hgt = blades * 0.01 + clumps * 0.02
    if stony:
        bid, edge, up, n = masonry(h, w, rng, 0.4, 0.6, 0.5, 0.9, 3, tile=True)
        col = mix(col, hexc("#7A6E52"), 0.45)                       # dun: grass burnt by frost
        thin = smooth(noise(h, w, rng, 2.0), 0.45, 0.65) * (1 - smooth(edge, 2.0, 14.0)) + smooth(noise(h, w, rng, 1.6), 0.7, 0.8)
        col = mix(col, LAVA[1] * (0.8 + 0.4 * noise(h, w, rng, 1.0)[..., None]), np.clip(thin, 0, 1) * 0.85)
        col = mix(col, FROST, smooth(noise(h, w, rng, 2.0), 0.62, 0.8) * 0.5)
        hgt = hgt + (1 - smooth(edge, 1.0, 6.0)) * -0.01
    save(out, "roof", col, normal_from(hgt, 1.0), cavity(hgt, 4), np.clip(0.92 + 0.05 * blades, 0, 1))


def turf_wall(out, seed, footing, foot_m, gable_tone, gable_paint, slant=0.9):
    """A turf town's wall, 4 m wide (tiles along x) by 8 m tall, the ground at the bottom row: a footing of
    stone to foot_m, cut turf to the eaves (3.1 m), and above them the gable of upright timber boards, smoke-
    blackened toward the top, its edge boards (the last 0.3 m before the eaves) painted in the town's colour;
    frost at the foot."""
    rng = np.random.default_rng(seed)
    h, w = 8 * PX, 4 * PX
    col = np.zeros((h, w, 3), np.float32)
    hgt = np.zeros((h, w), np.float32)
    yy = (h - 1 - np.arange(h))[:, None] / PX + np.zeros((1, w), np.float32)
    eaves = int(3.1 * PX)
    # the gable: rows above the eaves
    gb, gh, seam = boards_v(h - eaves, w, rng, gable_tone, 48)
    gy = yy[:h - eaves]
    soot = smooth(gy, 4.0, 7.0) * (0.6 + 0.4 * noise(h - eaves, w, rng, 2.0))
    gb = mix(gb, hexc("#1A1714"), soot * 0.75)
    col[:h - eaves] = gb
    hgt[:h - eaves] = gh
    # the turf
    tb, th = turf_band(eaves, w, rng, slant)
    col[h - eaves:] = tb
    hgt[h - eaves:] = th
    # the footing
    fh = int(foot_m * PX)
    bid, edge, up, n = masonry(fh, w, rng, 0.16, 0.26, 0.25, 0.5, 3)
    e = edge - (noise(fh, w, rng, 1.6) - 0.5) * 8.0
    pal = np.stack(footing)
    hue = rng.integers(0, len(footing), n)
    st = pal[hue[bid]] * (0.85 + 0.3 * noise(fh, w, rng, 1.0)[..., None])
    st = mix(hexc("#2A2622"), st, smooth(e, 1.0, 4.0))
    col[h - fh:] = st
    hgt[h - fh:] = smooth(e, 1.0, 8.0) * 0.02
    frost = (1 - smooth(yy, 0.0, 0.5 + 0.3 * noise(h, w, rng, 1.8))) * smooth(noise(h, w, rng, 1.0), 0.3, 0.6)
    col = mix(col, FROST, frost * 0.6)
    save(out, "wall", col, normal_from(hgt, 1.4), cavity(hgt, 5), np.clip(0.88 - 0.2 * frost, 0, 1))


def turf_trim(out, seed, paint, beam_tone, stone):
    """A turf town's trim sheet, laid out as Cinderwick's: smoke-dark beams, shutters painted in the town's
    colour and plain boards, stone, a door in the town's colour with iron straps, iron, and the fascia (the
    barge boards) in the town's colour."""
    rng = np.random.default_rng(seed)
    W = 8 * PX
    alb = np.zeros((W, W, 3), np.float32)
    hgt = np.zeros((W, W), np.float32)
    rough = np.zeros((W, W), np.float32)
    metal = np.zeros((W, W), np.float32)
    for i in range(4):
        c, hh, _ = wood_strip(64, W, rng, beam_tone * (0.85 + 0.08 * i))
        alb[i * 64:(i + 1) * 64] = mix(c, hexc("#1A1714"), smooth(noise(64, W, rng, 1.8), 0.4, 0.8) * 0.4)
        hgt[i * 64:(i + 1) * 64] = hh
        rough[i * 64:(i + 1) * 64] = 0.8
    c, hh, seam = wood_strip(256, W, rng, beam_tone, boards=41)
    wear = smooth(noise(256, W, rng, 1.7) + (1 - seam) * 0.3, 0.6, 0.85)
    alb[256:512] = mix(paint * 0.8 * (0.85 + 0.25 * noise(256, W, rng, 2.0)[..., None]), c, wear)
    hgt[256:512] = hh
    rough[256:512] = 0.6 + 0.2 * wear
    c, hh, _ = wood_strip(256, W, rng, beam_tone * 0.9, boards=33)
    alb[512:768] = c
    hgt[512:768] = hh
    rough[512:768] = 0.8
    for y0, q in ((768, 128), (896, 128)):
        bid, edge, up, n = masonry(q, W, rng, 0.2, 0.26, 0.25, 0.5, 3)
        e = edge - (noise(q, W, rng, 1.8) - 0.5) * 6.0
        pal = np.stack(stone)
        hue = rng.integers(0, len(stone), n)
        st = pal[hue[bid]] * (0.85 + 0.3 * noise(q, W, rng, 1.2)[..., None]) * (0.9 if y0 == 896 else 1.0)
        alb[y0:y0 + q] = mix(hexc("#2A2622"), st, smooth(e, 1.0, 4.0))
        hgt[y0:y0 + q] = smooth(e, 1.0, 8.0) * 0.015
        rough[y0:y0 + q] = 0.88
    dh = 576
    xs = np.arange(W)[None, :] * np.ones((dh, 1))
    rel = xs % (0.15 * PX)
    seam = smooth(np.minimum(rel, 0.15 * PX - rel), 0, 3)
    grain = noise(dh, W, rng, 1.5, sx=1.0, sy=18.0, lo=2.0)
    up_m = 2.25 - np.arange(dh)[:, None] / PX * np.ones((1, W))
    wear = smooth(noise(dh, W, rng, 1.6) + (1 - smooth(up_m, 0.0, 0.3)) * 0.6, 0.62, 0.86)
    wood = mix(beam_tone * 0.8, beam_tone * 1.1, grain)
    col = mix(paint * 0.8 * (0.82 + 0.25 * noise(dh, W, rng, 2.0)[..., None]), wood, wear) * (0.6 + 0.4 * seam)[..., None]
    strap = np.zeros((dh, W), np.float32)
    for at in (0.35, 1.7):
        strap = np.maximum(strap, 1.0 - smooth(np.abs(up_m - at), 0.03, 0.04))
    col = mix(col, IRON * (0.8 + 0.3 * noise(dh, W, rng, 1.0)[..., None]), strap)
    alb[1024:1600] = col
    hgt[1024:1600] = seam * 0.003 + strap * 0.004
    rough[1024:1600] = np.clip(0.65 + 0.2 * wear - 0.3 * strap, 0, 1)
    metal[1024:1600] = strap * 0.7
    ih = 192
    rust = smooth(noise(ih, W, rng, 2.0), 0.5, 0.8)
    alb[1600:1792] = mix(IRON * (0.85 + 0.3 * noise(ih, W, rng, 0.7)[..., None]), hexc("#5A4436"), rust * 0.4)
    rough[1600:1792] = 0.6 + 0.3 * rust
    metal[1600:1792] = 0.8 * (1 - rust)
    eh = 256
    c, hh, _ = wood_strip(eh, W, rng, beam_tone, knots=False)
    wear = smooth(noise(eh, W, rng, 1.7), 0.55, 0.85)
    alb[1792:] = mix(paint * 0.8 * (0.85 + 0.2 * noise(eh, W, rng, 2.0)[..., None]), c, wear)
    hgt[1792:] = hh
    rough[1792:] = 0.65
    save(out, "trim", alb, normal_from(hgt, 1.4), cavity(hgt, 5), rough, metal)


def hearth_wall(out):
    turf_wall(out, 131, GREYSTONE, 0.6, TIMBER[0] * 1.05, SAFFRON)


def hearth_roof(out):
    turf_roof(out, 133)


def hearth_trim(out):
    turf_trim(out, 137, SAFFRON, TIMBER[0] * 1.05, GREYSTONE)


def rime_wall(out):
    turf_wall(out, 141, LAVA, 2.1, TIMBER[1] * 0.9, WOAD, slant=0.0)   # lava stone to the sills' top, sods stacked level


def rime_roof(out):
    turf_roof(out, 143, stony=True)


def rime_trim(out):
    turf_trim(out, 147, WOAD, TIMBER[1] * 0.9, LAVA)


# ------------------------------------------------------------------ Shadewell

MUDB = [hexc("#9C7E5C"), hexc("#8E7152"), hexc("#A88A66"), hexc("#86694C")]
MUDPLASTER = hexc("#B39878")
SHADE_TQ = hexc("#2A8C96")  # Shadewell's awnings: a deeper, bluer turquoise than Saltreach's #2FA6A0


def shade_wall(out):
    """Mud brick, 4 m wide (tiles along x) by 5 m tall, the ground at the bottom row: big sun-dried bricks
    in a mud mortar, a mud plaster over them fallen away in patches, dark water stains down from the roof's
    spouts and a damp band at the foot, sun-bleached above."""
    rng = np.random.default_rng(151)
    h, w = 5 * PX, 4 * PX
    bid, edge, up, n = masonry(h, w, rng, 0.1, 0.12, 0.32, 0.42, 4)
    e = edge - (noise(h, w, rng, 1.6) - 0.5) * 5.0
    inside = smooth(e, 1.0, 5.0)
    pal = np.stack(MUDB)
    hue = rng.integers(0, len(MUDB), n)
    straw = smooth(noise(h, w, rng, 0.6, sx=3.0), 0.7, 0.8)
    brick = pal[hue[bid]] * (0.88 + 0.2 * noise(h, w, rng, 1.2)[..., None]) * (1 + 0.12 * straw[..., None])
    col = mix(MUDB[3] * 0.8, brick, inside)
    plaster = smooth(noise(h, w, rng, 2.0), 0.42, 0.58)
    col = mix(col, MUDPLASTER * (0.9 + 0.15 * brush(h, w, rng)[..., None]), plaster)
    yy = (h - 1 - np.arange(h))[:, None] / PX + np.zeros((1, w), np.float32)
    stain = smooth(noise(h, w, rng, 1.3, sx=0.05, sy=1.0, lo=2.0), 0.7, 0.85) * smooth(yy, 1.0, 3.0)
    col = mix(col, col * 0.62, stain * 0.7)
    damp = 1 - smooth(yy, 0.1, 0.5 + 0.2 * noise(h, w, rng, 1.8))
    col = mix(col, col * 0.7, damp * 0.6)
    col = mix(col, col * 1.12 + 0.04, smooth(yy, 2.5, 4.5) * 0.4)
    hgt = smooth(e, 1.0, 6.0) * 0.01 * (1 - plaster) + plaster * 0.008
    save(out, "wall", col, normal_from(hgt, 1.4), cavity(hgt, 5), np.full((h, w), 0.92, np.float32))


def shade_roof(out):
    """A flat roof of packed mud over poles, 4 m by 4 m tiling both ways: smoothed by hand in overlapping
    sweeps, cracked where it has dried, patched darker, sand blown into the cracks."""
    rng = np.random.default_rng(153)
    h = w = 4 * PX
    sweep = noise(h, w, rng, 1.8, sx=2.0)
    cell = noise(h, w, rng, 0.7)
    crack = 1 - smooth(np.abs(np.sin(cell * 30.0)), 0.0, 0.08)
    col = MUDPLASTER * (0.85 + 0.2 * sweep[..., None])
    patch = smooth(noise(h, w, rng, 2.2), 0.65, 0.75)
    col = mix(col, MUDB[1] * 0.85, patch * 0.6)
    col = mix(col, col * 0.55, crack * 0.6)
    hgt = sweep * 0.006 - crack * 0.003
    save(out, "roof", col, normal_from(hgt, 1.2), cavity(hgt, 4), np.full((h, w), 0.95, np.float32))


def shade_trim(out):
    """The trim sheet, laid out as Cinderwick's: sun-greyed poles and beams, shutters of bare boards and plain
    boards, mud brick, a plank door with iron straps, iron, a mud-plastered fascia; across the bottom (from row
    1904) the awning canvas in Shadewell's turquoise, sun-bleached in stripes."""
    rng = np.random.default_rng(157)
    W = 8 * PX
    alb = np.zeros((W, W, 3), np.float32)
    hgt = np.zeros((W, W), np.float32)
    rough = np.zeros((W, W), np.float32)
    metal = np.zeros((W, W), np.float32)
    pale = hexc("#8C7E6A")
    for i in range(4):
        c, hh, _ = wood_strip(64, W, rng, pale * (0.8 + 0.07 * i))
        alb[i * 64:(i + 1) * 64] = c
        hgt[i * 64:(i + 1) * 64] = hh
        rough[i * 64:(i + 1) * 64] = 0.85
    for y0, bh, tone in ((256, 41, pale), (512, 33, pale * 0.8)):
        c, hh, _ = wood_strip(256, W, rng, tone, boards=bh)
        alb[y0:y0 + 256] = c
        hgt[y0:y0 + 256] = hh
        rough[y0:y0 + 256] = 0.85
    for y0, q in ((768, 128), (896, 128)):
        bid, edge, up, n = masonry(q, W, rng, 0.1, 0.12, 0.32, 0.42, 4)
        e = edge - (noise(q, W, rng, 1.8) - 0.5) * 4.0
        pal = np.stack(MUDB)
        hue = rng.integers(0, len(MUDB), n)
        st = pal[hue[bid]] * (0.9 + 0.2 * noise(q, W, rng, 1.2)[..., None]) * (0.92 if y0 == 896 else 1.0)
        alb[y0:y0 + q] = mix(MUDB[3] * 0.8, st, smooth(e, 1.0, 4.0))
        hgt[y0:y0 + q] = smooth(e, 1.0, 6.0) * 0.01
        rough[y0:y0 + q] = 0.92
    dh = 576
    xs = np.arange(W)[None, :] * np.ones((dh, 1))
    rel = xs % (0.15 * PX)
    seam = smooth(np.minimum(rel, 0.15 * PX - rel), 0, 3)
    grain = noise(dh, W, rng, 1.5, sx=1.0, sy=18.0, lo=2.0)
    up_m = 2.25 - np.arange(dh)[:, None] / PX * np.ones((1, W))
    col = mix(pale * 0.75, pale * 1.05, grain) * (0.6 + 0.4 * seam)[..., None]
    strap = np.zeros((dh, W), np.float32)
    for at in (0.35, 1.7):
        strap = np.maximum(strap, 1.0 - smooth(np.abs(up_m - at), 0.03, 0.04))
    col = mix(col, IRON * (0.8 + 0.3 * noise(dh, W, rng, 1.0)[..., None]), strap)
    alb[1024:1600] = col
    hgt[1024:1600] = seam * 0.003 + strap * 0.004
    rough[1024:1600] = np.clip(0.85 - 0.3 * strap, 0, 1)
    metal[1024:1600] = strap * 0.7
    ih = 192
    rust = smooth(noise(ih, W, rng, 2.0), 0.5, 0.8)
    alb[1600:1792] = mix(IRON * (0.85 + 0.3 * noise(ih, W, rng, 0.7)[..., None]), hexc("#6A4A36"), rust * 0.5)
    rough[1600:1792] = 0.6 + 0.3 * rust
    metal[1600:1792] = 0.8 * (1 - rust)
    alb[1792:1904] = MUDPLASTER * (0.85 + 0.2 * noise(112, W, rng, 1.6)[..., None])
    rough[1792:1904] = 0.92
    ch = W - 1904
    x = np.ones((ch, 1)) * np.arange(W)[None, :]
    yy = np.arange(ch)[:, None] * np.ones((1, W))
    weave = (np.sin(x * np.pi / 1.5) * 0.5 + 0.5) * 0.5 + (np.sin(yy * np.pi / 1.5) * 0.5 + 0.5) * 0.5
    stripe = ((x // (0.2 * PX)) % 2).astype(np.float32)
    faded = smooth(noise(ch, W, rng, 2.0, sx=4.0), 0.4, 0.8)
    cl = mix(SHADE_TQ * 0.85, hexc("#C8C0AC"), stripe * 0.7) * (0.88 + 0.12 * weave[..., None])
    cl = mix(cl, cl * 0.6 + 0.35, faded * 0.35)
    alb[1904:] = cl
    hgt[1904:] = weave * 0.0006
    rough[1904:] = 0.92
    save(out, "trim", alb, normal_from(hgt, 1.4), cavity(hgt, 5), rough, metal)


# ------------------------------------------------------------------ Saltreach

SALT_TQ = hexc("#2FA6A0")   # Saltreach's turquoise cloth (art bible)
DRIFT = hexc("#9A8E7C")     # sun-bleached plank, grey-tan
CANVAS = hexc("#CFC6B0")


def salt_crust(col, hgt, rng, foot_m):
    """Salt crusted up a surface from the bottom: white, granular, ragged-topped, foot_m high."""
    h, w = hgt.shape
    yy = (h - 1 - np.arange(h))[:, None] / PX + np.zeros((1, w), np.float32)
    top = foot_m * (0.4 + 1.0 * noise(h, w, rng, 1.4))
    crust = 1 - smooth(yy, top * 0.3, top)
    grain = noise(h, w, rng, 0.4)
    col = mix(col, CRUST * (0.85 + 0.15 * grain[..., None]), crust * smooth(grain, 0.3, 0.7) * 0.8)
    return col, hgt + crust * grain * 0.004


def reach_wall(out):
    """Plank walls, 4 m wide (tiles along x) by 5 m tall, the ground at the bottom row: wide boards laid level
    and lapped, bleached grey-tan by sun and salt wind, each board its own, nail rows at the studs, salt crusted
    up the foot."""
    rng = np.random.default_rng(161)
    h, w = 5 * PX, 4 * PX
    c, hh, seam = wood_strip(h, w, rng, DRIFT, boards=64)
    yy = np.arange(h)[:, None] * np.ones((1, w))
    lap = smooth(yy % 64, 0, 10)                       # each board's lower edge proud, shadow under it
    col = c * (0.72 + 0.28 * lap)[..., None]
    x = np.ones((h, 1)) * np.arange(w)[None, :]
    nails = ((((x % (0.6 * PX)) - 12) ** 2 + ((yy % 64) - 50) ** 2) < 5).astype(np.float32)
    col = mix(col, hexc("#5A4A3A"), nails * 0.8)
    col = mix(col, col * 1.15 + 0.03, smooth(noise(h, w, rng, 2.0), 0.4, 0.8) * 0.4)
    hgt = hh + lap * 0.004
    col, hgt = salt_crust(col, hgt, rng, 0.5)
    save(out, "wall", col, normal_from(hgt, 1.4), cavity(hgt, 5), np.full((h, w), 0.88, np.float32))


def reach_roof(out):
    """Canvas stretched over timber, 4 m by 4 m tiling both ways, v down the slope: undyed canvas bleached
    near white, sagging between ribs every 0.5 m (the rib lines darker where it presses), patched in places
    with turquoise and darker cloth, salt bloom and rain stains."""
    rng = np.random.default_rng(163)
    h = w = 4 * PX
    x = np.ones((h, 1)) * np.arange(w)[None, :]
    y = np.arange(h)[:, None] * np.ones((1, w))
    rib = 0.5 * PX
    d = np.abs((x % rib) - rib * 0.5) / (rib * 0.5)
    sag = 1 - d * d                                    # low midway between ribs
    weave = (np.sin(x * np.pi / 1.5) * 0.5 + 0.5) * 0.5 + (np.sin(y * np.pi / 1.5) * 0.5 + 0.5) * 0.5
    col = CANVAS * (0.88 + 0.1 * weave[..., None]) * (0.85 + 0.15 * (1 - sag)[..., None])
    col *= (1 - 0.3 * smooth(d, 0.92, 1.0))[..., None]
    stain = smooth(noise(h, w, rng, 1.6, sy=3.0), 0.62, 0.82)
    col = mix(col, col * 0.75 + hexc("#6A5A44") * 0.25, stain * 0.5)
    ph = noise(h, w, rng, 2.4)
    patch = (ph > 0.8).astype(np.float32)
    col = mix(col, SALT_TQ * (0.8 + 0.15 * weave[..., None]), patch * 0.85)
    col = mix(col, CRUST, smooth(noise(h, w, rng, 1.8), 0.72, 0.85) * 0.4)
    hgt = -sag * 0.03 + weave * 0.0006 + patch * 0.001
    save(out, "roof", col, normal_from(hgt, 1.0), cavity(hgt, 6), np.full((h, w), 0.92, np.float32))


def reach_trim(out):
    """The trim sheet, laid out as Cinderwick's: salt-crusted posts and beams, shutters hung with turquoise
    cloth and plain bleached boards, salt-block stone, a plank door with a turquoise cloth hung across its top,
    iron, a bleached fascia."""
    rng = np.random.default_rng(167)
    W = 8 * PX
    alb = np.zeros((W, W, 3), np.float32)
    hgt = np.zeros((W, W), np.float32)
    rough = np.zeros((W, W), np.float32)
    metal = np.zeros((W, W), np.float32)
    for i in range(4):
        c, hh, _ = wood_strip(64, W, rng, DRIFT * (0.8 + 0.07 * i))
        crust = smooth(noise(64, W, rng, 1.0), 0.55, 0.8)
        alb[i * 64:(i + 1) * 64] = mix(c, CRUST, crust * 0.6)
        hgt[i * 64:(i + 1) * 64] = hh + crust * 0.002
        rough[i * 64:(i + 1) * 64] = 0.88
    xx = np.ones((256, 1)) * np.arange(W)[None, :]
    yy = np.arange(256)[:, None] * np.ones((1, W))
    weave = (np.sin(xx * np.pi / 1.5) * 0.5 + 0.5) * 0.5 + (np.sin(yy * np.pi / 1.5) * 0.5 + 0.5) * 0.5
    fold = np.sin(xx / 40.0 + noise(256, W, rng, 2.0) * 3) * 0.5 + 0.5
    faded = smooth(noise(256, W, rng, 2.0, sx=3.0), 0.4, 0.8)
    cl = SALT_TQ * (0.75 + 0.25 * fold[..., None]) * (0.9 + 0.1 * weave[..., None])
    alb[256:512] = mix(cl, cl * 0.6 + 0.35, faded * 0.35)
    hgt[256:512] = fold * 0.004
    rough[256:512] = 0.92
    c, hh, _ = wood_strip(256, W, rng, DRIFT * 0.85, boards=33)
    alb[512:768] = c
    hgt[512:768] = hh
    rough[512:768] = 0.88
    for y0, q in ((768, 128), (896, 128)):
        bid, edge, up, n = masonry(q, W, rng, 0.2, 0.26, 0.3, 0.5, 2)
        e = edge - (noise(q, W, rng, 1.8) - 0.5) * 3.0
        pal = np.stack(SALT)
        hue = rng.integers(0, len(SALT), n)
        st = pal[hue[bid]] * (0.9 + 0.15 * noise(q, W, rng, 1.2)[..., None]) * (0.92 if y0 == 896 else 1.0)
        alb[y0:y0 + q] = mix(MORTAR, st, smooth(e, 1.0, 3.0))
        hgt[y0:y0 + q] = smooth(e, 1.0, 5.0) * 0.01
        rough[y0:y0 + q] = 0.85
    dh = 576
    xs = np.arange(W)[None, :] * np.ones((dh, 1))
    rel = xs % (0.15 * PX)
    seam = smooth(np.minimum(rel, 0.15 * PX - rel), 0, 3)
    grain = noise(dh, W, rng, 1.5, sx=1.0, sy=18.0, lo=2.0)
    up_m = 2.25 - np.arange(dh)[:, None] / PX * np.ones((1, W))
    col = mix(DRIFT * 0.75, DRIFT * 1.05, grain) * (0.6 + 0.4 * seam)[..., None]
    hang = (up_m > 1.7).astype(np.float32)             # the cloth hung across the door's head
    col = mix(col, SALT_TQ * (0.8 + 0.2 * np.sin(xs / 30.0)[..., None]), hang)
    strap = 1.0 - smooth(np.abs(up_m - 0.4), 0.03, 0.04)
    col = mix(col, IRON * (0.8 + 0.3 * noise(dh, W, rng, 1.0)[..., None]), strap)
    col, _ = salt_crust(col, np.zeros((dh, W), np.float32), rng, 0.3)
    alb[1024:1600] = col
    hgt[1024:1600] = seam * 0.003 + strap * 0.004
    rough[1024:1600] = np.clip(0.88 - 0.3 * strap, 0, 1)
    metal[1024:1600] = strap * 0.7
    ih = 192
    rust = smooth(noise(ih, W, rng, 2.0), 0.4, 0.75)
    alb[1600:1792] = mix(IRON * (0.85 + 0.3 * noise(ih, W, rng, 0.7)[..., None]), hexc("#7A5236"), rust * 0.6)
    rough[1600:1792] = 0.6 + 0.3 * rust
    metal[1600:1792] = 0.8 * (1 - rust)
    c, hh, _ = wood_strip(256, W, rng, DRIFT, knots=False)
    alb[1792:] = c
    hgt[1792:] = hh
    rough[1792:] = 0.88
    save(out, "trim", alb, normal_from(hgt, 1.4), cavity(hgt, 5), rough, metal)


# ------------------------------------------------------------------ Lens Camp

LENS_V = hexc("#7A6AC2")    # Lens Camp's violet (art bible)
TENT = hexc("#A89E88")      # fog-damp canvas, greyer than Saltreach's sun-bleached
SALVAGE = [hexc("#5E6266"), hexc("#6E6A62"), hexc("#4E5256")]


def lens_wall(out):
    """Canvas walls on salvaged frames, 4 m wide (tiles along x) by 5 m tall, the ground at the bottom row:
    panels 1 m wide stitched at vertical seams, pulled taut at the frame rails (a band every 1.5 m) and sagging
    between, grey with fog damp, a tide of grime and glass grit up the foot, darker where it has been wet."""
    rng = np.random.default_rng(171)
    h, w = 5 * PX, 4 * PX
    x = np.ones((h, 1)) * np.arange(w)[None, :]
    y = np.arange(h)[:, None] * np.ones((1, w))
    yy = (h - 1 - y) / PX
    weave = (np.sin(x * np.pi / 1.5) * 0.5 + 0.5) * 0.5 + (np.sin(y * np.pi / 1.5) * 0.5 + 0.5) * 0.5
    seam = 1 - smooth(np.abs((x % PX) - PX * 0.5) - (PX * 0.5 - 4), 0, 2)
    rail = np.abs(((yy + 0.2) % 1.5) - 0.75) / 0.75     # 1 at the rails, 0 midway
    sag = (1 - rail) ** 2
    col = TENT * (0.9 + 0.08 * weave[..., None]) * (0.85 + 0.15 * (1 - sag)[..., None])
    col *= (1 - 0.25 * (1 - seam))[..., None]
    damp = smooth(noise(h, w, rng, 2.0, sy=2.0), 0.5, 0.8)
    col = mix(col, col * 0.7, damp * 0.5)
    grime = 1 - smooth(yy, 0.1, 0.6 + 0.3 * noise(h, w, rng, 1.8))
    col = mix(col, hexc("#4A4640"), grime * 0.7)
    grit = (noise(h, w, rng, 0.3) > 0.85).astype(np.float32) * grime
    col = mix(col, hexc("#C8D0D8"), grit * 0.6)
    hgt = -sag * 0.02 + weave * 0.0006 - (1 - seam) * 0.001
    save(out, "wall", col, normal_from(hgt, 1.0), cavity(hgt, 6), np.clip(0.9 - 0.4 * grit, 0, 1))


def lens_roof(out):
    """Canvas over salvaged frames, 4 m by 4 m tiling both ways, v down the slope: the same fog-grey canvas
    sagging between the frame's ribs every 0.8 m, mended with violet patches, streaked with run-off."""
    rng = np.random.default_rng(173)
    h = w = 4 * PX
    x = np.ones((h, 1)) * np.arange(w)[None, :]
    y = np.arange(h)[:, None] * np.ones((1, w))
    rib = 0.8 * PX
    d = np.abs((x % rib) - rib * 0.5) / (rib * 0.5)
    sag = 1 - d * d
    weave = (np.sin(x * np.pi / 1.5) * 0.5 + 0.5) * 0.5 + (np.sin(y * np.pi / 1.5) * 0.5 + 0.5) * 0.5
    col = TENT * 0.92 * (0.9 + 0.08 * weave[..., None]) * (0.8 + 0.2 * (1 - sag)[..., None])
    col *= (1 - 0.35 * smooth(d, 0.93, 1.0))[..., None]
    runs = smooth(noise(h, w, rng, 1.2, sx=0.06, sy=1.0, lo=2.0), 0.6, 0.85)
    col = mix(col, col * 0.65, runs * 0.5)
    patch = (noise(h, w, rng, 2.4) > 0.82).astype(np.float32)
    col = mix(col, LENS_V * 0.85 * (0.85 + 0.15 * weave[..., None]), patch * 0.85)
    hgt = -sag * 0.03 + weave * 0.0006 + patch * 0.001
    save(out, "roof", col, normal_from(hgt, 1.0), cavity(hgt, 6), np.full((h, w), 0.92, np.float32))


def lens_trim(out):
    """The trim sheet, laid out as Cinderwick's: salvaged frame members (grey metal, old paint flaking), violet
    door-flap cloth in place of shutters and plain salvaged boards, rubble of old concrete, a door of boards with
    a violet flap over it, iron, a canvas fascia."""
    rng = np.random.default_rng(177)
    W = 8 * PX
    alb = np.zeros((W, W, 3), np.float32)
    hgt = np.zeros((W, W), np.float32)
    rough = np.zeros((W, W), np.float32)
    metal = np.zeros((W, W), np.float32)
    for i in range(4):
        base = SALVAGE[i % 3] * (0.9 + 0.2 * noise(64, W, rng, 1.0)[..., None])
        paint = smooth(noise(64, W, rng, 1.6), 0.5, 0.65)
        rust = smooth(noise(64, W, rng, 2.0), 0.6, 0.8)
        alb[i * 64:(i + 1) * 64] = mix(mix(base, hexc("#6E5A88"), paint * 0.5), hexc("#6A4A36"), rust * 0.6)
        hgt[i * 64:(i + 1) * 64] = paint * 0.0015
        rough[i * 64:(i + 1) * 64] = 0.5 + 0.4 * rust
        metal[i * 64:(i + 1) * 64] = 0.7 * (1 - rust) * (1 - paint)
    xx = np.ones((256, 1)) * np.arange(W)[None, :]
    yy = np.arange(256)[:, None] * np.ones((1, W))
    weave = (np.sin(xx * np.pi / 1.5) * 0.5 + 0.5) * 0.5 + (np.sin(yy * np.pi / 1.5) * 0.5 + 0.5) * 0.5
    fold = np.sin(xx / 36.0 + noise(256, W, rng, 2.0) * 3) * 0.5 + 0.5
    alb[256:512] = LENS_V * 0.8 * (0.75 + 0.25 * fold[..., None]) * (0.9 + 0.1 * weave[..., None])
    hgt[256:512] = fold * 0.004
    rough[256:512] = 0.92
    c, hh, _ = wood_strip(256, W, rng, TIMBER[2] * 0.9, boards=33)
    alb[512:768] = c
    hgt[512:768] = hh
    rough[512:768] = 0.85
    for y0, q in ((768, 128), (896, 128)):
        bid, edge, up, n = masonry(q, W, rng, 0.2, 0.26, 0.3, 0.6, 3)
        e = edge - (noise(q, W, rng, 1.8) - 0.5) * 6.0
        st = hexc("#8A8780") * (0.8 + 0.3 * noise(q, W, rng, 1.2)[..., None]) * (0.9 if y0 == 896 else 1.0)
        alb[y0:y0 + q] = mix(hexc("#3A3834"), st, smooth(e, 1.0, 4.0))
        hgt[y0:y0 + q] = smooth(e, 1.0, 8.0) * 0.012
        rough[y0:y0 + q] = 0.9
    dh = 576
    xs = np.arange(W)[None, :] * np.ones((dh, 1))
    rel = xs % (0.15 * PX)
    seam = smooth(np.minimum(rel, 0.15 * PX - rel), 0, 3)
    grain = noise(dh, W, rng, 1.5, sx=1.0, sy=18.0, lo=2.0)
    up_m = 2.25 - np.arange(dh)[:, None] / PX * np.ones((1, W))
    col = mix(TIMBER[0], TIMBER[2], grain) * (0.6 + 0.4 * seam)[..., None]
    flap = (up_m > 1.55).astype(np.float32)
    col = mix(col, LENS_V * 0.8 * (0.8 + 0.2 * np.sin(xs / 28.0)[..., None]), flap)
    alb[1024:1600] = col
    hgt[1024:1600] = seam * 0.003
    rough[1024:1600] = 0.85
    ih = 192
    rust = smooth(noise(ih, W, rng, 2.0), 0.5, 0.8)
    alb[1600:1792] = mix(SALVAGE[0] * (0.85 + 0.3 * noise(ih, W, rng, 0.7)[..., None]), hexc("#6A4A36"), rust * 0.5)
    rough[1600:1792] = 0.5 + 0.4 * rust
    metal[1600:1792] = 0.8 * (1 - rust)
    alb[1792:] = TENT * 0.85 * (0.9 + 0.1 * noise(256, W, rng, 1.2)[..., None])
    rough[1792:] = 0.92
    save(out, "trim", alb, normal_from(hgt, 1.4), cavity(hgt, 5), rough, metal)


# ------------------------------------------------------------------ Hornring

HORN_RED = hexc("#B73A2E")  # Hornring's felt red (art bible), with saffron
FELT = hexc("#ADA48F")


def felt_cloth(h, w, rng, tone):
    """Felt: no weave, a soft mottle of pressed wool, pilled, with fibres."""
    mott = noise(h, w, rng, 1.6)
    fib = noise(h, w, rng, 0.5, sx=2.0)
    return tone * (0.85 + 0.18 * mott[..., None]) * (0.95 + 0.08 * fib[..., None]), mott * 0.004 + fib * 0.001


def horn_wall(out):
    """Felt over a lattice wall, 4 m round (tiles along u) by 4 m (v up from the ground): undyed felt, the
    lattice's crossing laths pressing faint diamonds through it, a band of red and saffron felt appliqué along
    the bottom and the top, mud splashed up the hem, the felt wind-worn and greyer high up."""
    rng = np.random.default_rng(181)
    h, w = 4 * PX, 4 * PX
    col, hgt = felt_cloth(h, w, rng, FELT)
    x = np.ones((h, 1)) * np.arange(w)[None, :]
    y = np.arange(h)[:, None] * np.ones((1, w))
    yy = (h - 1 - y) / PX
    lat = np.minimum(np.abs(((x + y) % (0.35 * PX)) - 0.175 * PX), np.abs(((x - y) % (0.35 * PX)) - 0.175 * PX))
    ridge = 1 - smooth(lat, 2.0, 7.0)
    col *= (0.94 + 0.08 * ridge)[..., None]
    hgt = hgt + ridge * 0.003
    for lo, hi in ((0.15, 0.45), (1.9, 2.2)):
        band = (yy > lo) & (yy < hi)
        mid = (lo + hi) * 0.5
        steps = np.abs(((x / PX) % 0.3) - 0.15) * 2.0 + np.abs(yy - mid) / (hi - lo) * 2.0
        pat = np.where((steps < 0.6)[..., None], SAFFRON, HORN_RED)
        c2, _ = felt_cloth(h, w, rng, 1.0)
        col = np.where(band[..., None], pat * c2 * 0.9, col)
        hgt = hgt + band * 0.002
    mud = 1 - smooth(yy, 0.0, 0.25 + 0.25 * noise(h, w, rng, 1.6))
    col = mix(col, hexc("#5A4A3A"), mud * 0.7)
    col = mix(col, col * 0.8 + hexc("#8A8478") * 0.2, smooth(yy, 1.0, 3.0) * 0.5)
    save(out, "wall", col, normal_from(hgt, 1.2), cavity(hgt, 6), np.full((h, w), 0.95, np.float32))


def horn_roof(out):
    """The felt of the dome, 4 m by 4 m tiling both ways, v up the slope to the crown: undyed felt grown grey
    with smoke toward the crown, wind-worn thin in streaks, sewn seams across, a red patch here and there."""
    rng = np.random.default_rng(183)
    h = w = 4 * PX
    col, hgt = felt_cloth(h, w, rng, FELT * 0.92)
    y = np.arange(h)[:, None] * np.ones((1, w))
    seam = 1 - smooth(np.abs((y % (1.0 * PX)) - 0.5 * PX) - (0.5 * PX - 4), 0, 2)
    col *= (0.8 + 0.2 * seam)[..., None]
    wind = smooth(noise(h, w, rng, 1.4, sx=0.1, sy=1.0, lo=2.0), 0.6, 0.85)
    col = mix(col, col * 0.75, wind * 0.4)
    smoke = smooth(noise(h, w, rng, 2.2), 0.5, 0.8)
    col = mix(col, hexc("#4A4540"), smoke * 0.3)
    patch = (noise(h, w, rng, 2.4) > 0.84).astype(np.float32)
    col = mix(col, HORN_RED * 0.85, patch * 0.8)
    hgt = hgt - (1 - seam) * 0.002
    save(out, "roof", col, normal_from(hgt, 1.0), cavity(hgt, 6), np.full((h, w), 0.95, np.float32))


def horn_trim(out):
    """The trim sheet, laid out as Cinderwick's: poles painted red with saffron rings, a door panel painted in
    red and saffron, plain boards (the roof poles from beneath), stone, the door (its boards painted with a saffron
    knot pattern on red), iron, and at the bottom (from row 1904) a woven band of red and saffron."""
    rng = np.random.default_rng(187)
    W = 8 * PX
    alb = np.zeros((W, W, 3), np.float32)
    hgt = np.zeros((W, W), np.float32)
    rough = np.zeros((W, W), np.float32)
    metal = np.zeros((W, W), np.float32)
    xs64 = np.ones((64, 1)) * np.arange(W)[None, :]
    for i in range(4):
        c, hh, _ = wood_strip(64, W, rng, TIMBER[i % 3])
        ring = ((xs64 % (0.6 * PX)) < 0.06 * PX)
        wear = smooth(noise(64, W, rng, 1.6), 0.6, 0.8)
        paint = np.where(ring[..., None], SAFFRON, HORN_RED) * (0.85 + 0.2 * noise(64, W, rng, 1.6)[..., None])
        alb[i * 64:(i + 1) * 64] = mix(paint, c, wear * 0.7) if i < 2 else mix(c, paint, 0.3)
        hgt[i * 64:(i + 1) * 64] = hh
        rough[i * 64:(i + 1) * 64] = 0.7
    x = np.ones((256, 1)) * np.arange(W)[None, :]
    yy = np.arange(256)[:, None] * np.ones((1, W))
    knot = (np.abs(((x % 64) - 32)) + np.abs((yy % 64) - 32)) < 20
    c, hh, _ = wood_strip(256, W, rng, TIMBER[1], boards=41)
    wear = smooth(noise(256, W, rng, 1.7), 0.65, 0.85)
    alb[256:512] = mix(np.where(knot[..., None], SAFFRON, HORN_RED) * 0.85, c, wear * 0.6)
    hgt[256:512] = hh
    rough[256:512] = 0.7
    c, hh, _ = wood_strip(256, W, rng, TIMBER[2], boards=33)
    alb[512:768] = c
    hgt[512:768] = hh
    rough[512:768] = 0.8
    for y0, q in ((768, 128), (896, 128)):
        bid, edge, up, n = masonry(q, W, rng, 0.2, 0.26, 0.25, 0.5, 3)
        e = edge - (noise(q, W, rng, 1.8) - 0.5) * 6.0
        pal = np.stack(GREYSTONE)
        hue = rng.integers(0, len(GREYSTONE), n)
        st = pal[hue[bid]] * (0.85 + 0.3 * noise(q, W, rng, 1.2)[..., None])
        alb[y0:y0 + q] = mix(hexc("#2A2622"), st, smooth(e, 1.0, 4.0))
        hgt[y0:y0 + q] = smooth(e, 1.0, 8.0) * 0.015
        rough[y0:y0 + q] = 0.88
    dh = 576
    xs = np.arange(W)[None, :] * np.ones((dh, 1))
    ys = np.arange(dh)[:, None] * np.ones((1, W))
    rel = xs % (0.15 * PX)
    seam = smooth(np.minimum(rel, 0.15 * PX - rel), 0, 3)
    knot = (np.abs(((xs % 96) - 48)) + np.abs((ys % 96) - 48)) < 30
    ring = (np.abs(((xs % 96) - 48)) + np.abs((ys % 96) - 48)) < 22
    pat = np.where((knot & ~ring)[..., None], SAFFRON, HORN_RED)
    c = mix(TIMBER[0], TIMBER[2], noise(dh, W, rng, 1.5, sx=1.0, sy=18.0, lo=2.0))
    wear = smooth(noise(dh, W, rng, 1.6), 0.65, 0.85)
    alb[1024:1600] = mix(pat * 0.85, c, wear * 0.6) * (0.65 + 0.35 * seam)[..., None]
    hgt[1024:1600] = seam * 0.003
    rough[1024:1600] = 0.7
    ih = 192
    rust = smooth(noise(ih, W, rng, 2.0), 0.5, 0.8)
    alb[1600:1792] = mix(IRON * (0.85 + 0.3 * noise(ih, W, rng, 0.7)[..., None]), hexc("#5A4436"), rust * 0.4)
    rough[1600:1792] = 0.6 + 0.3 * rust
    metal[1600:1792] = 0.8 * (1 - rust)
    c, hh, _ = wood_strip(112, W, rng, TIMBER[0], knots=False)
    alb[1792:1904] = c
    hgt[1792:1904] = hh
    rough[1792:1904] = 0.8
    ch = W - 1904
    xb = np.ones((ch, 1)) * np.arange(W)[None, :]
    yb = np.arange(ch)[:, None] * np.ones((1, W))
    chev = ((np.abs((xb % 48) - 24) + yb * 0.5) // 12 % 2).astype(bool)
    weave = (np.sin(xb * np.pi / 1.5) * 0.5 + 0.5) * 0.5 + (np.sin(yb * np.pi / 1.5) * 0.5 + 0.5) * 0.5
    alb[1904:] = np.where(chev[..., None], SAFFRON, HORN_RED) * 0.85 * (0.88 + 0.12 * weave[..., None])
    hgt[1904:] = weave * 0.0006
    rough[1904:] = 0.95
    save(out, "trim", alb, normal_from(hgt, 1.4), cavity(hgt, 5), rough, metal)


# ------------------------------------------------------------------ the Hanging Town

CANYON = [hexc("#9A4A2E"), hexc("#A85A36"), hexc("#8A4028"), hexc("#B4683E"), hexc("#7E3A26")]
HANG_TQ = hexc("#3BB5A8")   # the Hanging Town's turquoise (art bible), with white
RENDER = hexc("#DCD6CA")


def strata(h, w, rng, tile=False):
    """Red canyon sandstone: beds of every thickness, each its own red, cross-bedded in fine slanting lines,
    wind-hollowed, sand in every groove."""
    y = np.arange(h)[:, None] * np.ones((1, w))
    x = np.ones((h, 1)) * np.arange(w)[None, :]
    warp = (noise(h, w, rng, 2.4) - 0.5) * 30.0
    yy = y + warp
    beds = []
    t = 0.0
    while t < h + 60:
        beds.append(t)
        t += rng.uniform(0.08, 0.5) * PX
    beds = np.array(beds)
    if tile:
        beds = beds * (h / beds[-2])
    bi = np.clip(np.searchsorted(beds, yy % h if tile else yy) - 1, 0, len(beds) - 1)
    pal = np.stack(CANYON)
    hue = rng.integers(0, len(CANYON), len(beds))
    shade = rng.uniform(-0.1, 0.1, len(beds)).astype(np.float32)
    col = pal[hue[bi]] * (1 + shade[bi])[..., None]
    rel = ((yy % h if tile else yy) - beds[bi])
    edge = smooth(np.minimum(rel, np.abs(beds[np.clip(bi + 1, 0, len(beds) - 1)] - (yy % h if tile else yy))), 0, 6)
    cross = np.sin((x * 0.4 + yy) / 6.0) * 0.5 + 0.5
    col *= (0.88 + 0.08 * cross + 0.08 * noise(h, w, rng, 1.2))[..., None]
    col *= (0.75 + 0.25 * edge)[..., None]
    hollow = smooth(noise(h, w, rng, 2.0), 0.6, 0.8)
    col = mix(col, col * 0.7, hollow * 0.5)
    col = mix(col, SAND * 0.9, (1 - edge) * 0.4)
    hgt = edge * 0.01 - hollow * 0.02 + cross * 0.001
    return col, hgt


def hang_wall(out):
    """Red canyon rock, 4 m wide (tiles along x) by 5 m tall, the ground at the bottom row: the walls of a room
    cut into the cliff, its sandstone beds level across it, sand drifted at the foot."""
    rng = np.random.default_rng(191)
    h, w = 5 * PX, 4 * PX
    col, hgt = strata(h, w, rng)
    yy = (h - 1 - np.arange(h))[:, None] / PX + np.zeros((1, w), np.float32)
    col = mix(col, SAND, (1 - smooth(yy, 0.05, 0.3 + 0.2 * noise(h, w, rng, 1.8))) * 0.7)
    save(out, "wall", col, normal_from(hgt, 1.2), cavity(hgt, 6), np.full((h, w), 0.92, np.float32))


def hang_roof(out):
    """The rock overhead, 4 m by 4 m tiling both ways: the same sandstone, for the mass of cliff the rooms are
    cut beneath."""
    rng = np.random.default_rng(193)
    h = w = 4 * PX
    col, hgt = strata(h, w, rng, tile=True)
    save(out, "roof", col, normal_from(hgt, 1.2), cavity(hgt, 6), np.full((h, w), 0.92, np.float32))


def hang_front(out):
    """The rendered front of a rock room, 4 m wide by 5 m tall, the ground at the bottom row: white lime render
    on the rock, sun-bleached, sand ground into it low down, a turquoise painted dado to 0.9 m, cracks where the
    rock has moved, red rock showing where the render has fallen."""
    rng = np.random.default_rng(197)
    h, w = 5 * PX, 4 * PX
    yy = (h - 1 - np.arange(h))[:, None] / PX + np.zeros((1, w), np.float32)
    col = RENDER * (0.92 + 0.08 * brush(h, w, rng)[..., None]) * (0.95 + 0.06 * noise(h, w, rng, 2.0)[..., None])
    dado = (yy < 0.9 + 0.02 * np.sin(np.arange(w)[None, :] / 40.0))
    col = np.where(dado[..., None], HANG_TQ * 0.7 * (0.9 + 0.12 * brush(h, w, rng)[..., None]), col)
    rock, rh = strata(h, w, rng)
    fallen = smooth(noise(h, w, rng, 2.0), 0.72, 0.8)
    col = mix(col, rock, fallen)
    cell = noise(h, w, rng, 1.0)
    crack = 1 - smooth(np.abs(np.sin(cell * 18.0)), 0.0, 0.03)
    col = mix(col, col * 0.6, crack * smooth(noise(h, w, rng, 2.0), 0.55, 0.7))
    col = mix(col, SAND, (1 - smooth(yy, 0.05, 0.4)) * 0.5)
    hgt = fallen * -0.01 + rh * fallen + noise(h, w, rng, 1.2) * 0.002
    save(out, "front", col, normal_from(hgt, 1.0), cavity(hgt, 5), np.full((h, w), 0.9, np.float32))


def hang_trim(out):
    """The trim sheet, laid out as Cinderwick's: sun-greyed beams, turquoise shutters and plain boards, white
    render blocks (the quoins and sills, rendered), a turquoise door with white diamonds, iron, a white fascia."""
    rng = np.random.default_rng(199)
    W = 8 * PX
    alb = np.zeros((W, W, 3), np.float32)
    hgt = np.zeros((W, W), np.float32)
    rough = np.zeros((W, W), np.float32)
    metal = np.zeros((W, W), np.float32)
    for i in range(4):
        c, hh, _ = wood_strip(64, W, rng, hexc("#8C7E6A") * (0.8 + 0.07 * i))
        alb[i * 64:(i + 1) * 64] = c
        hgt[i * 64:(i + 1) * 64] = hh
        rough[i * 64:(i + 1) * 64] = 0.85
    c, hh, seam = wood_strip(256, W, rng, TIMBER[2], boards=41)
    wear = smooth(noise(256, W, rng, 1.7) + (1 - seam) * 0.3, 0.62, 0.86)
    alb[256:512] = mix(HANG_TQ * 0.8 * (0.85 + 0.25 * noise(256, W, rng, 2.0)[..., None]), c, wear)
    hgt[256:512] = hh
    rough[256:512] = 0.7
    c, hh, _ = wood_strip(256, W, rng, hexc("#8C7E6A") * 0.8, boards=33)
    alb[512:768] = c
    hgt[512:768] = hh
    rough[512:768] = 0.85
    for y0 in (768, 896):
        alb[y0:y0 + 128] = RENDER * (0.88 + 0.1 * noise(128, W, rng, 1.6)[..., None]) * (0.94 if y0 == 896 else 1.0)
        hgt[y0:y0 + 128] = noise(128, W, rng, 1.2) * 0.002
        rough[y0:y0 + 128] = 0.9
    dh = 576
    xs = np.arange(W)[None, :] * np.ones((dh, 1))
    ys = np.arange(dh)[:, None] * np.ones((1, W))
    rel = xs % (0.15 * PX)
    seam = smooth(np.minimum(rel, 0.15 * PX - rel), 0, 3)
    dia = (np.abs((xs % 192) - 96) + np.abs((ys % 192) - 96)) < 40
    wear = smooth(noise(dh, W, rng, 1.6), 0.65, 0.88)
    wood = mix(TIMBER[0], TIMBER[2], noise(dh, W, rng, 1.5, sx=1.0, sy=18.0, lo=2.0))
    paint = np.where(dia[..., None], RENDER, HANG_TQ * 0.8)
    alb[1024:1600] = mix(paint, wood, wear * 0.7) * (0.65 + 0.35 * seam)[..., None]
    hgt[1024:1600] = seam * 0.003
    rough[1024:1600] = 0.7
    ih = 192
    rust = smooth(noise(ih, W, rng, 2.0), 0.5, 0.8)
    alb[1600:1792] = mix(IRON * (0.85 + 0.3 * noise(ih, W, rng, 0.7)[..., None]), hexc("#6A4A36"), rust * 0.5)
    rough[1600:1792] = 0.6 + 0.3 * rust
    metal[1600:1792] = 0.8 * (1 - rust)
    alb[1792:] = RENDER * 0.95 * (0.9 + 0.1 * noise(256, W, rng, 1.6)[..., None])
    rough[1792:] = 0.9
    save(out, "trim", alb, normal_from(hgt, 1.4), cavity(hgt, 5), rough, metal)


# ------------------------------------------------------------------ Stillwater

HULL = [hexc("#4A4038"), hexc("#3E352E"), hexc("#554A40")]     # old tarred hull planks
RIVERWOOD = hexc("#7A6A56")
WEED = hexc("#4E5A34")
PROW = [hexc("#A63A2A"), hexc("#D0A040"), hexc("#2E6A78"), hexc("#E0D8C4")]   # the prows' paints
AMBER = hexc("#E8A848")


def still_wall(out):
    """The planked sides of a riverboat home, 4 m wide (tiles along x) by 5 m tall, the ground at the bottom
    row: clinker planks lapped level, weathered grey-brown, the old waterline across at 0.7 m with weed and
    a dark wet stain below it, rope wear in pale scuffs."""
    rng = np.random.default_rng(201)
    h, w = 5 * PX, 4 * PX
    c, hh, seam = wood_strip(h, w, rng, RIVERWOOD, boards=46)
    yy_px = np.arange(h)[:, None] * np.ones((1, w))
    lap = smooth(yy_px % 46, 0, 8)
    col = c * (0.7 + 0.3 * lap)[..., None]
    yy = (h - 1 - yy_px) / PX
    wob = (noise(1, w, rng, 1.6)[0][None, :] - 0.5) * 0.08
    below = 1 - smooth(yy, 0.6 + wob, 0.72 + wob)
    col = mix(col, col * 0.55 + HULL[1] * 0.3, below * 0.8)
    line = 1 - smooth(np.abs(yy - 0.7 - wob), 0.0, 0.06)
    col = mix(col, WEED * (0.8 + 0.3 * noise(h, w, rng, 1.0)[..., None]), np.clip(line + below * smooth(noise(h, w, rng, 1.4), 0.55, 0.7), 0, 1) * 0.7)
    scuff = smooth(noise(h, w, rng, 1.0, sx=6.0), 0.75, 0.85) * smooth(yy, 0.8, 1.2) * (1 - smooth(yy, 1.6, 2.0))
    col = mix(col, col * 1.4 + 0.05, scuff * 0.5)
    hgt = hh + lap * 0.005
    save(out, "wall", col, normal_from(hgt, 1.4), cavity(hgt, 5), np.clip(0.85 - 0.3 * below, 0, 1))


def still_roof(out):
    """An upturned hull, 4 m by 4 m tiling both ways, v across the planks (down the curve): clinker planks of
    0.18 m running the boat's length, tarred black-brown and sun-cracked, a pale line of old paint at each lap,
    weed dried green-grey in patches, nail rows."""
    rng = np.random.default_rng(203)
    h = w = 4 * PX
    c, hh, seam = wood_strip(h, w, rng, HULL[2] * 1.3, boards=46)
    y = np.arange(h)[:, None] * np.ones((1, w))
    x = np.ones((h, 1)) * np.arange(w)[None, :]
    lap = smooth(y % 46, 0, 8)
    col = mix(c * 0.6, HULL[0], 0.45) * (0.65 + 0.35 * lap)[..., None]
    col = mix(col, PROW[3] * 0.6, (1 - smooth(y % 46, 0, 2.5)) * 0.4)
    nails = ((((x % (0.5 * PX)) - 10) ** 2 + ((y % 46) - 40) ** 2) < 4).astype(np.float32)
    col = mix(col, hexc("#6A5A4A"), nails)
    col = mix(col, hexc("#6E7458"), smooth(noise(h, w, rng, 2.0), 0.68, 0.82) * 0.5)
    hgt = hh + lap * 0.006
    save(out, "roof", col, normal_from(hgt, 1.4), cavity(hgt, 4), np.clip(0.6 + 0.2 * noise(h, w, rng, 1.2), 0, 1))


def still_trim(out):
    """The trim sheet, laid out as Cinderwick's: weathered oak beams, the prows' paint (bands of red, yellow,
    blue-green and white with an eye) for the shutters and prow posts, plain boards, river stones, a plank door
    painted in a band of the prows' colours, amber lamp glass in place of iron, a tarred fascia."""
    rng = np.random.default_rng(207)
    W = 8 * PX
    alb = np.zeros((W, W, 3), np.float32)
    hgt = np.zeros((W, W), np.float32)
    rough = np.zeros((W, W), np.float32)
    metal = np.zeros((W, W), np.float32)
    for i in range(4):
        c, hh, _ = wood_strip(64, W, rng, RIVERWOOD * (0.8 + 0.07 * i))
        alb[i * 64:(i + 1) * 64] = c
        hgt[i * 64:(i + 1) * 64] = hh
        rough[i * 64:(i + 1) * 64] = 0.8
    x = np.ones((256, 1)) * np.arange(W)[None, :]
    yy = np.arange(256)[:, None] * np.ones((1, W))
    band = (yy // 52).astype(int) % 4
    pal = np.stack(PROW)
    paint = pal[band] * (0.85 + 0.2 * noise(256, W, rng, 1.6)[..., None])
    eye = ((((x % 256) - 128) / 1.8) ** 2 + (yy - 128) ** 2) < 34 ** 2
    pupil = ((((x % 256) - 128)) ** 2 + (yy - 128) ** 2) < 14 ** 2
    paint = np.where(eye[..., None], PROW[3], paint)
    paint = np.where(pupil[..., None], hexc("#1A1A1A"), paint)
    c, hh, _ = wood_strip(256, W, rng, RIVERWOOD, boards=41)
    wear = smooth(noise(256, W, rng, 1.7), 0.65, 0.88)
    alb[256:512] = mix(paint, c, wear * 0.7)
    hgt[256:512] = hh
    rough[256:512] = 0.65
    c, hh, _ = wood_strip(256, W, rng, RIVERWOOD * 0.85, boards=33)
    alb[512:768] = c
    hgt[512:768] = hh
    rough[512:768] = 0.8
    for y0, q in ((768, 128), (896, 128)):
        bid, edge, up, n = masonry(q, W, rng, 0.14, 0.22, 0.2, 0.35, 3)
        e = edge - (noise(q, W, rng, 1.8) - 0.5) * 10.0
        st = hexc("#7A7468") * (0.8 + 0.35 * noise(q, W, rng, 1.0)[..., None]) * (0.9 if y0 == 896 else 1.0)
        alb[y0:y0 + q] = mix(hexc("#3A3630"), st, smooth(e, 1.0, 5.0))
        hgt[y0:y0 + q] = smooth(e, 1.0, 12.0) * 0.02
        rough[y0:y0 + q] = 0.8
    dh = 576
    xs = np.arange(W)[None, :] * np.ones((dh, 1))
    up_m = 2.25 - np.arange(dh)[:, None] / PX * np.ones((1, W))
    rel = xs % (0.15 * PX)
    seam = smooth(np.minimum(rel, 0.15 * PX - rel), 0, 3)
    wood = mix(RIVERWOOD * 0.8, RIVERWOOD * 1.05, noise(dh, W, rng, 1.5, sx=1.0, sy=18.0, lo=2.0))
    bi = np.clip(((up_m - 1.3) / 0.12).astype(int), 0, 3)
    bandm = (up_m > 1.3) & (up_m < 1.78)
    col = np.where(bandm[..., None], pal[bi] * 0.9, wood)
    wear = smooth(noise(dh, W, rng, 1.6), 0.7, 0.9)
    col = mix(col, wood, wear * 0.6) * (0.65 + 0.35 * seam)[..., None]
    alb[1024:1600] = col
    hgt[1024:1600] = seam * 0.003
    rough[1024:1600] = 0.75
    ih = 192
    xg = np.arange(W)[None, :] * np.ones((ih, 1))
    yg = np.arange(ih)[:, None] * np.ones((1, W))
    lead = ((xg % 64) < 3) | ((yg % 64) < 3)
    alb[1600:1792] = np.where(lead[..., None], IRON * 0.6, AMBER * (0.8 + 0.4 * noise(ih, W, rng, 1.4)[..., None]))
    rough[1600:1792] = np.where(lead, 0.6, 0.1)
    metal[1600:1792] = np.where(lead, 0.6, 0.0)
    c, hh, _ = wood_strip(256, W, rng, HULL[2] * 1.3, knots=False)
    alb[1792:] = mix(c * 0.6, HULL[0], 0.45)
    hgt[1792:] = hh
    rough[1792:] = 0.6
    save(out, "trim", alb, normal_from(hgt, 1.4), cavity(hgt, 5), rough, metal)


# ------------------------------------------------------------------ rugs

# The bible's bright cloth: madder, indigo, ochre, a sea green, undyed cream, soot black
RUG_PAL = [hexc("#9E3426"), hexc("#2E3F6E"), hexc("#C08A2E"), hexc("#3F6A55"), hexc("#D9CCB0"), hexc("#2A2420"), hexc("#7A3E5C")]


def rug(out, i):
    """A woven rug, 1 m by 1.5 m of picture (512 by 768): bands and stepped diamonds of the bible's dyes, the
    weave showing in a fine cross-hatch, worn pale in the middle where feet go, a cream fringe at each end."""
    rng = np.random.default_rng(300 + i)
    h, w = 768, 512
    y = np.arange(h)[:, None] * np.ones((1, w))
    x = np.ones((h, 1)) * np.arange(w)[None, :]
    cols = [RUG_PAL[j] for j in rng.permutation(len(RUG_PAL))[:4]]
    ground, a, b, c = cols
    img = np.ones((h, w, 3), np.float32) * ground
    m = 34   # the border
    inner = (x > m) & (x < w - m) & (y > m + 30) & (y < h - m - 30)
    border = ~inner & (y > 30) & (y < h - 30)
    img[border] = a
    # a thin line inside the border
    line = (np.abs(x - m) < 4) | (np.abs(x - (w - m)) < 4) | (np.abs(y - (m + 30)) < 4) | (np.abs(y - (h - m - 30)) < 4)
    img[line & (y > 30) & (y < h - 30)] = c
    # the field: stepped diamonds in a row down the middle, or bands across, by the rug
    cx, cy = w / 2, h / 2
    if i % 2 == 0:
        for k, yc in enumerate(np.linspace(m + 30 + 110, h - m - 30 - 110, 3)):
            d = np.abs(x - cx) / 1.0 + np.abs(y - yc) * 1.3
            step = (np.floor(d / 16) * 16)
            img[(d < 120) & inner] = b
            img[(d < 84) & inner] = c if k % 2 == 0 else a
            img[(d < 44) & inner] = ground
            img[(np.abs(step - 104) < 1) & inner] = ground
    else:
        band = ((y - (m + 30)) // 46).astype(int)
        for k in range(20):
            sel = inner & (band == k)
            img[sel] = [b, ground, c, ground][k % 4]
        # a row of small diamonds on the ground bands
        d = np.abs((x % 64) - 32) + np.abs(((y - m - 30) % 92) - 69)
        img[inner & (d < 14) & (band % 4 == 1)] = a
    # the fringe: undyed threads at both ends
    fr = (y < 30) | (y > h - 30)
    threads = ((x // 6) % 2 == 0).astype(np.float32)
    img[fr] = (RUG_PAL[4] * (0.75 + 0.25 * threads[..., None]))[fr]
    img[fr & (x < m * 0.5)] = 0
    img[fr & (x > w - m * 0.5)] = 0
    # the weave, the wear and the dirt
    weave = (np.sin(x * np.pi / 2.0) * np.sin(y * np.pi / 2.0)) * 0.5 + 0.5
    img *= (0.9 + 0.1 * weave)[..., None]
    wear = smooth(1.0 - np.sqrt(((x - cx) / (w * 0.5)) ** 2 + ((y - cy) / (h * 0.5)) ** 2), 0.2, 0.9)
    wn = noise(h, w, rng, 1.8)
    img = mix(img, img * 0.75 + 0.25 * RUG_PAL[4], np.clip(wear * wn * 0.8, 0, 1))
    img *= (0.88 + 0.2 * noise(h, w, rng, 2.2))[..., None]
    alpha = np.ones((h, w), np.float32)
    alpha[fr & ((x < m * 0.5) | (x > w - m * 0.5))] = 0.0
    alpha[fr] *= threads[fr] * 0.9 + 0.1
    os.makedirs(out, exist_ok=True)
    u8 = lambda v: (np.clip(v, 0, 1) * 255 + 0.5).astype(np.uint8)
    Image.fromarray(np.dstack([u8(img), u8(alpha)]), "RGBA").save(os.path.join(out, "rug_%d.png" % i))


def rugs(out):
    for i in range(6):
        rug(out, i)


# ------------------------------------------------------------------ shop fronts (every kit town's shops)

def shop_cloth(out):
    """Awning canvas, 4 m by 4 m, tiling both ways: undyed and near white, so the shop's own dye (the vertex
    colour) tints it, in broad stripes of full and half dye across u; the weave, sun-bleached folds and old rain
    stains, a darker hem along v's ends."""
    rng = np.random.default_rng(71)
    h = w = 4 * PX
    x = np.ones((h, 1)) * np.arange(w)[None, :]
    y = np.arange(h)[:, None] * np.ones((1, w))
    stripe = ((x // (0.25 * PX)) % 2).astype(np.float32)
    edge = np.abs(((x + 0.125 * PX) % (0.25 * PX)) - 0.125 * PX)   # distance to a stripe's seam
    base = 0.95 - 0.22 * stripe
    weave = (np.sin(x * np.pi / 1.5) * 0.5 + 0.5) * 0.5 + (np.sin(y * np.pi / 1.5) * 0.5 + 0.5) * 0.5
    fade = noise(h, w, rng, 2.4, sx=4.0)        # bleached along the folds
    stain = smooth(noise(h, w, rng, 2.0, sy=3.0), 0.62, 0.8)   # rain runs, down v
    val = base * (0.9 + 0.1 * weave) * (0.92 + 0.12 * fade) * (1.0 - 0.22 * stain)
    val *= np.where(edge < 3, 0.8, 1.0)          # the stitched seams
    tint = np.stack([val, val * 0.97, val * 0.9], -1)   # canvas is a little warm even undyed
    hgt = weave * 0.0006 + fade * 0.004 + np.where(edge < 3, -0.0012, 0.0)
    rough = 0.85 + 0.1 * noise(h, w, rng, 2.0)
    save(out, "cloth", tint, normal_from(hgt, 1.0), cavity(hgt, 6), rough)


GOODS = ["salt", "turnips", "onions", "beans", "potatoes", "peppers", "cabbages", "bolts"]


def shop_goods(out):
    """What fills the shops' crates and baskets, seen from above: 8 tiles of 1 m (256 px) in a row of four by
    two, each a heap that fills its tile (see GOODS): lumps of salt, turnips, onions, beans, potatoes, dried
    peppers, cabbages and a heap of iron bolts and nails, each piece rounded and shaded by its own height."""
    rng = np.random.default_rng(72)
    T = PX
    alb = np.zeros((2 * T, 4 * T, 3), np.float32)
    hgt = np.zeros((2 * T, 4 * T), np.float32)
    rough = np.ones((2 * T, 4 * T), np.float32) * 0.7
    metal = np.zeros((2 * T, 4 * T), np.float32)
    kinds = {   # radius px (lo, hi), colours, squash (y/x), roughness, metal, count
        "salt": ((14, 30), [hexc("#D8D2C4"), hexc("#C9C1B0"), hexc("#E2DDD2")], 0.8, 0.8, 0, 160),
        "turnips": ((22, 30), [hexc("#E6DCCB"), hexc("#D9C9B8")], 1.0, 0.55, 0, 90),
        "onions": ((18, 26), [hexc("#B8822F"), hexc("#A56F27"), hexc("#C79445")], 1.0, 0.45, 0, 120),
        "beans": ((5, 8), [hexc("#8A5A3A"), hexc("#6E4630"), hexc("#A7724A"), hexc("#D8CBB0")], 0.6, 0.5, 0, 1800),
        "potatoes": ((16, 26), [hexc("#9C7E57"), hexc("#8B6E4A"), hexc("#A88B63")], 0.75, 0.8, 0, 120),
        "peppers": ((7, 11), [hexc("#8E2A1C"), hexc("#7A2216"), hexc("#A53A22")], 0.35, 0.4, 0, 1100),
        "cabbages": ((32, 44), [hexc("#6F8A4A"), hexc("#7F9A55"), hexc("#5E7A3E")], 1.0, 0.6, 0, 45),
        "bolts": ((5, 10), [hexc("#4A4642"), hexc("#5A544C"), hexc("#6B4A36")], 0.4, 0.45, 1, 1800),
    }
    yy, xx = np.mgrid[0:T, 0:T].astype(np.float32)
    for i, name in enumerate(GOODS):
        (rlo, rhi), cols, sq, ro, me, n = kinds[name]
        oy, ox = (i // 4) * T, (i % 4) * T
        ta = np.ones((T, T, 3), np.float32) * (cols[0] * 0.3)   # the gaps between, in shadow
        th = np.zeros((T, T), np.float32)
        for _ in range(n):
            r = rng.uniform(rlo, rhi)
            cx, cy = rng.uniform(0, T), rng.uniform(0, T)
            ang = rng.uniform(0, np.pi)
            lift = rng.uniform(0, 0.4) * r / PX
            x0, x1 = int(max(cx - r - 2, 0)), int(min(cx + r + 2, T))
            y0, y1 = int(max(cy - r - 2, 0)), int(min(cy + r + 2, T))
            if x1 <= x0 or y1 <= y0:
                continue
            dx = xx[y0:y1, x0:x1] - cx
            dy = yy[y0:y1, x0:x1] - cy
            u = dx * np.cos(ang) + dy * np.sin(ang)
            v = (-dx * np.sin(ang) + dy * np.cos(ang)) / sq
            d2 = (u * u + v * v) / (r * r)
            if name == "salt":
                d2 = np.maximum(np.abs(u), np.abs(v)) ** 2 / (r * r) * 0.7 + d2 * 0.3   # blocky lumps
            inside = d2 < 1.0
            z = np.sqrt(np.clip(1.0 - d2, 0, 1)) * r / PX * 0.8 + lift
            top = inside & (z > th[y0:y1, x0:x1])
            c = cols[rng.integers(len(cols))] * rng.uniform(0.88, 1.08)
            shade = 0.55 + 0.45 * np.sqrt(np.clip(1.0 - d2, 0, 1))
            col = c[None, None, :] * shade[..., None]
            if name == "cabbages":
                vein = np.abs(np.sin(np.arctan2(v, u) * 7 + np.sqrt(d2) * 4)) < 0.12
                col = np.where(vein[..., None], col * 1.25, col)
            if name == "turnips":   # purple shoulders
                col = mix(col, hexc("#7A3E68") * shade[..., None], np.clip((np.sqrt(d2) - 0.55) * 2.5, 0, 1) * (v < 0))
            if name == "onions":    # papery lines
                col = col * (0.95 + 0.05 * np.sin(u / r * 9.0))[..., None]
            blk = ta[y0:y1, x0:x1]
            blk[top] = col[top]
            th[y0:y1, x0:x1] = np.where(top, z, th[y0:y1, x0:x1])
        ta *= (0.9 + 0.15 * noise(T, T, rng, 2.0))[..., None]
        alb[oy:oy + T, ox:ox + T] = ta
        hgt[oy:oy + T, ox:ox + T] = th
        rough[oy:oy + T, ox:ox + T] = ro
        metal[oy:oy + T, ox:ox + T] = me * (th > 0.001)
    save(out, "goods", alb, normal_from(hgt, 1.0), cavity(hgt, 5), rough, metal)


# ------------------------------------------------------------------ signs

def _sign_board(seed):
    """A hanging sign's board, 1.3 m by 0.9 m: dark planks with a painted gold edge and a dark band at the foot for
    the name. Returns what the pictures paint over: (colour, bare wood, height, edge distance, xx, yy, rng)."""
    rng = np.random.default_rng(seed)
    h, w = 576, 832
    c, hh, _ = wood_strip(h, w, rng, hexc("#4A3A2C"), boards=144)
    col = c * 0.85
    yy = np.arange(h)[:, None] * np.ones((1, w))
    xx = np.ones((h, 1)) * np.arange(w)[None, :]
    edge = np.minimum(np.minimum(xx, w - 1 - xx), np.minimum(yy, h - 1 - yy))
    gold = hexc("#C9A048")
    wob = noise(h, w, rng, 1.8) * 6
    border = (edge + wob > 16) & (edge + wob < 30)
    col = np.where(border[..., None], gold * (0.85 + 0.3 * noise(h, w, rng, 1.5)[..., None]), col)
    return col, c, hh + border * 0.002, edge, xx, yy, rng


def _sign_finish(out, name, col, c, hgt, edge, xx, yy, rng):
    """The name band, then brushwork and wear: strokes across, the paint worn to the wood at the edges."""
    h, w = col.shape[:2]
    band = (yy > h - 150) & (yy < h - 40) & (xx > 40) & (xx < w - 40)
    col = np.where(band[..., None], hexc("#2A221C") * (0.9 + 0.2 * noise(h, w, rng, 1.5)[..., None]), col)
    col = col * (0.92 + 0.16 * brush(h, w, rng)[..., None])
    worn = smooth(noise(h, w, rng, 1.7), 0.72, 0.86) * (1 - smooth(edge, 30, 90))
    col = mix(col, c, worn[..., None] * 0.6)
    save(out, name, col, normal_from(hgt, 1.2), cavity(hgt, 4), np.full((h, w), 0.75, np.float32))


def _paint(col, mask, tone, rng, var=0.25):
    """Paint tone where mask is, a little uneven, as by a brush."""
    h, w = mask.shape
    return np.where(mask[..., None], hexc(tone) * (1.0 - var * 0.5 + var * noise(h, w, rng, 1.6)[..., None]), col)


def _rot(dx, dy, a):
    ca, sa = np.cos(a), np.sin(a)
    return dx * ca + dy * sa, -dx * sa + dy * ca


def inn_sign(out):
    """The inns' hanging sign (art bible: "a lamp for the inn"): a lit lamp painted on the board, its glow round
    the flame. Painted with a brush's unevenness and worn at the edges, as a sign that has hung for years."""
    col, c, hh, edge, xx, yy, rng = _sign_board(301)
    w = col.shape[1]
    # the lamp, its middle at (w/2, 230)
    cx, cy = w / 2, 230
    dx, dy = xx - cx, yy - cy
    glow = np.exp(-(dx * dx + dy * dy) / (2 * 120.0 ** 2))
    col = mix(col, hexc("#E8A848"), glow[..., None] * 0.55)
    iron = hexc("#1E1C1A")
    h = col.shape[0]
    body = (np.abs(dx) < 70 - (dy + 90) * 0.12) & (dy > -90) & (dy < 95)
    glass = (np.abs(dx) < 52 - (dy + 70) * 0.1) & (dy > -70) & (dy < 78)
    cap = (np.abs(dx) < 90 - (dy + 125) * 0.9) & (dy > -125) & (dy < -88)
    ring = (np.abs(np.sqrt(dx * dx + (dy + 150) ** 2) - 22) < 6)
    foot = (np.abs(dx) < 80) & (dy > 92) & (dy < 112)
    col = np.where((body | cap | ring | foot)[..., None], iron * (1.0 + 0.6 * noise(h, w, rng, 1.6)[..., None]), col)
    flame_d = (dx / 18.0) ** 2 + ((dy - 20) / 42.0) ** 2 * (1.0 + np.clip((dy - 20) / 42.0, -1, 0) * -0.6)
    lit = np.clip(1.2 - flame_d, 0, 1)
    gl = mix(hexc("#F2C26A"), hexc("#FFF2C0"), lit[..., None])
    col = np.where(glass[..., None], mix(hexc("#D98A3A"), gl, np.clip(lit * 1.5 + 0.3, 0, 1)[..., None]), col)
    bars = glass & (np.abs(dx) < 4)
    col = np.where(bars[..., None], iron, col)
    _sign_finish(out, "inn", col, c, hh, edge, xx, yy, rng)


def smith_sign(out):
    """The smith's: a hammer raised over an anvil, sparks from it (art bible: "a hammer for the smith")."""
    col, c, hh, edge, xx, yy, rng = _sign_board(302)
    cx, cy = col.shape[1] / 2, 250
    dx, dy = xx - cx, yy - cy
    # the anvil: a horn to the left, the face, the waist and the foot
    face = (np.abs(dx + 10) < 120) & (dy > 40) & (dy < 75)
    horn = (dx < -110) & (dx > -210) & (dy > 40) & (dy < 75 - (-110 - dx) * 0.3) & (dy > 40 + (-110 - dx) * 0.05)
    waist = (np.abs(dx + 10) < 55 - (dy - 75) * -0.2) & (dy >= 75) & (dy < 140)
    foot = (np.abs(dx + 10) < 105) & (dy >= 135) & (dy < 165)
    col = _paint(col, face | horn | waist | foot, "#2A2A2E", rng)
    col = _paint(col, (np.abs(dx + 10) < 118) & (dy > 40) & (dy < 50), "#8A8C90", rng)
    # the hammer, tilted up, its head over the anvil's face
    rx, ry = _rot(dx - 70, dy + 60, -0.55)
    handle = (np.abs(ry) < 11) & (rx > -10) & (rx < 190)
    head = (np.abs(rx + 5) < 34) & (np.abs(ry) < 58)
    col = _paint(col, handle, "#8A5A32", rng)
    col = _paint(col, head, "#3A3A40", rng)
    # sparks
    for k in range(14):
        a = rng.uniform(-2.6, -0.5)
        r = rng.uniform(70, 170)
        sx, sy = cx - 40 + np.cos(a) * r, cy + 40 + np.sin(a) * r
        col = _paint(col, (xx - sx) ** 2 + (yy - sy) ** 2 < rng.uniform(16, 49), "#F2B048", rng, 0.1)
    _sign_finish(out, "smith", col, c, hh + (face | horn | waist | foot | head) * 0.002, edge, xx, yy, rng)


def healer_sign(out):
    """The healer's: a bowl with steam rising from it and a sprig of herb (art bible: "a bowl for the healer")."""
    col, c, hh, edge, xx, yy, rng = _sign_board(303)
    cx, cy = col.shape[1] / 2, 260
    dx, dy = xx - cx, yy - cy
    bowl = (dy > 0) & (dy < 110) & ((dx / 170.0) ** 2 + ((dy) / 110.0) ** 2 < 1.0)
    rim = (np.abs(dy) < 12) & (np.abs(dx) < 178)
    foot = (np.abs(dx) < 60) & (dy > 100) & (dy < 125)
    col = _paint(col, bowl | foot, "#E8E0C8", rng)
    col = _paint(col, rim, "#B0A890", rng)
    col = _paint(col, bowl & (np.abs(dy - 45) < 8), "#3E7A5C", rng)
    for k, ox in enumerate([-60, 0, 60]):
        wave = ox + 18 * np.sin((dy + 20) / 22.0 + k)
        steam = (np.abs(dx - wave) < 9) & (dy < -20) & (dy > -150 + k * 10)
        col = mix(col, hexc("#F0EEE6"), steam * 0.75)
    # the sprig: a stem and leaves to the right
    rx, ry = _rot(dx - 175, dy + 40, 0.5)
    stem = (np.abs(ry) < 5) & (rx > -90) & (rx < 60)
    col = _paint(col, stem, "#4E6A2E", rng)
    for t in (-60, -25, 10, 45):
        for sgn in (-1, 1):
            lx, ly = rx - t, ry - sgn * 22
            col = _paint(col, (lx / 24.0) ** 2 + (ly / 12.0) ** 2 < 1.0, "#6E9A3E", rng)
    _sign_finish(out, "healer", col, c, hh + (bowl | rim) * 0.002, edge, xx, yy, rng)


def goods_sign(out):
    """The trader's: a full sack tied at the neck, a pair of scales beside it."""
    col, c, hh, edge, xx, yy, rng = _sign_board(304)
    cx, cy = col.shape[1] / 2 - 80, 270
    dx, dy = xx - cx, yy - cy
    body = ((dx / 120.0) ** 2 + ((dy - 30) / 110.0) ** 2 < 1.0) & (dy > -60)
    neck = (np.abs(dx) < 40 - (dy + 90) * -0.3) & (dy > -110) & (dy < -55)
    tie = (np.abs(dy + 70) < 9) & (np.abs(dx) < 46)
    mouth = ((dx / 60.0) ** 2 + ((dy + 112) / 18.0) ** 2 < 1.0)
    col = _paint(col, body | neck | mouth, "#C8A46A", rng)
    col = _paint(col, mouth & ((dx / 50.0) ** 2 + ((dy + 112) / 12.0) ** 2 < 1.0), "#EDE6D2", rng)
    col = _paint(col, tie, "#7A3A22", rng)
    # the scales, to the right
    sx = xx - (col.shape[1] / 2 + 150)
    sy = yy - 250
    post = (np.abs(sx) < 7) & (sy > -120) & (sy < 120)
    beam = (np.abs(sy + 110) < 7) & (np.abs(sx) < 110)
    base = (np.abs(sx) < 60) & (sy > 112) & (sy < 130)
    pans = np.zeros_like(post)
    for px in (-100, 100):
        pans |= (np.abs(sx - px) < 50) & (sy > -10) & (sy < 10 + 0 * sx) & ((sx - px) ** 2 / 2500.0 + (sy - 10) ** 2 / 400.0 < 1.0)
        pans |= (np.abs((sx - px) - (sy + 110) * 0.4) < 3) & (sy > -110) & (sy < 0)
        pans |= (np.abs((sx - px) + (sy + 110) * 0.4) < 3) & (sy > -110) & (sy < 0)
    col = _paint(col, post | beam | base | pans, "#C9A048", rng)
    _sign_finish(out, "goods", col, c, hh + (body | neck) * 0.002, edge, xx, yy, rng)


def oil_sign(out):
    """The oilwright's and potter's: a tall jar with a drop of oil falling from its lip."""
    col, c, hh, edge, xx, yy, rng = _sign_board(305)
    cx, cy = col.shape[1] / 2, 250
    dx, dy = xx - cx, yy - cy
    belly = ((dx / 110.0) ** 2 + ((dy - 30) / 120.0) ** 2 < 1.0)
    neck = (np.abs(dx) < 42) & (dy > -140) & (dy < -70)
    lip = (np.abs(dx) < 62) & (dy > -160) & (dy < -136)
    col = _paint(col, belly | neck | lip, "#B5642E", rng)
    col = _paint(col, belly & (np.abs(dy - 10) < 10), "#E8C060", rng)
    col = _paint(col, belly & (np.abs(dy - 45) < 6), "#3A2A20", rng)
    hl = belly & (((dx + 45) / 18.0) ** 2 + ((dy - 0) / 55.0) ** 2 < 1.0)
    col = mix(col, hexc("#F0B880"), hl * 0.6)
    # a drop of oil run down from the lip, a bead at its foot
    drip = (np.abs(dx - 50) < 7) & (dy > -140) & (dy < -95)
    bead = ((dx - 50) / 15.0) ** 2 + ((dy + 88) / 19.0) ** 2 < 1.0
    drop = drip | bead
    col = _paint(col, drop, "#E0A830", rng, 0.1)
    _sign_finish(out, "oil", col, c, hh + (belly | neck | lip) * 0.002, edge, xx, yy, rng)


def arms_sign(out):
    """The quartermaster's and gunwright's: two long guns crossed over a powder horn."""
    col, c, hh, edge, xx, yy, rng = _sign_board(306)
    cx, cy = col.shape[1] / 2, 245
    dx, dy = xx - cx, yy - cy
    for m in (1.0, -1.0):
        rx, ry = _rot(dx * m, dy, 0.55)   # (the second mirrored: the guns cross, stocks to either side)
        barrel = (np.abs(ry + 4) < 8) & (rx > -40) & (rx < 230)
        stock = (rx < -40) & (rx > -230) & (np.abs(ry - (rx + 40) * -0.12) < 16 + (-40 - rx) * 0.12)
        col = _paint(col, barrel, "#3A3A40", rng)
        col = _paint(col, stock, "#8A5A32", rng)
        col = _paint(col, (np.abs(ry) < 14) & (rx > -60) & (rx < -30), "#C9A048", rng)
    hx, hy = _rot(dx, dy - 95, 0.2)
    horn = (np.abs(hy) < 30 - np.abs(hx) * 0.18) & (np.abs(hx) < 110)
    col = _paint(col, horn, "#E2D6B4", rng)
    col = _paint(col, horn & (np.abs(np.abs(hx) - 60) < 6), "#7A3A22", rng)
    _sign_finish(out, "arms", col, c, hh + horn * 0.002, edge, xx, yy, rng)


def bread_sign(out):
    """The baker's and the food stall's: a round loaf scored across, a sheaf of wheat behind."""
    col, c, hh, edge, xx, yy, rng = _sign_board(307)
    cx, cy = col.shape[1] / 2, 265
    dx, dy = xx - cx, yy - cy
    for a in (-0.35, 0.0, 0.35):
        rx, ry = _rot(dx, dy + 40, a)
        col = _paint(col, (np.abs(rx) < 5) & (ry < 0) & (ry > -200), "#C8A040", rng)
        col = _paint(col, ((rx / 16.0) ** 2 + ((ry + 205) / 40.0) ** 2 < 1.0), "#D8B050", rng)
    loaf = ((dx / 170.0) ** 2 + ((dy - 20) / 90.0) ** 2 < 1.0) & (dy < 85)
    col = _paint(col, loaf, "#B5702E", rng)
    top = loaf & ((dx / 150.0) ** 2 + ((dy - 0) / 70.0) ** 2 < 1.0)
    col = mix(col, hexc("#D8964A"), top * 0.6)
    for ox in (-80, 0, 80):
        col = _paint(col, loaf & (np.abs(dx - ox - (dy - 10) * 0.4) < 6) & (np.abs(dy - 5) < 45), "#F0D8A0", rng, 0.1)
    _sign_finish(out, "bread", col, c, hh + loaf * 0.002, edge, xx, yy, rng)


SIGNS = [inn_sign, smith_sign, healer_sign, goods_sign, oil_sign, arms_sign, bread_sign]


TOWNS = {
    "cinderwick": [cinder_wall, cinder_roof, cinder_trim],
    "hesk": [hesk_stone, hesk_lime, hesk_roof, hesk_trim],
    "lanternwell": [lantern_wall, lantern_roof, lantern_trim],
    "kiln": [kiln_wall, kiln_roof, kiln_trim],
    "mourners": [mourn_wall, mourn_roof, mourn_trim],
    "gallowmere": [gallow_wall, gallow_roof, gallow_trim],
    "emberhollow": [ember_wall, ember_roof, ember_trim],
    "lastlight": [light_wall, light_roof, light_trim],
    "hearthholm": [hearth_wall, hearth_roof, hearth_trim],
    "rimefold": [rime_wall, rime_roof, rime_trim],
    "shadewell": [shade_wall, shade_roof, shade_trim],
    "saltreach": [reach_wall, reach_roof, reach_trim],
    "lenscamp": [lens_wall, lens_roof, lens_trim],
    "hornring": [horn_wall, horn_roof, horn_trim],
    "hanging": [hang_wall, hang_roof, hang_front, hang_trim],
    "stillwater": [still_wall, still_roof, still_trim],
    "rugs": [rugs],   # (into assets/textures/towns/rugs/: the rugs of every town's homes)
    "shop": [shop_cloth, shop_goods],
    "signs": SIGNS,   # (into assets/textures/towns/signs/: the inns' hanging sign)   # (into assets/textures/towns/shop/: the awnings and goods of every kit town's shops)
}


def main():
    town = sys.argv[1] if len(sys.argv) > 1 else "cinderwick"
    if town not in TOWNS:
        sys.exit("No kit painted for %s yet (there are: %s)." % (town, ", ".join(TOWNS)))
    out = os.path.join(ROOT, "assets", "textures", "towns", town)
    for paint in TOWNS[town]:
        paint(out)
    print("painted", out)


if __name__ == "__main__":
    main()
