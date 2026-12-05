#!/usr/bin/env python3
"""CHHAYA — procedural PBR texture generator.

No image AI is available, so every surface in the game is generated here with
numpy: tileable fBm (FFT-based, so the tiles wrap exactly), block layouts for
masonry, cracks as ridged noise, and normal/roughness maps derived from height.

Output: game/textures/*.png  (1024x1024 unless noted)

Palette follows the reference: dark weathered basalt, warm lime plaster, worn
slabs with wet patches, dark teak.

Usage:  python3 tools/gen_textures.py [out_dir]
"""
import os
import sys

import numpy as np
from PIL import Image

S = 1024


# ----------------------------------------------------------------- noise

def fbm(shape, beta=2.4, seed=0, stretch=(1.0, 1.0)):
    """Tileable fBm via 1/f^beta filtering of white noise."""
    rng = np.random.default_rng(seed)
    w = rng.normal(size=shape)
    f = np.fft.fft2(w)
    fy = np.fft.fftfreq(shape[0])[:, None] * stretch[0]
    fx = np.fft.fftfreq(shape[1])[None, :] * stretch[1]
    r = np.sqrt(fx * fx + fy * fy)
    r[0, 0] = 1e-6
    out = np.real(np.fft.ifft2(f * (r ** (-beta / 2.0))))
    out -= out.min()
    out /= max(out.max(), 1e-9)
    return out.astype(np.float32)


def ridged(shape, beta=2.2, seed=0):
    n = fbm(shape, beta, seed)
    return 1.0 - np.abs(n * 2.0 - 1.0)


def smoothstep(a, b, x):
    t = np.clip((x - a) / (b - a + 1e-9), 0.0, 1.0)
    return t * t * (3.0 - 2.0 * t)


def norm01(a):
    return (a - a.min()) / max(a.max() - a.min(), 1e-9)


def blur(a, k=3):
    """Cheap box blur via cumulative sums (wraps at the edges)."""
    out = a.astype(np.float32)
    for _ in range(k):
        out = (np.roll(out, 1, 0) + out + np.roll(out, -1, 0)) / 3.0
        out = (np.roll(out, 1, 1) + out + np.roll(out, -1, 1)) / 3.0
    return out


def normal_from_height(h, strength=1.6):
    dx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * strength
    dy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * strength
    nx, ny, nz = -dx, dy, np.ones_like(h)
    ln = np.sqrt(nx * nx + ny * ny + nz * nz)
    rgb = np.stack([nx / ln, ny / ln, nz / ln], -1)
    return (rgb * 0.5 + 0.5).clip(0, 1)


def save(name, arr, out_dir):
    a = (np.clip(arr, 0, 1) * 255.0 + 0.5).astype(np.uint8)
    img = Image.fromarray(a)
    path = os.path.join(out_dir, name)
    img.save(path, optimize=True)
    print("  %-26s %s" % (name, img.size))


# ------------------------------------------------------------- masonry

def block_layout(size, rows, seed, mortar=5, wobble=6.0):
    """Return (mask, tint, ids): 1 inside stone, per-block tint, block ids.

    Joints are derived from the block-id boundaries, not from the outer mask:
    abutting blocks have no gap of their own, so the boundary has to be found
    and then dilated into a mortar line.
    """
    rng = np.random.default_rng(seed)
    ids = np.zeros((size, size), np.int32)
    row_h = size // rows
    bid = 1
    y = 0
    for r in range(rows):
        h = row_h if r < rows - 1 else size - y
        n = int(rng.integers(2, 5))
        cuts = np.sort(rng.choice(np.arange(90, size - 90), n - 1, replace=False)) if n > 1 else np.array([], int)
        xs = np.concatenate([[0], cuts, [size]]).astype(int)
        for i in range(len(xs) - 1):
            x0, x1 = int(xs[i]), int(xs[i + 1])
            for off in (0, -size, size):
                a0, a1 = x0 + off, x1 + off
                lo, hi = max(a0, 0), min(a1, size)
                if hi > lo:
                    ids[y:y + h, lo:hi] = bid
            bid += 1
        y += h

    # irregular joints: warp the id map with low-frequency noise
    dy = ((fbm((size, size), 2.8, seed + 11) - 0.5) * wobble).astype(int)
    dx = ((fbm((size, size), 2.8, seed + 12) - 0.5) * wobble).astype(int)
    yy, xx = np.mgrid[0:size, 0:size]
    warp = ids[(yy + dy) % size, (xx + dx) % size]

    edge = ((warp != np.roll(warp, 1, 0)) | (warp != np.roll(warp, 1, 1))).astype(np.float32)
    d = edge.copy()
    for i in range(1, mortar + 1):
        d = np.maximum(d, np.roll(edge, i, 0))
        d = np.maximum(d, np.roll(edge, -i, 0))
        d = np.maximum(d, np.roll(edge, i, 1))
        d = np.maximum(d, np.roll(edge, -i, 1))
    mask = 1.0 - np.clip(d, 0, 1)

    lut = rng.uniform(0.45, 1.0, size=bid + 2).astype(np.float32)
    tint = lut[warp]
    return mask, tint, warp


