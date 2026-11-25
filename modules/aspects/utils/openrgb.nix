{ inputs, lib', ... }: {
  flake-file.inputs = {
    lian-li-linux = {
      url = "git+https://github.com/sgtaziz/lian-li-linux";
      inputs.nixpkgs.follows = "latest";
    };
  };
  blazar.utils._.openrgb = {
    nixos =
      { pkgs, ... }:
      let
        # lianli-daemon's package wraps the ffmpeg it is built with onto its
        # PATH. The stable ffmpeg can't load hardware.graphics.package's
        # (unstable-sourced) mesa VAAPI driver - glibc/mesa ABI mismatch,
        # the same class of bug fixed for cage/wezterm-gui in hyprland.nix.
        # Without this, enabling hardware_video in ~/.config/lianli
        # silently falls back to software decode with no benefit.
        pkgs-unstable = lib'.unstableUnfree pkgs.stdenv.hostPlatform.system;
        lianliPackage =
          (inputs.lian-li-linux.packages.${pkgs.stdenv.hostPlatform.system}.default.override {
            inherit (pkgs-unstable) ffmpeg;
          }).overrideAttrs
            (old: {
              # Patched in the source so the copy the binaries embed and
              # compare against still matches the installed rules. The two
              # hermes-kms rules call the "uaccess" builtin, which this
              # systemd no longer registers, so udevadm verify rejects them;
              # TAG+="uaccess" on the same lines already grants seat access.
              postPatch = old.postPatch + ''
                substituteInPlace packaging/udev/60-lianli.rules \
                  --replace-fail ', RUN{builtin}+="uaccess"' ""
              '';
            });
      in
      {
        imports = [
          inputs.lian-li-linux.nixosModules.default
          (
            { lib, ... }:
            {
              # The upstream module sets security.polkit.enablePkexecWrapper,
              # an option only nixos-unstable has. Stable nixpkgs always
              # installs the setuid pkexec wrapper when polkit is enabled, so a
              # no-op declaration is enough. Drop it, or the build fails with a
              # duplicate declaration, once the host nixpkgs defines it.
              options.security.polkit.enablePkexecWrapper = lib.mkOption {
                type = lib.types.bool;
                default = false;
                description = "Compatibility shim for the lian-li-linux module on stable nixpkgs.";
              };
            }
          )
        ];

        services.lian-li-linux.package = lianliPackage;

        environment.systemPackages = with pkgs; [
          openrgb-with-all-plugins
        ];

        programs.coolercontrol.enable = true;

        # Your user.
        users.users.aniket = {
          isNormalUser = true;

          # Add this only if you actually want the group-based permissions.
          extraGroups = [
            "lianli"
          ];
        };

        services.hardware.openrgb = {
          enable = true;
          package = pkgs.openrgb-with-all-plugins;
          motherboard = "amd";
          server.port = 6742;
        };

        services.lian-li-linux = {
          enable = true;
          userService.enable = true;
        };
      };

    # The system openrgb.service already runs the SDK server at boot; the GUI
    # auto-connects to it as a client, so autostarting it minimized to the tray
    # does not fight the server for the hardware.
    homeManager =
      { pkgs, ... }:
      {
        systemd.user.services.openrgb = {
          Unit = {
            Description = "OpenRGB GUI (minimized to tray)";
            After = [ "graphical-session.target" ];
            PartOf = [ "graphical-session.target" ];
          };
          Service = {
            ExecStart = "${pkgs.openrgb-with-all-plugins}/bin/openrgb --startminimized";
            Restart = "on-failure";
            RestartSec = 5;
          };
          Install.WantedBy = [ "graphical-session.target" ];
        };
      };
  };
}
