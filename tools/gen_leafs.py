"""CHHAYA — foliage cards.

Generates the alpha-cut *leaf spray* cards used by the canopy shader. A single
leaf card reads as a big green flake at close range; a spray of nine to eleven
leaves on a twig reads as foliage, and because the card is still just two
triangles it costs nothing extra on the phone.

Outputs
    game/textures/leaf_sprig.png     broad-leaf spray (banyan / neem)
    game/textures/grass_clump.png    wild monsoon grass with seed heads

Everything is straight alpha, mip-friendly, with a one pixel dark rim so the
alpha scissor edge does not shimmer.
"""

import sys
import numpy as np

SS = 4  # supersampling factor


def smoothstep(a, b, x):
    t = np.clip((x - a) / (b - a), 0.0, 1.0)
    return t * t * (3.0 - 2.0 * t)


def canvas(size):
    return np.zeros((size, size, 4), np.float32)


def over(dst, src):
    """straight-alpha source-over"""
    sa = src[..., 3:4]
    da = dst[..., 3:4]
    oa = sa + da * (1.0 - sa)
    safe = np.maximum(oa, 1e-6)
    rgb = (src[..., :3] * sa + dst[..., :3] * da * (1.0 - sa)) / safe
    dst[..., :3] = rgb
    dst[..., 3:4] = oa


def leaf_sprite(size, angle, length, width, tone, rng):
    """One ovate leaf with a midrib and a few side veins, on its own card."""
    n = int(np.ceil(max(length, width) * 1.35))
    n = max(n, 8)
    yy, xx = np.mgrid[0:n, 0:n].astype(np.float32)
    cx = (n - 1) * 0.5
    # local space: u along the leaf (0 at stem, 1 at tip), v across
    dx = xx - cx
    dy = yy - cx
    ca, sa = np.cos(angle), np.sin(angle)
    u = (dx * sa + dy * ca) / length + 0.5
    v = (dx * ca - dy * sa) / width
    # ovate: narrow stem, widest at 38%, drawn to a fine drip tip
    prof = np.sin(np.power(np.clip(u, 0.0, 1.0), 0.72) * np.pi) ** 0.78
    prof *= 1.0 - 0.22 * smoothstep(0.72, 1.0, u)
    half = 0.5 * prof
    inset = np.abs(v)
    a = smoothstep(0.0, 1.6 / SS / (width * 0.5), half - inset)
    a *= (u > 0.0) & (u < 1.0)
    # stem: a short dark stalk before the blade
    stem = (u <= 0.035) & (np.abs(v) < 0.055)
    a = np.maximum(a, stem.astype(np.float32))

    # leaf colour: mid green, lighter at the margin, darker along the midrib
    base = np.array([0.092, 0.132, 0.043])
    lit = np.array([0.215, 0.285, 0.095])
    col = base + (lit - base) * (0.28 + 0.58 * np.clip(u, 0, 1))[..., None]
    col *= tone
    mid = np.exp(-(np.abs(v) / 0.070) ** 2)
    col *= (1.0 - 0.30 * mid[..., None])
    veins = np.zeros_like(u)
    for k in range(5):
        vy = 0.16 + 0.16 * k
        veins = np.maximum(veins, np.exp(-((u - vy - np.abs(v) * 0.26) / 0.034) ** 2) * 0.50)
    col *= (1.0 - 0.14 * veins[..., None])
    # slight per-leaf sheen variation
    col *= rng.uniform(0.90, 1.10)

    spr = np.zeros((n, n, 4), np.float32)
    spr[..., :3] = np.clip(col, 0.0, 1.0)
    spr[..., 3] = a
    return spr, n


def twig(cv, x0, y0, x1, y1, r0, r1, steps=9, col=(0.115, 0.085, 0.050)):
    for i in range(steps):
        t0 = i / steps
        t = (i + 1) / steps
        ax = x0 + (x1 - x0) * t0
        ay = y0 + (y1 - y0) * t0
        bx = x0 + (x1 - x0) * t
        by = y0 + (y1 - y0) * t
        rr = r0 + (r1 - r0) * t
        lo = int(min(ax, bx) - rr - 1)
        hi = int(max(ax, bx) + rr + 1)
        lo2 = int(min(ay, by) - rr - 1)
        hi2 = int(max(ay, by) + rr + 1)
        yy, xx = np.mgrid[lo2:hi2, lo:hi].astype(np.float32)
        # distance to segment in pixels
        vx, vy = bx - ax, by - ay
        L2 = max(vx * vx + vy * vy, 1e-6)
        tt = np.clip(((xx - ax) * vx + (yy - ay) * vy) / L2, 0.0, 1.0)
        px = ax + vx * tt
        py = ay + vy * tt
        d = np.hypot(xx - px, yy - py)
        a = np.clip((rr - d) * SS * 0.9 + 0.55, 0.0, 1.0)
        src = np.zeros((hi2 - lo2, hi - lo, 4), np.float32)
        src[..., :3] = col
        src[..., 3] = a
        over(cv[lo2:hi2, lo:hi], src)


