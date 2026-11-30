_: {
  # Automated time tracking, local only. The server keeps its data in ~/.local/share/activitywatch and serves the web UI
  # at http://localhost:5600. WakaTime already covers the editor; this covers the rest of the desktop.
  blazar.utils.activitywatch.homeManager =
    { pkgs, ... }:
    {
      services.activitywatch.enable = true;

      # `awatcher` is the Wayland watcher: it reports the focused window through wlr-foreign-toplevel and idleness through
      # ext-idle-notify, which Hyprland provides (aw-watcher-window and aw-watcher-afk are X11 only). It is not one of the
      # module's `watchers`, because those are wanted by default.target, which starts before Hyprland has exported
      # WAYLAND_DISPLAY to the user manager. graphical-session.target (reached through hyprland-session.target) does not.
      systemd.user.services.awatcher = {
        Unit = {
          Description = "ActivityWatch window and idle watcher for Wayland";
          After = [
            "graphical-session.target"
            "activitywatch.service"
          ];
          PartOf = [ "graphical-session.target" ];
          Requires = [ "activitywatch.service" ];
        };
        Service = {
          ExecStart = "${pkgs.awatcher}/bin/awatcher";
          Restart = "on-failure";
          RestartSec = 5;
        };
        Install.WantedBy = [ "graphical-session.target" ];
      };
    };
}
