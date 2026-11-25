{ inputs, ... }: {
  flake-file.inputs = {
    stylix = {
      url = "github:nix-community/stylix/release-26.05";
      # url = "git+file:///home/aniket/stylix";
    };
  };
  blazar.stylix.homeManager = { pkgs, ... }: {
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
      papirus-icon-theme
    ];
    gtk = {
      enable = true;
      iconTheme = {
        name = "Papirus";
        package = pkgs.papirus-icon-theme;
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
        base16Scheme =
          if config.networking.hostName == "andromeda" then ./_files/ryoku-bone.yaml else ./_files/ryoku.yaml;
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

        opacity = {
          popups = 0.5;
          applications = 0.5;
          desktop = 0.5;
          terminal = 0.8;
        };
      };

      # Ryoku GRUB theme on andromeda; overrides the Stylix-generated one.
      boot.loader.grub =
        let
          ryokuGrub = import ./_ryoku-grub.nix {
            inherit pkgs;
            title = "Andromeda";
          };
        in
        lib.mkIf (config.networking.hostName == "andromeda") {
          font = lib.mkForce (toString ryokuGrub.font);
          theme = lib.mkForce ryokuGrub.theme;
        };
    };
}
