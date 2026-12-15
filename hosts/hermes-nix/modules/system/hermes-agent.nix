{ inputs, config, lib, pkgs, ... }:

# hermes on hermes-nix, with everything it needs to know my setup:
# - my vault at /mnt/muninn (session reports, notes, journal), read and write like on yggdrasil
# - the graphify graphs of the vault and of nixos-dotfiles, over ssh on heimdall, with its own key
# - my nixos-dotfiles to read, at /var/lib/hermes/nixos-dotfiles, pulled from github every 10 minutes
# - claude's skills, notes and homelab context, pushed from mjolnir by `claude-to-hermes`
# - my blender on mjolnir, over ssh with the same key
# no browser, no wowx, no api server: those stay on yggdrasil
let
  # its own key for the mcp servers, made on the vm the first time it boots (hermes-ssh-key below).
  # heimdall lets it start graphify-mcp and nothing else (hosts/heimdall/default.nix), mjolnir the
  # blender mcp and nothing else (hosts/mjolnir/modules/system/yggdrasil-link.nix)
  mcpKey = "/var/lib/hermes-ssh/id_ed25519";
  ssh = [ "-o" "BatchMode=yes" "-o" "ConnectTimeout=10" "-o" "IdentitiesOnly=yes" "-i" mcpKey ];
  graphify = graph: {
    command = "ssh";
    args = ssh ++ [
      "christina@10.0.20.17"
      "env" "HOME=/var/lib/huginn" "/var/lib/huginn/.local/bin/graphify-mcp"
      "/var/lib/huginn/graphs/${graph}/graph.json"
    ];
  };
  dotfiles = "/var/lib/hermes/nixos-dotfiles";
