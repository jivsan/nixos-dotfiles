# zlib 1.3.2, only for octane. with nixos 26.11's zlib 1.4 OctaneServer crashes right at start
# ("libpng error", before the login window), with 1.3.2 it opens (tried 2026-12-12)
# this gives the line for the sandbox's profile. LD_LIBRARY_PATH, because the other libraries
# bring zlib 1.4 along by their own path and the first one loaded wins
# used by octane.nix (mjolnir) and octane-node.nix (mimir), drop it when octane runs without it
{ pkgs }:
let
  zlib = pkgs.zlib.overrideAttrs {
    version = "1.3.2";
    src = pkgs.fetchurl {
      url = "https://github.com/madler/zlib/releases/download/v1.3.2/zlib-1.3.2.tar.gz";
      hash = "sha256-uzKaCizQJ00FUZ1hxmfAYuBpkNcuEl7i36jeZPARnRY=";
    };
    patches = [
      # the fix nixos 26.05 had on its 1.3.2 too
      (pkgs.fetchpatch {
        name = "cve-2026-85091.patch";
        url = "https://github.com/madler/zlib/commit/df84af25dc1942490e1d1c899a07619152a46148.patch";
        hash = "sha256-TmlDNXjf25BEs5m3z8gzL85m9sAB1KsN0na9VAjQQk0=";
      })
    ];
  };
in
''
  export LD_LIBRARY_PATH="${zlib}/lib''${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
''
