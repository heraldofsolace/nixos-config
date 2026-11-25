{ den, ... }:
{
  den.quirks.nixpkgsOverlays.description = "Nixpkgs overlay lists collected from aspects, applied once to the shared pkgs (home-manager.useGlobalPkgs)";

  # An aspect contributes with `blazar.<aspect>.nixpkgsOverlays = [ (final: prev: { ... }) ];`; the consumer in
  # modules/defaults.nix flattens them into `nixpkgs.overlays`.
  #
  # Quirk data is scope-local: each entity collects only what its own scope emits. An aspect the user includes (hyprland,
  # say) emits in the user scope, while the consumer reads `nixpkgsOverlays` at host scope and would always see `[ ]`.
  # `pipe.expose` lifts child-scope quirk data into the parent (host) scope.
  den.policies.expose-nixpkgs-overlays =
    let
      inherit (den.lib.policy) pipe;
    in
    _: [ (pipe.from "nixpkgsOverlays" [ pipe.expose ]) ];

  den.default.includes = [ den.policies.expose-nixpkgs-overlays ];
}
