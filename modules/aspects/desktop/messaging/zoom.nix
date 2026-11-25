_: {
  blazar.desktop.messaging.zoom.homeManager = { pkgs, ... }: {
    home.packages = with pkgs; [
      zoom-us
    ];
  };
}
