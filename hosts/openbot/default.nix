{ pkgs, ... }:

# openbot: a vm on garm that only runs openbot (openbot.run) in docker. 4 cores, 8 gb, 60 gb disk.
# the vm itself is made by opentofu in ~/my-code/openbot, and installed once with its scripts/install.sh.
# after that it's `deploy openbot` like every other host
{
  imports = [
    ./hardware-configuration.nix

    ../../modules/system/boot.nix
    ../../modules/system/locale.nix
    ../../modules/system/nix.nix
    ../../modules/system/users.nix
    ../../modules/system/dotfiles-pull.nix

    ./modules/system/openbot.nix   # openbot in docker, fenced in, with my vault, dotfiles, graphs and blender
  ];

  networking.hostName = "openbot";
  # one virtio nic, matched by en* so its name doesn't matter
  networking.useDHCP = false;
  networking.useNetworkd = true;
  systemd.network.networks."10-lan" = {
    matchConfig.Name = "en*";
    address = [ "10.0.20.26/24" ];
    gateway = [ "10.0.20.1" ];
    dns = [ "10.0.20.4" ];
    # pfsense's router ads also hand out its own ipv6 dns, which drops our internal names
    ipv6AcceptRAConfig.UseDNS = false;
    linkConfig.RequiredForOnline = "routable";
  };
  networking.firewall.enable = true;   # only ssh is open

  services.qemuGuest.enable = true;
  services.fstrim.enable = true;       # the disk is thin on garm's fast-drives
  zramSwap.enable = true;

  services.openssh = {
    enable = true;
    settings = {
      PasswordAuthentication = false;
      PermitRootLogin = "no";
    };
  };
  # me on yggdrasil too (the key still says hermod), next to the jivsan key from users.nix
  users.users.christina.openssh.authorizedKeys.keys = [
    "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIJqRu0/cwcMKm5+Rxm8jx8GfpaqCtPieqGaxetVH8Prj hermod"
  ];

  environment.systemPackages = with pkgs; [ git curl wget btop tree jq ];

  system.stateVersion = "26.11";
}
