{
  blazar,
  self,
  ...
}:
{
  den.hosts.x86_64-linux.horologium = _: {
    description = "NixOS workstation for Work notebook Lenovo ThinkPad T14 Gen 4 Ryzen";
    # State created under 25.11; raising this turns on migrations for the whole host.
    stateVersion = "25.11";
    users.aniket = {
      description = "Aniket";
      userNameNick = "Aniket";
      userNameReal = "Aniket Bhattacharyea";
      stateVersion = "25.11";
      classes = [
        "homeManager"
      ];
    };

    # users.root = {
    #   description = "Root";
    #   userNameNick = "root";
    #   userNameReal = "Root";
    #   uid = 0;
    #   home = lib.mkForce "/root";
    #   # passwordFile = config.sops.secrets.root-password.path;
    #   hashedPassword = "$6$z0zrqUB8GGXrbGo/$JEeOmM3VRn3zs9cuOXOzl5eU1YQlt1xaSqtv33cftqIsgK0MZQYET8a.oiGuWY9d32t5CX4CB3bNQNDUHmHQj0";
    # };
  };

  den.aspects.horologium = {
    nixos = { pkgs, ... }: {
      imports = [
        ./_hardware-configuration.nix
      ];

      # Enable swap on luks
      boot.initrd.luks.devices."luks-ac0722b1-35f7-4b31-a215-942322657a7c".device =
        "/dev/disk/by-uuid/ac0722b1-35f7-4b31-a215-942322657a7c";
      boot.initrd.luks.devices."luks-ac0722b1-35f7-4b31-a215-942322657a7c".keyFile =
        "/crypto_keyfile.bin";

      boot.loader.efi.efiSysMountPoint = "/boot/efi";
      boot.loader.grub.enable = true;
      boot.loader.grub.copyKernels = true;
      boot.loader.grub.efiSupport = true;
      boot.loader.grub.enableCryptodisk = true;
      boot.loader.grub.efiInstallAsRemovable = true;
      boot.loader.grub.device = "nodev";

      environment = {
        variables = {
          EDITOR = "vim";
        };
        systemPackages = with pkgs; [
          maliit-keyboard
          maliit-framework
          brightnessctl
          iio-sensor-proxy
          self.packages.${pkgs.stdenv.hostPlatform.system}.libfprint-goodixtls-55x4
        ];
      };

      # networking.interfaces.enp6s0.wakeOnLan.enable = true;
      networking.hostName = "horologium";
      services = {
        geoclue2.enable = true;
        gnome.gnome-keyring.enable = true;
        xserver = {
          enable = true;
          wacom.enable = true;
          videoDrivers = [ "amdgpu" ];
        };
        gvfs.enable = true;
        openssh = {
          enable = true;
          settings.PasswordAuthentication = false;
        };
      };

      security.polkit.enable = true;
      services.avahi.hostName = "horologium";

      # Install the driver
      services.fprintd.enable = true;
      services.fprintd.package =
        let
          fprintd = pkgs.fprintd.overrideAttrs {
            version = "1.94.4";
            src = pkgs.fetchFromGitLab {
              domain = "gitlab.freedesktop.org";
              owner = "libfprint";
              repo = "fprintd";
              rev = "refs/tags/v1.94.4";
              hash = "sha256-B2g2d29jSER30OUqCkdk3+Hv5T3DA4SUKoyiqHb8FeU=";
            };
          };
        in
        fprintd.override {
          libfprint = self.packages.${pkgs.stdenv.hostPlatform.system}.libfprint-goodixtls-55x4;
        };
      # If simply enabling fprintd is not enough, try enabling fprintd.tod...
    };

    includes = with blazar; [
      stylix
      determinate-nix
      laptop
      # plasma
    ];
  };
}
