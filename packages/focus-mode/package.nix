{ writeShellApplication }:
# One switch for heads-down work: Noctalia's Do Not Disturb plus caffeine (no idle lock or screen blanking). The
# direction follows the DND state, so the two can't drift apart; caffeine is set explicitly, which means leaving focus
# mode also ends a caffeine session started by hand. Bound to SUPER+SHIFT+F in hyprland.lua. `noctalia` comes from the
# session PATH.
writeShellApplication {
  name = "focus-mode";
  text = ''
    if [ "$(noctalia msg notification-dnd-status)" = on ]; then
      noctalia msg notification-dnd-set off >/dev/null
      noctalia msg caffeine-disable >/dev/null
      noctalia msg osd-show bell "Focus mode off" >/dev/null
    else
      noctalia msg notification-dnd-set on >/dev/null
      noctalia msg caffeine-enable >/dev/null
      noctalia msg osd-show bell-off "Focus mode on" >/dev/null
    fi
  '';
}
