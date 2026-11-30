_: {
  blazar.brave.homeManager = _: {
    programs.brave.enable = true;
  };

  # Brave has no Stylix target (Zen and Firefox do), so it would open with the default white chrome. Chromium
  # policies are the supported way to colour it without touching the profile: the window frame takes the palette's
  # base00 and the UI is forced dark. Check them at brave://policy.
  blazar.brave.nixos =
    { config, ... }:
    {
      environment.etc."brave/policies/managed/theme.json".text = builtins.toJSON {
        BrowserColorScheme = "dark";
        BrowserThemeColor = config.lib.stylix.colors.withHashtag.base00;
      };
    };
}
