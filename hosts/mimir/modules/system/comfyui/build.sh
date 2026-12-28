#!/usr/bin/env bash
# Build the pinned ComfyUI image on mimir. Run after changing the Containerfile,
# then `sudo nixos-rebuild switch --flake .#mimir` to (re)start the container.
set -euo pipefail
cd "$(dirname "$0")"

# the v100 image has a separate tag. building it leaves the current image alone.
case "${1:-standard}" in
  standard)
    version=v0.28.2
    tag=$version
    raylight=0
    ;;
  raylight)
    version=v0.47.5
    tag=$version-raylight-cd80cec
    raylight=1
    ;;
  *)
    echo "usage: $0 [standard|raylight]" >&2
    exit 2
    ;;
esac

sudo podman build -t "localhost/comfyui:$tag" \
  --build-arg "COMFYUI_VERSION=$version" --build-arg "WITH_RAYLIGHT=$raylight" \
  -f Containerfile .
echo "built localhost/comfyui:$tag"