in
{
  imports = [ inputs.hermes-agent.nixosModules.default ];

  services.hermes-agent = {
    enable = true;
    addToSystemPackages = true;
    # gpt-6.3-astra on my chatgpt plan, until a local model runs on mimir's v100s. no api key: the login
    # is hermes' own, made once on this vm with `hermes auth add openai-codex` (a code i type in on
    # chatgpt.com); it lives in /var/lib/hermes/.hermes and hermes renews it by itself
    settings.model = {
      provider = "openai-codex";
      default = "gpt-6.3-astra";
    };
    # kimi k3 on my kimi pro plan stays as the first backup (KIMI_API_KEY=sk-kimi-... in /etc/hermes/env),
    # on the overseas endpoint (api.kimi.ai; api.kimi.com is the china one)
    settings.providers.kimi-plan = {
      api = "https://api.kimi.ai/coding/v1";
      key_env = "KIMI_API_KEY";
      transport = "chat_completions";
      models.k3 = { context_length = 1048576; supports_vision = true; };
    };
    # when chatgpt's limits run out the turn moves to the kimi plan, then to kimi k3 on openrouter
    # (OPENROUTER_API_KEY=... in /etc/hermes/env), sail research only, like on yggdrasil. a backup without
    # its key is skipped
    settings.fallback_providers = [
      # hermes knows kimi only by api.kimi.com, so its kimi tool-call fix is switched on by hand
      { provider = "custom:kimi-plan"; model = "k3"; reasoning_echo = true; }
      { provider = "openrouter"; model = "moonshotai/kimi-k3"; }
    ];
    settings.provider_routing.only = [ "sail-research/fp4" ];
    # mcp tools are loaded only when needed
    settings.tools.tool_search.enabled = "on";
    settings.agent.disabled_toolsets = [ "cronjob" "session_search" "tts" ];
    # every reasoning line redraws the cli's status bar, and it flickers over ssh
    settings.display.show_reasoning = false;
    # claude's skills and notes (skill `claude-memory`), pushed from mjolnir by `claude-to-hermes`.
    # the index of claude's notes goes into every session, the notes are read on demand
    settings.skills.external_dirs = [ "/var/lib/hermes/claude/skills" ];
    settings.skills.auto_load = [ "claude-memory" ];
    # search through my own searxng on the helheim cluster, pages through firecrawl's keyless tier
    settings.web.search_backend = "searxng";
    settings.web.extract_backend = "firecrawl";
    extraPackages = [ pkgs.python3 pkgs.git ];
    environmentFiles = [ "/etc/hermes/env" ];
    environment.SEARXNG_URL = "https://search.oryxserver.org";
    mcpServers = {
      graphify-dotfiles = graphify "dotfiles";
      graphify-vault = graphify "vault";
      # my blender on mjolnir: needs my blender open (the extension on mjolnir's localhost:9876)
      blender = {
        command = "ssh";
        args = ssh ++ [ "christina@10.0.20.100" "blender" ];
      };
    };
  };

  # same ids as on yggdrasil, so /var/lib/hermes can move between the two
  users.users.hermes.uid = 999;
  users.groups.hermes.gid = 999;
  users.users.christina.extraGroups = [ config.services.hermes-agent.group ];

  programs.ssh.knownHosts."10.0.20.17".publicKey =
    "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIMafsna8LlSXtsC1h7kSPV3Y3gcTnXdmTNvHArpIUoQZ";
  # mjolnir
  programs.ssh.knownHosts."10.0.20.100".publicKey =
    "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIIly980X2Lw7E3AiWvKeNs042hmgTaVEFzCcq6Ugqxiw";

  # the key is made here and never leaves the vm. its public half goes into heimdall's config by hand
  # (cat /var/lib/hermes-ssh/id_ed25519.pub)
  systemd.services.hermes-ssh-key = {
    description = "hermes' own ssh key for its mcp servers on heimdall and mjolnir";
    wantedBy = [ "multi-user.target" ];
    before = [ "hermes-agent.service" ];
    unitConfig.ConditionPathExists = "!${mcpKey}";
    serviceConfig.Type = "oneshot";
    script = ''
      install -d -m 0750 -o root -g hermes /var/lib/hermes-ssh
      ${pkgs.openssh}/bin/ssh-keygen -q -t ed25519 -N "" -C hermes-mcp@hermes-nix -f ${mcpKey}
      # root:hermes 0640: ssh only checks the permissions of keys the caller owns
      chgrp hermes ${mcpKey}
      chmod 0640 ${mcpKey}
    '';
  };

  # my vault, the same nfs export as ~/muninn on my other hosts. odyn maps every client to the vault owner,
  # so hermes can write there (reports into _inbox). the unit is ProtectSystem=strict, so the mount needs
  # a ReadWritePaths entry or it's read-only inside it
  boot.supportedFilesystems = [ "nfs" ];
  fileSystems."/mnt/muninn" = {
    device = "10.0.20.6:/mnt/vault/obsidian/muninn";
    fsType = "nfs";
    options = [
      "nfsvers=4.2"
      "soft"
      "noatime"
      "_netdev"
      "nofail"
      "x-systemd.automount"
      "x-systemd.idle-timeout=600"
      "x-systemd.mount-timeout=30"
      "retry=2"
    ];
  };
  systemd.services.hermes-agent.serviceConfig.ReadWritePaths = [ "-/mnt/muninn" ];

  # my nixos-dotfiles, a copy for hermes to read (it can't push anything: the repo is public, there's no
  # login). --ff-only: if hermes changes files in it, the pull fails visibly instead of throwing them away
  systemd.services.hermes-dotfiles = {
    description = "Pull nixos-dotfiles from GitHub for hermes to read";
    after = [ "network-online.target" ];
    wants = [ "network-online.target" ];
    path = [ pkgs.git ];
    serviceConfig = {
      Type = "oneshot";
      User = "hermes";
      Group = "hermes";
    };
    script = ''
      if [ -d ${dotfiles}/.git ]; then
        git -C ${dotfiles} pull --ff-only --quiet origin main
      else
        git clone --quiet https://github.com/jivsan/nixos-dotfiles ${dotfiles}
      fi
    '';
  };
  systemd.timers.hermes-dotfiles = {
    wantedBy = [ "timers.target" ];
    timerConfig = {
      OnBootSec = "1m";
      OnUnitActiveSec = "10m";
      RandomizedDelaySec = "1m";
    };
  };

  # the cli won't reach the gateway while .hermes is group-writable (unsafe_control_permissions),
  # and the module sets 2770 on every activation and in tmpfiles. so: chmod g-w right after its
  # setup, and my tmpfiles line goes first (tmpfiles keeps the first line for a path)
  system.activationScripts.hermes-home-not-group-writable =
    lib.stringAfter [ "hermes-agent-setup" ] "chmod g-w /var/lib/hermes/.hermes";
  systemd.tmpfiles.rules = lib.mkMerge [
    (lib.mkBefore [ "d /var/lib/hermes/.hermes 2750 hermes hermes - -" ])
    [
      "d /etc/hermes     0755 root root -"
      "f /etc/hermes/env 0600 root root -"
      "d /var/lib/hermes/claude 2770 hermes hermes -"
      # what i put in the workspace stays editable for hermes, whatever my umask
      "a+ /var/lib/hermes/workspace - - - - default:group:hermes:rwx,group:hermes:rwx"
    ]
  ];
}
