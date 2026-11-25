{
  lib,
  stdenvNoCC,
  bibata-cursors,
  clickgen,
  imagemagick,
  # Hex colour (no leading #) the cursor body is recoloured to. The outline stays black.
  accent ? "e0563b",
  themeName ? "Bibata-Modern-Accent",
}:
# Bibata-Modern-Ice with the white body mapped onto `accent`: every bitmap is run
# through a black -> accent gradient (the ice body is pure white, the outline pure
# black, so the outline is unchanged), keeping the original alpha, and then built
# into an XCursor theme exactly like nixpkgs' bibata-cursors does.
stdenvNoCC.mkDerivation {
  pname = "bibata-accent-cursors";
  inherit (bibata-cursors) version src;

  nativeBuildInputs = [
    clickgen
    imagemagick
  ];

  dontConfigure = true;

  buildPhase = ''
    runHook preBuild

    mkdir bitmaps
    cp ${bibata-cursors.bitmaps}/Bibata-Modern-Ice/*.png bitmaps/
    chmod -R u+w bitmaps

    magick -size 1x256 gradient:'#000000-#${accent}' clut.png
    for f in bitmaps/*.png; do
      magick "$f" -alpha extract alpha.png
      magick "$f" -alpha off clut.png -clut color.png
      magick color.png \( alpha.png -alpha off \) -compose CopyOpacity -composite "PNG32:$f"
    done

    ctgen configs/normal/x.build.toml -p x11 -d bitmaps -n '${themeName}' -c 'Bibata Modern recoloured to #${accent}'

    runHook postBuild
  '';

  installPhase = ''
    runHook preInstall

    install -dm 0755 $out/share/icons
    cp -rf themes/* $out/share/icons/

    runHook postInstall
  '';

  meta = {
    description = "Bibata Modern XCursor theme recoloured to an accent colour";
    homepage = "https://github.com/ful1e5/Bibata_Cursor";
    license = lib.licenses.gpl3Only;
    platforms = lib.platforms.linux;
  };
}
