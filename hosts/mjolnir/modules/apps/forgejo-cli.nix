{ pkgs, ... }:

# forgejo from the terminal, and what t3 code uses for pull requests and cloning from git.oryxserver.org
# sign in once: fj --host https://git.oryxserver.org auth add-token
{
  environment.systemPackages = [ pkgs.forgejo-cli ];
}