def make_sprig(size):
    rng = np.random.default_rng(2026)
    pad = 64
    cv = canvas(size + pad * 2)
    s = size / 256.0
    # ---- woody stem: from the base, up and slightly across, with side twigs
    cx, cy = 128 * s + pad, 232 * s + pad
    tx, ty = 120 * s + pad, 58 * s + pad
    twig(cv, cx, cy, tx, ty, 2.4 * s, 0.9 * s, steps=14)
    twig(cv, cx - 1 * s, cy - 40 * s, cx - 34 * s, cy - 104 * s, 1.5 * s, 0.55 * s, steps=9)
    twig(cv, cx - 1 * s, cy - 62 * s, cx + 34 * s, cy - 116 * s, 1.3 * s, 0.50 * s, steps=9)
    twig(cv, cx - 1 * s, cy - 96 * s, cx - 22 * s, cy - 150 * s, 1.1 * s, 0.45 * s, steps=8)

    leaves = []

    def add(x, y, ang, ln, wd, tone):
        leaves.append((x + pad, y + pad, ang, ln, wd, tone))

    # leaf positions feather out from the twig ends; the spray is dense enough
    # to read as foliage at four metres and still see-through at the edges
    add(122, 62, -1.72, 50, 26, 0.98)
    add(122, 62, -2.28, 46, 23, 0.88)
    add(122, 62, -1.18, 44, 22, 1.06)
    add(110, 70, -2.60, 54, 25, 0.84)
    add(134, 68, -0.66, 52, 25, 0.95)
    add(96, 84, -2.90, 50, 24, 1.02)
    add(150, 84, -0.24, 48, 23, 0.86)
    add(84, 106, -3.10, 46, 22, 0.92)
    add(106, 100, -2.40, 48, 23, 1.05)
    add(142, 100, -0.58, 46, 22, 0.90)
    add(162, 112, -0.10, 44, 21, 1.00)
    add(74, 128, -3.34, 42, 20, 0.87)
    add(94, 126, -2.86, 44, 21, 1.04)
    add(152, 132, -0.22, 44, 21, 0.93)
    add(118, 138, -1.62, 42, 20, 1.01)
    add(86, 152, -3.02, 38, 18, 0.95)
    add(140, 158, -0.52, 40, 19, 0.86)
    add(104, 176, -2.72, 36, 17, 1.03)
    add(130, 186, -0.88, 34, 16, 0.90)
    add(154, 178, -0.20, 32, 15, 0.82)

    for (x, y, ang, ln, wd, tone) in leaves:
        spr, n = leaf_sprite(int(96 * s) + 8, ang, ln * s, wd * s, tone, rng)
        h, w = spr.shape[:2]
        x0 = int(round(x * s - w * 0.5 + 4))
        y0 = int(round(y * s - h * 0.5 + 4))
        # place the sprite so its centre sits at the attach point, then offset
        # by half a leaf length along the leaf axis
        ox = int(np.cos(ang) * ln * s * 0.42)
        oy = int(np.sin(ang) * ln * s * 0.42)
        x0 += ox
        y0 += oy
        xs0, ys0 = max(0, x0), max(0, y0)
        xs1, ys1 = min(size + pad * 2, x0 + w), min(size + pad * 2, y0 + h)
        if xs1 <= xs0 or ys1 <= ys0:
            continue
        sx0, sy0 = xs0 - x0, ys0 - y0
        over(cv[ys0:ys1, xs0:xs1], spr[sy0:sy0 + (ys1 - ys0), sx0:sx0 + (xs1 - xs0)])
    return cv[pad:pad + size, pad:pad + size]


