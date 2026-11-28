{ inputs, lib', ... }: {
  flake-file.inputs = {
    prismnix = {
      url = "github:qacow37/prismnix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  blazar.games.homeManager = { pkgs, ... }: {
    imports = [
      inputs.prismnix.homeModules.prismnix
    ];
    programs.prismnix = {
      enable = true;
      instances = {
        "My Instance" = {
          minecraft = {
            enable = true;

            version = "1.21.11";
            mod-loader = {
              enable = true;
              loader = "fabric";
            };
            shader-loader = {
              enable = true;
              loader = "iris";
              version = "fabric-1.21.11";
            };

            mods = {
              fabric-api = {
                enable = true;
              };
              sound-controller = {
                enable = true;
                settings = {
                  sounds = {
                    "minecraft:entity.enderman.ambient" = 0.3;
                    "minecraft:entity.enderman.death" = 0.3;
                  };
                };
              };
            };

            # prismnix's own `packages.<system>` are instantiated from
            # `nixpkgs.legacyPackages`, which carries no unfree allowance, so
            # forcing these Modrinth packages aborts evaluation (`sodium` is
            # Polyform Shield). Its overlay builds the same expressions from the
            # pkgs it is applied to — this home-manager's pkgs, whose NixOS-scope
            # config already allows unfree. KAN-2.
            packages = with (pkgs.extend inputs.prismnix.overlays.default).prismnix; [
              modmenu
              midnightcontrols
              (sodium.override {
                version = "pkg-mc1.21.11-0.8.7-fabric";
              })

              # Resourcepack
              default-dark-mode
              # complementary-reimagined
            ];

            allowed-symlinks = {
              enable = true;
            };
          };
        };
      };
    };
    home.packages = with pkgs; [
      # (inputs.nur.repos.username.package)

      protonup-qt
      protonup-ng
      protonplus
      wineWow64Packages.unstableFull
      # wineWow64Packages.waylandFull
      winetricks

      heroic
      bottles

      umu-launcher
      # umu-launcher-unwrapped
      nero-umu

      # (rimsort.overrideAttrs (prevAttrs: {
      #   version = "latest";
      #   src = inputs.rimsort;
      #   # pkgs.fetchFromGitHub {
      #   #   owner = "RimSort";
      #   #   repo = "RimSort";
      #   #   rev = "refs/heads/main";
      #   #   hash = "sha256-Mh0RkLWuFkqsb9cxc1TGhtgdY2VeulCOaa4aZxRxKJU=";
      #   # };
      # }))
      # inputs'.nixpkgs-local.legacyPackages.rimsort
    ];
  };

  blazar.games.nixos =
    { pkgs, ... }:
    let
      # Same nixpkgs snapshot hardware.graphics.package (hyprland.nix) pulls
      # mesa from. Steam's own client (the outer launcher UI, not the
      # pressure-vessel-sandboxed games) is built against the main nixpkgs
      # pin's mesa/libGL/libvulkan-loader - mismatched against the unstable
      # mesa actually served at /run/opengl-driver. Surfaced as
      # "glXChooseVisual failed" / "CVulkanTopology: failed to get physical
      # device count" followed by a fatal assert, crashing the client
      # outright (confirmed via `journalctl --since today | grep steam`).
      # Same fix as librewolf/firefox: pull the whole package from the same
      # unstable snapshot instead of patching individual libs.
      pkgs-unstable = lib'.unstableUnfree pkgs.stdenv.hostPlatform.system;
    in
    {
      programs.steam = {
        enable = true;
        package = pkgs-unstable.steam;
        remotePlay.openFirewall = true; # Open ports in the firewall for Steam Remote Play
        dedicatedServer.openFirewall = true; # Open ports in the firewall for Source Dedicated Server
        localNetworkGameTransfers.openFirewall = true; # Open ports in the firewall for Steam Local Network Game Transfers
        gamescopeSession.enable = true;
      };

      programs.gamescope = {
        enable = true;
        capSysNice = false;
      };
      environment.systemPackages = [
        pkgs.mangohud
        pkgs.steamcmd
      ];
      programs.gamemode.enable = true;
      hardware.graphics = {
        enable = true;
        enable32Bit = true;
        # Everything in /run/opengl-driver must come from the same mesa
        # generation and the same glibc as `package` (pkgs.mesa, set in
        # hyprland.nix - the driver was briefly pkgs-unstable.mesa 26.2.6,
        # built against glibc 2.44, which made its RADV ICD undloadable by
        # stable-built processes: "GLIBC_2.44 not found" from libLLVM, and
        # a SIGSEGV in Visage through the pressure-vessel sandbox). With
        # the driver back on the main stable pin, these layers must be
        # stable again so the loader, the ICD and the system glibc stay in
        # lockstep.
        extraPackages = with pkgs; [
          vulkan-loader
          vulkan-validation-layers
          vulkan-extension-layer
        ];
      };

      # RX 6900 XT (Navi 21, 1002:73BF-1043:04FA) hit 110-111 C junction
      # (crit 110) at its stock 272 W cap even with the fan at its ceiling
      # (~2950 rpm); 10-minute glmark2 + stress-ng runs showed clock dips to
      # 1484 MHz. 231 W - the driver's minimum cap - holds junction at 91 C
      # for ~5% lower clock (2190 vs 2300 MHz). Settings are keyed by GPU id,
      # so hosts with another GPU ignore them.
      services.lact = {
        enable = true;
        settings = {
          version = 5;
          daemon = {
            log_level = "info";
            admin_group = "wheel";
            disable_clocks_cleanup = false;
          };
          apply_settings_timer = 5;
          gpus."1002:73BF-1043:04FA-0000:0d:00.0".power_cap = 231.0;
          current_profile = null;
          auto_switch_profiles = false;
        };
      };
    };

  # GPU overdrive/overclocking is only safe on hosts with a proper
  # desktop-class GPU and cooling (andromeda, miranda) - not horologium, a
  # laptop. A global default (independent of whether the games aspect
  # itself is included) so it still applies on miranda, which doesn't.
  den.default.nixos =
    { host, lib, ... }:
    {
      hardware.amdgpu.overdrive.enable = lib.mkIf (builtins.elem host.name [
        "andromeda"
        "miranda"
      ]) true;
    };
}
