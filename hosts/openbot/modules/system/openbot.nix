{ config, lib, pkgs, ... }:

# openbot (openbot.run) in docker, from its official image: my agents (claude on my claude plan, codex on my
# chatgpt plan) with my vault, my dotfiles, the graphs and my blender. i use it from openbot.run/app or the
# iphone app; the server publishes no port, it connects out to openbot's account service.
#
# its agents have full access inside the container and never ask first, so the container is the fence:
# - docker remaps users: openbot's uid 1000 in the container is ${uid} here, not me (i have sudo here)
# - its network reaches the internet, and on my lan only pi-hole (dns), mjolnir's ssh and heimdall's ssh.
#   mjolnir and heimdall let its key start blender and the graphs and nothing else, only from 10.0.20.26
# - it gets /vault (my vault, read and write like hermes), /dotfiles (read only) and /mcp (its key, read only).
#   no docker socket, no home folder, no other keys
let
  # a new release: version, digest (`skopeo inspect --format '{{.Digest}}' docker://ghcr.io/openbot-hub/openbot:<v>`)
  # and that release's docker/seccomp.json, then deploy. the app's update button doesn't work here, on purpose
  version = "0.89.0";
  image = "ghcr.io/openbot-hub/openbot:${version}@sha256:96967f8939f13d7ccfbb383df76dc5b10eb6dddbbadd64675e00961b6c5026b1";
  # docker's default profile plus clone/unshare for the electron sandbox (their docs: never seccomp=unconfined)
  seccomp = ./openbot-seccomp-0.89.0.json;

  # docker's user remap: container ids start at 2000000 here (my own subuid range starts at 100000)
  remapStart = 2000000;
  uid = toString (remapStart + 1000);

  data = "/var/lib/openbot/data";          # /data in the container: openbot's home, chats, sign-ins
  dotfiles = "/var/lib/openbot/nixos-dotfiles";
  mcpDir = "/var/lib/openbot-mcp";         # /mcp in the container: its key and known_hosts
  mcpKey = "${mcpDir}/id_ed25519";
  bridge = "br-openbot";
  subnet = "172.30.0.0/16";

  # the mcp servers its agents get, over ssh with its own key. the same commands as hermes'
  ssh = [
    "ssh" "-i" "/mcp/id_ed25519"
    "-o" "BatchMode=yes" "-o" "ConnectTimeout=10" "-o" "IdentitiesOnly=yes"
    "-o" "UserKnownHostsFile=/mcp/known_hosts" "-o" "StrictHostKeyChecking=yes"
  ];
  graphify = graph: ssh ++ [
    "christina@10.0.20.17"
    "env" "HOME=/var/lib/huginn" "/var/lib/huginn/.local/bin/graphify-mcp"
    "/var/lib/huginn/graphs/${graph}/graph.json"
  ];
  mcpServers = pkgs.writeText "openbot-mcp-servers.json" (builtins.toJSON {
    graphify-dotfiles = graphify "dotfiles";
    graphify-vault = graphify "vault";
    # my blender on mjolnir: needs my blender open (the extension on mjolnir's localhost:9876)
    blender = ssh ++ [ "christina@10.0.20.100" "blender" ];
  });
  knownHosts = pkgs.writeText "openbot-known-hosts" ''
    10.0.20.17 ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIMafsna8LlSXtsC1h7kSPV3Y3gcTnXdmTNvHArpIUoQZ
    10.0.20.100 ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIIly980X2Lw7E3AiWvKeNs042hmgTaVEFzCcq6Ugqxiw
  '';

  # what every agent reads first (~/.claude/CLAUDE.md and ~/.codex/AGENTS.md, in a block openbot-seed.py replaces)
  context = pkgs.writeText "openbot-context.md" ''
    # Context: Christina's homelab

    You are an agent in OpenBot on the VM `openbot` (10.0.20.26, on garm) in Christina's homelab, inside
    a Docker container. This block comes from her nixos-dotfiles (`hosts/openbot`) and is replaced on every
    start of the container.

    - Her vault (Obsidian, "muninn") is at `/vault`, read and write. Start with `/vault/CLAUDE.md`. To file a
      report, write one new Markdown note into `/vault/_inbox/` and never touch it again after it lands
      (huginn files it within a minute; a change while it reads fails the sweep). Frontmatter with
      `agent: openbot`, a `# <topic> — report YYYY-MM-DD` title, what was found, what changed, what is
      open. Never start the body with `todo:` or `jev:`: that turns it into a request for other agents.
    - Her nixos-dotfiles are at `/dotfiles`, a read-only copy pulled from GitHub every 10 minutes. Read it
      to see how her hosts are set up. She edits only on mjolnir; describe changes for her instead.
    - MCP servers: `graphify-dotfiles` and `graphify-vault` (knowledge graphs of the repo and the vault, on
      heimdall) and `blender` (her live Blender on mjolnir, only while she has it open).
    - Her Blender is her live session: one call at a time, never save her file, never render without
      asking her first.
    - Never put keys, tokens or passwords into chat, notes or logs. Ask before anything that is hard to undo.
    - This container reaches the internet, but the rest of her LAN is closed to it on purpose. Don't try
      to get around that.
  '';

  docker = config.virtualisation.docker.package;
