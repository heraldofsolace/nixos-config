{ writers, python3Packages }:
# `noctalia-sync` (see the `noctalia-sync` recipe in the justfile): folds changes made in Noctalia's Settings window
# back into modules/aspects/desktop/noctalia/noctalia-full-config.toml. It runs the `noctalia` on PATH, so it reports
# the settings of the version you actually run.
writers.writePython3Bin "noctalia-sync" {
  libraries = [ python3Packages.tomli-w ];
  # treefmt formats with ruff (88 columns); flake8's 79 would fight it.
  flakeIgnore = [ "E501" ];
} (builtins.readFile ./noctalia-sync.py)