def _stroke_crack(img, size, x, y, ang, steps, w):
    for _s in range(steps):
        ang += np.random.normal(0.0, 0.16)
        x += np.cos(ang) * 2.0
        y += np.sin(ang) * 2.0
        xi = int(x) % size
        yi = int(y) % size
        img[yi, xi] = 1.0
        for oy in range(-w, w + 1):
            for ox in range(-w, w + 1):
                if ox * ox + oy * oy > w * w + 1:
                    continue
                yy = (yi + oy) % size
                xx = (xi + ox) % size
                img[yy, xx] = max(img[yy, xx], 0.55 if (ox or oy) else 1.0)
    return x, y, ang


def crack_map(size, seed, n=10, w=1):
    """Random wandering cracks with short branches, tileable."""
    img = np.zeros((size, size), np.float32)
    np.random.seed(seed)
    rng = np.random.default_rng(seed)
    for _ in range(n):
        x = rng.uniform(0, size)
        y = rng.uniform(0, size)
        ang = rng.uniform(0, 2.0 * np.pi)
        steps = int(rng.uniform(size * 0.20, size * 0.85) / 2.0)
        mx, my, ma = _stroke_crack(img, size, x, y, ang, steps, w)
        # two short side branches off the main run
        for _b in range(2):
            ba = ma + rng.uniform(-1.1, 1.1)
            _stroke_crack(img, size, mx, my, ba, int(steps * rng.uniform(0.12, 0.30)), max(w - 1, 0))
    return blur(img, 1)


def stone_wall(out):
    size = S
    # basalt ashlar. Cracks and moss, not camouflage: the fort is old, so the
    # wear is in the joints, along the cracks, and in the damp patches that
    # never dry out.
    mask, tint, ids = block_layout(size, rows=5, seed=3, mortar=4, wobble=4.0)
    n1 = fbm((size, size), 2.1, 21)
    n2 = fbm((size, size), 3.0, 22)
    n3 = fbm((size, size), 1.7, 23)
    streak = np.array(Image.fromarray((fbm((size, 96), 2.4, 24) * 255).astype(np.uint8))
                      .resize((size, size), Image.BICUBIC), np.float32) / 255.0
    streak = 1.0 - smoothstep(0.50, 0.92, streak) * 0.15

    cracks = crack_map(size, 61, n=12, w=2)
    crack = np.clip(smoothstep(0.10, 0.60, cracks) * 1.5, 0.0, 1.0)
    btone = np.random.default_rng(17).uniform(0.84, 1.14, int(ids.max()) + 1)[ids]

    base = np.stack([0.398, 0.372, 0.340], -1) * (0.82 + 0.34 * tint[..., None]) * btone[..., None]
    col = base * (0.90 + 0.20 * n1[..., None])
    col *= (0.97 + 0.06 * n2[..., None])
    col = col * (0.66 + 0.34 * mask[..., None])
    col *= streak[..., None]
    # hairline cracks, dark and slightly green inside
    col = col * (1.0 - crack[..., None] * 0.78) + np.array([0.030, 0.040, 0.022]) * (crack[..., None] * 0.78)

    # moss: colonies in the joints and the damp lower courses. Green, matte,
    # never a flat wash — broken up by the noise so it scales like growth.
    mn = blur(fbm((size, size), 1.55, 25), 3)
    moss = smoothstep(0.42, 0.62, mn) * (0.45 + 0.55 * (1.0 - mask))
    moss = np.clip(moss * (0.70 + 0.50 * smoothstep(0.30, 0.85, n1)), 0.0, 0.92)
    moss_col = np.array([0.062, 0.105, 0.030]) * (0.70 + 0.70 * n2[..., None])
    col = col * (1.0 - moss[..., None]) + moss_col * moss[..., None]

    lich = smoothstep(0.80, 0.94, n3) * 0.18
    col = col * (1.0 - lich[..., None]) + np.array([0.34, 0.35, 0.28]) * lich[..., None]
    pit = smoothstep(0.93, 0.985, n2)
    col *= (1.0 - pit[..., None] * 0.18)

    height = mask * (0.58 + 0.16 * n1) + (1.0 - mask) * 0.10
    height = height - crack * 0.34 + moss * 0.06
    height = blur(height, 2)
    rough = 0.86 + 0.10 * n2 - 0.06 * mask - moss * 0.10
    rough = np.clip(rough, 0.30, 1.0)

    save("stone_wall_albedo.png", col, out)
    save("stone_wall_normal.png", normal_from_height(height, 1.9), out)
    save("stone_wall_rough.png", np.stack([rough] * 3, -1), out)


