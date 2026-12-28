{ config, lib, pkgs, ... }:
let
  inherit (import ./packages.nix { inherit pkgs; inherit (config.boot) kernelPackages; })
    driver firmware userspace;
  stockModules = [ "nvidia" "nvidia_uvm" "nvidia_modeset" "nvidia_drm" ];
  needsDriver = {
    requires = [ "nvdriver-devnodes.service" ];
    after = [ "nvdriver-devnodes.service" ];
  };
  needsCdi = {
    requires = [ "nvidia-container-toolkit-cdi-generator.service" ];
    after = [ "nvidia-container-toolkit-cdi-generator.service" ];
  };
in
{
  options.hardware.nvdriver.enable = lib.mkEnableOption "nvdriver for mimir's two v100 sxm2 cards";

  config = lib.mkIf config.hardware.nvdriver.enable {
    # keep nvidia-smi, cuda and the exporter on the same libraries without loading nvidia.ko
    hardware.nvidia.package = lib.mkForce userspace;
    hardware.graphics.extraPackages = [ userspace.out ];
    environment.systemPackages = [ userspace.bin ];
    hardware.firmware = [ firmware ];

    boot.extraModulePackages = [ driver ];
    boot.blacklistedKernelModules = [ "nouveau" "nova_core" "nvidiafb" ] ++ stockModules;
    # an explicit modprobe from userspace ignores a blacklist
    boot.extraModprobeConfig = lib.concatMapStrings
      (name: "install ${name} ${pkgs.coreutils}/bin/false\n") stockModules + ''
      options nvidia_rs driver_version=${userspace.version} runtime_engines=1 nvlink=1 idle_pstate=1 v100_hbm_ndiv=0 unpriv_profiling=0
    '';

    # nvml looks up the character devices here. cdi needs real nodes under /dev/nvidia* too.
    services.udev.extraRules = ''
      KERNEL=="nvidia-rs-rmapi-ctl", MODE="0666", SYMLINK+="char/195:255"
      KERNEL=="nvidia-rs-rmapi-gpu[0-9]*", MODE="0666", SYMLINK+="char/195:%n"
      KERNEL=="nvidia-rs-uvm", MODE="0666", SYMLINK+="char/504:0"
    '';
    hardware.nvidia-container-toolkit = {
      suppressNvidiaDriverAssertion = true;
      mounts = [{
        hostPath = "/dev/char";
        containerPath = "/dev/char";
        mountOptions = [ "ro" "nosuid" "rbind" ];
      }];
    };

    systemd.services = {
      nvdriver-devnodes = {
        description = "Load nvdriver for both V100s and expose CUDA device nodes";
        wantedBy = [ "multi-user.target" ];
        after = [ "systemd-modules-load.service" "systemd-udev-trigger.service" ];
        path = [ pkgs.bash pkgs.kmod pkgs.systemd pkgs.util-linux pkgs.gawk pkgs.gnugrep pkgs.coreutils ];
        serviceConfig = {
          Type = "oneshot";
          RemainAfterExit = true;
          ExecStop = "${driver}/libexec/nvdriver-devnodes --unbind";
        };
        # load here instead of boot.kernelModules so the 1070 never ends up in pci_target
        script = ''
          set -euo pipefail
          # nvidia_rs also publishes /sys/module/nvidia as a symlink
          if [[ -d /sys/module/nvidia && ! -L /sys/module/nvidia ]]; then
            echo "stock nvidia is loaded, nvdriver needs a fresh boot" >&2
            exit 1
          fi
          cards=()
          for dev in /sys/bus/pci/devices/*; do
            [[ $(<"$dev/vendor") == 0x10de && $(<"$dev/device") == 0x1db1 ]] || continue
            cards+=("''${dev##*/}")
          done
          if (( ''${#cards[@]} != 2 )); then
            echo "expected two V100 SXM2 16 GB cards (10de:1db1), found ''${#cards[@]}" >&2
            exit 1
          fi
          modprobe nvidia_rs "pci_target=''${cards[0]},''${cards[1]}"
          for card in "''${cards[@]}"; do
            if [[ ! -e /sys/bus/pci/drivers/nvidia_rs/$card ]]; then
              echo "nvdriver did not bind $card" >&2
              exit 1
            fi
          done
          udevadm wait --timeout=60 /dev/nvidia-rs-rmapi-ctl /dev/nvidia-rs-rmapi-gpu{0,1} /dev/nvidia-rs-uvm
          ${driver}/libexec/nvdriver-devnodes --bind
          for node in /dev/nvidia{ctl,0,1,-uvm}; do
            test -c "$node"
          done
        '';
      };
      nvidia-container-toolkit-cdi-generator = needsDriver;
      nvidia-gpu-exporter = needsDriver;
      llama-cpp = needsDriver;
      octane-node = needsDriver;
      podman-comfyui = needsCdi;
      podman-immich-machine-learning = needsCdi;
    };
  };
}
