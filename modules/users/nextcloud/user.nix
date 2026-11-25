_: {
  den.aspects.nextcloud = {
    # Aspects this user includes; none yet. Reusable ones live in their own modules under modules/aspects.
    includes = [ ];

    nixos =
      {
        lib,
        ...
      }:
      {
        # sops.secrets.nextcloud-password = {
        #   key = "nextcloud";
        #   sopsFile = ../../../secrets/user-passwords.yaml;
        #   neededForUsers = true;
        # };
        users.groups.nextcloud = { };
        users.groups.music = { };

        users.users = {
          nextcloud = {
            description = "Nextcloud User";
            isSystemUser = true;
            isNormalUser = lib.mkForce false;
            group = "nextcloud";
            home = lib.mkForce "/var/lib/nextcloud";
            extraGroups = [
              "music"
            ];
            # hashedPasswordFile = config.sops.secrets.nextcloud-password.path;
          };
        };
      };
  };

  # homeManager.home.homeDirectory = lib.mkDefault (
  #   if pkgs.stdenvNoCC.isDarwin then "/Users/${userName}" else "/home/${userName}"
}
