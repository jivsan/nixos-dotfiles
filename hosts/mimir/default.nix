{ config, lib, pkgs, pkgs-unstable, ... }:
{
  imports = [
    ./hardware-configuration.nix

    # shared fleet modules
    ../../modules/system/boot.nix
    ../../modules/system/locale.nix
    ../../modules/system/nix.nix
    ../../modules/system/users.nix
    ../../modules/system/neovim.nix
    ../../modules/system/tailscale.nix
    ../../modules/apps/herdr.nix
    ../../modules/apps/claude-code.nix
    ../../modules/apps/codex.nix
    ../../modules/system/t3code-server.nix  # t3 code server for gpu and heavy threads, mjolnir's app connects over ssh
    ../../modules/system/agent-memory.nix   # claude's memory notes, same copy as mjolnir and yggdrasil
    ../../modules/system/muninn.nix
    ../../modules/system/studio.nix      # /mnt/studio + /mnt/studio-cache on odyn, /mnt/data_ssd/<folder> links

    # mimir's own: ai / gpu stack
    ./modules/system/nvidia.nix
    ./modules/system/storage.nix          # brunnr: zfs stripe on the two sas disks for the nix cache
    ./modules/system/nix-cache-server.nix # the fleet nix cache on brunnr (ncps behind nginx :5000)
    ./modules/system/forgejo-runner.nix   # ci for nixos-dotfiles: builds every host, fills the cache
    ./modules/system/immich-ml.nix
    ./modules/system/comfyui.nix
    ./modules/system/voice.nix            # whisper + kokoro for heimdall's brain bridge
    ./modules/system/embeddings.nix       # Qwen3-Embedding-4B for vault search and placement (heimdall)
    ./modules/system/exporters.nix        # host numbers for heimdall's prometheus
    ./modules/system/gpu-exporter.nix     # gpu numbers for heimdall's prometheus
    ./modules/system/dcgm-exporter.nix    # nvlink and more gpu numbers, for the gpu nodes dashboard
#   ./modules/system/llm.nix              # chat models for heimdall's ai-gateway, needs a 16 gb card
    ./modules/system/octane-node.nix    # octane render node for mjolnir
    ./modules/system/test-node.nix        # the agents' blender test node (mimir-blender runs blender-job here)
#   ./modules/system/krig-miner.nix       # pearl mining for kryptex, off since 2026-12-04: not worth it any more
    ./modules/system/wowsims.nix          # the engine for my wowsims page in the cluster (sims.oryxserver.org)
#    ./modules/system/discordbot.nix      # off until /var/lib/discordbot/.env exists
  ];

  # the newest kernel zfs supports (the brunnr pool), not simply the newest: zfs can trail a new kernel by weeks.
  # moves up by itself once zfs supports the next one (from the nixos wiki's zfs page)
  boot.kernelPackages =
    let
      zfsOk = name: kp:
        builtins.match "linux_[0-9]+_[0-9]+" name != null
        && (builtins.tryEval kp).success
        && !kp.${config.boot.zfs.package.kernelModuleAttribute}.meta.broken;
      ok = lib.filterAttrs zfsOk pkgs-unstable.linuxKernel.packages;
    in
    lib.last (lib.sort (a: b: lib.versionOlder a.kernel.version b.kernel.version) (lib.attrValues ok));

  networking.hostName = "mimir";
  networking.useDHCP = false;

  # bare metal nic name (ip -br link), not ens18 like the proxmox vms
  networking.interfaces.enp5s0.ipv4.addresses = [{
    address = "10.0.20.18";
    prefixLength = 24;
  }];
  networking.defaultGateway = "10.0.20.1";
  networking.nameservers = [ "10.0.20.4" ];   # pi-hole, resolves *.oryxserver.org locally
  networking.firewall.enable = true;

  services.openssh = {
    enable = true;
    settings = {
      PasswordAuthentication = false;
      PermitRootLogin = "no";
    };
  };

  environment.systemPackages = with pkgs; [
    git curl wget htop tree jq
  ];

  system.stateVersion = "26.05";
}
