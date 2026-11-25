{
  lib,
  stdenvNoCC,
  fetchurl,
  unzip,
}:
# Space Grotesk, the display face Ryoku uses for clocks and its Discord theme.
# nixpkgs only ships it inside google-fonts, which fetches the whole Google Fonts
# repository, so take the upstream release instead.
stdenvNoCC.mkDerivation rec {
  pname = "space-grotesk";
  version = "2.0.0";

  # The archive also carries a __MACOSX directory, which fetchzip rejects.
  src = fetchurl {
    url = "https://github.com/floriankarsten/space-grotesk/releases/download/${version}/SpaceGrotesk-${version}.zip";
    hash = "sha256-U7QVV31BOSSFVTAHEL6g0mjHpb5nuT3lO3FqlzbKv/0=";
  };

  nativeBuildInputs = [ unzip ];
  sourceRoot = "SpaceGrotesk-${version}";

  installPhase = ''
    runHook preInstall

    install -Dm444 -t $out/share/fonts/truetype ttf/static/*.ttf
    install -Dm444 -t $out/share/fonts/opentype otf/*.otf
    install -Dm444 -t $out/share/doc/${pname} OFL.txt

    runHook postInstall
  '';

  meta = {
    description = "Proportional sans-serif typeface derived from Space Mono";
    homepage = "https://github.com/floriankarsten/space-grotesk";
    license = lib.licenses.ofl;
    platforms = lib.platforms.all;
  };
}
