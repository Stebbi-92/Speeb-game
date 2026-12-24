#!/usr/bin/env python3
"""Paint the photographed furniture over in Brelm's painted style (art bible: "Imported models are repainted").

Each piece in assets/models/home/ keeps its Poly Haven shape and UVs. Its photographed albedo is read, then:

1. Flattened into brush marks: a Kuwahara filter (the oil-paint filter) wipes out the photo's fine noise and
   leaves patches of flat, sure colour with crisp edges between them.
2. Coloured with more conviction: a little more saturation and a warmer cast, the values pulled into a
   slightly narrower, brighter range so the pieces read in a lamp-lit room.
3. Brushed: a stroke pattern running along the grain direction lightens and darkens the paint in long marks.
4. Shaded by hand: the crevices the occlusion map knows are painted darker, and the edges the normal map
   shows (bevels, carving) are painted a touch lighter, so edges catch light.

The normal map is softened toward flat (the painted surface has grain, not photo pores) and the roughness
raised a little. The new textures are written beside the old as <name>_paint_*_1k.jpg and the glTF is pointed
at them; the photographed originals stay in the repo as the source.

    python3 tools/paint_furniture.py            # every piece
    python3 tools/paint_furniture.py GothicBed_01
"""
import json
import os
import sys
import zlib

import numpy as np
from PIL import Image

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "models", "home")


def box(a, r):
    """Mean over a (2r+1)^2 window, edges clamped, via an integral image. a: (h, w) or (h, w, c)."""
    p = np.pad(a, ((r + 1, r), (r + 1, r)) + ((0, 0),) * (a.ndim - 2), mode="edge").astype(np.float64)
    s = p.cumsum(0).cumsum(1)
    k = 2 * r + 1
    out = s[k:, k:] - s[:-k, k:] - s[k:, :-k] + s[:-k, :-k]
    return (out / (k * k)).astype(np.float32)


