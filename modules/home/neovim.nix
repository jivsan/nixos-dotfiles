{ pkgs, ... }:
{
  home.packages = with pkgs; [
    neovim
    ripgrep
    fd
    fzf
    lua-language-server
    nil
    nixpkgs-fmt
    bash-language-server
    shellcheck             # bash-language-server asks it for the warnings
    yaml-language-server
    basedpyright           # python
    clang-tools            # clangd, for c
    lazygit                # space g g
    nodejs
  ];

  home.sessionVariables.EDITOR = "nvim";
  home.shellAliases = {
    vi = "nvim";
    vim = "nvim";
  };
}
