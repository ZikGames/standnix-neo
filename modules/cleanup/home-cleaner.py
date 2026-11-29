#!/usr/bin/env python3
"""Cleanup of hidden files and folders in the home directory based on a keep list.

Only touches top-level hidden entries (names starting with a dot) and everything inside them.
Visible folders (~/games, ~/Documents, ~/standnix, etc.) are never touched.

Rules: a path in keep is preserved entirely (except for subpaths in drop), parents of such paths
are traversed recursively, everything else is deleted. Symbolic links are removed as links,
they are not followed, and filesystem boundaries are not crossed.
"""
import glob
import json
import os
import shutil
import sys

cfg = json.load(open(sys.argv[1], encoding="utf-8"))
home = cfg["home"].rstrip("/")
dry = bool(cfg["dryRun"])


def norm(p):
    p = p.strip().strip("/")
    while p.startswith("./"):
        p = p[2:]
    if not p or p.startswith("..") or "/../" in p or p.endswith("/.."):
        raise SystemExit(f"invalid path in config: {p!r}")
    return p


keep = sorted({norm(p) for p in cfg["keep"]})
drop = sorted({norm(p) for p in cfg["drop"]})
links = {norm(k): norm(v) for k, v in cfg["links"].items()}

if not os.path.isabs(home) or home in ("", "/") or home.count("/") < 2:
    raise SystemExit(f"suspicious home directory: {home!r}")
if not os.path.isdir(home):
    raise SystemExit(f"no directory {home}")
if not keep:
    raise SystemExit("keep list is empty: refusing to delete everything")

home_dev = os.lstat(home).st_dev


def is_kept(rel):
    return any(rel == k or rel.startswith(k + "/") for k in keep)


def is_ancestor(rel):
    return any(k.startswith(rel + "/") for k in keep)


def size_of(path):
    total = 0
    try:
        st = os.lstat(path)
    except OSError:
        return 0
    total += st.st_blocks * 512
    if os.path.isdir(path) and not os.path.islink(path):
        for root, dirs, files in os.walk(path, followlinks=False):
            for name in dirs + files:
                try:
                    total += os.lstat(os.path.join(root, name)).st_blocks * 512
                except OSError:
                    pass
    return total


removed = []  # (rel, size)
skipped = []


def remove(rel):
    path = os.path.join(home, rel)
    try:
        st = os.lstat(path)
    except FileNotFoundError:
        return
    if st.st_dev != home_dev:
        skipped.append((rel, "different filesystem or mount point"))
        return
    size = size_of(path)
    removed.append((rel, size))
    if dry:
        return
    try:
        if os.path.isdir(path) and not os.path.islink(path):
            shutil.rmtree(path, onerror=lambda f, p, e: skipped.append((p, str(e[1]))))
        else:
            os.unlink(path)
    except OSError as e:
        skipped.append((rel, str(e)))


def walk(rel):
    with os.scandir(os.path.join(home, rel)) as it:
        entries = sorted(it, key=lambda e: e.name)
    for e in entries:
        r = f"{rel}/{e.name}" if rel else e.name
        if rel == "" and not e.name.startswith("."):
            continue  # don't touch visible folders
        if is_kept(r):
            continue
        if is_ancestor(r) and e.is_dir(follow_symlinks=False):
            walk(r)
        else:
            remove(r)


walk("")

# subpaths to erase inside kept folders (caches, etc.)
for pattern in drop:
    for path in sorted(glob.glob(os.path.join(home, pattern))):
        rel = os.path.relpath(path, home)
        if rel.startswith(".."):
            continue
        remove(rel)

# links like ~/.klei -> ~/.local/data/klei (created after cleanup)
created = []
for link, target in sorted(links.items()):
    lp, tp = os.path.join(home, link), os.path.join(home, target)
    if os.path.lexists(lp):
        if not os.path.islink(lp):
            skipped.append((link, "already exists and is not a link: move it manually"))
        continue
    created.append(link)
    if dry:
        continue
    os.makedirs(tp, exist_ok=True)
    os.makedirs(os.path.dirname(lp), exist_ok=True)
    os.symlink(tp, lp)

total = sum(s for _, s in removed)
mode = "DRY RUN (nothing deleted)" if dry else "deleted"
lines = [f"home-cleaner: {mode}: {len(removed)} entries, {total / 2**30:.2f} GiB"]
for rel, size in sorted(removed, key=lambda x: -x[1]):
    lines.append(f"  {'would delete' if dry else 'deleted'}  {size / 2**20:9.1f} MiB  ~/{rel}")
for rel in created:
    lines.append(f"  {'would create' if dry else 'created'} link ~/{rel}")
for rel, why in skipped:
    lines.append(f"  SKIPPED ~/{os.path.relpath(rel, home) if os.path.isabs(rel) else rel}: {why}")
report = "\n".join(lines)
print(report)
if len(sys.argv) > 2:
    with open(sys.argv[2], "w", encoding="utf-8") as f:
        f.write(report + "\n")
