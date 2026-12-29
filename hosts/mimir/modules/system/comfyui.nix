{ lib, ... }:
let
  # both images see only the V100s. build the matching tag before switching.
  raylight = true;
  version = if raylight then "v0.50.0-raylight-cd80cec-manager" else "v0.28.2";
in
{
  # comfyui as a podman container on the card (cdi, see nvidia.nix). the image is built
  # here from ./comfyui/Containerfile, nothing is pulled:  cd comfyui && ./build.sh
  # models and output are on odyn (vault/comfyui), shared with mjolnir: one catalog for both

  boot.supportedFilesystems = [ "nfs" ];

  # no x-systemd.automount: podman resolves bind paths at container start and would
  # bind the empty, untriggered dir
  fileSystems."/mnt/odyn/comfyui" = {
    device = "10.0.20.6:/mnt/vault/comfyui";
    fsType = "nfs";
    options = [
      "nfsvers=4.2"
      "soft"
      "noatime"
      "_netdev"
      "nofail"
      "rsize=1048576"
      "wsize=1048576"
      "x-systemd.mount-timeout=30"
      "retry=2"
    ];
  };

  # user/ has a sqlite db and temp/ is hot scratch, so both stay on local disk, not nfs
  systemd.tmpfiles.rules = [
    "d /var/lib/comfyui       0755 root root -"
    "d /var/lib/comfyui/user  0755 root root -"
    "d /var/lib/comfyui/temp  0755 root root -"
    "d /var/lib/comfyui/custom_nodes 0755 root root -"
    "d /var/lib/comfyui/venv         0755 root root -"
  ];

  virtualisation.oci-containers.backend = "podman";
  virtualisation.oci-containers.containers.comfyui = {
    image = "localhost/comfyui:${version}";
    autoStart = true;

    # edda talks to loopback. i use the second address from mjolnir.
    ports = [ "127.0.0.1:8188:8188" "10.0.20.18:8188:8188" ];

    volumes = [
      "/mnt/odyn/comfyui/models:/app/ComfyUI/models"
      "/mnt/odyn/comfyui/output:/app/ComfyUI/output"
      "/mnt/odyn/comfyui/input:/app/ComfyUI/input"
      "/var/lib/comfyui/user:/app/ComfyUI/user"
      "/var/lib/comfyui/temp:/app/ComfyUI/temp"
    ] ++ lib.optionals raylight [
      # keep manager installs across container updates and leave bundled raylight visible.
      "/var/lib/comfyui/custom_nodes:/app/custom_nodes"
      "/var/lib/comfyui/venv:/app/venv"
    ];

    # gpu via cdi, needs hardware.nvidia-container-toolkit (nvidia.nix)
    extraOptions = [
      "--device=nvidia.com/gpu=v100a"
      "--device=nvidia.com/gpu=v100b"
      "--pull=never"
    ] ++ lib.optional raylight "--shm-size=8g";
    environment = {
      CUDA_DEVICE_ORDER = "PCI_BUS_ID";
    } // lib.optionalAttrs raylight {
      NCCL_P2P_LEVEL = "NVL";
      NCCL_IB_DISABLE = "1";
      RAY_USAGE_STATS_ENABLED = "0";
      HF_HUB_DISABLE_TELEMETRY = "1";
      DO_NOT_TRACK = "1";
    };
  };

  # no start without the odyn mount, or it serves an empty model library. so comfyui
  # (and the discord bot, when it's on) needs odyn up
  systemd.services.podman-comfyui.unitConfig.RequiresMountsFor = "/mnt/odyn/comfyui";

  # podman forwards published ports before the input firewall sees them.
  # check the source on the lan before address translation, like wowsims.
  networking.firewall.extraCommands = ''
    iptables -t raw -N comfyui-only 2>/dev/null || iptables -t raw -F comfyui-only
    iptables -t raw -A comfyui-only -i lo -j RETURN
    iptables -t raw -A comfyui-only -i enp5s0 -s 10.0.20.100 -m mac --mac-source a0:36:9f:63:87:e6 -j RETURN
    iptables -t raw -A comfyui-only -j DROP
    # cover the published ports and packets routed straight to the podman bridge.
    for dest in 10.0.20.18 127.0.0.1 10.88.0.0/16; do
      iptables -t raw -C PREROUTING -p tcp -d "$dest" --dport 8188 -j comfyui-only 2>/dev/null \
        || iptables -t raw -A PREROUTING -p tcp -d "$dest" --dport 8188 -j comfyui-only
    done
  '';
  networking.firewall.extraStopCommands = ''
    for dest in 10.0.20.18 127.0.0.1 10.88.0.0/16; do
      iptables -t raw -D PREROUTING -p tcp -d "$dest" --dport 8188 -j comfyui-only 2>/dev/null || true
    done
    iptables -t raw -F comfyui-only 2>/dev/null || true
    iptables -t raw -X comfyui-only 2>/dev/null || true
  '';
}
