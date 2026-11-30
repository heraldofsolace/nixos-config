{ inputs, self, ... }: {
  flake-file.inputs = {
    stylix = {
      url = "github:nix-community/stylix/release-26.05";
      # url = "git+file:///home/aniket/stylix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };
  blazar.stylix.homeManager =
    { pkgs, ... }:
    let
      # Papirus with the red folder colour, to match the red accent (base08) of both palettes.
      papirus = pkgs.papirus-icon-theme.override { color = "red"; };
    in
    {
      stylix.enable = true;

      stylix.targets.tmux.enable = false;
      stylix.targets.hyprland.enable = false;
      stylix.targets.vscode.enable = true;
      stylix.targets.kde.enable = true;
      stylix.targets.qt.enable = true;
      stylix.targets.qt.platform = "qtct";

      home.packages = with pkgs; [
        morewaita-icon-theme
        adwaita-icon-theme
        papirus
      ];
      gtk = {
        enable = true;
        iconTheme = {
          name = "Papirus";
          package = papirus;
        };
      };
    };

  blazar.stylix.nixos =
    {
      pkgs,
      lib,
      config,
      ...
    }:
    let
      isAndromeda = config.networking.hostName == "andromeda";
    in
    {
      imports = [
        inputs.stylix.nixosModules.stylix
      ];
      stylix = {
        enable = true;
        # Midnight wallpaper (hour 0), in its original colours.
        image = ./_files/wall-midnight.png;
        polarity = "dark";
        # Warm "paper and ink" palette on andromeda only; other hosts keep the
        # original blue-grey Ryoku palette.
        base16Scheme = if isAndromeda then ./_files/ryoku-bone.yaml else ./_files/ryoku.yaml;
        targets.grub.useWallpaper = true;
        fonts = {
          serif = {
            package = pkgs.figtree;
            name = "Figtree";
          };

          sansSerif = {
            package = pkgs.figtree;
            name = "Figtree";
          };

          monospace = {
            package = pkgs.nerd-fonts.jetbrains-mono;
            name = "JetBrainsMono Nerd Font Mono";
          };

          emoji = {
            package = pkgs.noto-fonts-color-emoji;
            name = "Noto Color Emoji";
          };

          sizes = {
            desktop = 14;
            applications = 14;
          };
        };

        # Mostly opaque on andromeda: over a near-black base, half-transparent
        # surfaces read as washed out on bright wallpapers.
        opacity =
          if isAndromeda then
            {
              popups = 0.85;
              applications = 0.9;
              desktop = 0.85;
              terminal = 0.9;
            }
          else
            {
              popups = 0.5;
              applications = 0.5;
              desktop = 0.5;
              terminal = 0.8;
            };
      };

      # Space Grotesk, Ryoku's display face (used by its Discord theme and clocks).
      fonts.packages = lib.mkIf isAndromeda [
        self.packages.${pkgs.stdenv.hostPlatform.system}.space-grotesk
      ];

      # Ryoku GRUB theme on andromeda; overrides the Stylix-generated one. It
      # shows the same wallpaper as the greeter (stylix.image, the midnight
      # hour), so boot, greeter and the 00:00 desktop are one continuous image.
      boot.loader.grub =
        let
          ryokuGrub = import ./_ryoku-grub.nix {
            inherit pkgs;
            title = "Andromeda";
            wallpaper = config.stylix.image;
          };
        in
        lib.mkIf isAndromeda {
          font = lib.mkForce (toString ryokuGrub.font);
          theme = lib.mkForce ryokuGrub.theme;
        };

      # Boot splash between GRUB and the greeter, themed by Stylix's plymouth target: the NixOS snowflake in the
      # palette's bone colour (base05) on base00, spinning. andromeda has no disk passphrase to prompt for (no LUKS, no
      # ZFS key load), so the splash never has to take input. Try it with `just boot` before switching to it.
      boot.plymouth.enable = lib.mkIf isAndromeda true;
      boot.kernelParams = lib.mkIf isAndromeda [
        "quiet"
        "splash"
        "loglevel=3"
      ];
      boot.consoleLogLevel = lib.mkIf isAndromeda 3;
      boot.initrd.verbose = lib.mkIf isAndromeda false;
      stylix.targets.plymouth.logo =
        pkgs.runCommand "plymouth-logo.png" { nativeBuildInputs = [ pkgs.imagemagick ]; }
          ''
            magick ${pkgs.nixos-icons}/share/icons/hicolor/256x256/apps/nix-snowflake.png \
              -fill '#${config.lib.stylix.colors.base05}' -colorize 100% png32:$out
          '';
    };
}
