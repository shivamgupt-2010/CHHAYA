# CHHAYA — Godot project

Godot 4.7.2 stable · Mobile renderer · landscape · 1280×720 base

## Run it

1. Open **Godot 4.7.2** and import `game/project.godot` (this folder).
2. Let the editor import `textures/` (first open only).
3. Press **Run**.

There is no capture harness: the game boots straight into the approach to the
Wada, fades in, and you can walk.

## What you should see

The real Shaniwar Wada plan: the Delhi Darwaja with its round bastions, the
causeway with cast-iron lamps and wild grass, the forecourt, the inner gate, the
great court under the banyan, the ruined Diwan-e-Aam and the south palace. It is
daylight — high sun, fair-weather cumulus, haze in the distance. Your own body is
visible: hands, forearms, thighs and shins.

## Controls

**Phone:** left half of the screen is a joystick (appears where you press), right
half looks.
**Desktop:** `WASD` + mouse. `Shift` run. `Ctrl`/`C` crouch. `Space` jump.
`F` torch. `E` interact. `Esc` release the mouse.

## Files

| path | what it does |
| --- | --- |
| `Main.tscn`, `scripts/Main.gd` | bootstrap: quality tier, world, player, post FX, HUD |
| `scripts/World.gd` | the whole Wada: plan, materials, props, trees, grass, sky hooks |
| `scripts/Player.gd` | movement, stepping, touch controls, respawn |
| `scripts/Body.gd` | visible first-person body and torch |
| `scripts/Weather.gd` | authored weather presets, `wada_day` by default |
| `scripts/Tex.gd` | runtime texture library and disk-map loader |
| `shaders/` | post FX and the leaf/grass card shader |
| `textures/` | generated PBR maps and sky panoramas |
| `docs/` | layout notes, story, weather sheet, state and workflow |

## Assets

Everything is procedural except the fort's stone, which is the user's own
photograph (`tools/refs/stone_blocks.png`). Regenerate from the repo root:

```sh
python3 tools/from_photo.py game/textures
python3 tools/gen_textures.py game/textures
python3 tools/gen_leafs.py game/textures
SKY_ONLY=day python3 tools/gen_sky.py game/textures
python3 tools/check_gd.py game
```
