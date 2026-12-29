{ pkgs, kernelPackages }:
let
  inherit (kernelPackages) kernel;
  kmodigest = kernelPackages.callPackage ({ buildPackages }: buildPackages.kmodigest) { };
  rev = "0dbf61fa4669c8004ce45e9729803a3a3bb43aa8";
  src = pkgs.fetchFromGitHub {
    owner = "nvdriver";
    repo = "nvdriver";
    inherit rev;
    hash = "sha256-JpJGeDudWojB3R9fU2exGDWmqwiTqwGClPTxbxSdB8M=";
  };

  # only nvdriver needs this toolchain. the kernel's own rustc lacks the bare metal target.
  rustOverlay = import (builtins.fetchTarball {
    url = "https://github.com/oxalica/rust-overlay/archive/cbb147b0c1ba528cf4cf888be59d4b236ed0c59f.tar.gz";
    sha256 = "sha256-4m/NAlL71jUFV8QtEXgkGdoc/516M5gFCFRbtz29cYs=";
  });
  rust = (pkgs.extend rustOverlay).rust-bin.stable."1.100.0".minimal.override {
    targets = [ "x86_64-unknown-none" ];
  };

  # the gv100 extractor checks the exact 580.178.04 object. use the same release for cuda and nvml.
  userspace = kernelPackages.nvidiaPackages.mkDriver {
    version = "580.178.04";
    sha256_64bit = "sha256-WXWobuRb/8tib1GuM9EWmxCBhqLqR61lHnLxP6S21vk=";
    openSha256 = "sha256-7eXEROG2rQK9+Ag26nG4jFPrnKeveVUQ0ugIAshJZPQ=";
    useSettings = false;
    usePersistenced = false;
    # same nvidia-smi fix as the stock driver
    preInstall = ''export PATH=${pkgs.patchelf}/bin:$PATH'';
  };
in
{
  inherit userspace;

  firmware = pkgs.runCommand "nvdriver-mimir-firmware-${userspace.version}" { } ''
    for family in gv100 gp10x; do
      ${pkgs.python3}/bin/python3 ${src}/tools/extract_gv100_firmware.py \
        --family "$family" --rm-object ${userspace.modsrc}/nvidia/nv-kernel.o_binary \
        --out "$out/lib/firmware/nvidia-rs/${userspace.version}/$family.fw" \
        --manifest "$TMPDIR/$family.json"
    done
  '';

  driver = kernel.stdenv.mkDerivation {
    pname = "nvdriver";
    version = "${builtins.substring 0 8 rev}-${kernel.modDirVersion}";
    inherit src;
    # the kernel supplies pahole and its own rustc, so select nvdriver's rustc explicitly
    nativeBuildInputs = kernel.moduleBuildDependencies ++ [ pkgs.python3 (pkgs.lib.getBin pkgs.kmod) ];
    makeFlags = kernelPackages.kernelModuleMakeFlags ++ [
      "KERNEL_SOURCES=${kernel.dev}/lib/modules/${kernel.modDirVersion}/build"
      "RUSTC=${rust}/bin/rustc"
    ];
    # includes upstream's module checks. headless compute uses the built-in uvm.
    buildTargets = [ "modules" ];
    enableParallelBuilding = true;
    installPhase = ''
      runHook preInstall
      install -Dm644 kernel-open/nvidia_rs.ko "$out/lib/modules/${kernel.modDirVersion}/extra/nvidia_rs.ko"
      install -Dm755 tools/bind_dev_nodes.sh "$out/libexec/nvdriver-devnodes"
      runHook postInstall
    '';
    # We install only the compute module, so run nixpkgs' modules_install
    # signing step on its final stripped bytes. NixOS collects the .cer too.
    postFixup = ''
      module="$out/lib/modules/${kernel.modDirVersion}/extra/nvidia_rs.ko"
      ${pkgs.lib.getExe kmodigest} "$module"
      test -s "$module.cer"
    '';
  };
}
