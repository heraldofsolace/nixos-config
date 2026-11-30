{ pkgs, ... }:
{
  environment.systemPackages = with pkgs; [
    ripgrep
    fd
    bat
  ];

  programs.fish.enable = true;
}
