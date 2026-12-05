# CHHAYA — state

## Working agreement
The Godot editor belongs to the user. I never launch or drive it.
I use files, shell and `tools/check_gd.py`; the user presses Run when a visual
check is needed. Details in `docs/WORKFLOW.md`.

## Day 1 — foundation (2026-12-05)
- **Version control.** Bare repo at `/data/user/0/ai.antigem/files/home/chhaya.git`,
  work tree `/storage/emulated/0/CHHAYA/game`, driven by the `git-chhaya` helper.
  (git cannot `getcwd()` inside `/storage/emulated/0` on this device.)
- **Capture harness.** `scripts/Capture.gd`, armed by `game/.capture`, writes fixed-
  pose PNGs plus `shots/perf.txt` and quits.
- **Static checker.** `tools/check_gd.py` — tab/space mixing, Variant `:=`,
  res:// case mismatches, duplicate funcs, bracket balance, class_name. Passing.
- **Performance budget.** `BUDGET.md` — 33.3 ms split, 300 draw-call ceiling.
- **Story.** `docs/STORY_ENDING_v2.md` — Aarav burns the Ash-Seal instead of running;
  freed, he watches the next Witness enter Shaniwar Wada. Part 2 = rescue under a
  deadline, with the Keeper as a human antagonist.
- **First real capture.** 7 poses, 22–31 fps, 159–386 draws, 20k–55k prims,
  123 MB video memory. Baseline recorded.

## Day 2 — the map gets its size (2026-12-05)
Built in `World.gd`, all procedural, no new assets:

- **Zone A, bazaar street.** 66 m of street from the gate court (z +31) to a
  torana at z +93: six frontages a side with stepped heights, dark shop doorways,
  shuttered windows, tilted cloth awnings, two bracket lamps, two trees, and an
  undetailed city block beyond the torana. Warm paving material, deliberately
  brighter than the fort so the gate reads as a step into shade.
- **Zone D, north court.** Reached only through a new door cut in the back wall of
  the Diwan-e-Aam: four steps down into an 8 m unlit neck, then a 50 × 37 m court
  with a five-pillar arcade, kitchen block, storerooms, a dead tank and a black
  stair mouth down to the channels. Cool stone, one cold lamp, no firelight.
- **The route works.** The hall was previously unclimbable — its plinth is a 1.2 m
  collider and every step was decoration. Added `_try_step()` to `Player.gd`
  (test_move probe, lift, advance) and made the hall, north-door and gallery steps
  solid. The gate, hall, gallery, north door and north court are now walkable.
- **Enlarged enclosure.** Ground 210 × 210, side walls z −70 … +38, north wall at
  z −70, outer curtain at z +38 opened with a 14 m mouth into the street.

## Waiting on one manual Run
`.capture` is armed. One Run produces 10 frames:

    01_street 02_gateway 03_spawn 04_courtyard 05_hall
    06_hall_back 07_wing 08_neck 09_north 10_body

and `shots/perf.txt`. That is the first look at the street, the doorway, the neck
and the north court, plus honest numbers for the bigger map.

## Next (no Godot needed)
1. Content kit: `scripts/Kit.gd` — reusable arch, jali, bracket, pillar, door,
   crenellation builders, so Chapters II–IV are assembled rather than sculpted.
2. Fill zones E/F (wing interiors) and the four bastions; they are still facades.
3. Draw-call pass: 386 at spawn is over the 300 ceiling. Batch static geometry per
   material before the wing interiors land.

## Still open for the user
- Target PC OS/GPU for the desktop build.
- Body style: modern tourist (current) vs period clothing.
- Image generation still unavailable (`Invalid credential`); all art stays procedural.
