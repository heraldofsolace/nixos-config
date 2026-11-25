# Remote builds: a host with `builder = { ... }` in its den registry entry (andromeda) accepts Nix builds from every
# other host, which offloads to it. A laptop or server then compiles on the 5950X desktop instead of on itself, and
# falls back to building locally when the desktop is off.
#
# Transport. All hosts run Tailscale SSH (`--ssh`), which answers port 22 on the tailnet with its own identity-based
# auth, so a key-authenticated build connection cannot use it. The builder runs its normal sshd on a second port
# instead, open only on tailscale0 and restricted to the build account.
#
# Identity. One key pair serves the whole pool: the public half is authorized below on the builder, the private half
# is the sops secret `nix-builder-key` (secrets/keys.yaml), installed only on hosts that offload. The account is Nix's
# own `nix-ssh` (`nix.sshServe`), which is trusted so the daemon accepts the build protocol, so keep the key dedicated
# to this pool.
{ den, lib, ... }:
let
  hosts = lib.concatMap lib.attrValues (lib.attrValues den.hosts);
  builders = lib.filter (host: host.builder != null) hosts;

  port = 2222;
  poolKey = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIPl/GDLO0NTvagUEorZyjFX9XhWmieqGTo747Cq18Bkf nix-builder-pool";
in
{
  den.schema.host =
    { lib, ... }:
    {
      options.builder = lib.mkOption {
        type = lib.types.nullOr (
          lib.types.submodule {
            options = {
              address = lib.mkOption {
                type = lib.types.str;
                description = "Tailnet name other hosts reach this builder at.";
                example = "andromeda.dorper-ghost.ts.net";
              };
              hostPublicKey = lib.mkOption {
                type = lib.types.str;
                description = "The builder's OpenSSH ed25519 host public key (`ssh_host_ed25519_key.pub`), pinned on clients.";
              };
              maxJobs = lib.mkOption {
                type = lib.types.ints.unsigned;
                default = 4;
                description = "Concurrent builds this host accepts.";
              };
              speedFactor = lib.mkOption {
                type = lib.types.ints.positive;
                default = 1;
                description = "Relative build speed Nix uses when choosing between builders.";
              };
              supportedFeatures = lib.mkOption {
                type = lib.types.listOf lib.types.str;
                default = [ ];
                example = [
                  "big-parallel"
                  "kvm"
                  "nixos-test"
                ];
                description = "Derivation features this host can build.";
              };
            };
          }
        );
        default = null;
        description = "Non-null makes this host a remote builder for every other host.";
      };
    };

  den.default.nixos =
    {
      config,
      host,
      lib,
      ...
    }:
    let
      peers = lib.filter (builder: builder.name != host.name) builders;
      alias = builder: "nix-builder-${builder.name}";
    in
    lib.mkMerge [
      # The builder.
      (lib.mkIf (host.builder != null) {
        nix.sshServe = {
          enable = true;
          protocol = "ssh-ng";
          trusted = true;
          keys = [ poolKey ];
        };

        services.openssh = {
          ports = [
            22
            port
          ];
          extraConfig = ''
            Match LocalPort ${toString port}
              AllowUsers nix-ssh
          '';
        };
        networking.firewall.interfaces.tailscale0.allowedTCPPorts = [ port ];
      })

      # Everyone else offloads to the builders.
      (lib.mkIf (host.builder == null && peers != [ ]) {
        sops.secrets.nix-builder-key = {
          key = "nix-builder-key";
          sopsFile = ../../secrets/keys.yaml;
        };

        nix = {
          distributedBuilds = true;
          # The builder substitutes from the caches itself instead of receiving every input from this host.
          settings.builders-use-substitutes = true;
          buildMachines = map (builder: {
            hostName = alias builder;
            protocol = "ssh-ng";
            sshUser = "nix-ssh";
            sshKey = config.sops.secrets.nix-builder-key.path;
            systems = [ builder.system ];
            inherit (builder.builder) maxJobs speedFactor supportedFeatures;
          }) peers;
        };

        # `nix-builder-<host>` is an alias for the tailnet name on the build port, with the builder's host key pinned.
        programs.ssh = {
          extraConfig = lib.concatMapStrings (builder: ''
            Host ${alias builder}
              HostName ${builder.builder.address}
              Port ${toString port}
              HostKeyAlias ${alias builder}
              IdentitiesOnly yes
          '') peers;
          knownHosts = lib.listToAttrs (
            map (
              builder:
              lib.nameValuePair (alias builder) {
                publicKey = builder.builder.hostPublicKey;
              }
            ) peers
          );
        };
      })
    ];
}
