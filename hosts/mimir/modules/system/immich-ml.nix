{ pkgs, ... }:
let
  # must be the same immich version as immich-server in heimdall's immich.nix,
  # a mismatched ml/server pair can break the api
  immichMlImage = "ghcr.io/immich-app/immich-machine-learning:v3.3.3-cuda@sha256:1bbdd544178fbd5702fba7f2932505a78ec98d6a0f90e0ae87caaa2696228f5c";
in
{
  systemd.tmpfiles.rules = [
    "d /var/lib/immich-ml-cache 0700 root root -"   # downloaded models (multi-GB)
  ];

  virtualisation.oci-containers.backend = "podman";
  virtualisation.oci-containers.containers.immich-machine-learning = {
    image = immichMlImage;
    autoStart = true;

    # heimdall's immich-server (10.0.20.17) connects here for smart search / faces
    ports = [ "0.0.0.0:3003:3003" ];

    volumes = [
      "/var/lib/immich-ml-cache:/cache"
      # immich picks the tensorrt-rtx provider whenever it is installed and drops plain cuda, but
      # tensorrt-rtx needs a turing (rtx 20) or newer card: on the 1070 and the v100s it must not load (immich issue 32767)
      "${pkgs.writeText "no-trt-rtx.py" "raise ImportError('no tensorrt-rtx on pascal or volta')"}:/opt/venv/lib/python3.13/site-packages/onnxruntime_ep_nv_tensorrt_rtx/__init__.py:ro"
    ];

    environment = {
      IMMICH_VERSION_CHECK = "false";
    };

    # gpu via cdi, needs hardware.nvidia-container-toolkit (nvidia.nix)
    extraOptions = [ "--device=nvidia.com/gpu=gtx1070" ];
  };

  networking.firewall.allowedTCPPorts = [ 3003 ];
}
