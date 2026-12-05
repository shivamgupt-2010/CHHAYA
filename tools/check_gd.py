#!/usr/bin/env python3
"""Static checker for the CHHAYA GDScript project.

We cannot run Godot from this sandbox (no engine binary, and the phone's editor
belongs to the user), so this catches the failure modes that have actually bitten
us, before the project is opened:

  1. mixed tabs/spaces in indentation
  2. `:=` inferring from a Variant-returning builtin (hard parse error in 4.7)
  3. res:// paths whose exact letter case does not exist on disk
     (Android storage is case-insensitive, Godot's loader is not)
  4. duplicate function names in one file
  5. unbalanced brackets outside strings and comments
  6. class_name declarations (we use preload everywhere; a stale class cache
     turns these into "hides a global script class" parse errors)

Usage:  python3 tools/check_gd.py [project_dir]
Exit code 1 if anything is found.
"""
import os
import re
import sys

VARIANT_BUILTINS = {
    "clamp", "clampf", "max", "maxf", "min", "minf", "abs", "absf", "sign",
    "signf", "round", "roundf", "floor", "floorf", "ceil", "ceilf", "pow",
    "lerp", "lerpf", "inverse_lerp", "remap", "move_toward", "wrap", "wrapf",
    "snapped", "snappedf", "randf_range", "randi_range", "ease", "smoothstep",
}
# clampf/maxf/... return float and are safe, but the untyped Variant versions
# return Variant in 4.7, so anything in this set is worth flagging.
SAFE_SUFFIX = {"clampf", "maxf", "minf", "absf", "signf", "roundf", "floorf",
               "ceilf", "lerpf", "wrapf", "snappedf"}


def strip_code(line, in_block):
    """Blank out strings and comments, keeping structure for bracket counting."""
    out = []
    i = 0
    n = len(line)
    while i < n:
        if in_block:
            end = line.find('"""', i)
            if end == -1:
                return "".join(out), True
            i = end + 3
            in_block = False
            continue
        ch = line[i]
        if ch == "#":
            break
        if line.startswith('"""', i):
            in_block = True
            i += 3
            continue
        if ch in "\"'":
            quote = ch
            i += 1
            while i < n:
                if line[i] == "\\":
                    i += 2
                    continue
                if line[i] == quote:
                    i += 1
                    break
                i += 1
            out.append(" ")
            continue
        out.append(ch)
        i += 1
    return "".join(out), in_block


def real_files(root):
    """Every path relative to root, with exact case."""
    found = set()
    for dirpath, dirnames, filenames in os.walk(root):
        if ".godot" in dirpath.split(os.sep):
            continue
        for name in filenames:
            full = os.path.join(dirpath, name)
            found.add(os.path.relpath(full, root).replace(os.sep, "/"))
    return found


def case_exact_exists(root, rel, index):
    """True if every component of rel matches an entry on disk by exact case."""
    current = root
    for part in rel.split("/"):
        if part == "":
            continue
        try:
            entries = os.listdir(current)
        except OSError:
            return False
        if part not in entries:
            return False
        current = os.path.join(current, part)
    return True


def main():
    root = sys.argv[1] if len(sys.argv) > 1 else "."
    root = os.path.abspath(root)
    problems = []

    for dirpath, dirnames, filenames in os.walk(root):
        dirnames[:] = [d for d in dirnames if d != ".godot"]
        for name in sorted(filenames):
            if not name.endswith(".gd"):
                continue
            path = os.path.join(dirpath, name)
            rel = os.path.relpath(path, root)
            try:
                text = open(path, encoding="utf-8").read()
            except OSError as exc:
                problems.append((rel, 0, "cannot read: %s" % exc))
                continue

            funcs = {}
            in_block = False
            depth = 0

            for number, line in enumerate(text.splitlines(), 1):
                raw = line
                code, in_block = strip_code(line, in_block)

                # 1. indentation
                lead = raw[: len(raw) - len(raw.lstrip())]
                if " " in lead and "\t" in lead:
                    problems.append((rel, number, "mixed tabs and spaces in indent"))

                stripped = code.strip()
                if not stripped:
                    continue

                # 2. Variant inference
                m = re.match(r"\s*(?:var|const)\s+(\w+)\s*:=\s*(.+)$", code)
                if m:
                    ident, rhs = m.group(1), m.group(2).strip()
                    call = re.match(r"([A-Za-z_]\w*)\s*\(", rhs)
                    if call and call.group(1) in VARIANT_BUILTINS \
                            and call.group(1) not in SAFE_SUFFIX:
                        problems.append((rel, number,
                            "`:=` from %s() returns Variant; annotate as float"
                            % call.group(1)))
                    elif re.match(r"[A-Za-z_]\w*\s*\[", rhs) or rhs.startswith("["):
                        problems.append((rel, number,
                            "`:=` from an index expression; annotate the type"))
                    elif re.match(r"[A-Za-z_]\w*\.get\(", rhs):
                        problems.append((rel, number,
                            "`:=` from .get(); annotate the type"))

                # 4. duplicate functions
                fm = re.match(r"\s*func\s+([A-Za-z_]\w*)\s*\(", code)
                if fm:
                    fname = fm.group(1)
                    if fname in funcs:
                        problems.append((rel, number,
                            "duplicate function `%s` (first at line %d)"
                            % (fname, funcs[fname])))
                    else:
                        funcs[fname] = number

                # 6. class_name
                if re.match(r"\s*class_name\s+\w+", code):
                    problems.append((rel, number,
                        "class_name found; project uses preload (stale cache risk)"))

                # 3. res:// references, exact case
                for ref in re.findall(r"res://([A-Za-z0-9_./\-]+)", code):
                    if not case_exact_exists(root, ref, None):
                        problems.append((rel, number,
                            "res://%s does not exist with that exact case" % ref))

                # 5. brackets
                for ch in stripped:
                    if ch in "([{":
                        depth += 1
                    elif ch in ")]}":
                        depth -= 1
                        if depth < 0:
                            problems.append((rel, number, "unbalanced closing bracket"))
                            depth = 0
            if depth != 0:
                problems.append((rel, 0, "%d unclosed bracket(s) at end of file" % depth))

    if not problems:
        print("OK: no issues found in %d script(s)" % sum(
            1 for d, _, fs in os.walk(root) for f in fs if f.endswith(".gd")))
        return 0

    for rel, number, msg in problems:
        print("%s:%d: %s" % (rel, number, msg))
    print("\n%d issue(s)" % len(problems))
    return 1


if __name__ == "__main__":
    sys.exit(main())
