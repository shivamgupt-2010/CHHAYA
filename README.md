# CHHAYA — Day 1 build

Godot 4.5 · Mobile renderer · landscape

## Run it

1. Open the Godot editor on the phone.
2. **Import** → browse to `/storage/emulated/0/CHHAYA/game` → select `project.godot`.
3. Press **Play** (▶).

If Godot asks about importing assets, say yes.

## What you should see

A stone hall with pillars, a teak gate at the far end, low warm sun raking across the floor,
fog in the depth, and **your own body** — thighs, shins and forearms — with a torch in your right hand.

## Controls

**Phone:** left half of the screen = joystick (appears where you press). Right half = look.
**Desktop:** WASD + mouse. Shift = run. Ctrl/C = crouch. Space = jump. Esc = release mouse.

## Files

| file | what it does |
|---|---|
| `Main.tscn` | root scene |
| `scripts/Main.gd` | builds the world: materials, sun, fog, hall, pillars, props |
| `Player.tscn` | player scene |
| `scripts/Player.gd` | movement, visible body, gait, torch, touch controls |

Everything is generated in code. There are no models or textures yet — the point of
Day 1 is that the *feel* (scale, light, gait, torch) is right before any art is added.

## Known gaps (coming next)

- no baked lighting yet — that is what will make the stone feel heavy
- materials are noise-tinted, not authored
- no audio at all
- no interaction / doors / puzzles
- no save system

## If it errors

Send me the **exact red text** from the Output panel. Do not fix it yourself —
one session of guessing costs us a day.
