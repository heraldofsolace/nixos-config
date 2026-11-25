# Ryoku's GRUB theme (upstream fedora/system/boot/grub/theme), minus the
# "Ryoku Mono" font family: GRUB only loads the one font NixOS hands it through
# `boot.loader.grub.font`, so every label uses that single font.
# Leading underscore: ignored by import-tree, imported explicitly by stylix.nix.
{
  pkgs,
  title,
  # Background image (a PNG); the same one the greeter shows.
  wallpaper,
}:
let
  rev = "0bf11741b22f69f22ad2733025671c7d0a5e1a47";
  asset =
    name: hash:
    pkgs.fetchurl {
      inherit hash;
      url = "https://raw.githubusercontent.com/ryoku-dev/ryoku/${rev}/fedora/system/boot/grub/theme/${name}";
    };
  select = asset "select_c.png" "sha256-FxhZj3fQFvwwlJUSAXmtOunlB8OWiG9eeYSMFt7D4CI=";

  # The same image as the greeter, darkened so the cream menu text stays legible
  # over its bright areas.
  dimmedWallpaper =
    pkgs.runCommand "grub-wallpaper.png" { nativeBuildInputs = [ pkgs.imagemagick ]; }
      ''
        magick ${wallpaper} -fill '#060607' -colorize 45% png32:$out
      '';

  mono = pkgs.nerd-fonts.jetbrains-mono;
  font = "Ryoku Mono Regular 20";

  # The name grub-mkfont embeds is "<family> <style> <size>".
  pf2 =
    pkgs.runCommand "ryoku-mono.pf2"
      {
        nativeBuildInputs = [ pkgs.grub2 ];
      }
      ''
        grub-mkfont ${mono}/share/fonts/truetype/NerdFonts/JetBrainsMono/JetBrainsMonoNerdFontMono-Regular.ttf \
          --name "Ryoku Mono" --size 20 --output $out
      '';

  label = top: color: text: ''
    + label {
      left = 0
      top = ${top}
      width = 100%
      align = "center"
      font = "${font}"
      color = "${color}"
      text = "${text}"
    }
  '';

  themeTxt = ''
    title-text: ""
    desktop-color: "#060607"
    desktop-image: "wallpaper.png"
    desktop-image-scale-method: "crop"
    terminal-font: "${font}"
    # Full screen: GRUB boots an entry inside its terminal window, and the default
    # window is an empty rectangle in the middle of the wallpaper.
    terminal-left: "0"
    terminal-top: "0"
    terminal-width: "100%"
    terminal-height: "100%"
    message-font: "${font}"
    message-color: "#8C857A"

    ${label "7%" "#C75D2B" title}
    ${label "7%+48" "#8C857A" "ARROWS Select    ENTER Boot    ESC Back"}
    ${label "7%+76" "#8C857A" "E Edit entry    C Console"}

    + boot_menu {
      left = 20%
      top = 28%
      width = 60%
      height = 36%
      item_font = "${font}"
      item_color = "#EAE2D5"
      selected_item_font = "${font}"
      selected_item_color = "#060607"
      selected_item_pixmap_style = "select_*.png"
      icon_width = 0
      icon_height = 0
      item_icon_space = 14
      item_height = 32
      item_padding = 10
      item_spacing = 4
      scrollbar = false
    }

    + label {
      id = "__timeout__"
      left = 0
      top = 92%
      width = 100%
      align = "center"
      font = "${font}"
      color = "#88A57D"
      text = "Booting in %d s"
    }
  '';
in
{
  font = pf2;
  theme =
    pkgs.runCommand "ryoku-grub-theme"
      {
        inherit themeTxt;
        passAsFile = [ "themeTxt" ];
      }
      ''
        mkdir $out
        cp $themeTxtPath $out/theme.txt
        cp ${dimmedWallpaper} $out/wallpaper.png
        cp ${select} $out/select_c.png
      '';
}
