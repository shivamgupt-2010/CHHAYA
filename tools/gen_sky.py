#!/usr/bin/env python3
"""CHHAYA — equirectangular sky panoramas.

A sky is a *cloud deck seen in perspective*, not a gradient with smears on it.
This builds a tileable cloud heightfield on a plane, lights it from the sun with
a real normal and a self-shadow pass, then projects it onto the sphere through
1/tan(elevation). The formations therefore converge towards the horizon and
grow overhead exactly as a real deck does.

Godot mapping (PanoramaSkyMaterial):
    phi = atan2(dir.z, dir.x), theta = acos(dir.y)
    u = phi / (2*pi), v = theta / pi      (v = 0 zenith, v = 1 nadir)
    (x, y, z) = (sin(theta)cos(phi), cos(theta), sin(theta)sin(phi))

Output: game/textures/sky_{golden,day,overcast,night}.png

Usage: python3 tools/gen_sky.py [out_dir]
"""
import os
import sys

import numpy as np
from PIL import Image

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from gen_textures import fbm, smoothstep, blur  # noqa: E402

import os as _os
W = int(_os.environ.get("SKY_W", 2048))
H = int(_os.environ.get("SKY_H", 1024))
CS = 768          # cloud heightfield resolution
DECK = 900.0      # cloud base height in texture units (sets the perspective)


# --------------------------------------------------------------- sampling

def sample(n, px, py):
    """Bilinear sample of a tileable field at arbitrary coordinates."""
    N = n.shape[0]
    x0 = np.floor(px)
    y0 = np.floor(py)
    fx = (px - x0).astype(np.float32)
    fy = (py - y0).astype(np.float32)
    i0 = x0.astype(np.int64) % N
    i1 = (i0 + 1) % N
    j0 = y0.astype(np.int64) % N
    j1 = (j0 + 1) % N
    a = n[j0, i0]
    b = n[j0, i1]
    c = n[j1, i0]
    d = n[j1, i1]
    top = a * (1.0 - fx) + b * fx
    bot = c * (1.0 - fx) + d * fx
    return top * (1.0 - fy) + bot * fy


def grid():
    u = (np.arange(W, dtype=np.float32) + 0.5) / W
    v = (np.arange(H, dtype=np.float32) + 0.5) / H
    phi = (u * 2.0 * np.pi - np.pi)[None, :]
    theta = (v * np.pi)[:, None]
    st = np.sin(theta)
    x = st * np.cos(phi)
    z = st * np.sin(phi)
    y = np.broadcast_to(np.cos(theta), (H, W))
    elev = (np.pi * 0.5 - theta)
    return x, y, z, phi, theta, elev


def cloud_field(seed, detail=0.55):
    """A tileable cumulus heightfield.

    Three octaves build the billows; a *small* domain warp rounds the larger
    shapes without smearing them. The previous version warped by 46 texels on a
    768-texel field, which turned every cloud into a smear — that is the milky
    look this replaces.
    """
    base = fbm((CS, CS), 2.60, seed)
    mid = fbm((CS, CS), 2.05, seed + 3)
    fine = fbm((CS, CS), 1.55, seed + 7)
    micro = fbm((CS, CS), 1.10, seed + 9)
    h = base * 0.50 + mid * 0.27 + fine * (0.15 + 0.08 * detail) + micro * 0.08 * detail
    # domain warp, small enough to keep edges readable
    warp = 12.0 + 18.0 * detail
    wx = (fbm((CS, CS), 2.2, seed + 11) - 0.5) * warp
    wy = (fbm((CS, CS), 2.2, seed + 12) - 0.5) * warp
    yy, xx = np.mgrid[0:CS, 0:CS]
    warped = h[(yy + wy.astype(np.int64)) % CS, (xx + wx.astype(np.int64)) % CS]
    warped = warped * 0.90 + h * 0.10
    return (warped - warped.min()) / max(warped.max() - warped.min(), 1e-6)


