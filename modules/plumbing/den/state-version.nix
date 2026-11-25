{ lib, ... }:
let
  # `system.stateVersion` and `home.stateVersion` mark the release a machine's or an account's state was created
  #  under. Raising one switches migrations on (PostgreSQL, Nextcloud, home-manager's own file moves), so the value
  #  belongs to the entity that owns the data: one global value migrates every host and user at once, including the
  #  one whose state predates the bump.
  #
  # The option defaults below are the release this flake currently targets, i.e. a floor that keeps a newly declared
  #  host/user evaluating before it pins anything. An entity older than the floor pins its own release
  #  (`stateVersion = "25.11";` in its den registry entry) and keeps it when the floor moves.
  release = "26.05";

  mkStateVersion =
    what:
    lib.mkOption {
      type = lib.types.str;
      default = release;
      description = ''
        Release whose defaults ${what} state was created under; drives migration behaviour, not the package
        versions installed.

        Pin it on the entity instead of letting it follow this flake's floor: raising it is a per-machine
        decision that cannot be undone by lowering it again.
      '';
    };

  # Same shape as den's own `hostname` battery: `host.class` is the OS class to set it on.
  setSystemStateVersion =
    { host, ... }:
    lib.optionalAttrs (host ? class) {
      ${host.class}.system.stateVersion = host.stateVersion;
    };

  setHomeStateVersion =
    { user, ... }:
    {
      homeManager.home.stateVersion = user.stateVersion;
    };
in
{
  den.schema.host = {
    options.stateVersion = mkStateVersion "the host's";
    includes = [ setSystemStateVersion ];
  };

  den.schema.user = {
    options.stateVersion = mkStateVersion "the account's";
    includes = [ setHomeStateVersion ];
  };
}