def make_grass(size=256):
    rng = np.random.default_rng(777)
    pad = 64
    cv = canvas(size + pad * 2)
    s = size / 256.0
    base_y = 254 * s + pad
    n_blades = 34
    for i in range(n_blades):
        bx = (0.10 + 0.80 * rng.uniform()) * size + pad
        hgt = rng.uniform(0.30, 0.99) * size
        lean = rng.uniform(-0.40, 0.40) * size
        curve = rng.uniform(-0.20, 0.20) * size
        w0 = rng.uniform(2.2, 5.4) * s
        tone = rng.uniform(0.80, 1.14)
        flower = rng.uniform() < 0.34
        steps = 22
        px = bx
        py = base_y
        for k in range(steps):
            t = k / (steps - 1.0)
            nx = bx + lean * t * t + np.sin(t * np.pi) * curve
            ny = base_y - hgt * t
            # tapered blade
            rr = max(w0 * (1.0 - 0.88 * t), 0.55)
            lo = int(min(px, nx) - rr - 1)
            hi = int(max(px, nx) + rr + 1)
            lo2 = int(min(py, ny) - rr - 1)
            hi2 = int(max(py, ny) + rr + 1)
            yy, xx = np.mgrid[lo2:hi2, lo:hi].astype(np.float32)
            vx, vy = nx - px, ny - py
            L2 = max(vx * vx + vy * vy, 1e-6)
            tt = np.clip(((xx - px) * vx + (yy - py) * vy) / L2, 0.0, 1.0)
            d = np.hypot(xx - (px + vx * tt), yy - (py + vy * tt))
            a = np.clip((rr - d) * 1.25 + 0.5, 0.0, 1.0)
            lo_c = np.array([0.115, 0.150, 0.052])
            hi_c = np.array([0.255, 0.320, 0.100])
            shade = lo_c + (hi_c - lo_c) * min(1.0, t * 1.5)
            col = np.array(shade) * tone
            src = np.zeros((hi2 - lo2, hi - lo, 4), np.float32)
            src[..., :3] = np.clip(col, 0, 1)
            src[..., 3] = a
            over(cv[lo2:hi2, lo:hi], src)
            px, py = nx, ny
        if flower:
            # foxtail seed head: a fluffy pale spike, widest in the middle
            tipx, tipy = px, py
            head_len = rng.uniform(26.0, 44.0) * s
            for f in range(18):
                t = f / 17.0
                fy = int(tipy - t * head_len)
                fx = int(tipx + np.sin(t * 2.6) * 3.0 * s + lean * 0.02)
                rr = (1.1 + np.sin(t * np.pi) * 3.4) * s * rng.uniform(0.92, 1.08)
                lo = int(fx - rr - 2)
                hi = int(fx + rr + 2)
                lo2 = int(fy - rr - 2)
                hi2 = int(fy + rr + 2)
                yy, xx = np.mgrid[lo2:hi2, lo:hi].astype(np.float32)
                d = np.hypot(xx - fx, yy - fy)
                a = np.clip((rr - d) * 1.1 + 0.45, 0.0, 1.0) * rng.uniform(0.55, 1.0)
                src = np.zeros((hi2 - lo2, hi - lo, 4), np.float32)
                src[..., :3] = np.array([0.66, 0.64, 0.50]) * rng.uniform(0.85, 1.08)
                src[..., 3] = a
                over(cv[lo2:hi2, lo:hi], src)
    return cv[pad:pad + size, pad:pad + size]


def preview_canopy(spr, path, n=26, size=420):
    from PIL import Image
    rng = np.random.default_rng(5)
    back = np.ones((size, size, 3), np.float32) * np.array([0.50, 0.56, 0.62], np.float32)
    for i in range(n):
        sc = rng.uniform(0.55, 0.95)
        w = int(spr.shape[1] * sc)
        img = Image.fromarray((np.clip(spr, 0, 1) * 255).astype(np.uint8), "RGBA")
        if sc != 1.0:
            img = img.resize((w, w), Image.LANCZOS)
        img = img.rotate(rng.uniform(0, 360), resample=Image.BICUBIC, expand=True)
        arr = np.asarray(img, np.float32) / 255.0
        x0 = int(rng.uniform(0, size - arr.shape[1]))
        y0 = int(rng.uniform(0, size - arr.shape[0]))
        dst = back[y0:y0 + arr.shape[0], x0:x0 + arr.shape[1]]
        dst[:] = arr[..., :3] * arr[..., 3:4] + dst * (1 - arr[..., 3:4])
    Image.fromarray((np.clip(back, 0, 1) * 255).astype(np.uint8)).save(path)
    print("  canopy preview ->", path)


def save(cv, path):
    from PIL import Image
    rgb = np.clip(cv[..., :3], 0, 1)
    a = np.clip(cv[..., 3:4], 0, 1)
    img = Image.fromarray((np.concatenate([rgb, a], -1) * 255).astype(np.uint8), "RGBA")
    img.save(path)
    print("  %-26s %s" % (path.split("/")[-1], img.size))


def preview(cv, path, bg=(0.36, 0.38, 0.34)):
    from PIL import Image
    h, w = cv.shape[:2]
    back = np.ones((h, w, 3), np.float32) * np.array(bg, np.float32)
    a = cv[..., 3:4]
    comp = cv[..., :3] * a + back * (1 - a)
    Image.fromarray((np.clip(comp, 0, 1) * 255).astype(np.uint8)).save(path)
    print("  preview ->", path)


if __name__ == "__main__":
    out = sys.argv[1] if len(sys.argv) > 1 else "game/textures"
    tmp = sys.argv[2] if len(sys.argv) > 2 else "/data/user/0/ai.antigem/files/home/tmp"
    import os
    os.makedirs(tmp, exist_ok=True)
    print("CHHAYA foliage cards ->", out)
    sprig = make_sprig(256)
    save(sprig, out + "/leaf_sprig.png")
    preview(sprig, tmp + "/sprig_preview.png")
    preview_canopy(sprig, tmp + "/canopy_preview.png")
    grass = make_grass(256)
    save(grass, out + "/grass_clump.png")
    preview(grass, tmp + "/grass_preview.png", bg=(0.30, 0.31, 0.28))
