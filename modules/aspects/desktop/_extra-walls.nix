# Extra Ryoku wallpapers, fetched at build time from upstream (Ryoku-dev/ryoku)
# instead of being committed. Evaluates to a list of `{ name, path }` entries
# (link name and fetched image), ready for pkgs.linkFarm.
# Per-image licences are not stated upstream: personal, non-redistributed use only.
# Leading underscore: ignored by import-tree, imported explicitly by hyprland.nix.
{ pkgs, lib }:
let
  rev = "0bf11741b22f69f22ad2733025671c7d0a5e1a47";
  url = path: "https://raw.githubusercontent.com/ryoku-dev/ryoku/${rev}/ryoku/assets/${path}";

  # file name under ryoku/assets/wallpapers -> hash
  wallpapers = {
    "2.png" = "sha256-sjOY+X7SgCKtZOnWp2c0BDrW9BgSppEVIyLLf4X5J2E=";
    "8130a652e2f58b7d1cb911b53b404392.webp" = "sha256-ZjxUsjaPYmwaYAmCtoeY9Abt99VY08DbJd3RNDWKH1k=";
    "G5uBmitWkAAyk8s.jpg" = "sha256-Wmk0tG4PdiaUsN8Gwn09dJXty7qJmFsIiZjdmk+BHTM=";
    "MXBpbZp.png" = "sha256-PbKqCc7mUd8Baz1i9UCCX0/TxmQNMaVlmHeOKFhLxEg=";
    "cornelius-dammrich-2003-mainshot-crop-hd-04.jpg" =
      "sha256-35WJp9GMO0da5s1ZRaP6jdl/NQT6kjZnQRMg6ItFZNs=";
    "new-ryoku-walls-v0-jk6dv9e00s2h1.webp" = "sha256-0qcYiUWoVFGBGZfmdUOv66Nacbo/X9pdlT+Yqe7gfgs=";
    "wallhaven-1qxxkg.png" = "sha256-wkoNDTEKr5kgrPXAvxw07gLkOcY4e2V796OWsXqSlgA=";
    "wallhaven-3q2jqy.jpg" = "sha256-r6pDW/YjMcEJYxpwjYD378JV4QqdfMqXU2YpLv83rSA=";
    "wallhaven-5y3vx7.png" = "sha256-MrS7qma7TCNYhonH90Zspo9aFg87BDQ4Tcwjr3kEILs=";
    "wallhaven-5ykjq7.jpg" = "sha256-PT9zRxQmNLKj6u0IsubFU/aD/DCl0qu5wKUJjt+Dl4w=";
    "wallhaven-6l21lx.png" = "sha256-qnbetHVHe6CRU+IvHTmgreAan2HTTE/aK3gET0hi6CY=";
    "wallhaven-7jez79.jpg" = "sha256-XH6gv2K70gvWjbap4he8APu2FfdDzaKNwcOL04bLfM8=";
    "wallhaven-8gj3ky.jpg" = "sha256-IYvpr2yeiMbiPCz3YsMUuYTalt/ItIdUBn6WMlODpmw=";
    "wallhaven-9o8v98.jpg" = "sha256-Nr6+9gSj3v2ivgk3aE23vK25dZkRR8YrcM2I9zq/n30=";
    "wallhaven-e86m9o.jpg" = "sha256-EBEqtVjj6MSmvHG3j44h+7ByzldEiVPgXPVz4BU767A=";
    "wallhaven-e8w5wo.jpg" = "sha256-Uf39nvy5IPV43ePPrFhHwVjlkDNSHbBR0iscJGmR1lw=";
    "wallhaven-e8wl9o.jpg" = "sha256-g3fgE1/pY2cYTG9ERwwbWP971VBoluTG86KnFHNpI/w=";
    "wallhaven-jedx95.jpg" = "sha256-bYEHpZ+OAvxMbZ+TTFwxB2p28qHgRPq6Thl3bALxdmc=";
    "wallhaven-jeej1q.jpg" = "sha256-ez3QBbOkRApfrAHc0K622l5rdwWViUhIbUksw0ziZiU=";
    "wallhaven-jeew7y.jpg" = "sha256-fR8sa2mxiJdPDfVVa5rPx/viXH5FUkP5gy47bfNNfDY=";
    "wallhaven-k8kk7d.png" = "sha256-Vkm9TrmiQ4L+xg5IPnuNtEoizb/A9Sv1/TJwwuNzTZU=";
    "wallhaven-ml2wj8.jpg" = "sha256-sm816V3QjVlTm+Gsf7bjQSAYu+WZP4sl+YYXUl1vDug=";
    "wallhaven-mlye38.jpg" = "sha256-yrOfmKvxL1vcAX/ag9fJDrJ5wb24DEkCc6QKhbF2f9Y=";
    "wallhaven-og2g27.jpg" = "sha256-YM+wxVwsoumEIe3GuvDhDF8H8gN3b9tuTJ+LuF8ckk4=";
    "wallhaven-ogjgyl.png" = "sha256-TYTrDN4nDDs1dhWBiSpWJRnCfSM0Olyoa/uYSAv+oKc=";
    "wallhaven-oglzx7.jpg" = "sha256-NA1aY0qTDKQFGP25GCeX30d0ZM6Zw7XyLBpsMoN5PPE=";
    "wallhaven-pojpdm.jpg" = "sha256-oXrBaSW6f+NACWC2BMaZfzW9gOzh3i5suQAtcbb2VBU=";
    "wallhaven-qrgg2l.jpg" = "sha256-MXPZjStggk98urSGyaNCq2iBATTBrx9GCbsVYHkNMMY=";
    "wallhaven-qrgkpl.png" = "sha256-kro5hXUDbnMlZ9Jj05jJSkD2wJTN75TyjB/VM81cgXY=";
    "wallhaven-qrgqyq.jpg" = "sha256-pNfRAXJflY7Hm9OI4V/lbZ9XOGweR1VS9LXZDn2G4jE=";
    "wallhaven-qrgvll.png" = "sha256-8gb0JA+QkgrlvBmSr/CDQSwPIgrMXUVuDaZWxM1u68k=";
    "wallhaven-vpel8p.jpg" = "sha256-TVc0bnx3Vri5GOTNYh/PGSzeHtBmzDRIW4wY+A2TJ7o=";
    "wallhaven-vpylkm.png" = "sha256-pqs5KeUrKLv+SLTzPu1UrjHxMWAP9jPMcNOliUEFU58=";
    "wallhaven-vpyrm5.jpg" = "sha256-3JNpCPzqusNmrClOSdHXvz4ucRdW7zuDocu95q31CcM=";
    "wallhaven-xe9g8l.jpg" = "sha256-syG4pG7AWeNPa6rcWq2h12t5KGVP84htNYTrfQR2qp8=";
  };

  # Upstream "rices" wallpapers: link name -> { path under ryoku/assets, hash }.
  rices = {
    "rice-default.webp" = {
      path = "rices/default/wall.webp";
      hash = "sha256-DkYS70I/Z0SH/5yWyHhrE+G3xZ6Lmoo+R2w0QeHlX0A=";
    };
    "rice-noc.webp" = {
      path = "rices/noc/wall.webp";
      hash = "sha256-+QACQts2GcFMhS7MWYYQfmNM4H+u7Nswe17riNOrsos=";
    };
  };

  fetch =
    name: path: hash:
    pkgs.fetchurl {
      inherit hash;
      url = url path;
      name = lib.strings.sanitizeDerivationName name;
    };
in
lib.mapAttrsToList (name: hash: {
  inherit name;
  path = fetch name "wallpapers/${name}" hash;
}) wallpapers
++ lib.mapAttrsToList (name: v: {
  inherit name;
  path = fetch name v.path v.hash;
}) rices