def deck(phi, elev_rad, sun_az, sun_elev, cover=0.45, seed=80,
         lit=(1.0, 0.93, 0.84), shade=(0.42, 0.45, 0.54),
         softness=0.012, bump=38.0, detail=0.55, alt=1.0, zoom=1.0):
    """Cumulus deck. Returns (rgb, alpha) on the panorama grid."""
    e = np.clip(elev_rad, 0.0, np.pi * 0.5)
    # distance along the ground to the cloud base
    d = (DECK * alt) / np.maximum(np.tan(np.clip(e, 0.006, np.pi * 0.5 - 0.002)), 0.006)
    d = np.clip(d, 0.0, DECK * alt * 40.0)

    px = d * np.cos(phi) / DECK * zoom
    py = d * np.sin(phi) / DECK * zoom

    hf = cloud_field(seed, detail)
    h0 = sample(hf, px, py)
    # billows: lift the tops, flatten the bases, so the silhouettes are
    # domes rather than grey blobs
    h0 = np.clip((h0 - 0.5) * (1.55 + 0.45 * detail) + 0.5, 0.0, 1.0)
    # sub-texel erosion: a second sample at a finer scale bites the outline so
    # cloud edges are ragged instead of a soft airbrushed fade
    er = sample(hf, px * 3.1 + 37.0, py * 3.1 + 19.0)
    hh = np.clip(h0 + (er - 0.5) * 0.22, 0.0, 1.0)
    # coverage from a quantile, so `cover` means what it says
    thr = float(np.quantile(h0, 1.0 - cover))

    # analytic-ish normal from the heightfield
    eps = 0.020
    hx = sample(hf, px + eps, py) - sample(hf, px - eps, py)
    hz = sample(hf, px, py + eps) - sample(hf, px, py - eps)
    nx = -hx * bump
    nz = -hz * bump
    ny = np.ones_like(h0)
    ln = np.sqrt(nx * nx + ny * ny + nz * nz)
    nx, ny, nz = nx / ln, ny / ln, nz / ln

    se = np.radians(sun_elev)
    sa = np.radians(sun_az)
    lx = np.cos(se) * np.cos(sa)
    ly = np.sin(se)
    lz = np.cos(se) * np.sin(sa)
    lam = np.clip(nx * lx + ny * ly * 0.62 + nz * lz, 0.0, 1.0)

    # self-shadow: march a few steps towards the sun, ignore anything higher
    occ = np.zeros_like(h0)
    for k, step in enumerate((0.06, 0.13, 0.24, 0.40)):
        hs = sample(hf, px + lx * step * 8.0, py + lz * step * 8.0)
        occ = np.maximum(occ, smoothstep(0.035, 0.16, hs - h0 - step * 0.55))
    shadow = np.clip(1.0 - occ * 0.92, 0.0, 1.0)

    lit_k = np.clip(0.20 + 0.80 * np.sin(np.radians(max(sun_elev, 1.0))) ** 0.55, 0.12, 1.0)
    illum = np.clip((0.16 + 0.84 * lam) * (0.30 + 0.70 * shadow) * lit_k + 0.10, 0.0, 1.0)

    lc = np.array(lit, np.float32)
    sc = np.array(shade, np.float32)
    # Volume: a cumulus is white where it is thick and high, blue-grey where the
    # shoulder turns away. Thickness is height above the coverage threshold, so
    # every billow gets a bright crown and a shaded flank without needing a
    # second lighting model.
    thick = np.clip((hh - thr) / 0.30, 0.0, 1.0)
    crown = smoothstep(0.02, 0.28, thick)
    litk = np.clip(0.55 + 0.80 * lam * (0.50 + 0.50 * shadow), 0.0, 1.10)
    mixk = np.clip(crown * litk, 0.0, 1.0)
    col = sc[None, None, :] + (lc[None, None, :] - sc[None, None, :]) * mixk[..., None]

    # silver lining: thin cloud edges facing the sun are much brighter
    rim = smoothstep(0.55, 0.98, lam) * (1.0 - smoothstep(0.06, 0.45, thick)) * shadow
    col += (rim * 0.40)[..., None] * np.array([1.0, 0.93, 0.82], np.float32)

    # a nearly binary coverage mask: cumulus have firm edges, not fog banks
    cov = smoothstep(thr - softness * 0.55, thr + softness * 0.55, hh)
    # keep a little internal variation so the flat white tops are not plastic
    cov = np.clip(cov * (0.90 + 0.18 * h0), 0.0, 1.0)

    # fade out towards the zenith (you look *through* the deck up there) and
    # into the haze at the horizon
    band = smoothstep(0.006, 0.045, e) * (1.0 - smoothstep(1.20, 1.46, e))
    alpha = np.clip(cov * band, 0.0, 1.0)
    return col, alpha


def cirrus(phi, elev_rad, sun_az, sun_elev, colour, k=0.35, seed=90):
    """Thin high streaks, stretched along the wind, no self-shadow."""
    n = cloud_field(seed, 0.2)
    d = 4200.0 / np.maximum(np.tan(np.clip(elev_rad, 0.02, np.pi * 0.5 - 0.01)), 0.02)
    px = d * np.cos(phi) / 2600.0
    py = d * np.sin(phi) / 2600.0
    f = sample(n, px * 2.4, py * 0.7)
    band = smoothstep(0.035, 0.16, elev_rad) * (1.0 - smoothstep(0.85, 1.15, elev_rad))
    a = smoothstep(0.58, 0.80, f) * band * k
    # light them from the sun's side
    se = np.cos(np.radians(sun_elev))
    warm = np.clip(0.35 + 0.65 * se, 0.0, 1.0)
    col = np.array(colour, np.float32)[None, None, :] * (0.75 + 0.35 * warm)
    return col * np.ones((H, W, 1), np.float32), np.clip(a, 0.0, 1.0)


