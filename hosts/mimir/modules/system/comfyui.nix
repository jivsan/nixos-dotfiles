{ lib, ... }:
let
  # leave empty for the 1070. once both v100s are in, use their two numeric cdi
  # indices here after checking nvidia-smi and building ./comfyui/build.sh raylight.
  raylightCards = [ ];
  raylight = raylightCards != [ ];
  version = if raylight then "v0.47.5-raylight-cd80cec" else "v0.28.2";
in
{
  # comfyui as a podman container on the card (cdi, see nvidia.nix). the image is built
  # here from ./comfyui/Containerfile, nothing is pulled:  cd comfyui && ./build.sh
  # models and output are on odyn (vault/comfyui), shared with mjolnir: one catalog for both

  assertions = [{
    assertion = !raylight || (
      builtins.length (lib.unique raylightCards) == 2
      && builtins.length raylightCards == 2
      && lib.all (id: builtins.isInt id && id >= 0) raylightCards
    );
    message = "comfyui raylight needs two distinct numeric v100 cdi indices";
  }];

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
  ];

  virtualisation.oci-containers.backend = "podman";
  virtualisation.oci-containers.containers.comfyui = {
    image = "localhost/comfyui:${version}";
    autoStart = true;

    ports = [ "0.0.0.0:8188:8188" ];

    volumes = [
      "/mnt/odyn/comfyui/models:/app/ComfyUI/models"
      "/mnt/odyn/comfyui/output:/app/ComfyUI/output"
      "/mnt/odyn/comfyui/input:/app/ComfyUI/input"
      "/var/lib/comfyui/user:/app/ComfyUI/user"
      "/var/lib/comfyui/temp:/app/ComfyUI/temp"
    ];

    # gpu via cdi, needs hardware.nvidia-container-toolkit (nvidia.nix)
    extraOptions = if raylight then
      (map (id: "--device=nvidia.com/gpu=${toString id}") raylightCards)
      ++ [ "--pull=never" "--shm-size=8g" ]
    else [ "--device=nvidia.com/gpu=all" "--pull=never" ];
    environment = lib.optionalAttrs raylight {
      CUDA_DEVICE_ORDER = "PCI_BUS_ID";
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

  # web ui, mjolnir opens it at http://10.0.20.18:8188
  networking.firewall.allowedTCPPorts = [ 8188 ];
}
