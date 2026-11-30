{ inputs, self, ... }:
{
  # Deliberately follows the stable nixpkgs: the greeter is its own wlroots
  # compositor, and its libgbm/EGL must be the same mesa generation as the
  # driver served from /run/opengl-driver (hardware.graphics.package = pkgs.mesa
  # in hyprland.nix; hyprwm/Hyprland#5148 class of failure). The greeter flake
  # itself tracks nixos-unstable.
  flake-file.inputs.noctalia-greeter = {
    url = "github:noctalia-dev/noctalia-greeter";
    inputs.nixpkgs.follows = "nixpkgs";
  };

  blazar.noctalia-greeter.nixos =
    { config, pkgs, ... }:
    {
      imports = [ inputs.noctalia-greeter.nixosModules.default ];

      # The module enables greetd, AccountsService (avatars) and polkit, and
      # points greetd's default session at noctalia-greeter-session.
      services.displayManager.noctalia-greeter = {
        enable = true;

        # Lets Noctalia's Settings -> Security -> Noctalia Greeter -> Sync Now
        # (and Auto-Sync) copy the wallpaper, palette, font and monitor layout
        # to the login screen without a polkit prompt. Limited to the exact
        # packaged helper, root as target, and active local sessions.
        passwordless-sync-users = [ "aniket" ];

        # greeter.toml is a read-only symlink managed here; appearance Sync
        # writes sync.toml alongside it and never touches this file.
        settings = {
          # Soften and darken the synced wallpaper with the lock screen's blur and tint (lockscreen.blur_intensity / tint_intensity in noctalia-full-config.toml), so login and lock read as one thing.
          # Blur and tint apply on top of whatever wallpaper Sync installs; they never replace it.
          appearance.wallpaper = {
            blur = 1.0;
            tint = 0.4;
          };
          # Same accent Bibata that home.pointerCursor uses on the desktop.
          cursor = {
            theme = "Bibata-Modern-Accent";
            size = 24;
            path = self.packages.${pkgs.stdenv.hostPlatform.system}.bibata-accent-cursors.override {
              accent = config.lib.stylix.colors.base08;
            };
          };
        };
      };

      # Sync stores the wallpaper, palette and remembered session choice here;
      # the root is wiped on every boot.
      environment.persistence."/persist".directories = [ "/var/lib/noctalia-greeter" ];
    };
}
