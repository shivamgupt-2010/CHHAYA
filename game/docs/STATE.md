# CHHAYA — state

## Working agreement
The Godot editor belongs to the user. I never launch or drive it. Verification is
files, shell, `tools/check_gd.py` and `gdparse`/`gdlint`; the user presses **Run**
when they want to see the build. Details in `docs/WORKFLOW.md`.

## Current build

**The plan is Shaniwar Wada's.** Delhi Darwaja at z = 0 with its round bastions,
the processional axis through the forecourt, the inner gate range, the main court,
the ruined Diwan-e-Aam and the south palace, gardens and arcades. No invented
bazaar canyon, no surrounding city street: the fort is the set.

- **Walkable.** Ground, fort floor, gate passage, forecourt, inner gate, court,
  Diwan plinth, south palace and every stair have collision. The player spawns
  from `World.spawn_point` and respawns there if they fall below −18 m.
- **Lighting.** `wada_day` is the default: sun at 50° elevation from the north-east,
  blue sky with fair-weather cumulus, thin haze, no torch by default.
- **Full body.** `Body.gd` builds a fully visible body (hands, forearms, thighs,
  shins) under a yaw pivot; the head is hidden in first person.
- **No harness.** The old `.capture` fixed-pose harness was removed so the map can
  be walked freely. Baseline it recorded once: 15–26 fps on a Mali-G57, 33–204
  draws, 350–420k prims, ~200 MB video memory.

## Art pipeline (all procedural)

| Asset | Generator | Notes |
| --- | --- | --- |
| Stone, plaster, wood, iron, bark | `tools/gen_textures.py` | 1024² PBR sets (bark 512²) |
| Sky panoramas | `tools/gen_sky.py` | 2048×1024 equirect, `SKY_ONLY=day` |
| Leaf sprays, grass clumps | `tools/gen_leafs.py` | 256² alpha cards |
| Canopy, grass, ground leaves | `World.gd` + `shaders/leaf.gdshader` | merged meshes, world-space sway |

The foliage cards are the important recent change: a canopy card is a spray of
about twenty leaves on a twig, so a crown reads as foliage instead of a handful of
large green flakes. Grass is a 256 px clump with foxtail seed heads. Bark has
lenticels and moss in the fissures. All three are generated, inspected as PNGs,
then imported with mipmaps.

## Ageing pass (the fort is old)

- Floor texture: stains removed; deep dark joints, moss in the joints, wandering
  cracks, crazing, per-flag tone variation.
- Floor geometry: 78 settled slabs and 14 lifted flags break the plane; half-buried
  rubble lies along the wall feet. All visual-only, no collision.
- Walls: cracks, moss colonies and damp courses in the stone; low moss cushions at
  the foot of the curtain walls.
- Street lamps: five-metre cast-iron lamps with a stepped base, fluted column,
  scroll brackets, glazed four-post lantern, pyramid cap and ball finial.

## Day 4 — photographic stone, clearer sky (2026-12-05)

- **The fort's stone is now a photograph.** The user supplied one image of
  weathered basalt blocks (`tools/refs/stone_blocks.png`); `tools/from_photo.py`
  makes it seamless, generates a separate **normal** map (unsharp height, deep
  joints, chipped faces, grain) and a **roughness** map (worn faces smooth,
  joints and moss matte, damp patches glossy), and writes
  `stone_blocks_{albedo,normal,rough}.png`. Walls, floor and the processional
  paving all use it through `Tex.blocks()`; the procedural stone remains the
  fallback.
- **Puddles.** Fourteen flat, irregular pools with a dielectric sky-reflecting
  material sit in the courts, matching the wet floor of the reference. They cost
  no collision and one draw each.
- **Sky.** The panorama generator was rebuilt: smaller domain warp (the old 46
  texels smeared every cloud), firmer cumulus edges with sub-texel erosion, a
  thickness-based lighting model for white crowns and blue-grey shoulders, a
  clean horizon fade, and a crisp sun disc drawn after the cloud deck with a
  tight corona. Day sky is deeper blue with fair-weather cumulus.
- **Atmosphere.** `wada_day` now runs 5.3 sun energy, sky-blue ambient, much
  thinner fog, lower aerial perspective and a sun-tinted glow threshold, so the
  court reads clear instead of milky.
- **Colour and distance (day 4, feedback pass).** The day preset was pushing a
  5.3 sun into ACES; bright stone and foliage were being desaturated toward
  white. Sun 3.05, ambient 1.15, exposure 1.06, contrast 1.02, saturation 1.18,
  glow threshold 1.75. Mobile 3D scale raised 0.66 -> 0.82, FXAA off, mip bias
  -0.25, 8x anisotropy, and the grain/fringe/vignette reduced. Leaf spray
  palette lifted to the grass card's range.
- **Reference furniture.** A spoked bullock cart (torus rims, eight spokes,
  iron hub) stands by the gate, spare wheels lean on the stone, coopered
  barrels sit by the gate and under the arcades, and basalt planters full of
  weeds flank the inner gate. Dark carved teak corbels now bracket every arcade
  bay. All of it batches into the existing wood/iron/stone draws.

## Story and scope

- 8–15 hour dense first-person experience, "close to AAA" by craft rather than
  asset count; realistic Shaniwar Wada, hotels, trains, forts, Kuldhara.
- Ending v2 (`docs/STORY_ENDING_v2.md`): Aarav burns the Ash-Seal; the Witness is
  the seal; he wakes six months earlier in Pune and sees the next Witness. Part 2
  is a rescue under a deadline against a human Keeper.
- Companion 60–70 minute in-engine film, cut on beat onsets.

## Open for the user

- Target PC OS/GPU for the desktop build.
- Body style: modern tourist (current) vs period clothing.
- Image generation is unavailable (`Invalid credential`); all art stays procedural.
