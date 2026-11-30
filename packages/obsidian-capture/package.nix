{ writeShellApplication, libnotify }:
# Appends a timestamped bullet to today's daily note in the Obsidian vault without opening Obsidian. With no argument
# it asks for the text through walker's input-only dmenu mode (SUPER+O in hyprland.lua), so `walker` comes from the
# session PATH. The folder and file name match the daily-notes settings declared in modules/aspects/utils/obsidian.nix,
# so Obsidian's "Open today's note" lands on the same file.
writeShellApplication {
  name = "obsidian-capture";
  runtimeInputs = [ libnotify ];
  text = ''
    vault="''${OBSIDIAN_VAULT:-$HOME/Obsidian}"
    folder=Daily

    text="$*"
    if [ -z "$text" ]; then
      text=$(walker --dmenu --inputonly --placeholder "Capture to today's note" </dev/null) || exit 0
    fi
    [ -n "$text" ] || exit 0

    mkdir -p "$vault/$folder"
    printf -- '- %s %s\n' "$(date +%H:%M)" "$text" >> "$vault/$folder/$(date +%F).md"
    notify-send --app-name=obsidian-capture --icon=obsidian "Captured" "$text"
  '';
}
