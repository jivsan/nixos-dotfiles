{ config, lib, pkgs, utils, ... }:
let
  # pinned to a revision: another file gives vectors that don't compare with the stored
  # ones, and a new model name makes heimdall's embedder re-embed the whole vault
  model = pkgs.fetchurl {
    url = "https://huggingface.co/Qwen/Qwen3-Embedding-4B-GGUF/resolve/f4602530db1d980e16da9d7d3a70294cf5c190be/Qwen3-Embedding-4B-Q8_0.gguf";
    hash = "sha256-tgrlzi3WoLd/gsrfId7x8xCj4QzeOArQCBsHqdQWlJ0=";
  };
  notesPort = 8081;   # heimdall's embedder: one vector per note
  queryPort = 8082;   # heimdall's bridge: one vector per question
  # llama-server flags, as the settings of services.llama-cpp (26.11)
  common = {
    host = "0.0.0.0";
    model = "${model}";
    embedding = true;
    pooling = "last";                     # Qwen3 puts the meaning in the last token
    alias = "Qwen3-Embedding-4B-Q8_0";    # keep in sync with MUNINN_EMBED_MODEL in heimdall's embed.py
    parallel = 1;
  };
  # an input is embedded in one pass, so it must fit the batch
  window = n: { ctx-size = n; batch-size = n; ubatch-size = n; };
  # the question server is a unit of its own, so it gets the same flags as a list
  toArgs = lib.cli.toCommandLine (name: { option = "--${name}"; sep = null; explicitBool = false; });
  queryFlags = toArgs (common // window 2048 // { port = queryPort; threads = 8; });
  # the first request pages the model in (25 s under load), so pay that here,
  # not on the first question
  warmUp = pkgs.writeShellScript "llama-cpp-query-warm-up" ''
    for _ in $(${pkgs.coreutils}/bin/seq 1 40); do
      ${pkgs.curl}/bin/curl -fsS -m 2 http://127.0.0.1:${toString queryPort}/health >/dev/null 2>&1 && break
      ${pkgs.coreutils}/bin/sleep 1
    done
    ${pkgs.curl}/bin/curl -fsS -m 45 http://127.0.0.1:${toString queryPort}/v1/embeddings \
      -H 'Content-Type: application/json' -d '{"model":"warm-up","input":"warm up"}' >/dev/null 2>&1 || true
  '';
in
{
  # embeddings for vault search and note placement, only heimdall calls /v1/embeddings here.
  # notes are on the card again since the miner is off (2026-12-04): an 8,000-char note in well
  # under a second, ~50 s on the cpu. questions stay on the cpu (0.5 s, no vram)
  services.llama-cpp = {
    enable = true;
    # cuda build for mimir's cards only (cudaCapabilities in nvidia.nix)
    package = pkgs.llama-cpp.override { cudaSupport = true; };
    settings = common // window 8192 // {
      port = notesPort;
      threads = 16;                       # the physical cores, for whatever doesn't fit the card
      # the card is shared with comfyui, immich and the octane node: -ngl stays auto, so --fit only
      # loads what fits (1 gb margin), and after 2 idle minutes it lets go of the card
      sleep-idle-seconds = 120;
    };
  };

  # second instance for questions only, on the cpu build (pkgs.llama-cpp): llama-server runs all slots in
  # one pass, so a question sent above would wait for the note being embedded
  systemd.services.llama-cpp-query = {
    description = "LLaMA C++ server: question embeddings for the muninn bridge";
    inherit (config.systemd.services.llama-cpp) after wantedBy;
    serviceConfig = config.systemd.services.llama-cpp.serviceConfig // {
      StateDirectory = "llama-cpp-query";
      CacheDirectory = "llama-cpp-query";
      WorkingDirectory = "/var/lib/llama-cpp-query";
      Environment = [ "LLAMA_CACHE=/var/cache/llama-cpp-query" ];
      ExecStart = "${pkgs.llama-cpp}/bin/llama-server ${utils.escapeSystemdExecArgs queryFlags}";
      ExecStartPost = warmUp;
    };
  };

  # reachable from heimdall over VLAN 20
  networking.firewall.allowedTCPPorts = [ notesPort queryPort ];
}