def kuwahara(img, r):
    """The oil-paint filter: each pixel takes the mean of whichever of its four r x r quadrants is flattest."""
    h, w, _ = img.shape
    lum = img @ np.array([0.3, 0.59, 0.11], np.float32)
    m = box(img, r // 2)
    m2 = box(lum * lum, r // 2)
    ml = box(lum, r // 2)
    var = m2 - ml * ml
    o = r // 2
    best = np.full((h, w), np.inf, np.float32)
    out = np.zeros_like(img)
    for dy in (-o, o):
        for dx in (-o, o):
            v = np.roll(np.roll(var, dy, 0), dx, 1)
            c = np.roll(np.roll(m, dy, 0), dx, 1)
            take = v < best
            best = np.where(take, v, best)
            out = np.where(take[..., None], c, out)
    return out


def strokes(h, w, rng, along_u):
    """Long brush marks: noise stretched hard one way, two scales."""
    out = np.zeros((h, w), np.float32)
    for sl, sw, amp in ((96, 3, 0.6), (40, 2, 0.4)):
        n = rng.random((max(2, h // (sw if along_u else sl)), max(2, w // (sl if along_u else sw)))).astype(np.float32)
        im = Image.fromarray((n * 255).astype(np.uint8)).resize((w, h), Image.BICUBIC)
        out += (np.asarray(im, np.float32) / 255.0 - 0.5) * amp
    return out


def grain_along_u(img):
    """Whether the texture's grain runs mostly along u (horizontal): compare the gradients' energy."""
    lum = img.mean(2)
    gx = np.abs(np.diff(lum, axis=1)).mean()
    gy = np.abs(np.diff(lum, axis=0)).mean()
    return gy > gx


def paint(name):
    """A piece: each of its materials (a <prefix>_diff_1k.jpg each), then its glTF pointed at the new maps."""
    d = os.path.join(ROOT, name)
    tex = os.path.join(d, "textures")
    for f in sorted(os.listdir(tex)):
        if f.endswith("_diff_1k.jpg") and "_paint_" not in f:
            paint_one(tex, f[: -len("_diff_1k.jpg")])
    gp = os.path.join(d, f"{name}.gltf")
    g = json.load(open(gp))
    for im in g.get("images", []):
        u = im["uri"]
        if "_paint_" in u:
            continue
        for k in ("diff", "nor_gl", "arm"):
            if u.endswith(f"_{k}_1k.jpg"):
                im["uri"] = u.replace(f"_{k}_1k.jpg", f"_paint_{k}_1k.jpg")
    json.dump(g, open(gp, "w"), indent=2)
    print("painted", name)


def paint_one(tex, name):
    """One material's maps: <name>_diff_1k.jpg (and its _nor_gl and, where there is one, _arm)."""
    rng = np.random.default_rng(zlib.crc32(name.encode()))
    src = Image.open(os.path.join(tex, f"{name}_diff_1k.jpg")).convert("RGB")
    a = np.asarray(src, np.float32) / 255.0
    h, w, _ = a.shape
    has_arm = os.path.exists(os.path.join(tex, f"{name}_arm_1k.jpg"))
    arm = np.asarray(Image.open(os.path.join(tex, f"{name}_arm_1k.jpg")).convert("RGB"), np.float32) / 255.0 if has_arm else np.ones((h, w, 3), np.float32)
    nor = np.asarray(Image.open(os.path.join(tex, f"{name}_nor_gl_1k.jpg")).convert("RGB"), np.float32) / 255.0
    if arm.shape[:2] != (h, w):
        arm = np.asarray(Image.fromarray((arm * 255).astype(np.uint8)).resize((w, h)), np.float32) / 255.0
    if nor.shape[:2] != (h, w):
        nor = np.asarray(Image.fromarray((nor * 255).astype(np.uint8)).resize((w, h)), np.float32) / 255.0

    # 1. brush marks
    p = kuwahara(a, 13)
    p = kuwahara(p, 7)
    # 2. colour with conviction
    lum = (p @ np.array([0.3, 0.59, 0.11], np.float32))[..., None]
    p = lum + (p - lum) * 1.35
    p = p * np.array([1.05, 1.0, 0.92], np.float32)
    p = 0.05 + np.power(np.clip(p, 0, 1), 0.85) * 0.97
    # 3. brushed
    st = strokes(h, w, rng, grain_along_u(a))
    p = p * (1.0 + st[..., None] * 0.24)
    # 4. hand shading: crevices darker, edges lighter
    ao = box(arm[..., 0], 2)
    p = p * (0.55 + 0.45 * ao[..., None] ** 1.5)
    tilt = np.sqrt(((nor[..., 0] - 0.5) * 2) ** 2 + ((nor[..., 1] - 0.5) * 2) ** 2)
    edge = np.clip((box(tilt, 1) - 0.25) * 2.0, 0, 1)
    p = p + edge[..., None] * 0.08 * (1.2 - p)
    p = np.clip(p, 0, 1)

    pn = 0.5 + (box(nor, 1) - 0.5) * np.array([0.55, 0.55, 1.0], np.float32)
    pn[..., 2] = np.maximum(pn[..., 2], 0.5)
    parm = arm.copy()
    parm[..., 1] = np.clip(arm[..., 1] * 0.8 + 0.22, 0, 1)

    Image.fromarray((p * 255 + 0.5).astype(np.uint8)).save(os.path.join(tex, f"{name}_paint_diff_1k.jpg"), quality=92)
    Image.fromarray((pn * 255 + 0.5).astype(np.uint8)).save(os.path.join(tex, f"{name}_paint_nor_gl_1k.jpg"), quality=95)
    if has_arm:
        Image.fromarray((parm * 255 + 0.5).astype(np.uint8)).save(os.path.join(tex, f"{name}_paint_arm_1k.jpg"), quality=92)


if __name__ == "__main__":
    names = sys.argv[1:] or sorted(n for n in os.listdir(ROOT) if os.path.isdir(os.path.join(ROOT, n)))
    for n in names:
        paint(n)
