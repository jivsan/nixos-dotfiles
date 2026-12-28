{ config, lib, pkgs, ... }:
let
  stock = !config.hardware.nvdriver.enable;
in
{
  imports = [ ../../../../modules/system/nvidia-driver.nix ./nvdriver ];

  # once both v100s show up on stock 580, set true and use deploy --boot mimir
  hardware.nvdriver.enable = false;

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

    # the gtx 1070 (pascal, until the v100s come) and the v100s (volta) only run on the 580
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

  # cdi for podman: immich-ml and comfyui ask for --device nvidia.com/gpu=all
  hardware.nvidia-container-toolkit.enable = true;

  environment.systemPackages = with pkgs; [
    nvtopPackages.nvidia
  ];
}
