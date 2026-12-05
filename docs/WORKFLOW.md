# CHHAYA — working agreement

## Hard rule: the Godot editor is the user's

I do not launch, tap, script or drive the Godot app on the phone. Not the project
manager, not the editor, not the Run button, not input injection into the game.
That is the user's tool. If a change needs the engine to run, it waits for them.

Everything I need is available without it:

- file editing in `/storage/emulated/0/CHHAYA/game`
- the Linux shell in the sandbox (python3, git, ffmpeg, PIL)
- `tools/check_gd.py` — static checks for the parse errors that have bitten us
- the capture harness, which the *user* starts with one tap and which writes
  evidence to disk that I can read afterwards

## The verification loop

1. I write code and run `python3 tools/check_gd.py game`.
2. When a visual or performance check is needed, I create `game/.capture` and say
   "ready when you are".
3. The user presses **Run** once. The game teleports through seven fixed poses,
   saves seven PNGs and `perf.txt`, then quits by itself.
4. I read `game/shots/` and delete `.capture` again.
5. Anything that fails is fixed in code, and we repeat.

Same poses every time, so two builds can be compared honestly. No swipes, no
timed screenshots, no input into the game.

## Static checks

`check_gd.py` flags:
- mixed tabs and spaces in indentation
- `:=` inferring from Variant-returning builtins (`clamp`, `max`, `min`, …)
- `res://` paths that do not exist with the exact letter case
- duplicate function names
- unbalanced brackets
- `class_name` declarations (the project uses `preload` deliberately)

It cannot prove the code runs. It only removes the cheap, stupid failures so the
user's next Run is more likely to be a real test instead of a parse error.

## Version control

The repo is bare at `/data/user/0/ai.antigem/files/home/chhaya.git` with the work
tree at `/storage/emulated/0/CHHAYA/game`, because git cannot call `getcwd()`
inside `/storage/emulated/0` on this device. Always commit through:

    /data/user/0/ai.antigem/files/home/git-chhaya status
    /data/user/0/ai.antigem/files/home/git-chhaya commit -m "..."

## Never touch

- `CHHAYA_The_Lore_of_Ashes_GDD*.pdf` and `gdd_main.txt` (read-only sources)
- `/storage/emulated/0/Documents/game/` (the user's old Godot 4.5 project)
