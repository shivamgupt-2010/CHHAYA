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
