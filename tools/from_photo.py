#!/usr/bin/env python3
"""CHHAYA — turn the user's stone photograph into game textures.

The user supplied one real photograph of weathered basalt blocks. This script
makes it tileable, derives a normal map from its luminance and a roughness map
that reads moss as rough and polished stone as smooth, and writes the three
maps the engine loads.

The tile is made seamless by rolling the image half a tile (so the original
frame edges become the centre) and repairing the centre cross with a
slightly-shifted copy: both copies come from the same photograph, so the
blocks agree, and the blend is too soft to read as a seam. A 2x2 mirror is
guaranteed seamless too, but it leaves an obvious kaleidoscope on a wall.

Usage: python3 tools/from_photo.py [out_dir]
"""
import os
import sys

import numpy as np
from PIL import Image

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from gen_textures import fbm, normal_from_height, blur, save, smoothstep  # noqa: E402

SRC = os.path.join(os.path.dirname(os.path.abspath(__file__)), "refs", "stone_blocks.png")
S = 1024


def load_square() -> np.ndarray:
    img = Image.open(SRC).convert("RGB")
    w, h = img.size
    s = min(w, h)
    # central square, so the strongest perspective at the frame edges is gone
    img = img.crop(((w - s) // 2, 0, (w + s) // 2, s))
    return np.asarray(img).astype(np.float32) / 255.0


def seamless_tile(a: np.ndarray) -> np.ndarray:
    """Roll the photo by half a tile and heal the centre cross.

    After the roll the outer edges are continuous (they came from the middle
    of the photo); only the cross at the centre is a seam. A copy shifted by a
    fraction of a block is blended over that cross, which hides it without
    introducing mirror symmetry.
    """
    n = a.shape[0]
    b = np.roll(a, (n // 2, n // 2), axis=(0, 1))
    c = np.roll(a, (n // 2 + max(24, n // 14), n // 2 + max(24, n // 14)), axis=(0, 1))
    yy, xx = np.mgrid[0:n, 0:n].astype(np.float32)
    sx = n * 0.085
    mx = np.exp(-((xx - n * 0.5) ** 2) / (2.0 * sx * sx))
    my = np.exp(-((yy - n * 0.5) ** 2) / (2.0 * sx * sx))
    mask = np.clip(mx + my, 0.0, 1.0)[..., None]
    return b * (1.0 - mask) + c * mask


def main():
    out = sys.argv[1] if len(sys.argv) > 1 else "game/textures"
    os.makedirs(out, exist_ok=True)

    a = load_square()
    img = Image.fromarray((np.clip(a, 0, 1) * 255.0 + 0.5).astype(np.uint8))
    img = img.resize((S, S), Image.LANCZOS)
    a = np.asarray(img).astype(np.float32) / 255.0
    col = seamless_tile(a)

    # keep the photo's colour but lift the mids a touch: the in-game sun and sky
    # will do the contrast, and a texture already baked to full contrast looks
    # like a decal under dynamic light
    col = np.clip((col - 0.5) * 0.94 + 0.5, 0.0, 1.0)

    lum = col[..., 0] * 0.299 + col[..., 1] * 0.587 + col[..., 2] * 0.114
    # Relief: the photo carries its own shading, so an unsharp pass is what
    # gives the normal map real depth. The joints and chipped edges become
    # recesses; the flat faces stay flat; a fine noise adds the grain that the
    # blocks have lost to two centuries of feet.
    height = blur(lum, 1)
    height = height + (lum - blur(lum, 4)) * 1.6
    height = np.clip(height + (fbm((S, S), 2.2, 71) - 0.5) * 0.055, 0.0, 1.0)
    normal = normal_from_height(height, 5.2)

    # Roughness: stone faces are worn smooth by weather and feet (0.5-0.65),
    # joints and moss are matte (0.85-0.95). A broad damp field gives the
    # surface somewhere to catch the sky, which is what makes it read wet.
    green = col[..., 1] - (col[..., 0] + col[..., 2]) * 0.5
    moss = np.clip(green * 2.6, 0.0, 1.0)
    damp = smoothstep(0.48, 0.72, blur(fbm((S, S), 1.5, 73), 14))
    rough = 0.64 - 0.20 * smoothstep(0.18, 0.62, lum) + moss * 0.26
    rough = rough * (1.0 - damp * 0.55) + 0.18 * damp * 0.55
    rough = np.clip(rough + (fbm((S, S), 2.6, 72) - 0.5) * 0.10, 0.18, 0.98)

    save("stone_blocks_albedo.png", col, out)
    save("stone_blocks_normal.png", normal, out)
    save("stone_blocks_rough.png", np.stack([rough] * 3, -1), out)


if __name__ == "__main__":
    main()
