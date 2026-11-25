{
  inputs,
  lib',
  config,
  self,
  blazar,
  ...
}:
let
  # Read at FILE level so aspect blocks can gate eval-hostile packages on the
  # CI signal without it being shadowed by their own module arguments.
  ci = config ? _module.args.CI;
in
{
  flake-file.inputs = {
    hyprland = {
      url = "github:hyprwm/Hyprland";
    };
    hyprland-contrib = {
      url = "github:hyprwm/contrib";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    hyprqt6engine = {
      url = "github:hyprwm/hyprqt6engine";
    };

    quickshell = {
      url = "git+https://git.outfoxxed.me/outfoxxed/quickshell";

      # THIS IS IMPORTANT
      # Mismatched system dependencies will lead to crashes and other issues.
      inputs.nixpkgs.follows = "latest";
    };

    dankMaterialShell = {
      url = "github:nick-linux8/DankMaterialShell/master";
      inputs.nixpkgs.follows = "latest";
    };

    danksearch = {
      url = "github:AvengeMedia/danksearch";
      inputs.nixpkgs.follows = "latest";
    };

    dgop = {
      url = "github:AvengeMedia/dgop";
      inputs.nixpkgs.follows = "latest";
    };
    hyprland-profile-switcher.url = "github:heraldofsolace/hyprland-profile-switcher";
    elephant.url = "github:abenz1267/elephant";

    walker = {
      url = "github:abenz1267/walker";
      inputs.elephant.follows = "elephant";
    };
  };

  blazar.hyprland.nixos =
    {
      pkgs,
      lib,
      config,
      ...
    }:
    let
      # Same nixpkgs snapshot hardware.graphics.package pulls mesa from
      # below - needed again for cage's own package override further down,
      # so the greeter's compositor links against the exact mesa that's
      # actually being served at runtime instead of the main nixpkgs pin's
      # (mismatched) one.

      # ReGreet CSS theme, same live stylix palette used everywhere else
      # (fish's palette-cat, the Neovim dashboard gradient, etc.) so this
      # follows if the scheme ever changes instead of drifting like a
      # hardcoded copy would. Selectors verified against this pin's ReGreet
      # source (src/gui/templates.rs: window/.background, entry, the
      # suggested-action Login button, the destructive-action reboot/poweroff
      # buttons): all real. One caveat - the clock is a plain gtk::Label inside
      # the frame that carries the "background" class (templates.rs
      # clock_frame) and has no .widget-clock class in this version, so the
      # .widget-clock rule is kept for older/newer builds while
      # `frame.background label` is what actually colours it.
      greeterColors = config.lib.stylix.colors.withHashtag;
      accentCursor = self.packages.${pkgs.stdenv.hostPlatform.system}.bibata-accent-cursors.override {
        accent = config.lib.stylix.colors.base08;
      };
      greeterCss = ''
        window, .background {
          background-color: ${greeterColors.base00};
          color: ${greeterColors.base05};
        }
        entry {
          background-color: ${greeterColors.base01};
          color: ${greeterColors.base05};
          border-color: ${greeterColors.base0D};
          border-radius: 8px;
        }
        entry:focus, entry:focus-within {
          border-color: ${greeterColors.base08};
          border-style: solid;
          border-width: 1px;
          outline-color: ${greeterColors.base08};
          outline-style: solid;
          outline-width: 2px;
        }
        button {
          border-radius: 8px;
        }
        button.suggested-action {
          background-color: ${greeterColors.base0B};
          color: ${greeterColors.base00};
        }
        button.destructive-action {
          background-color: ${greeterColors.base08};
          color: ${greeterColors.base00};
        }
        .widget-clock, frame.background label {
          color: ${greeterColors.base05};
        }
      '';
    in
    {
      programs.hyprland = {
        enable = true;
        xwayland = {
          enable = true;
        };
        # The hyprland flake builds with cmake against its filtered source tree,
        # a deferred `builtins.path` that a `--no-build` gate (`just ci`) can
        # never realize, aborting andromeda's evaluation. Evaluate against
        # nixpkgs' hyprland under CI; real systems keep the flake packages.
        package =
          if ci then pkgs.hyprland else inputs.hyprland.packages.${pkgs.stdenv.hostPlatform.system}.hyprland;
        # The portal must link the same mesa client generation as the driver
        # that /run/opengl-driver serves (hyprwm/Hyprland#5148: "DRI driver
        # not from this Mesa build"). The driver is pkgs.mesa from this pin
        # (see hardware.graphics below), so the portal comes from the same
        # pin instead of the hyprland flake, whose nixpkgs lock carries a
        # newer mesa than the driver.
        portalPackage = pkgs.xdg-desktop-portal-hyprland;
      };
      services.displayManager.sddm.enable = lib.mkForce false;
      security.pam.services.hyprlock = { };
      security.pam.services.ags = { };
      security.pam.services.greetd.enableKwallet = true;
      xdg.portal = {
        enable = true;
        wlr.enable = true;
        extraPortals = with pkgs; [
          xdg-desktop-portal-gtk
        ];
      };

      hardware.graphics = {
        # The runtime driver in /run/opengl-driver must be loadable by every
        # consumer: XWayland (26.0.3), glvnd, Steam, gamescope - all built from
        # this same nixos-26.05 pin and therefore against its glibc 2.42. The
        # previous pkgs-unstable.mesa (26.2.6) was built against glibc 2.44 and
        # failed to dlopen in stable-built processes: XWayland glamor fell back
        # to software accel ("failed to setup GBM backend"), which disabled
        # DRI3 and crashed every Vulkan-presenting app outside the Steam
        # container (Clair Obscur: Expedition 33, gamescope). Hyprland and the
        # portal tolerate a one-minor client skew (5148), and the flake clients
        # (26.1.3) stay within that tolerance against this driver.
        package = pkgs.mesa;

        # if you also want 32-bit support (e.g for Steam)
        enable32Bit = true;
        package32 = pkgs.pkgsi686Linux.mesa;
        enable = true;
      };

      environment.sessionVariables = {
        NIXOS_OZONE_WL = "1"; # hint electron apps to use wayland
        MOZ_ENABLE_WAYLAND = "1"; # ensure enable wayland for Firefox
        WLR_RENDERER_ALLOW_SOFTWARE = "1"; # enable software rendering for wlroots
        WLR_NO_HARDWARE_CURSORS = "1"; # disable hardware cursors for wlroots
      };

      # programs.dank-material-shell.greeter = {
      #   enable = true;
      #   compositor.name = "hyprland"; # Or "hyprland" or "sway"
      #   quickshell.package = inputs.quickshell.packages.${pkgs.stdenv.hostPlatform.system}.default;
      #   logs = {
      #     save = true;
      #     path = "/tmp/dms-greeter.log";
      #   };
      #   configHome = "/home/aniket";
      # };

      # programs.regreet: this nixpkgs pin predates the rename to
      # services.displayManager.regreet (verified against the actual
      # module source in this exact pin, not just upstream HEAD). The
      # module handles greetd wiring, the greeter user/group, and its own
      # state dirs (/var/lib/regreet, /var/log/regreet) itself - no manual
      # tmpfiles hacking needed here the way sysc-greet required.
      programs.regreet = {
        enable = true;
        # Ryoku cursor, the same theme home.pointerCursor uses on the desktop.
        # Scoped to regreet on purpose: stylix.cursor is deliberately left
        # unset, so this does not leak into other hosts or home-manager.
        # mkForce because Stylix's regreet target also defines cursorTheme
        # (Adwaita, since no stylix.cursor is set); the greeter needs the accent
        # Bibata, the same one home.pointerCursor uses.
        # No size option exists on programs.regreet.cursorTheme, so the name is
        # the whole knob; settings.GTK.cursor_theme_name follows from it.
        cursorTheme = {
          name = "Bibata-Modern-Accent";
          package = accentCursor;
        };
        # Our rules are the only text here: mkForce drops Stylix's regreet
        # target definition of this same option, which is a *path* to its
        # palette CSS file. Merging a path with text stringifies the path, so
        # before this the file written to /etc/greetd/regreet.css began with a
        # bare store-path line (invalid CSS, never its contents) followed by
        # our rules. The palette itself still arrives live through
        # greeterColors below, so nothing is hardcoded by dropping it.
        extraCss = lib.mkForce greeterCss;
        # cage has no real output-mirroring mode (verified via its own
        # --help - only "extend", the default that was stretching the
        # single greeter surface across both monitors, or "last", a single
        # output). "last" at least stops the stretch, even though the
        # other monitor goes blank during login rather than mirroring.
        cageArgs = [
          "-s"
          "-d"
          "-m"
          "last"
        ];
      };

      # The module's own default_session.command (lib.mkDefault, so this
      # plain assignment overrides it) hardcodes pkgs.cage from the main
      # nixpkgs pin. cage must stay ABI-consistent with the driver that
      # /run/opengl-driver serves (hyprwm/Hyprland#5148 class of failure):
      # while the driver was pkgs-unstable.mesa that meant pkgs-unstable.cage;
      # now that the driver is pkgs.mesa (see hardware.graphics above), the
      # main-pin cage is again the consistent choice. The historical failure
      # ("EGL_EXT_platform_base not supported", captured from cage's stderr)
      # was the 26.0.3-client vs unstable-driver combination, not the main
      # pin itself.
      services.greetd.settings.default_session.command =
        "${pkgs.dbus}/bin/dbus-run-session ${lib.getExe pkgs.cage} "
        + lib.escapeShellArgs config.programs.regreet.cageArgs
        + " -- ${lib.getExe config.programs.regreet.package}";

      services.atd.enable = true;
      services.atd.allowEveryone = true;
    };

  # awww with AVIF support, contributed through the `nixpkgsOverlays` quirk (a function returning the list, as den
  # would otherwise apply the overlay functions itself).
  blazar.hyprland.nixpkgsOverlays = _: [
    (_final: prev: {
      awww = prev.awww.overrideAttrs (oldAttrs: {
        buildInputs = oldAttrs.buildInputs ++ [ prev.dav1d ];
        cargoBuildFlags = [ "--features=avif" ];
      });
    })
  ];

  blazar.hyprland.includes = [
    blazar.noctalia-v5
    blazar.desktop.phone-deck
  ];
  blazar.hyprland.homeManager =
    {
      lib,
      pkgs,
      config,
      ...
    }:
    let
      terminal = "waveterm";
      # The runtime mesa driver is now pkgs.mesa (blazar.hyprland.nixos
      # above), so wezterm from the main pin would be driver-consistent
      # again - but it still crashes on startup against Mesa 25.2+ (a
      # documented nixpkgs regression, NixOS/nixpkgs#436438: wayland-client
      # version mismatch between the app's build and what Mesa expects),
      # so wezterm stays sourced from pkgs-unstable. Hyprland-class
      # one-minor client skew against the driver is tolerated (same
      # tolerance as the flake Hyprland itself).
      pkgs-unstable = lib'.unstableUnfree pkgs.stdenv.hostPlatform.system;
      # Hourly wallpapers plus the fetched upstream extras, in original colours.
      extraWalls = import ./_extra-walls.nix { inherit pkgs lib; };
      red = config.lib.stylix.colors.base08;
      mauve = config.lib.stylix.colors.base0E;
      green = config.lib.stylix.colors.base0B;
      # base16 has no dedicated lavender slot (mauve already claims the one
      # purple/magenta slot, base0E); base0C (cyan) is the closest distinct,
      # cool-toned color left, was previously a duplicate of `red`.
      lavender = config.lib.stylix.colors.base0C;
      # Warm sand, base0A: the group border/groupbar accent. base0D (blue) is
      # left to the terminal's ANSI blue.
      sand = config.lib.stylix.colors.base0A;
      baseNames = builtins.genList (i: lib.toUpper (lib.fixedWidthNumber 2 (lib.toHexString i))) 16;
      # Full base16 passthrough (rgb(...), no leading #) so hyprland.lua can
      # reach any palette slot by name (e.g. nix.vars.base00 for background,
      # nix.vars.base05 for foreground) instead of hardcoding hex that would
      # silently drift from stylix.base16Scheme on a theme change.
      stylixVars = lib.listToAttrs (
        map (n: {
          name = "base${n}";
          value = "rgb(${config.lib.stylix.colors."base${n}"})";
        }) baseNames
      );
      wallpapers = ./_files/walls;
      padString = n: if n < 10 then "0" + builtins.toString n else builtins.toString n;
      wallpaper-name = i: "${wallpapers}/${builtins.toString i}.png";
      # awww-schedule queues `at` jobs, so (re)applying or pinning has to drop the
      # queued awww jobs first (at/atq/atrm come from the setuid wrappers on PATH,
      # not from nixpkgs).
      clearAwwwJobs = ''
        for id in $(atq | cut -f1); do
          if at -c "$id" | grep -q 'awww img'; then atrm "$id"; fi
        done
      '';
      scheduleFile = ''"''${XDG_CONFIG_HOME:-$HOME/.config}/wallpaper-schedule/hours.tsv"'';
      # `current` is a symlink to the wallpaper on screen; awww-schedule and the
      # picker keep it up to date and the Noctalia lock screen reads it.
      # Keep in sync with packages/awww-schedule.
      currentWallpaper = ''"''${XDG_STATE_HOME:-$HOME/.local/state}/wallpaper/current"'';
      # Looks up the wallpaper assigned to hour $1 (HH) in the schedule file,
      # falling back to the default hourly-HH.png.
      assignedFn = ''
        assigned() {
          local name=""
          if [ -f "$schedule" ]; then
            name=$(awk -F'\t' -v h="$1" '$1 == h { n = $2 } END { print n }' "$schedule")
          fi
          if [ -z "$name" ] || [ ! -e "${allWalls}/$name" ]; then name="hourly-$1.png"; fi
          echo "$name"
        }
      '';
      # Applies the hourly schedule: ~/.config/wallpaper-schedule/hours.tsv
      # (`HH<TAB>file` lines, written by wallpaper-picker) over the default
      # hourly-00..23 set. Runs at login and after every schedule change.
      awww-script = pkgs.writeShellApplication {
        name = "awww";
        runtimeInputs = with pkgs; [
          coreutils
          gawk
          gnugrep
        ];
        text = ''
          schedule=${scheduleFile}
          ${assignedFn}
          ${clearAwwwJobs}
          args=()
          for h in $(seq 0 23); do
            hh=$(printf '%02d' "$h")
            args+=(-i "${allWalls}/$(assigned "$hh");$hh:00")
          done
          exec ${
            self.packages.${pkgs.stdenv.hostPlatform.system}.awww-schedule
          }/bin/awww-schedule "''${args[@]}"
        '';
      };
      allWallsEntries =
        map (i: {
          name = "hourly-${padString i}.png";
          path = wallpaper-name i;
        }) (lib.range 0 23)
        ++ extraWalls;
      allWalls = pkgs.linkFarm "ryoku-walls" allWallsEntries;
      pickerExe = "${wallpaper-picker}/bin/wallpaper-picker";

      # Wallpaper picker. The UI is a set of elephant menus (written to ~/.config/elephant/menus below) that
      # walker shows with a thumbnail per entry and a large preview of the highlighted one; every menu action
      # calls back into the wallpaper-picker script, which owns the state (the schedule file, the `current`
      # link, the queued `at` jobs). walker's dmenu mode is text only, hence not used.
      wallpaper-picker = pkgs.writeShellApplication {
        name = "wallpaper-picker";
        runtimeInputs = with pkgs; [
          awww
          coreutils
          gawk
          gnugrep
        ];
        text = ''
          # Also runs from elephant, whose PATH may lack the setuid at/atq/atrm wrappers.
          export PATH="/run/wrappers/bin:$PATH"
          schedule=${scheduleFile}
          pending="''${XDG_RUNTIME_DIR:-/tmp}/wallpaper-picker-hour"
          walker=${config.programs.walker.package}/bin/walker
          ${assignedFn}

          case "''${1:-menu}" in
            menu) exec "$walker" -m menus:wallpaper ;;
            pin)
              ${clearAwwwJobs}
              mkdir -p "$(dirname ${currentWallpaper})"
              ln -sfn "$2" ${currentWallpaper}
              exec awww img "$2" --transition-type center
              ;;
            # The hour menu stores the chosen hour, then opens the wallpaper menu for it.
            choose-hour)
              echo "$2" > "$pending"
              exec "$walker" -m menus:wallpaper-set
              ;;
            # Save the wallpaper for the pending hour, apply the schedule, and go back to the hour list so
            # several hours can be set in a row (Esc to finish).
            set-hour)
              hh=$(cat "$pending")
              pick=$(basename "$2")
              mkdir -p "$(dirname "$schedule")"
              tmp=$(mktemp)
              if [ -f "$schedule" ]; then awk -F'\t' -v h="$hh" '$1 != h' "$schedule" > "$tmp"; fi
              printf '%s\t%s\n' "$hh" "$pick" >> "$tmp"
              mv "$tmp" "$schedule"
              ${awww-script}/bin/awww
              exec "$walker" -m menus:wallpaper-hours
              ;;
            resume) exec ${awww-script}/bin/awww ;;
            reset)
              rm -f "$schedule"
              exec ${awww-script}/bin/awww
              ;;
            *)
              echo "usage: wallpaper-picker [menu|pin FILE|choose-hour HH|set-hour FILE|resume|reset]" >&2
              exit 1
              ;;
          esac
        '';
      };

      # walker's gdk-pixbuf cannot decode webp (it panics and aborts on the first one), and the originals are up
      # to 19 MB, so icons and previews use small JPEG thumbnails; the wallpaper that gets applied is the original.
      wallpaperThumbs =
        pkgs.runCommand "ryoku-wall-thumbs" { nativeBuildInputs = [ pkgs.imagemagick ]; }
          ''
            mkdir $out
            ${lib.concatMapStringsSep "\n" (
              e: ''magick "${e.path}[0]" -auto-orient -resize 960x -quality 85 "jpg:$out/${e.name}.jpg"''
            ) allWallsEntries}
          '';
      luaWalls = lib.concatMapStringsSep ", " (e: ''"${e.name}"'') allWallsEntries;
      wallpaperLuaHead = ''
        local dir = "${allWalls}/"
        local thumbs = "${wallpaperThumbs}/"
        local picker = "${pickerExe}"
        local walls = { ${luaWalls} }
      '';
      # A menu listing every wallpaper; selecting one runs `wallpaper-picker <verb> <file>`.
      wallpaperListMenu = name: pretty: verb: ''
        Name = "${name}"
        NamePretty = "${pretty}"
        Icon = "preferences-desktop-wallpaper"
        Cache = true
        HideFromProviderlist = true
        SearchName = true
        ${wallpaperLuaHead}
        Action = picker .. " ${verb} %VALUE%"

        function GetEntries()
          local entries = {}
          for _, name in ipairs(walls) do
            local path = dir .. name
            local thumb = thumbs .. name .. ".jpg"
            table.insert(entries, { Text = name, Value = path, Icon = thumb, Preview = thumb, PreviewType = "file" })
          end
          return entries
        end
      '';
      wallpaperHoursMenu = ''
        Name = "wallpaper-hours"
        NamePretty = "Hourly wallpapers"
        Icon = "preferences-desktop-wallpaper"
        Cache = false
        HideFromProviderlist = true
        SearchName = true
        ${wallpaperLuaHead}
        Action = picker .. " choose-hour %VALUE%"

        local known = {}
        for _, name in ipairs(walls) do known[name] = true end

        -- The wallpaper assigned to hour hh: the schedule file, else the default hourly-HH.png.
        local function assigned(hh)
          local base = os.getenv("XDG_CONFIG_HOME") or (os.getenv("HOME") .. "/.config")
          local pick = nil
          local f = io.open(base .. "/wallpaper-schedule/hours.tsv", "r")
          if f then
            for line in f:lines() do
              local h, name = line:match("^(%d%d)\t(.+)$")
              if h == hh then pick = name end
            end
            f:close()
          end
          if pick and known[pick] then return pick end
          return "hourly-" .. hh .. ".png"
        end

        function GetEntries()
          local entries = {}
          for h = 0, 23 do
            local hh = string.format("%02d", h)
            local name = assigned(hh)
            table.insert(entries, {
              Text = hh .. ":00",
              Subtext = name,
              Value = hh,
              Icon = thumbs .. name .. ".jpg",
              Preview = thumbs .. name .. ".jpg",
              PreviewType = "file",
            })
          end
          return entries
        end
      '';
      wallpaperMainMenu = ''
        name = "wallpaper"
        name_pretty = "Wallpaper"
        icon = "preferences-desktop-wallpaper"

        [[entries]]
        text = "Set hourly wallpapers"
        icon = "appointment-new"
        submenu = "wallpaper-hours"

        [[entries]]
        text = "Pin one wallpaper now"
        icon = "emblem-favorite"
        submenu = "wallpaper-pin"

        [[entries]]
        text = "Resume hourly schedule"
        icon = "media-playlist-repeat"
        actions = { "wallpaper_use" = "${pickerExe} resume" }

        [[entries]]
        text = "Reset hourly schedule to defaults"
        icon = "edit-undo"
        actions = { "wallpaper_use" = "${pickerExe} reset" }
      '';
      # KDE Connect from the keyboard (the daemon runs as a user service, see services.kdeconnect below). Acts on
      # every reachable phone or tablet: the paired laptops are devices too and must not be rung.
      phone = pkgs.writeShellApplication {
        name = "phone";
        runtimeInputs = with pkgs; [
          coreutils
          kdePackages.kdeconnect-kde
          libnotify
          systemd
        ];
        text = ''
          prop() { busctl --user get-property org.kde.kdeconnect "/modules/kdeconnect/devices/$1" org.kde.kdeconnect.device "$2" | cut -d'"' -f2; }

          phones() {
            local id
            for id in $(kdeconnect-cli --list-available --id-only); do
              case "$(prop "$id" type)" in smartphone | tablet) echo "$id" ;; esac
            done
          }

          # Runs `kdeconnect-cli --device ID <args>` on every phone and reports it, or says that none is reachable.
          each() {
            local summary=$1 id found=0
            shift
            for id in $(phones); do
              kdeconnect-cli --device "$id" "$@" >/dev/null
              notify-send --app-name "KDE Connect" "$summary" "$(prop "$id" name)"
              found=1
            done
            if [ "$found" = 0 ]; then
              notify-send --app-name "KDE Connect" --urgency low "No phone reachable" "Is it on the same network or tailnet?"
              exit 1
            fi
          }

          case "''${1:-}" in
            clipboard) each "Clipboard sent" --send-clipboard ;;
            ring) each "Ringing" --ring ;;
            ping) each "Pinged" --ping ;;
            list)
              for id in $(phones); do echo "$id $(prop "$id" name)"; done
              ;;
            *)
              echo "usage: phone [clipboard|ring|ping|list]" >&2
              exit 1
              ;;
          esac
        '';
      };
      # awww-script =
      #   let
      #     myawww = pkgs.awww.overrideAttrs (oldAttrs: {
      #       buildInputs = oldAttrs.buildInputs ++ [ pkgs.dav1d ];
      #       cargoBuildFlags = [ "--features=avif" ];
      #     });
      #   in
      #   pkgs.writeShellScriptBin "awww" ''
      #     ${myawww}/bin/awww img ${./_files/wall.gif}
      #   '';
    in
    {
      imports = [
        # inputs.hyprland-profile-switcher.homeModules.default
        inputs.walker.homeManagerModules.default
      ];

      home.packages =
        with pkgs;
        with self.packages.${pkgs.stdenv.hostPlatform.system};
        [
          hyprsysteminfo
          hyprpolkitagent
          hyprland-qt-support
          hyprland-qtutils
          inputs.hyprqt6engine.packages.${pkgs.stdenv.hostPlatform.system}.default
          grimblast
          uptime-nixos
          hass-report-status
          show-keybindings
          snapshot
          hyprland-gamemode
          jaq
          join
          playerctl
          brightnessctl
          wireplumber
          awww
          awww-schedule
          wallpaper-picker
          phone
          kdePackages.kwallet-pam
          fzf
          copyq
          xdg-desktop-portal-hyprland
          kitty
          wmctrl # Polymath's window/process enumeration shells out to this for app-based profile switching
          # inputs.caelestia-shell.packages.${pkgs.stdenv.hostPlatform.system}.default
          # (breeze-hacked-cursor-theme.override {accentColor = "#${red}";})
          # inputs.quickshell.packages.${pkgs.stdenv.hostPlatform.system}.default
        ];
      programs.waveterm.enable = true;
      # Wallpaper picker menus (see wallpaper-picker above). elephant reads menus at startup, so a change to
      # any of them restarts it.
      xdg.configFile."elephant/menus/wallpaper.toml".text = wallpaperMainMenu;
      xdg.configFile."elephant/menus/wallpaper-pin.lua".text =
        wallpaperListMenu "wallpaper-pin" "Pin wallpaper"
          "pin";
      xdg.configFile."elephant/menus/wallpaper-set.lua".text =
        wallpaperListMenu "wallpaper-set" "Wallpaper for the hour"
          "set-hour";
      xdg.configFile."elephant/menus/wallpaper-hours.lua".text = wallpaperHoursMenu;
      systemd.user.services.elephant.Unit.X-Restart-Triggers = [
        (builtins.hashString "sha256" (
          lib.concatStrings [
            wallpaperMainMenu
            (wallpaperListMenu "wallpaper-pin" "Pin wallpaper" "pin")
            (wallpaperListMenu "wallpaper-set" "Wallpaper for the hour" "set-hour")
            wallpaperHoursMenu
          ]
        ))
      ];
      # Ryoku's fastfetch layout. The emblem is rendered with chafa because
      # waveterm does not speak the kitty graphics protocol.
      xdg.configFile."fastfetch/config.jsonc".source = pkgs.replaceVars ./_files/fastfetch.jsonc {
        emblem = pkgs.fetchurl {
          url = "https://raw.githubusercontent.com/ryoku-dev/ryoku/0bf11741b22f69f22ad2733025671c7d0a5e1a47/ryoku/assets/brand/fastfetch-emblem.png";
          hash = "sha256-lDhJitpdpDib6HcRZ1zh45EyZvDE7hIgM5aHXwGhhHU=";
        };
      };
      home.pointerCursor = {
        gtk.enable = true;
        x11.enable = true;
        # Bibata Modern recoloured to the red accent (base08); see
        # packages/bibata-accent-cursors. Bibata ships X cursors only (no
        # hyprcursor theme), so hyprcursor stays off and Hyprland falls back
        # to XCURSOR_THEME/XCURSOR_SIZE, which pointerCursor exports.
        package = self.packages.${pkgs.stdenv.hostPlatform.system}.bibata-accent-cursors.override {
          accent = config.lib.stylix.colors.base08;
        };
        hyprcursor.enable = false;
        name = "Bibata-Modern-Accent";
        size = 24;
      };

      services.kdeconnect.enable = true;

      # Hyprland has no shell component watching for removable storage, so
      # nothing ever auto-mounts it (e.g. a keyboard's RP2 bootloader drive
      # during a firmware flash sits unmounted until the device times out).
      services.udiskie.enable = true;

      programs.wezterm = {
        enable = true;
        package = pkgs-unstable.wezterm;
        extraConfig = ''
          local config = wezterm.config_builder()
          config.enable_wayland = true
          return config
        '';
      };
      programs.walker = {
        enable = true;
        runAsService = true;

        # The walker flake builds its package with crane, whose filtered
        # source tree is a deferred `builtins.path` that a `--no-build` gate
        # (`just ci`) can never realize, aborting andromeda's evaluation.
        # Evaluate against nixpkgs' walker under CI; real systems keep the
        # flake package.
        package = lib.mkIf ci (lib.mkForce pkgs.walker);

        # All options from the config.json can be used here.
        config = {
          search.placeholder = "Search";
          providers."default" = [
            "desktopapplications"
            "calc"
            "runner"
            "websearch"
            "menus"
          ];
          providers.empty = [ "desktopapplications" ];
          providers.prefixes = [
            {
              provider = "websearch";
              prefix = "+";
            }
            {
              provider = "switcher";
              prefix = "_";
            }
          ];
          keybinds.quick_activate = [
            "F1"
            "F2"
            "F3"
          ];
          list = {
            height = 500;
          };
        };
      };

      services.hyprpaper.enable = lib.mkForce false;

      xdg.desktopEntries."org.gnome.Settings" = {
        name = "Settings";
        comment = "Gnome Control Center";
        icon = "org.gnome.Settings";
        exec = "env XDG_CURRENT_DESKTOP=gnome ${pkgs.gnome-control-center}/bin/gnome-control-center";
        categories = [ "X-Preferences" ];
        terminal = false;
      };
      xdg.configFile."xdg-desktop-portal/hyprland-portals.conf".text = ''
        [preferred]
        default = hyprland;gtk
        org.freedesktop.impl.portal.FileChooser = kde
      '';

      wayland.windowManager.hyprland = {
        enable = true;
        # set the Hyprland and XDPH packages to null to use the ones from the NixOS module
        package = null;
        portalPackage = null;
        configType = "lua";
      };
      wayland.windowManager.hyprland.systemd.variables = [ "--all" ];
      # wayland.windowManager.hyprland.extraLuaFiles = {
      #   "config" = {
      #     content = ./_files/hyprland.lua;
      #   };
      # };
      home.file.".config/hypr/config.lua".source =
        config.lib.file.mkOutOfStoreSymlink "/home/aniket/my-nix/modules/aspects/desktop/_files/hyprland.lua";
      # Keybind cheatsheet, opened as a floating overlay by SUPER+C (see hyprland.lua).
      xdg.dataFile."cheatsheet/index.html".source = ./_files/cheatsheet.html;
      # Isolated Firefox profile for the cheatsheet overlay - kept separate from the
      # real browsing profile so this HUD never touches its history/extensions/cookies.
      # user.js (not prefs.js) so Firefox can still write its own prefs.js alongside it.
      xdg.dataFile."cheatsheet-ff-profile/user.js".text = ''
        user_pref("browser.shell.checkDefaultBrowser", false);
        user_pref("browser.startup.page", 0);
        user_pref("browser.startup.homepage", "about:blank");
        user_pref("browser.aboutwelcome.enabled", false);
        user_pref("browser.tabs.warnOnClose", false);
        user_pref("datareporting.policy.dataSubmissionEnabled", false);
        user_pref("toolkit.telemetry.reportingpolicy.firstRun", false);
      '';
      wayland.windowManager.hyprland.extraConfig =
        let
          yt = pkgs.writeShellScriptBin "yt" ''
            ${lib.getExe pkgs.libnotify} "Opening video" "$(wl-paste)"
            ${lib.getExe pkgs.mpv} "$(wl-paste)"
          '';

          # Pushes a flat RGB color to every LED on the Dygma Defy over its
          # Focus-protocol serial port (led.setAll, see FOCUS_API.md). No-ops
          # silently if the keyboard isn't plugged in (e.g. on horologium).
          # led.setAll writes to the keyboard's flash on every call, so this
          # is meant to be called on discrete events (workspace switches),
          # not continuously.
          # Nix binding name must stay hyphen-free: it's exposed to Lua as
          # nix.pkgs.<name>, and `nix.pkgs.keyboard-accent` would parse as
          # subtraction in Lua. The binary itself is still named
          # keyboard-accent.
          keyboardAccent = pkgs.writeShellScriptBin "keyboard-accent" ''
            set -euo pipefail
            device="/dev/serial/by-id/usb-DYGMA_DEFY_C49AE5F2FDE93A35-if00"
            [ -e "$device" ] || exit 0
            printf 'led.setAll %s %s %s\n' "$1" "$2" "$3" > "$device"
          '';

          myPkgs = with pkgs; [
            playerctl
            brightnessctl
            wireplumber
            copyq
          ];
          namedPkgs = {
            inherit yt keyboardAccent;
            snapshot = self.packages.${pkgs.stdenv.hostPlatform.system}.snapshot;
            awww = awww-script;
            wallpaperPicker = wallpaper-picker;
            inherit phone;
            kwallet = pkgs.kdePackages.kwallet-pam;
          };

          vars = {
            mod = "SUPER";
            key = "tab";
            modifier = "alt";
            modifier_release = "ALT_L";
            reverse = "shift";
            TERMINAL = terminal;
            red = "rgb(${red})";
            mauve = "rgb(${mauve})";
            green = "rgb(${green})";
            lavender = "rgb(${lavender})";
            sand = "rgb(${sand})";
          }
          // stylixVars;

          pkgsSet = lib.genAttrs (map (p: p.pname) myPkgs) (
            name: lib.findFirst (p: p.pname == name) null myPkgs
          );

          mergedPkgs = pkgsSet // namedPkgs;

          toLuaTable =
            set: prefix:
            "{\n"
            + lib.concatStringsSep ",\n" (lib.mapAttrsToList (k: v: ''${k} = "${prefix v}"'') set)
            + "\n}";
        in
        # lua
        ''
          package.path = package.path .. ";${./.}/?.lua"
          _G.nix = {
            pkgs = ${toLuaTable mergedPkgs lib.getExe},
            pkgpath = ${toLuaTable mergedPkgs (p: "${p}")},
            vars = ${toLuaTable vars (v: v)},
          }
          require("config")
        '';
    };
}
