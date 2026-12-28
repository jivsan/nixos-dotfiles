{ lib, pkgs, ... }:

# the desktop's ssh ports change on reconnect. t3's agent links need fixed addresses.
# systemd holds each port even when the other machine is down. each connection gets
# one ssh stream to the t3 server in modules/system/t3code-server.nix, with no shell.
let
  peers = {
    mimir = { host = "10.0.20.18"; port = 13773; };
    yggdrasil = { host = "10.0.20.21"; port = 23773; };
  };
in
{
  systemd.user.sockets = lib.mapAttrs' (name: peer:
    lib.nameValuePair "t3code-${name}" {
      description = "local t3 code link to ${name}";
      unitConfig.ConditionUser = "christina";
      wantedBy = [ "sockets.target" ];
      socketConfig = {
        ListenStream = "127.0.0.1:${toString peer.port}";
        Accept = true;
        MaxConnections = 16;
      };
    }
  ) peers;

  systemd.user.services = lib.mapAttrs' (name: peer:
    lib.nameValuePair "t3code-${name}@" {
      description = "t3 code over ssh to ${name}";
      unitConfig.ConditionUser = "christina";
      serviceConfig = {
        StandardInput = "socket";
        StandardOutput = "socket";
        StandardError = "journal";
        # ignore extra forwards and proxies in ssh_config. only use known hosts.
        ExecStart = lib.concatStringsSep " " [
          "${pkgs.openssh}/bin/ssh -F none -4 -a -x"
          "-o BatchMode=yes -o PreferredAuthentications=publickey -o IdentityAgent=none"
          "-o StrictHostKeyChecking=yes -o UpdateHostKeys=no -o ConnectTimeout=5"
          "-o ServerAliveInterval=15 -o ServerAliveCountMax=3"
          "-W 127.0.0.1:3773 christina@${peer.host}"
        ];
        NoNewPrivileges = true;
        ProtectSystem = "strict";
        ProtectHome = "read-only";
        PrivateTmp = true;
        RestrictAddressFamilies = [ "AF_INET" "AF_UNIX" ];
        LimitCORE = 0;
      };
    }
  ) peers;
}