# --------------------------------------------------------------- scene

_ONLY = _os.environ.get("SKY_ONLY", "")


def make(name, out, zenith, horizon_warm, horizon_cool, ground,
         sun_col, sun_elev, sun_az, sun_power=1.0, cover=0.45, haze=0.35,
         stars=False, disc=1.0, lit_col=(1.0, 0.93, 0.84),
         shade_col=(0.42, 0.45, 0.54), cirrus_k=0.35, softness=0.012,
         zenith_pow=0.62, detail=0.55, ground_fade=0.10, alto=0.55,
         sun_disc_size=1.0):
    if _ONLY and _ONLY not in name:
        return
    x, y, z, phi, theta, elev = grid()
    e = elev

    # base gradient: azimuth-dependent near the horizon, so the sun's quarter is
    # warm and the far side is cool — the thing that reads as "sunset"
    sa = np.radians(sun_az)
    hx = x * np.cos(sa) + z * np.sin(sa)          # +1 towards the sun
    hz = np.clip(0.5 + 0.5 * hx, 0.0, 1.0)[..., None]
    hor = (np.array(horizon_cool, np.float32)[None, None, :] * (1.0 - hz)
           + np.array(horizon_warm, np.float32)[None, None, :] * hz)

    k = np.clip(np.sin(np.clip(e, 0.0, None)), 0.0, 1.0) ** zenith_pow
    zen = np.array(zenith, np.float32)
    col = hor * (1.0 - k[..., None]) + zen[None, None, :] * k[..., None]

    # sun glow + disc
    se = np.radians(sun_elev)
    svec = np.stack([np.cos(se) * np.cos(sa), np.sin(se), np.cos(se) * np.sin(sa)])
    ang = np.arccos(np.clip(x * svec[0] + y * svec[1] + z * svec[2], -1.0, 1.0))
    sc = np.array(sun_col, np.float32)
    glow = np.exp(-(ang ** 2) / (2.0 * 0.115 ** 2)) * 0.55
    wide = np.exp(-(ang ** 2) / (2.0 * 0.46 ** 2)) * 0.20
    col += sc * ((glow + wide) * sun_power)[..., None]

    # horizon haze band
    if haze > 0.0:
        b = np.exp(-(np.clip(e, 0.0, None) / 0.055) ** 2) * haze
        col += np.array([0.62, 0.40, 0.24], np.float32) * b[..., None]

    # high cirrus
    cc, ac = cirrus(phi, e, sun_az, sun_elev, (1.0, 0.94, 0.90), cirrus_k)
    col = col * (1.0 - ac[..., None]) + cc * ac[..., None]

    # main cumulus deck near the horizon
    cc, a = deck(phi, e, sun_az, sun_elev, cover=cover, lit=lit_col,
                 shade=shade_col, softness=softness, detail=detail)
    # aerial perspective: distant (near-horizon) cloud sits back into the haze
    ap = np.exp(-np.clip(e, 0.0, None) / 0.055)[..., None] * 0.30
    cc = cc * (1.0 - ap) + (hor * 0.92 + sc * 0.08) * ap
    col = col * (1.0 - a[..., None]) + cc * a[..., None]

    # altocumulus: a second, much higher deck. Smaller features overhead and a
    # sky that is not an empty cap when you look up.
    hc_lit = tuple(min(1.0, float(c) * 1.06 + 0.05) for c in lit_col)
    hc_shade = tuple(min(1.0, float(c) * 0.92 + 0.06) for c in shade_col)
    if alto > 0.0:
        ch, ah = deck(phi, e, sun_az, sun_elev, cover=cover * 0.42, lit=hc_lit,
                      shade=hc_shade, softness=0.040, detail=detail * 0.9,
                      alt=3.2, seed=140, zoom=2.8)
        ah = ah * smoothstep(0.16, 0.52, e) * alto
    else:
        ch, ah = np.zeros((1, 1, 3), np.float32), np.zeros((H, W), np.float32)
    col = col * (1.0 - ah[..., None]) + ch * ah[..., None]

    # sun disc, after the decks: on a fair-weather day the sun is *clear*,
    # a hard white point with a tight corona, not a smudge behind cloud
    core = 1.0 - smoothstep(0.0062 * sun_disc_size, 0.0082 * sun_disc_size, ang)
    corona = np.exp(-(ang ** 2) / (2.0 * 0.030 ** 2))
    col += sc[None, None, :] * ((core * 2.4 + corona * 1.05) * disc)[..., None]
    col += np.array([1.0, 0.985, 0.95], np.float32)[None, None, :] * (core * 1.2 * sun_power)[..., None]

    # ground hemisphere
    under = (e < 0.0)
    if np.any(under):
        t = np.clip((-e) / ground_fade, 0.0, 1.0)[..., None]
        g = np.array(ground, np.float32)
        base_h = (hor * 0.94 + g * 0.06)
        col = np.where(under[..., None], base_h * (1.0 - t) + g[None, None, :] * t, col)

    if stars:
        rng = np.random.default_rng(5)
        s = np.zeros((H, W), np.float32)
        n = 2600
        ys = rng.integers(0, int(H * 0.48), n)
        xs = rng.integers(0, W, n)
        mag = rng.uniform(0.15, 1.0, n) ** 3
        s[ys, xs] = mag
        s = np.roll(s, 1, 0) * 0.35 + s
        s = blur(s, 1)
        col += s[..., None] * np.clip(1.0 - e / 1.15, 0.0, 1.0)[..., None] * np.array([0.82, 0.86, 1.0], np.float32)

    # dither: stops 8-bit banding in the big gradients
    rng = np.random.default_rng(99)
    col += rng.normal(0.0, 0.0022, (H, W, 1)).astype(np.float32)

    col = np.clip(col, 0.0, 1.0)
    Image.fromarray((col * 255.0 + 0.5).astype(np.uint8)).save(
        os.path.join(out, name), optimize=True)
    print("  %-22s %s  cover=%.2f" % (name, (W, H), float(a.mean())))


