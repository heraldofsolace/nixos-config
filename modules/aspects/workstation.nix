{ blazar, ... }:
{
  # Everything that only makes sense on an interactive machine, as opposed to a headless server. The user aspect
  # includes `blazar.workstation` when `host.isWorkstation` (modules/plumbing/den/host-schema.nix), so a server
  # stays lean without `lib.mkForce`s: `den.default` carries only what every host wants.
  blazar.workstation = {
    description = "Desktop session, audio, fonts, input devices and the GUI applications; workstations only.";
    includes = with blazar; [
      workstation.audio
      workstation.fonts
      workstation.peripherals

      desktop
      desktop.image
      desktop.messaging.vesktop
      desktop.messaging.zoom
      firefox
      brave
      zen
      media
      media.music
      media.console
      media.desktop
      editors.anivim
      editors.vscode
      editors.jetbrains
      utils.obsidian
      games
    ];
  };

  blazar.workstation.audio.nixos = _: {
    # Sound with pipewire.
    services.pulseaudio.enable = false;
    security.rtkit.enable = true;
    services.pipewire = {
      enable = true;
      alsa.enable = true;
      alsa.support32Bit = true;
      pulse.enable = true;
      jack.enable = true;
    };

    # Realtime scheduling for audio work.
    users.groups.realtime = { };
    security.pam.loginLimits = [
      {
        domain = "@realtime";
        type = "-";
        item = "memlock";
        value = "unlimited";
      }
      {
        domain = "@realtime";
        type = "-";
        item = "rtprio";
        value = "95";
      }
      {
        domain = "@realtime";
        type = "-";
        item = "nice";
        value = "-11";
      }
    ];
  };

  blazar.workstation.fonts.nixos =
    { lib, pkgs, ... }:
    {
      fonts = {
        enableDefaultPackages = true;
        packages =
          with pkgs;
          [
            noto-fonts
            nerd-fonts.ubuntu-mono
            source-code-pro
            nerd-fonts.fira-code
            dejavu_fonts
            powerline-fonts
            font-awesome
            nerd-fonts.jetbrains-mono
            nerd-fonts.liberation # no mono version of this?
            nerd-fonts.droid-sans-mono
            nerd-fonts.symbols-only
            nerd-fonts.fantasque-sans-mono
          ]
          ++ builtins.filter lib.attrsets.isDerivation (builtins.attrValues pkgs.nerd-fonts);
      };

      fonts.fontconfig.defaultFonts = {
        monospace = [ "FiraCode Nerd Font Mono" ];
        sansSerif = [ "DejaVu Sans" ];
      };

      # Bengali: FreeSans/Unifont are the only bn-covering fonts by default and shape
      # conjuncts (juktakkhor) badly. Prefer Noto's Bengali fonts for bn text.
      fonts.fontconfig.localConf = ''
        <?xml version="1.0"?>
        <!DOCTYPE fontconfig SYSTEM "urn:fontconfig:fonts.dtd">
        <fontconfig>
          <match target="pattern">
            <test name="lang" compare="contains"><string>bn</string></test>
            <test name="family"><string>serif</string></test>
            <edit name="family" mode="prepend" binding="strong"><string>Noto Serif Bengali</string></edit>
          </match>
          <match target="pattern">
            <test name="lang" compare="contains"><string>bn</string></test>
            <test name="family"><string>sans-serif</string></test>
            <edit name="family" mode="prepend" binding="strong"><string>Noto Sans Bengali</string></edit>
          </match>
          <match target="pattern">
            <test name="lang" compare="contains"><string>ja</string></test>
            <test name="family"><string>sans-serif</string></test>
            <edit name="family" mode="prepend" binding="strong"><string>Noto Sans CJK JP</string></edit>
          </match>
          <match target="pattern">
            <test name="lang" compare="contains"><string>ja</string></test>
            <test name="family"><string>serif</string></test>
            <edit name="family" mode="prepend" binding="strong"><string>Noto Serif CJK JP</string></edit>
          </match>
        </fontconfig>
      '';
    };

  blazar.workstation.peripherals.nixos =
    { pkgs, ... }:
    {
      programs.appimage = {
        enable = true;
        binfmt = true;
      };

      # Input devices: uinput for key remappers, graphics tablets, bluetooth.
      hardware.uinput.enable = true;
      users.groups.uinput = { };
      hardware.opentabletdriver.enable = true;
      hardware.opentabletdriver.daemon.enable = true;
      hardware.bluetooth.enable = true;

      # Printing and scanning.
      services.printing.enable = true;
      services.printing.drivers = [ pkgs.hplip ];
      hardware.sane.enable = true;
      hardware.sane.extraBackends = [
        pkgs.hplipWithPlugin
        pkgs.sane-airscan
      ];

      # Input methods through fcitx5, started by hyprland.lua (the XDG autostart entry never runs in that session):
      # Japanese via Mozc and Bengali via OpenBangla's Avro phonetic (type "ami" -> আমি), plus the Probhat XKB layout.
      # Mozc and Avro are typed as latin letters, so they are independent of the keyboard's own layout. Ctrl+Space
      # toggles between English and the last input method; pressed repeatedly it cycles through all of them.
      # The profile is declared here and linked read-only into ~/.config/fcitx5 below (the user profile would win
      # over /etc). `ignoreUserConfig` is not used: it makes fcitx5 skip its user directory, and OpenBangla fails
      # to load without one ("Failed to create user directory").
      i18n.inputMethod = {
        type = "fcitx5";
        enable = true;
        fcitx5 = {
          addons = with pkgs; [
            fcitx5-mozc
            fcitx5-gtk
            (openbangla-keyboard.override {
              withFcitx5Support = true;
              withIbusSupport = false;
            })
          ];
          settings.inputMethod = {
            GroupOrder."0" = "Default";
            "Groups/0" = {
              Name = "Default";
              "Default Layout" = "us";
              DefaultIM = "keyboard-us";
            };
            "Groups/0/Items/0" = {
              Name = "keyboard-us";
              Layout = "";
            };
            "Groups/0/Items/1" = {
              Name = "mozc";
              Layout = "";
            };
            "Groups/0/Items/2" = {
              Name = "openbangla";
              Layout = "";
            };
            "Groups/0/Items/3" = {
              Name = "keyboard-in-ben_probhat";
              Layout = "";
            };
          };
        };
      };
      environment.sessionVariables = {
        XMODIFIERS = "@im=fcitx";
        QT_IM_MODULE = "fcitx";
        GTK_IM_MODULE = "fcitx";
      };
    };

  # fcitx5 reads ~/.config/fcitx5/profile before /etc/xdg/fcitx5/profile, so link the declared one over it.
  blazar.workstation.peripherals.homeManager =
    { osConfig, ... }:
    {
      xdg.configFile."fcitx5/profile" = {
        source = osConfig.environment.etc."xdg/fcitx5/profile".source;
        force = true;
      };
    };
}
