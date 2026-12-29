{ config, lib, pkgs, ... }:
let
  stock = !config.hardware.nvdriver.enable;
  v100Watts = 200;
in
{
  imports = [ ../../../../modules/system/nvidia-driver.nix ./nvdriver ];

  # ordinary boots stay on 580. select the experimental entry for one boot with bootctl.
  specialisation.nvdriver.configuration.hardware.nvdriver.enable = lib.mkForce true;

  # headless nvidia compute, no desktop
  nixpkgs.config.allowUnfree = true;

  # cuda 13 (26.11's default) has no pascal (1070) or volta (v100), so mimir stays on cuda 12,
  # and cuda builds like llama.cpp target just these two cards
  nixpkgs.overlays = [ (final: prev: { cudaPackages = final.cudaPackages_12; }) ];
  nixpkgs.config.cudaCapabilities = [ "6.1" "7.0" ];

  services.xserver.videoDrivers = lib.optional stock "nvidia";   # loads the driver, doesn't start x

  hardware.nvidia = lib.mkIf stock {
    nvidiaSettings = false;
    # keeps the card set up while idle, so the gpu exporter's nvidia-smi every 15 s
    # only reads numbers instead of waking the card (and its fans)
    nvidiaPersistenced = true;

    # the gtx 1070 (pascal) and the v100s (volta) only run on the 580
    # legacy branch, closed module. this overrides the shared module for mimir only, mjolnir keeps
    # the open stable driver. same patchelf fix as the shared module
    open = lib.mkForce false;
    package = lib.mkForce (config.boot.kernelPackages.nvidiaPackages.legacy_580.overrideAttrs (old: {
      preInstall = toString (old.preInstall or "") + "\nexport PATH=${pkgs.patchelf}/bin:$PATH\n";
    }));
  };

  # the open module loaded nvidia_uvm at boot, the closed one leaves it to udev. load it early so
  # the cdi spec the containers use always has /dev/nvidia-uvm
  boot.kernelModules = lib.optional stock "nvidia_uvm";

  hardware.graphics.enable = true;   # cuda and the containers need these libs

  # keep numeric CDI names too. resolve model roles from the current UUIDs at boot.
  hardware.nvidia-container-toolkit = {
    enable = true;
    extraArgs = [ "--device-name-strategy=uuid" ];
  };

  systemd.services = let
    needsGpus = {
      requires = [ "mimir-gpus.service" ];
      after = [ "mimir-gpus.service" ];
    };
    needsCdi = {
      requires = [ "nvidia-container-toolkit-cdi-generator.service" ];
      after = [ "nvidia-container-toolkit-cdi-generator.service" ];
    };
  in {
    mimir-gpus = {
      description = "Identify Mimir's GPUs and cap each V100 before use";
      after = lib.optional stock "nvidia-persistenced.service";
      serviceConfig = {
        Type = "oneshot";
        RemainAfterExit = true;
        RuntimeDirectory = "mimir-gpus";
      };
      path = [ config.hardware.nvidia.package.bin pkgs.jq ];
      script = ''
        set -euo pipefail
        v100=()
        gtx=()
        while IFS=', ' read -r id uuid; do
          [[ "$uuid" =~ ^GPU-[0-9a-fA-F-]+$ ]] || exit 1
          case "''${id,,}" in
            0x1db110de) v100+=("$uuid") ;;
            0x1b8110de) gtx+=("$uuid") ;;
          esac
        done < <(nvidia-smi --query-gpu=pci.device_id,uuid --format=csv,noheader)
        if (( ''${#v100[@]} != 2 || ''${#gtx[@]} != 1 )); then
          echo "expected two V100 SXM2s and one GTX 1070" >&2
          exit 1
        fi
        for gpu in "''${v100[@]}"; do
          nvidia-smi -i "$gpu" -pl ${toString v100Watts}
          cap=$(nvidia-smi -i "$gpu" --query-gpu=enforced.power.limit --format=csv,noheader,nounits)
          [[ "$cap" =~ ^${toString v100Watts}([.]0+)?$ ]] || { echo "unexpected V100 limit $cap" >&2; exit 1; }
        done
        echo "CUDA_VISIBLE_DEVICES=''${gtx[0]}" > "$RUNTIME_DIRECTORY/notes"
        jq -n --arg g "''${gtx[0]}" --arg a "''${v100[0]}" --arg b "''${v100[1]}" \
          '{($g):"gtx1070", ($a):"v100a", ($b):"v100b"}' > "$RUNTIME_DIRECTORY/roles.json"
      '';
    };

    # Add aliases for Podman without relying on PCI enumeration order or publishing UUIDs.
    nvidia-container-toolkit-cdi-generator = needsGpus // {
      postStart = ''
        set -eu
        spec="$RUNTIME_DIRECTORY/nvidia-container-toolkit.json"
        ${pkgs.jq}/bin/jq -e --slurpfile roles /run/mimir-gpus/roles.json '
          [.devices[] | .name = $roles[0][.name] | select(.name)] as $named
          | if ([$named[].name] | sort) == ["gtx1070","v100a","v100b"]
            then .devices += $named else error("missing GPU in CDI spec") end
        ' "$spec" > "$spec.tmp"
        mv "$spec.tmp" "$spec"
      '';
    };
    podman-comfyui = needsCdi;
    podman-immich-machine-learning = needsCdi;
    podman-dcgm-exporter = lib.mkIf stock needsCdi;   # no container in the nvdriver entry, so no unit either
    llama-cpp = needsGpus // {
      serviceConfig.EnvironmentFile = "/run/mimir-gpus/notes";
    };
    octane-node = needsGpus;
  };

  environment.systemPackages = with pkgs; [
    nvtopPackages.nvidia
  ];
}
