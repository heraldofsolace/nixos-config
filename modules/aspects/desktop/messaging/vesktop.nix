{ inputs, lib', ... }: {
  blazar.desktop._.messaging._.vesktop.homeManager =
    { pkgs, ... }:
    let
      # Vesktop is an Electron app that dlopens the system's GPU drivers
      # (/run/opengl-driver). hardware.graphics.package pins mesa from the
      # unstable snapshot, whose glibc is newer than the stable nixpkgs
      # build of vesktop - MESA-LOADER: version `GLIBC_2.43' not found -
      # so build it from the same snapshot. Same fix as polymath,
      # wezterm, and steam: the whole closure on one glibc.
      pkgs-unstable = lib'.unstableUnfree pkgs.stdenv.hostPlatform.system;
    in
    {
      programs.vesktop = {
        enable = true;
        package = pkgs-unstable.vesktop;
      };
    };
}
