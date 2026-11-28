#!/usr/bin/env just --justfile

# Just running `just` shows the list of recipes.
# FIXME: Uncomment when just v1.52 is installed.
# set default-list := true

set dotenv-load
set lazy
set positional-arguments
set unstable

host := `hostname`

mod flake
alias update := flake::update
alias check := flake::check
alias c := flake::check

mod host

system := arch() + "-" + os()

# Evaluation checks that need no build: this host evaluates to its own system derivation (failed assertions, an
# unfree package that is not allowed and module errors all surface here) and every file under secrets/ is sops
# ciphertext. On andromeda it also validates the declarative Noctalia settings with the pinned Noctalia (it runs the
# binary, which the binary cache serves). `switch` and `boot` run it first, so a broken tree stops before anything is
# built or activated.
alias pf := preflight
preflight HOST=host:
  nix build --no-link --accept-flake-config .#checks.{{system}}.{{HOST}}-evaluates .#checks.{{system}}.secrets-still-encrypted {{ if HOST == "andromeda" { ".#checks." + system + ".noctalia-config-valid" } else { "" } }}

alias s := switch
[default]
switch: preflight
  nh os switch "." -- --impure

# Like `switch`, but stops after nh has printed the closure diff (what is added, removed and upgraded) and asks.
alias rv := review
review: preflight
  nh os switch --ask "." -- --impure

alias b := boot
boot: preflight
  nh os boot "." -- --impure

# Build every package this flake exports for this system and push the results to Cachix. CI does the same on push;
# this is for pushing from here without waiting. Needs `cachix authtoken` (or CACHIX_AUTH_TOKEN).
cache-push CACHE="heraldofsolace":
  #!/usr/bin/env bash
  set -euo pipefail
  nix eval --json ".#packages.{{system}}" --apply builtins.attrNames | jq -r '.[]' \
    | while read -r package; do nix build --no-link --print-out-paths ".#packages.{{system}}.$package"; done \
    | cachix push {{CACHE}}

alias bd := build
build:
  nh os build "." -- --impure

alias t := test
test:
  nh os test

alias f := fmt
fmt:
  nix fmt

# The gate `worktree::land` runs as its test_cmd: formatting is already a no-op and
# the tree is fully committed, so the flake evaluates exactly what lands. Cheap, and
# green on any tree that is actually ready to merge.
gate:
  nix fmt
  test -z "$(git status --porcelain)"

# `gate` plus the flake's own checks, evaluated but not built (minutes: the options
# evaluation of three hosts dominates). This is where `nix flake check` belongs once
# the tree is green under it — see the kanban ticket about unfree packages.
gate-full: gate
  nix flake check --no-build --accept-flake-config

# Reproduce what CI runs, exit-code faithful and non-interactive: the flake check, evaluated
# against the committed tree with the CI signal on, with no GitHub dependency and nothing
# written into the checkout. Notes:
# - `--no-build` keeps it to what the check actually verifies here -- the evaluation of three
#   host systems, minutes. The derivations are built by the cachix-push job on push.
# - The signal is `ci/ci-runtime.nix`, copied into a throwaway checkout as
#   `modules/ci-runtime.nix`: `modules/` is auto-imported, so it sets `_module.args.CI` for that
#   evaluation only (a tracked copy there would flag every local build as CI).
# - The copy is `git archive HEAD`, so the tree must be committed: the check tests what lands.
# - just propagates the recipe exit code -- today non-zero on unfree polymath / claude-code,
#   reported rather than hidden.
# Reproduce the flake check CI runs locally, exit-code faithful and non-interactive.
ci:
  #!/usr/bin/env bash
  set -euo pipefail
  if [ -n "$(git status --porcelain)" ]; then
    echo "just ci: the tree is dirty -- commit first so the check tests what lands" >&2
    exit 1
  fi
  tmp=$(mktemp -d)
  trap 'rm -rf "$tmp"' EXIT
  git archive HEAD | tar -x -C "$tmp"
  cp ci/ci-runtime.nix "$tmp/modules/ci-runtime.nix"
  nix flake check --no-build --accept-flake-config "path:$tmp"

alias h := help
help:
  just --list --justfile {{justfile()}}

alias g := generate
generate:
  nix run .#generate-files

alias sou := sops-update
sops-update FILE="secrets/*":
    sops updatekeys --yes {{FILE}}

alias su := system-update
system-update: generate flake::update switch

alias ge := generations
generations:
  nh os info

# `flake.nix` is generated and flake evaluation only sees tracked files, so a new module under modules/ or packages/
# is invisible (the evaluation fails with "attribute missing") until it is at least intent-to-add. Mark every new
# file that way, then regenerate `flake.nix`. Nothing is staged: `git add -N` records the path, not the content.
alias wf := write-flake
write-flake:
  git ls-files --others --exclude-standard -z -- modules packages | xargs -0 -r git add -N --
  nix run .#write-flake

# Fold changes made in Noctalia's Settings window (and the defaults of settings a newer Noctalia introduced) back
# into the declarative settings file, then format it and validate it. `--check` only reports the drift and exits 1
# when the file is out of date. Run it after a Noctalia update or a session in the Settings window; the diff in git
# is the review. Rebuild afterwards, and delete ~/.local/state/noctalia/settings.toml once it is all declared, so the
# GUI state cannot shadow the file.
alias ns := noctalia-sync
noctalia-sync *ARGS:
  #!/usr/bin/env bash
  set -euo pipefail
  file=modules/aspects/desktop/noctalia/noctalia-full-config.toml
  nix run .#noctalia-sync -- "$@"
  if [[ " $* " != *" --check "* ]]; then
    nix fmt "$file"
    noctalia config validate "$file"
  fi

# Remove what piles up in the checkout: the `result` symlinks and the directories under worktrees/ that git no
# longer registers (the worktree worker's probe leftovers; a registered worktree is never touched).
alias cl := clean
clean:
  #!/usr/bin/env bash
  set -euo pipefail
  git worktree prune
  rm -f result result-*
  registered=$(git worktree list --porcelain | sed -n 's/^worktree //p')
  for dir in "$PWD"/worktrees/*/; do
    [ -d "$dir" ] || continue
    dir=${dir%/}
    if ! grep -qxF -e "$dir" <<<"$registered" && ! grep -qF -e "$dir/" <<<"$registered"; then
      echo "removing stale $dir"
      rm -rf -- "$dir"
    fi
  done

# Film the desktop walkthrough in tapes/rice-demo.sh (windows, layout changes, walker wallpapers) into ~/Videos.
# Hands off the keyboard and mouse while it runs, about two minutes.
alias rd := rice-demo
rice-demo *ARGS:
  tapes/rice-demo.sh {{ARGS}}
