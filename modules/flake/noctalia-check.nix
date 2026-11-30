{ inputs, lib, ... }:
{
  # Runs the pinned Noctalia's own `config validate` over the declarative settings, so a key a Noctalia update renamed,
  # deprecated or dropped fails here (`just preflight` on andromeda, `nix flake check`) instead of showing up as
  # warnings after the switch. `validate` exits 0 on warnings, hence the grep. Widgets provided by plugins
  # ("author/plugin:widget") and plugin settings are unknown inside the sandbox, which has no plugins installed, so those
  # are expected.
  perSystem =
    { pkgs, system, ... }:
    let
      noctalia = inputs.noctalia-v5.packages.${system}.default or null;
    in
    {
      checks = lib.optionalAttrs (noctalia != null) {
        noctalia-config-valid =
          pkgs.runCommandLocal "noctalia-config-valid"
            {
              nativeBuildInputs = [ noctalia ];
            }
            ''
              export HOME=$TMPDIR
              noctalia config validate ${../aspects/desktop/noctalia/noctalia-full-config.toml} | tee report
              if grep '^WARN\|^ERROR' report | grep -v -e 'unrecognized \(desktop \)\?widget type "[^"]*/[^"]*:[^"]*"' -e 'plugin_settings\.[^ ]*: no loaded plugin with this id'; then
                echo "noctalia-full-config.toml has deprecated or unknown settings; run 'just noctalia-sync' or fix them by hand" >&2
                exit 1
              fi
              touch $out
            '';
      };
    };
}
