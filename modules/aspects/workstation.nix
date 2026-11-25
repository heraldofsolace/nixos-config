{ blazar, ... }:
{
  # Everything that only makes sense on an interactive machine, as opposed to a headless server. The user aspect
  # includes `blazar.workstation` when `host.isWorkstation` (modules/plumbing/den/host-schema.nix), so a server
  # stays lean without `lib.mkForce`s: `den.default` carries only what every host wants.
  blazar.workstation = {
    description = "Desktop session, audio, fonts, input devices and the GUI applications; workstations only.";
    includes = with blazar; [
      workstation._.audio
      workstation._.fonts
      workstation._.peripherals

      desktop
      desktop._.image
      desktop._.messaging._.vesktop
      desktop._.messaging._.zoom
      firefox
      brave
      zen
      media
      media._.music
      media._.console
      media._.desktop
      editors._.anivim
      editors._.vscode
      editors._.jetbrains
      utils._.obsidian
      games
    ];
  };

  blazar.workstation._.audio.nixos = _: {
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

  blazar.workstation._.fonts.nixos =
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
        </fontconfig>
      '';
    };

  blazar.workstation._.peripherals.nixos =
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

      # Input method for typing Japanese.
      i18n.inputMethod = {
        type = "fcitx5";
        enable = true;
        fcitx5.addons = with pkgs; [
          fcitx5-mozc
          fcitx5-gtk
          # fcitx5-openbangla-keyboard
        ];
      };
      environment.sessionVariables = {
        XMODIFIERS = "@im=fcitx";
        QT_IM_MODULE = "fcitx";
        GTK_IM_MODULE = "fcitx";
      };
    };
}
