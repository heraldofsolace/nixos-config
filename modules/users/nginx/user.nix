_: {
  den.aspects.nginx = {
    # Aspects this user includes; none yet. Reusable ones live in their own modules under modules/aspects.
    includes = [ ];

    nixos =
      { lib, ... }:
      {
        users.groups.nginx = { };

        users.users = {
          nginx = {
            description = "Nginx User";
            isSystemUser = true;
            isNormalUser = lib.mkForce false;
            group = "nginx";
          };
        };
      };
  };

  # homeManager.home.homeDirectory = lib.mkDefault (
  #   if pkgs.stdenvNoCC.isDarwin then "/Users/${userName}" else "/home/${userName}"
}
