{ writeShellApplication, gawk }:
# Flips Noctalia between the pinned palette from noctalia-full-config.toml (Stylix's Ryoku colours) and a palette
# generated from the wallpaper currently on screen. With the 24 hourly wallpapers the second one shifts through the day.
# Bound to SUPER+SHIFT+W in hyprland.lua. `noctalia` comes from the session PATH.
writeShellApplication {
  name = "palette-toggle";
  runtimeInputs = [ gawk ];
  text = ''
    current=$(noctalia msg color-scheme-get | awk '{ print $1 }')
    if [ "$current" = custom ]; then
      noctalia msg color-scheme-set wallpaper m3-content >/dev/null
      label="Following the wallpaper"
    else
      noctalia msg color-scheme-set custom custom >/dev/null
      label="Pinned Ryoku palette"
    fi
    noctalia msg notification-show "Palette" "$label" >/dev/null
  '';
}
