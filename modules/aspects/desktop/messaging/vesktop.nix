{ lib', ... }: {
  blazar.desktop._.messaging._.vesktop.homeManager =
    {
      pkgs,
      lib,
      osConfig,
      ...
    }:
    let
      # Vesktop is an Electron app that dlopens the system's GPU drivers
      # (/run/opengl-driver). hardware.graphics.package pins mesa from the
      # unstable snapshot, whose glibc is newer than the stable nixpkgs
      # build of vesktop - MESA-LOADER: version `GLIBC_2.43' not found -
      # so build it from the same snapshot. Same fix as polymath,
      # wezterm, and steam: the whole closure on one glibc.
      pkgs-unstable = lib'.unstableUnfree pkgs.stdenv.hostPlatform.system;
      # The Ryoku theme (paper and ink) replaces the Stylix-generated one on
      # andromeda only; it @imports its stylesheet from niqqudim.github.io, so
      # it needs network access at runtime.
      ryokuTheme = osConfig.networking.hostName == "andromeda";
    in
    {
      programs.vesktop = {
        enable = true;
        package = pkgs-unstable.vesktop;
      }
      // lib.optionalAttrs ryokuTheme {
        vencord = {
          themes.ryoku = ../_files/ryoku-discord.theme.css;
          settings.enabledThemes = [ "ryoku.css" ];
        };
      };
      stylix.targets.vesktop.enable = lib.mkIf ryokuTheme false;
    };
}
