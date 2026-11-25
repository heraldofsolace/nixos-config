host := `hostname`

alias b := build
build HOST=host *ARGS:
    @#nix build .#nixosConfigurations.{{HOST}}.config.system.build.toplevel {{ARGS}}
    nh os build --hostname {{HOST}} {{ARGS}} -- --impure

# miranda is a tagged Tailscale host, so its name does not resolve for SSH: deploy over the LAN name instead.
alias bo := boot
boot HOST=host *ARGS:
    @#nixos-rebuild boot --flake .#{{HOST}} --target-host {{HOST}} --sudo --ask-sudo-password
    nix build --no-link --accept-flake-config .#checks.{{arch()}}-{{os()}}.{{HOST}}-evaluates
    nh os boot --hostname {{HOST}} --target-host {{ if HOST == "miranda" { "miranda.lan.internal" } else { HOST } }} {{ARGS}} -- --impure

alias s := switch
[default]
switch HOST=host *ARGS:
    @#nixos-rebuild switch --flake .#{{HOST}} --target-host {{HOST}} --sudo --ask-sudo-password
    nix build --no-link --accept-flake-config .#checks.{{arch()}}-{{os()}}.{{HOST}}-evaluates
    nh os switch --hostname {{HOST}} --target-host {{ if HOST == "miranda" { "miranda.lan.internal" } else { HOST } }} {{ARGS}} -- --impure
