# unreal engine: epic's own linux build in an fhs wrapper, the engine itself lives on the data ssd.
# the zip needs my epic sign-in, so i download it by hand: https://www.unrealengine.com/linux
# then `unreal-install <zip>`, then `unreal-editor`
{ pkgs, lib, config, ... }:
let
  engineDir = "/mnt/data_ssd/UnrealEngine";

  mkUnreal = name: binary: pkgs.buildFHSEnv {
    inherit name;
    targetPkgs = pkgs: with pkgs; [
      config.hardware.nvidia.package
      vulkan-loader
      vulkan-tools
      libGL
      libglvnd
      alsa-lib
      at-spi2-atk
      atk
      cairo
      cups
      dbus
      expat
      fontconfig
      freetype
      glib
      icu
      libdrm
      libgbm
      libpulseaudio
      libxkbcommon
      nspr
      nss
      openssl
      pango
      stdenv.cc.cc.lib
      systemd
      wayland
      zlib
      libx11
      libxcb
      libxcomposite
      libxcursor
      libxdamage
      libxext
      libxfixes
      libxi
      libxrandr
      libxrender
      libxscrnsaver
      git
      python3
      xdg-user-dirs
      xdg-utils
    ];
    runScript = pkgs.writeShellScript "${name}-run" ''
      bin="${engineDir}/Engine/Binaries/Linux/${binary}"
      if [ ! -x "$bin" ]; then
        echo "no unreal engine in ${engineDir}, run: unreal-install <zip from epic>" >&2
        exit 1
      fi
      exec "$bin" "$@"
    '';
  };

  # as me, never with sudo: unreal refuses to run as root and writes into its own folder
  unreal-install = pkgs.writeShellScriptBin "unreal-install" ''
    set -euo pipefail
    PATH=${lib.makeBinPath (with pkgs; [ coreutils unzip ])}:$PATH
    [ $# -eq 1 ] && [ -f "$1" ] || { echo "usage: unreal-install <Linux_Unreal_Engine zip>"; exit 1; }
    [ "$(id -u)" != 0 ] || { echo "run as yourself, not with sudo"; exit 1; }
    if [ -e "${engineDir}" ]; then
      echo "${engineDir} is there already. move it away first, i do not overwrite an engine."
      exit 1
    fi
    tmp="${engineDir}.unpacking"
    mkdir "$tmp"
    echo "unpacking, this takes a while..."
    unzip -q "$1" -d "$tmp"
    if [ ! -f "$tmp/Engine/Binaries/Linux/UnrealEditor" ]; then
      echo "no UnrealEditor in that zip, left it in $tmp"
      exit 1
    fi
    chmod +x "$tmp"/Engine/Binaries/Linux/UnrealEditor*
    mv "$tmp" "${engineDir}"
    echo "done. start it with: unreal-editor"
  '';
in
{
  environment.systemPackages = [
    (mkUnreal "unreal-editor" "UnrealEditor")
    (mkUnreal "unreal-cmd" "UnrealEditor-Cmd") # no window: imports and scripts
    unreal-install
    pkgs.git-lfs # the game repo keeps its big files in lfs
  ];
}