in
{
  virtualisation.docker = {
    enable = true;
    daemon.settings.userns-remap = "default";   # the user dockremap below
    # each release is about 1.4 gb: unused images go after a week
    autoPrune = {
      enable = true;
      dates = "weekly";
      flags = [ "--all" "--filter" "until=168h" ];
    };
  };
  users.users.dockremap = {
    isSystemUser = true;
    group = "dockremap";
    subUidRanges = [ { startUid = remapStart; count = 65536; } ];
    subGidRanges = [ { startGid = remapStart; count = 65536; } ];
  };
  users.groups.dockremap = { };
  # electron and the agents' tools watch a lot of files, and every container user is one user here
  boot.kernel.sysctl = {
    "fs.inotify.max_user_instances" = 1024;
    "fs.inotify.max_user_watches" = 524288;
  };

  virtualisation.oci-containers.backend = "docker";
  virtualisation.oci-containers.containers.openbot = {
    inherit image;
    pull = "missing";
    networks = [ "openbot" ];
    hostname = "openbot";
    environment = {
      TZ = "Europe/Oslo";
      # /dotfiles belongs to a user it doesn't know, so git would refuse to read it
      GIT_CONFIG_COUNT = "1";
      GIT_CONFIG_KEY_0 = "safe.directory";
      GIT_CONFIG_VALUE_0 = "/dotfiles";
    };
    volumes = [
      "${data}:/data"
      "/mnt/muninn:/vault"
      "${dotfiles}:/dotfiles:ro"
      "${mcpDir}:/mcp:ro"
    ];
    extraOptions = [
      "--security-opt=seccomp=${seccomp}"
      "--security-opt=no-new-privileges:true"
      "--shm-size=1g"          # chromium; docker's 64 mb is too small
      "--stop-timeout=60"      # openbot stops its agents and closes its database first
      "--memory=7g"            # 1 gb stays for the vm itself
      "--dns=10.0.20.4"        # pi-hole, the only dns the fence lets through
    ];
  };
  systemd.services.docker-openbot = {
    requires = [ "openbot-network.service" "openbot-egress.service" ];
    after = [ "openbot-network.service" "openbot-egress.service" "openbot-mcp-key.service" "mnt-muninn.mount" ];
    wants = [ "mnt-muninn.mount" ];
    # no vault, no start: otherwise /vault would be an empty folder on this disk and its writes would land here
    preStart = lib.mkBefore ''
      ${pkgs.util-linux}/bin/mountpoint -q /mnt/muninn || { echo "my vault isn't mounted on /mnt/muninn" >&2; exit 1; }
      install -m 0444 -o ${uid} -g ${uid} ${knownHosts} ${mcpDir}/known_hosts
      ${pkgs.python3}/bin/python3 -I ${./openbot-seed.py} ${data} ${uid} ${mcpServers} ${context}
    '';
    # the container module already waits as long as the first pull takes and 120 s for a stop.
    # odyn away at boot: try again every 30 s
    serviceConfig.RestartSec = "30s";
  };

  # its own bridge, no traffic between containers on it (there's only this one anyway)
  systemd.services.openbot-network = {
    description = "docker network openbot (${bridge}, ${subnet})";
    after = [ "docker.service" ];
    requires = [ "docker.service" ];
    serviceConfig = {
      Type = "oneshot";
      RemainAfterExit = true;
    };
    script = ''
      ${docker}/bin/docker network inspect openbot >/dev/null 2>&1 || ${docker}/bin/docker network create \
        --driver bridge --subnet ${subnet} \
        -o com.docker.network.bridge.name=${bridge} \
        -o com.docker.network.bridge.enable_icc=false \
        openbot
    '';
  };

  # the fence: from the container, the internet yes, my lan no. docker's DOCKER-USER chain is the place for
  # rules of my own, docker never changes it. the container's dns queries leave from its network too
  systemd.services.openbot-egress = {
    description = "openbot's container: internet, pi-hole dns, ssh to mjolnir and heimdall; no other private address";
    after = [ "docker.service" "openbot-network.service" ];
    requires = [ "docker.service" ];
    partOf = [ "docker.service" ];
    path = [ pkgs.iptables ];
    serviceConfig = {
      Type = "oneshot";
      RemainAfterExit = true;
    };
    script = ''
      iptables -w -N OPENBOT-EGRESS 2>/dev/null || iptables -w -F OPENBOT-EGRESS
      allow() { iptables -w -A OPENBOT-EGRESS "$@" -j RETURN; }
      allow -m conntrack --ctstate ESTABLISHED,RELATED
      allow -d 10.0.20.4 -p udp --dport 53           # pi-hole
      allow -d 10.0.20.4 -p tcp --dport 53
      allow -d 10.0.20.100 -p tcp --dport 22         # mjolnir: blender only (its key's forced command)
      allow -d 10.0.20.17 -p tcp --dport 22          # heimdall: the graphs only
      for net in 0.0.0.0/8 10.0.0.0/8 100.64.0.0/10 127.0.0.0/8 169.254.0.0/16 172.16.0.0/12 \
                 192.0.0.0/24 192.168.0.0/16 198.18.0.0/15 224.0.0.0/4 240.0.0.0/4; do
        iptables -w -A OPENBOT-EGRESS -d "$net" -j DROP
      done
      iptables -w -N DOCKER-USER 2>/dev/null || true
      iptables -w -C DOCKER-USER -i ${bridge} -j OPENBOT-EGRESS 2>/dev/null \
        || iptables -w -I DOCKER-USER -i ${bridge} -j OPENBOT-EGRESS
    '';
  };
  # and nothing from the container to the vm itself
  networking.firewall.extraCommands = ''
    iptables -w -I nixos-fw -i ${bridge} -j nixos-fw-refuse
  '';

  # its own key for the mcp servers, made here at the first boot; it never leaves the vm. the public half
  # goes into heimdall's and mjolnir's config by hand (cat ${mcpKey}.pub). agents can read it: it only
  # starts blender and the graphs
  systemd.services.openbot-mcp-key = {
    description = "openbot's own ssh key for its mcp servers on heimdall and mjolnir";
    wantedBy = [ "multi-user.target" ];
    before = [ "docker-openbot.service" ];
    unitConfig.ConditionPathExists = "!${mcpKey}";
    serviceConfig.Type = "oneshot";
    script = ''
      ${pkgs.openssh}/bin/ssh-keygen -q -t ed25519 -N "" -C openbot-mcp@openbot -f ${mcpKey}
      chown ${uid}:${uid} ${mcpKey} ${mcpKey}.pub
      chmod 0400 ${mcpKey}
    '';
  };

  # my vault, the same nfs export as ~/muninn on my other hosts (odyn maps every client to the vault owner).
  # mounted at boot, not on first use: docker binds it into the container when that starts
  boot.supportedFilesystems = [ "nfs" ];
  fileSystems."/mnt/muninn" = {
    device = "10.0.20.6:/mnt/vault/obsidian/muninn";
    fsType = "nfs";
    options = [ "nfsvers=4.2" "soft" "noatime" "_netdev" "nofail" "x-systemd.mount-timeout=30" "retry=2" ];
  };

  # my nixos-dotfiles, a copy to read, pulled by a user of its own. --ff-only: a changed file stops the pull
  # visibly instead of being thrown away (the container only has it read only anyway)
  users.users.openbot-dotfiles = {
    isSystemUser = true;
    group = "openbot-dotfiles";
  };
  users.groups.openbot-dotfiles = { };
  systemd.services.openbot-dotfiles = {
    description = "Pull nixos-dotfiles from GitHub for openbot to read";
    after = [ "network-online.target" ];
    wants = [ "network-online.target" ];
    path = [ pkgs.git ];
    serviceConfig = {
      Type = "oneshot";
      User = "openbot-dotfiles";
      Group = "openbot-dotfiles";
      UMask = "0022";   # the container reads it as nobody it knows
    };
    script = ''
      if [ -d ${dotfiles}/.git ]; then
        git -C ${dotfiles} pull --ff-only --quiet origin main
      else
        git clone --quiet https://github.com/jivsan/nixos-dotfiles ${dotfiles}
      fi
    '';
  };
  systemd.timers.openbot-dotfiles = {
    wantedBy = [ "timers.target" ];
    timerConfig = {
      OnBootSec = "1m";
      OnUnitActiveSec = "10m";
      RandomizedDelaySec = "1m";
    };
  };

  systemd.tmpfiles.rules = [
    "d /var/lib/openbot 0755 root root -"
    "d ${data} 0700 ${uid} ${uid} -"
    "d ${mcpDir} 0500 ${uid} ${uid} -"
    "d ${dotfiles} 0755 openbot-dotfiles openbot-dotfiles -"
  ];

  # `openbot login`, `openbot status`, `openbot mobile-connect`: the openbot command inside the container
  environment.systemPackages = [
    (pkgs.writeShellScriptBin "openbot" ''
      tty=-i
      [ -t 0 ] && tty=-it
      exec sudo ${docker}/bin/docker exec "$tty" openbot openbot "$@"
    '')
  ];
}
