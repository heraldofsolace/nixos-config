{ inputs, ... }:
{
  # No `nixpkgs.follows`: the Noctalia cachix cache (substituter set in
  # noctalia-v5.nix) only serves the flake's own nixpkgs, and overriding any
  # input changes the derivation hash.
  flake-file.inputs.luciole.url = "github:noctalia-dev/luciole/cachix";

  blazar.luciole.nixos =
    { pkgs, ... }:
    {
      imports = [ inputs.luciole.nixosModules.default ];

      # Installs the package system-wide. Trash and remote folders (sftp, smb,
      # webdav) additionally need GVfs, which andromeda's system.nix enables.
      programs.luciole.enable = true;

      # Open/Save dialogs. Registering the backend is not enough on its own:
      # the user-level hyprland-portals.conf in hyprland.nix selects it for
      # FileChooser, since that desktop-specific file shadows any generic one.
      xdg.portal.extraPortals = [
        inputs.luciole.packages.${pkgs.stdenv.hostPlatform.system}.default
      ];
    };
}