def stone_floor(out):
    size = S
    # Flagstones with real joints. No damp stains: what is left in the joints
    # is moss and dust, and the joints themselves are deep enough to catch a
    # shadow. Random cracks run across the slabs.
    mask, tint, ids = block_layout(size, rows=2, seed=7, mortar=5, wobble=4.0)
    n1 = fbm((size, size), 2.2, 31)
    n2 = fbm((size, size), 3.0, 32)
    grain = fbm((size, size), 1.5, 33)

    cracks = crack_map(size, 77, n=7, w=2)
    crack = np.clip(smoothstep(0.10, 0.60, cracks) * 1.5, 0.0, 1.0)
    btone = np.random.default_rng(23).uniform(0.86, 1.12, int(ids.max()) + 1)[ids]
    # fine crazing inside the slabs, much subtler than the main cracks
    haze = crack_map(size, 78, n=26, w=1)
    crazing = smoothstep(0.55, 0.9, haze) * 0.45

    base = np.array([0.392, 0.376, 0.352]) * (0.86 + 0.26 * tint[..., None]) * btone[..., None]
    col = base * (0.94 + 0.12 * n1[..., None])
    # joints: a real dark recess, not a pencil line
    col = col * (0.24 + 0.76 * mask[..., None])
    col *= (0.96 + 0.08 * grain[..., None])

    # moss and dirt packed into the joints
    mn = blur(fbm((size, size), 1.9, 35), 2)
    joint_moss = (1.0 - mask) * smoothstep(0.30, 0.60, mn)
    col = col * (1.0 - joint_moss[..., None] * 0.85) + \
        np.array([0.075, 0.120, 0.042]) * (joint_moss[..., None] * 0.85)
    # a few moss colonies creeping out onto the stone, mostly near joints
    patch = smoothstep(0.52, 0.70, blur(fbm((size, size), 1.5, 36), 4))
    patch = patch * (0.25 + 0.75 * blur(1.0 - mask, 6))
    col = col * (1.0 - patch[..., None] * 0.55) + \
        np.array([0.070, 0.112, 0.034]) * (patch[..., None] * 0.72)

    # cracks cut darker than the surface
    col = col * (1.0 - crack[..., None] * 0.80) + np.array([0.026, 0.034, 0.020]) * (crack[..., None] * 0.80)
    col = col * (1.0 - crazing[..., None] * 0.18)

    height = mask * (0.62 + 0.14 * n1) + (1.0 - mask) * 0.02
    height = height - crack * 0.30 + patch * 0.02
    height = blur(height, 2)
    rough = 0.76 + 0.10 * n2 - 0.05 * mask + joint_moss * 0.14 + patch * 0.08
    rough = np.clip(rough, 0.30, 1.0)

    save("stone_floor_albedo.png", col, out)
    save("stone_floor_normal.png", normal_from_height(height, 2.4), out)
    save("stone_floor_rough.png", np.stack([rough] * 3, -1), out)


def plaster(out):
    size = S
    n1 = fbm((size, size), 2.0, 41)
    n2 = fbm((size, size), 2.6, 42)
    fine = fbm((size, size), 1.6, 45)
    # rain streaks: vertical, not blobs
    streak = np.array(Image.fromarray((fbm((size, 128), 2.3, 46) * 255).astype(np.uint8))
                      .resize((size, size), Image.BICUBIC), np.float32) / 255.0
    streak = 1.0 - smoothstep(0.62, 0.95, streak) * 0.13

    # warm lime plaster, only a gentle tonal drift; the stains are large and soft
    col = np.array([0.700, 0.665, 0.605]) * (0.95 + 0.10 * n1[..., None])
    col *= (0.97 + 0.06 * n2[..., None])
    col *= streak[..., None]
    soot = smoothstep(0.66, 0.94, fbm((size, size), 1.4, 44))
    col *= (1.0 - soot[..., None] * 0.055)
    # hairline cracks only
    col *= (0.985 + 0.03 * fine[..., None])

    height = 0.62 + 0.06 * n1
    height = blur(height, 2)
    rough = 0.90 + 0.04 * fine

    save("plaster_albedo.png", col, out)
    save("plaster_normal.png", normal_from_height(height, 0.9), out)
    save("plaster_rough.png", np.stack([rough] * 3, -1), out)


