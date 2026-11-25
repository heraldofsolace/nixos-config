_: {
  den.aspects.hass = {
    # Aspects this user includes; none yet. Reusable ones live in their own modules under modules/aspects.
    includes = [ ];

    nixos =
      {
        config,
        ...
      }:
      {
        sops.secrets.hass-password = {
          key = "hass";
          sopsFile = ../../../secrets/user-passwords.yaml;
          neededForUsers = true;
        };

        security.sudo.extraRules = [
          {
            users = [ "hass" ];
            commands = [
              {
                command = "${config.system.path}/bin/systemctl poweroff";
                options = [ "NOPASSWD" ];
              }
              {
                command = "${config.system.path}/bin/systemctl suspend";
                options = [ "NOPASSWD" ];
              }
            ];
          }
        ];

        # security.sudo.configFile = lib.mkMerge [
        #   ''
        #     hass ALL=NOPASSWD:${pkgs.systemd}/bin/systemctl suspend
        #     hass ALL=NOPASSWD:${pkgs.systemd}/bin/systemctl poweroff
        #   ''
        # ];

        users.users = {
          hass = {
            description = "Home Assistant";
            hashedPasswordFile = config.sops.secrets.hass-password.path;
          };
        };
      };
  };

  # homeManager.home.homeDirectory = lib.mkDefault (
  #   if pkgs.stdenvNoCC.isDarwin then "/Users/${userName}" else "/home/${userName}"
}