def main():
    out = sys.argv[1] if len(sys.argv) > 1 else "game/textures"
    os.makedirs(out, exist_ok=True)
    print("CHHAYA skies ->", out)

    # ---- golden hour. Sun low behind the gate (azimuth 164° = light yaw -74).
    make("sky_golden.png", out,
         zenith=(0.095, 0.150, 0.315),
         horizon_warm=(0.980, 0.560, 0.290),
         horizon_cool=(0.300, 0.315, 0.440),
         ground=(0.150, 0.125, 0.105),
         sun_col=(1.00, 0.52, 0.20), sun_elev=9.0, sun_az=164.0,
         sun_power=1.15, cover=0.36, haze=0.34,
         lit_col=(1.00, 0.72, 0.52), shade_col=(0.30, 0.31, 0.42),
         cirrus_k=0.50, softness=0.030, zenith_pow=0.55, detail=0.60)

    # ---- clear high day. Sun overhead-ish (pune_hard_noon yaw 40 => az 50).
    make("sky_day.png", out,
         zenith=(0.075, 0.255, 0.620),
         horizon_warm=(0.820, 0.885, 0.965),
         horizon_cool=(0.500, 0.665, 0.895),
         ground=(0.255, 0.235, 0.205),
         sun_col=(1.00, 0.975, 0.910), sun_elev=50.0, sun_az=30.0,
         sun_power=0.95, cover=0.52, haze=0.05,
         lit_col=(1.00, 0.995, 0.985), shade_col=(0.475, 0.545, 0.680),
         cirrus_k=0.10, softness=0.011, zenith_pow=0.50, detail=0.90,
         alto=0.30, sun_disc_size=1.15)

    # ---- overcast. A flat, heavy, shadowless ceiling: Rakhgarh.
    make("sky_overcast.png", out,
         zenith=(0.335, 0.345, 0.365),
         horizon_warm=(0.560, 0.555, 0.545),
         horizon_cool=(0.500, 0.505, 0.520),
         ground=(0.190, 0.185, 0.175),
         sun_col=(0.80, 0.80, 0.80), sun_elev=34.0, sun_az=60.0,
         sun_power=0.0, cover=0.92, haze=0.0,
         lit_col=(0.660, 0.665, 0.680), shade_col=(0.365, 0.375, 0.400),
         cirrus_k=0.0, softness=0.075, zenith_pow=0.90, detail=0.35,
         ground_fade=0.16)

    # ---- night. Moon high (wada_night yaw 24 => az 66), stars out.
    make("sky_night.png", out,
         zenith=(0.006, 0.009, 0.028),
         horizon_warm=(0.055, 0.060, 0.100),
         horizon_cool=(0.035, 0.042, 0.080),
         ground=(0.014, 0.013, 0.012),
         sun_col=(0.62, 0.72, 1.00), sun_elev=38.0, sun_az=66.0,
         sun_power=0.45, cover=0.34, haze=0.10,
         lit_col=(0.235, 0.255, 0.340), shade_col=(0.035, 0.042, 0.070),
         stars=True, disc=0.45, cirrus_k=0.10, softness=0.032,
         zenith_pow=0.70, detail=0.50, ground_fade=0.14)


if __name__ == "__main__":
    main()
