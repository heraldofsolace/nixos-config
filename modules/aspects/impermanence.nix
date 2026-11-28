{ inputs, ... }: {
  flake-file.inputs.impermanence = {
    url = "github:nix-community/impermanence";
    inputs.nixpkgs.follows = "nixpkgs";
  };
  blazar.impermanence.nixos = { ... }: {
    imports = with inputs; [
      impermanence.nixosModules.impermanence
    ];
  };
}