def wood(out):
    size = S
    # grain: noise stretched hard along Y, plus fine ring lines
    n_grain = fbm((size, size), 2.0, 51, stretch=(0.06, 1.0))
    n_fine = fbm((size, size), 2.6, 52, stretch=(0.03, 1.0))
    rings = 0.5 + 0.5 * np.sin((np.arange(size)[None, :] * 0.06) + n_grain * 9.0)
    rings = rings * 0.5 + 0.5

    col = np.array([0.200, 0.128, 0.078])
    col = col * (0.68 + 0.55 * n_grain[..., None])
    col *= (0.75 + 0.45 * rings[..., None])
    col *= (0.90 + 0.20 * n_fine[..., None])
    # knots
    knot = smoothstep(0.88, 0.97, fbm((size, size), 2.4, 53))
    col = col * (1 - knot[..., None] * 0.5)

    height = 0.5 + 0.25 * rings + 0.25 * n_fine
    height = blur(height, 1)
    rough = 0.55 + 0.15 * n_fine + 0.10 * rings

    save("wood_albedo.png", col, out)
    save("wood_normal.png", normal_from_height(height, 1.2), out)
    save("wood_rough.png", np.stack([rough] * 3, -1), out)


def bark(out):
    """Banyan / neem bark: pale grey-brown, vertical fibres, horizontal
    lenticel dashes, deep fissures with moss in the damp ones. Tiles."""
    size = 512
    fib = fbm((size, size), 2.2, 301, stretch=(0.45, 3.2))     # vertical grain
    fine = fbm((size, size), 3.0, 302, stretch=(0.55, 2.4))
    fis = 1.0 - np.abs(fbm((size, size), 2.0, 303, stretch=(0.30, 2.6)) * 2.0 - 1.0)
    fis = smoothstep(0.25, 0.92, fis)
    len_n = fbm((size, size), 2.6, 304, stretch=(0.12, 4.0))   # horizontal dashes
    lent = smoothstep(0.68, 0.80, len_n) * smoothstep(0.52, 0.78,
                                                      fbm((size, size), 3.0, 305))
    moss_n = blur(fbm((size, size), 1.5, 306), 5)

    base = 0.315 + 0.085 * fib + 0.035 * fine
    col = np.stack([base * 1.02, base * 0.97, base * 0.90], -1)
    # fissures: dark, slightly cooler
    fis_v = 0.50 + 0.50 * fis
    col *= fis_v[..., None]
    # lenticels: pale raised dashes across the grain
    col = col * (1.0 - lent[..., None] * 0.55) + \
        np.stack([np.full_like(lent, 0.46), np.full_like(lent, 0.41),
                  np.full_like(lent, 0.34)], -1) * (lent[..., None] * 0.55)
    # moss in the deepest fissures only
    moss = (1.0 - fis) * smoothstep(0.46, 0.70, moss_n) * 0.75
    col = col * (1.0 - moss[..., None]) + \
        np.array([0.085, 0.125, 0.045]) * moss[..., None]

    height = 0.55 + 0.30 * fib - 0.38 * (1.0 - fis) + 0.14 * lent
    height = blur(height, 1)
    rough = 0.86 + 0.08 * fine + 0.06 * (1.0 - fis)

    save("bark_albedo.png", col, out)
    save("bark_normal.png", normal_from_height(height, 2.2), out)
    save("bark_rough.png", np.stack([np.clip(rough, 0.3, 1.0)] * 3, -1), out)


def clouds(out):
    """Equirect cloud band for the sky dome. RGBA, alpha = cloud cover."""
    w, h = 2048, 1024
    v = np.linspace(0.0, 1.0, h)[:, None]
    u = np.linspace(0.0, 1.0, w)[None, :]
    base = fbm((h, w), 2.5, 61)
    detail = fbm((h, w), 3.2, 62)
    # cirrus streaks near the zenith, cumulus lumps lower down
    cirrus = fbm((h, w), 2.1, 63, stretch=(0.05, 1.0))
    d = base * 0.65 + detail * 0.25 + cirrus * 0.20
    band = smoothstep(0.44, 0.60, v) * (1.0 - smoothstep(0.86, 1.0, v))
    cover = smoothstep(0.50, 0.72, d) * band
    cover = np.clip(cover * 1.5, 0, 1)

    shade = smoothstep(0.35, 0.85, detail)
    topcol = np.array([0.92, 0.93, 0.95])
    lowcol = np.array([1.00, 0.86, 0.70])      # warm underlit bases
    col = topcol[None, None, :] * (1 - shade[..., None]) + lowcol[None, None, :] * shade[..., None]
    col *= (0.85 + 0.15 * detail[..., None])

    rgba = np.concatenate([col, cover[..., None]], -1)
    save("clouds.png", rgba, out)


def main():
    out = sys.argv[1] if len(sys.argv) > 1 else "game/textures"
    os.makedirs(out, exist_ok=True)
    print("CHHAYA textures ->", out)
    stone_wall(out)
    stone_floor(out)
    plaster(out)
    wood(out)
    bark(out)
    clouds(out)
    print("done")


if __name__ == "__main__":
    main()
