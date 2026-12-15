{ ... }:
{
  home.stateVersion = "26.11";

  imports = [
    ../../modules/home/git.nix
    ../../modules/home/shell.nix
  ];
}
