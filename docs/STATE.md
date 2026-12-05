# CHHAYA — state (Day 1, 2026-12-05)

## Working agreement
The Godot editor belongs to the user. I never launch or drive it.
I use files, shell and `tools/check_gd.py`; the user presses Run when a visual
check is needed. Details in `WORKFLOW.md`.

## Done today
- **Version control.** Bare repo at `/data/user/0/ai.antigem/files/home/chhaya.git`,
  work tree `/storage/emulated/0/CHHAYA/game`, driven by the `git-chhaya` helper.
  (git cannot `getcwd()` inside `/storage/emulated/0` on this device.)
- **Capture harness.** `scripts/Capture.gd`, armed by `game/.capture`, writes seven
  fixed-pose PNGs plus `shots/perf.txt` and quits. Disarmed for now so a normal Run
  is a normal play session.
- **Static checker.** `tools/check_gd.py` — tab/space mixing, Variant `:=`,
  res:// case mismatches, duplicate funcs, bracket balance, class_name. Passing.
- **Performance budget.** `BUDGET.md` — 33.3 ms split, 300 draw-call ceiling.
- **Story.** `STORY_ENDING_v2.md` — Aarav burns the Ash-Seal instead of running;
  freed, he watches the next Witness enter Shaniwar Wada. Part 2 = rescue under a
  deadline, with the Keeper as a human antagonist.

## Waiting on one manual Run
The harness has never been executed. One Run with `.capture` present will produce
the seven reference frames and the first honest performance numbers.

## Next (no Godot needed)
1. Day 2: lock the enlarged Wada layout as data — outer bazaar street, second
   courtyard, bastion interiors, all walking distances — with the blockout written
   so it can be reviewed in one Run.
2. Content kit skeleton: reusable arch, jali, bracket, pillar, door, crenellation
   builders in `scripts/Kit.gd`, so Chapters II–IV are assembled, not sculpted.

## Still open for the user
- Target PC OS/GPU for the desktop build.
- Body style: modern tourist (current) vs period clothing.
- Image generation still unavailable (`Invalid credential`); all art stays procedural.
