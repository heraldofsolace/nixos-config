# One check per NixOS host, generated from `nixosConfigurations` so a new host is covered without being listed here.
#
# Each forces the host's toplevel drvPath: evaluation errors, failed `assertions` and an unfree package that is not
# allowed all fail the check, without building the system. (`builtins.pathExists <toplevel>` asserted the host was
# already built into this store: `pathExists` throws for an invalid store path, and a `--no-build` gate
# (`just gate-full`, `just ci`) never builds one, so that check went red on every tree that changed since the last
# switch. KAN-2)
#
# `secrets-still-encrypted` guards the one unrecoverable mistake with sops: a file committed decrypted. Git keeps it,
# and evaluation is happy because it is just YAML.
{
  config,
  lib,
  ...
}:
let
  # Read the files at eval time instead of copying them into a derivation: a plaintext file must never reach the
  # store.
  secretsDir = ../secrets;
  secretFiles = map (name: secretsDir + "/${name}") (
    lib.attrNames (lib.filterAttrs (_: type: type == "regular") (builtins.readDir secretsDir))
  );
  isCiphertext =
    file:
    let
      text = builtins.readFile file;
    in
    lib.hasInfix "ENC[AES256_GCM" text && !(lib.hasInfix "AGE-SECRET-KEY-" text);
  notEncrypted = builtins.filter (file: !isCiphertext file) secretFiles;
in
{
  perSystem =
    { pkgs, system, ... }:
    {
      checks =
        (lib.mapAttrs'
          (
            name: nixos:
            let
              drvPath = nixos.config.system.build.toplevel.drvPath;
            in
            lib.nameValuePair "${name}-evaluates" (
              # The drv must be this host's own system derivation, not another host's.
              assert lib.assertMsg (lib.hasInfix "nixos-system-${name}-" drvPath)
                "host ${name} does not evaluate to its own system derivation: ${drvPath}";
              pkgs.runCommandLocal "${name}-evaluates" {
                # Context discarded: the check depends on evaluating the toplevel, not on building it.
                toplevel = builtins.unsafeDiscardStringContext drvPath;
              } "touch $out"
            )
          )
          (
            lib.filterAttrs (
              _: nixos: nixos.pkgs.stdenv.hostPlatform.system == system
            ) config.flake.nixosConfigurations
          )
        )
        // {
          secrets-still-encrypted =
            if notEncrypted == [ ] then
              pkgs.runCommandLocal "secrets-still-encrypted" { } "touch $out"
            else
              throw "secrets/ holds files that are not sops ciphertext (or contain a plaintext age key): ${
                lib.concatMapStringsSep ", " baseNameOf notEncrypted
              }";
        };
    };
}
