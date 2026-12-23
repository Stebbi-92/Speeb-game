#!/usr/bin/env python3
"""Moves the test hooks (every `func debug_*`, with its doc comment) out of world/wasteland.gd into
world/wasteland_tests.gd (class WastelandTests extends Wasteland), word for word and in the same order.
levels/wasteland.gd extends WastelandTests, so call=debug_x reaches them as before.

Safe to run again: a hook still (or newly) in wasteland.gd is moved to the end of the tests' file.
A branch that added a hook to wasteland.gd and conflicts with main after the move: keep the hook in the
merge, then run this.     Usage: python3 tools/split_tests.py
"""
import os
import re
import sys

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
SRC = os.path.join(ROOT, "world", "wasteland.gd")
DST = os.path.join(ROOT, "world", "wasteland_tests.gd")
LEAF = os.path.join(ROOT, "levels", "wasteland.gd")

HEAD = '''class_name WastelandTests
extends Wasteland
## The waste's test hooks: every debug_* the headless checks call (tools/test.sh: call=debug_x). Moved out
## of world/wasteland.gd word for word (tools/split_tests.py); levels/wasteland.gd extends this, so each still
## sees all of Wasteland as its own. Nothing here runs in play: the game never calls a debug_* itself.
## New test hooks go here, not in wasteland.gd.
'''

# A top-level line that ends whatever came before it (a function's body runs until one of these)
TOP = re.compile(r"^(static func |func |var |const |static var |@|class |signal |enum |# [-=]{4,}|#region|#endregion)")
FUNC = re.compile(r"^(?:static )?func (\w+)")


def blocks(lines):
    """Splits a script into top-level pieces: (name or None, [lines]). A function's piece takes the
    doc comments (##) and annotations just above it, and the blank lines after it."""
    out = []
    cur_name, cur = None, []
    i = 0
    n = len(lines)
    while i < n:
        line = lines[i]
        if TOP.match(line) or (line.startswith("##") and _doc_leads_func(lines, i)):
            # The doc comments and annotations that lead into a function start its piece
            j = i
            while j < n and (lines[j].startswith("##") or lines[j].startswith("@")):
                j += 1
            m = FUNC.match(lines[j]) if j < n else None
            if cur:
                out.append((cur_name, cur))
            cur_name, cur = (m.group(1) if m else None), []
            if m:
                cur.extend(lines[i:j + 1])
                i = j + 1
                continue
        cur.append(line)
        i += 1
    if cur:
        out.append((cur_name, cur))
    return out


def _doc_leads_func(lines, i):
    # Only a run of ## right after a blank line (or the file's start) is a function's doc comment
    if i > 0 and lines[i - 1].strip() != "" and not lines[i - 1].startswith("##"):
        return False
    if i > 0 and lines[i - 1].startswith("##"):
        return False
    j = i
    while j < len(lines) and (lines[j].startswith("##") or lines[j].startswith("@")):
        j += 1
    return j < len(lines) and FUNC.match(lines[j]) is not None


def main():
    src = open(SRC, encoding="utf-8").read().split("\n")
    pieces = blocks(src)
    keep, move = [], []
    for name, ls in pieces:
        (move if name and name.startswith("debug_") else keep).append(ls)
    if not move:
        print("no test hooks left in world/wasteland.gd")
        return 0
    # Each moved hook ends with exactly two blank lines, as the scripts are written
    moved = []
    for ls in move:
        body = list(ls)
        while body and body[-1].strip() == "":
            body.pop()
        moved.extend(body + ["", ""])
    kept = [l for ls in keep for l in ls]
    while len(kept) > 1 and kept[-1] == "" and kept[-2] == "":
        kept.pop()
    if os.path.exists(DST):
        have = open(DST, encoding="utf-8").read().rstrip("\n").split("\n")
        out = have + ["", ""] + moved
    else:
        out = HEAD.rstrip("\n").split("\n") + ["", ""] + moved
    while out and out[-1] == "":
        out.pop()
    open(DST, "w", encoding="utf-8").write("\n".join(out) + "\n")
    open(SRC, "w", encoding="utf-8").write("\n".join(kept))
    leaf = open(LEAF, encoding="utf-8").read()
    if leaf.startswith("extends Wasteland\n"):
        open(LEAF, "w", encoding="utf-8").write(leaf.replace("extends Wasteland\n", "extends WastelandTests\n", 1))
    print("moved %d test hooks (%d lines): wasteland.gd %d -> %d lines" % (
        len(move), sum(len(ls) for ls in move), len(src), len(kept)))
    return 0


if __name__ == "__main__":
    sys.exit(main())
