# CHHAYA — performance budget

Measured on the target phone: vivo V2050, Mali-G57 MC3, Android 13.
This device is fill-rate bound, not vertex bound. Blended overdraw costs far
more than triangles, so the budget below is written in that order of priority.

## Frame budget — 33.3 ms (30 fps floor)

| Bucket | Budget | Notes |
|---|---|---|
| Shadow pass | 6 ms | one directional light, 2048 atlas, static geo only |
| Opaque pass | 12 ms | main cost |
| Transparent / additive | 5 ms | light shafts, flames, banners, glass |
| Post FX | 4 ms | grain, vignette, CA, grade — one full-screen pass |
| CPU (script, physics) | 4 ms | 60 Hz physics, few bodies |
| Headroom | 2 ms | never spend this |

## Ceilings

| Metric | Budget | Hard limit |
|---|---|---|
| Draw calls | 300 | 380 |
| Primitives | 350k | 500k |
| Visible lights | 8 | 12 |
| Shadowed lights | 2 | 3 |
| 3D render scale | 0.72 | 0.62 min |
| Video memory | 220 MB | 300 MB |

## Rules that follow from the device

1. **One shadow-casting directional light.** Point lights get shadows only in
   scripted close-ups. Every torch beyond that is unshadowed.
2. **Bake static light.** Arcades and the hall must read from baked bounce, not
   from added omni lights. Every "just one more fill light" is a 1–2 ms tax.
3. **Overdraw is the enemy.** Light shafts and fog cards are drawn last, kept
   small, and never stacked three deep. Four shafts is the cap.
4. **MultiMesh everything repeated** — crenellations, pillars, jali, balusters.
   These are one draw call each group instead of dozens.
5. **Occlusion culling on by default** in the finished levels; the courtyard is
   enclosed, which makes it very effective.
6. **LODs at 18 m / 40 m** for anything with more than 800 triangles.
7. **Textures 1024² max** for tiling materials, 2048² only for the hero normal map.
   Procedural textures are generated once and cached to disk.

## How this is checked

`res://.capture` + Run → `res://shots/perf.txt` gives average fps, draw calls,
primitives, objects and video memory for seven fixed poses. Any build that
misses the ceiling on `02_courtyard` or `03_hall` does not move forward.
