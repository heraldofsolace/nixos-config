{
  self,
  lib',
  ...
}:
{
  flake-file.inputs.deploy-rs = {
    url = "github:serokell/deploy-rs";
    inputs.nixpkgs.follows = "nixpkgs";
  };

  flake = {
    deploy = lib'.mkDeploy {
      inherit self;
    };
  };
}
