{ config, lib, ... }:
{
  # nvidia's dcgm on :9400 for the gpu nodes dashboard in grafana. nvidia-smi can't read the v100s' nvlink
  # traffic, dcgm can. gpu-exporter.nix stays, the ai gateway dashboard and homarr read that one
  # not in the nvdriver boot entry: dcgm is untested there
  config = lib.mkIf (!config.hardware.nvdriver.enable) {
    virtualisation.oci-containers.backend = "podman";
    virtualisation.oci-containers.containers.dcgm-exporter = {
      image = "nvcr.io/nvidia/k8s/dcgm-exporter:4.4.2-4.7.1-ubuntu22.04@sha256:0b98c0aceb106d3eac170bbaf21e70da7bc3a5136991fced511ea1f3dd0022e0";
      autoStart = true;
      ports = [ "0.0.0.0:9400:9400" ];
      volumes = [ "${./dcgm-counters.csv}:/etc/dcgm-exporter/mimir.csv:ro" ];

      # nvlink and pcie are averages over this interval, so it's as long as prometheus' scrape
      # interval: a shorter one would miss what happens between two scrapes
      cmd = [ "-f" "/etc/dcgm-exporter/mimir.csv" "-c" "15000" ];

      # it puts this in a label on everything. without it that's the container id, so a new set of
      # series after every restart
      hostname = "mimir";

      # the driver only lets an admin read the nvlink and pcie counters
      extraOptions = [
        "--device=nvidia.com/gpu=all"
        "--cap-add=SYS_ADMIN"
      ];
    };

    # reachable from heimdall over VLAN 20
    networking.firewall.allowedTCPPorts = [ 9400 ];
  };
}
