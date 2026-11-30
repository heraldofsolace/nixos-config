"""Sync the repo's noctalia-full-config.toml with the live Noctalia settings.

Changes made in Noctalia's Settings window are written to the state-dir
settings.toml, which sits on top of the declarative config.toml and is not
managed by Nix. This folds them (and the defaults of any settings a newer
Noctalia introduced) back into the repo file so the config stays declarative.

The export is rebuilt from the *repo file* plus the GUI state, in a scratch
config dir, so it does not matter whether the repo file has been switched yet.
"""

import argparse
import os
import shutil
import subprocess
import sys
import tempfile
import tomllib
from pathlib import Path

import tomli_w

DEFAULT_FILE = "modules/aspects/desktop/noctalia/noctalia-full-config.toml"

# Set from Stylix in noctalia-v5.nix (lib.recursiveUpdate) and overridden there
# at build time. The repo file keeps whatever it already says for them, so the
# live Stylix-derived value never leaks into it.
STYLIX_OWNED = (
    "theme.mode",
    "dock.background_opacity",
    "notification.background_opacity",
    "osd.background_opacity",
    "shell.font_family",
)

# Flipped at runtime by `palette-toggle` (SUPER+SHIFT+W) through the state file; the repo keeps the pinned palette,
# so toggling to the wallpaper palette never gets synced in as the new default.
RUNTIME_TOGGLES = ("theme.source", "theme.custom_palette", "theme.wallpaper_scheme")

# The export emits these per monitor, but Noctalia itself flags them as an
# unknown setting there (the bar-level value is the valid one).
INVALID_MONITOR_KEYS = ("font_weight",)

EPSILON = 1e-6


def flatten(table, prefix=""):
    out = {}
    for key, value in table.items():
        path = f"{prefix}.{key}" if prefix else key
        if isinstance(value, dict) and value:
            out.update(flatten(value, path))
        else:
            out[path] = value
    return out


def lookup(table, path):
    node = table
    for part in path.split("."):
        if not isinstance(node, dict) or part not in node:
            return None
        node = node[part]
    return node


def assign(table, path, value):
    *parents, leaf = path.split(".")
    node = table
    for part in parents:
        node = node.setdefault(part, {})
    node[leaf] = value


def same(a, b):
    """Equality that ignores the export's float32 noise and [str] vs str."""
    if isinstance(a, float) or isinstance(b, float):
        try:
            return abs(a - b) < EPSILON
        except TypeError:
            return False
    if isinstance(a, str) and isinstance(b, list):
        return b == [a]
    if isinstance(b, str) and isinstance(a, list):
        return a == [b]
    if isinstance(a, list) and isinstance(b, list) and len(a) == len(b):
        return all(same(x, y) for x, y in zip(a, b, strict=True))
    return a == b


def keep_repo_spelling(new, old):
    """Where the value is unchanged, keep the repo file's original spelling."""
    if isinstance(new, dict) and isinstance(old, dict):
        for key in new:
            if key in old:
                new[key] = keep_repo_spelling(new[key], old[key])
        return new
    if isinstance(new, list) and isinstance(old, list) and len(new) == len(old):
        return [keep_repo_spelling(a, b) for a, b in zip(new, old, strict=True)]
    return old if same(new, old) else new


def xdg(var, fallback):
    return Path(os.environ.get(var) or Path.home() / fallback)


def export_full(noctalia, repo_file):
    """Export repo file + GUI state + built-in defaults, from a scratch dir."""
    real_cfg = xdg("XDG_CONFIG_HOME", ".config") / "noctalia"
    real_state = xdg("XDG_STATE_HOME", ".local/state") / "noctalia"
    with tempfile.TemporaryDirectory() as scratch:
        cfg = Path(scratch) / "config" / "noctalia"
        state = Path(scratch) / "state" / "noctalia"
        cfg.mkdir(parents=True)
        state.mkdir(parents=True)
        shutil.copyfile(repo_file, cfg / "config.toml")
        if (real_cfg / "palettes").is_dir():
            shutil.copytree(real_cfg / "palettes", cfg / "palettes")
        gui = real_state / "settings.toml"
        if gui.is_file():
            shutil.copyfile(gui, state / "settings.toml")
        env = {
            **os.environ,
            "XDG_CONFIG_HOME": str(cfg.parent),
            "XDG_STATE_HOME": str(state.parent),
        }
        result = subprocess.run(
            [noctalia, "config", "export", "full"],
            env=env,
            capture_output=True,
            text=True,
            check=False,
        )
    if result.returncode != 0:
        sys.exit(f"noctalia config export failed:\n{result.stderr}")
    return tomllib.loads(result.stdout), gui.is_file()


def describe(old, new):
    """Print what differs; additions are grouped by their parent table."""
    flat_old, flat_new = flatten(old), flatten(new)
    changes = 0
    for key in sorted(flat_old):
        if key not in flat_new:
            print(f"  removed  {key} = {flat_old[key]!r}")
            changes += 1
        elif not same(flat_old[key], flat_new[key]):
            print(f"  changed  {key}: {flat_old[key]!r} -> {flat_new[key]!r}")
            changes += 1
    added = {}
    for key in sorted(flat_new):
        if key not in flat_old:
            added.setdefault(key.rsplit(".", 1)[0], []).append(key)
    for parent, keys in added.items():
        kind = flat_new.get(f"{parent}.type")
        suffix = f" (type {kind})" if kind else ""
        if len(keys) == 1:
            print(f"  added    {keys[0]} = {flat_new[keys[0]]!r}")
        else:
            print(f"  added    {parent}: {len(keys)} keys{suffix}")
        changes += len(keys)
    return changes


def main():
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("file", nargs="?", default=DEFAULT_FILE)
    parser.add_argument(
        "--check",
        action="store_true",
        help="only report drift (exit 1 if the file is out of date)",
    )
    parser.add_argument(
        "--noctalia",
        default=os.environ.get("NOCTALIA", "noctalia"),
        help="noctalia binary (default: $NOCTALIA or noctalia on PATH)",
    )
    args = parser.parse_args()

    noctalia = shutil.which(args.noctalia)
    if noctalia is None:
        sys.exit(f"{args.noctalia}: not found on PATH")
    repo_file = Path(args.file)
    if not repo_file.is_file():
        sys.exit(f"{repo_file}: no such file (run from the repo root)")

    repo = tomllib.loads(repo_file.read_text())
    new, had_state = export_full(noctalia, repo_file)

    for key in STYLIX_OWNED + RUNTIME_TOGGLES:
        old_value = lookup(repo, key)
        if old_value is not None:
            assign(new, key, old_value)
    for monitor in new.get("bar", {}).get("default", {}).get("monitor", {}).values():
        for key in INVALID_MONITOR_KEYS:
            monitor.pop(key, None)
    new = keep_repo_spelling(new, repo)

    if not had_state:
        print("no GUI state file: only defaults of newer settings can be added")
    drift = describe(repo, new)
    if drift == 0:
        print(f"{repo_file} is up to date")
        return 0
    if args.check:
        print(f"{drift} difference(s); run `just noctalia-sync` to update")
        return 1

    with repo_file.open("wb") as handle:
        tomli_w.dump(new, handle)
    print(f"wrote {repo_file} ({drift} difference(s))")
    return 0


if __name__ == "__main__":
    sys.exit(main())
