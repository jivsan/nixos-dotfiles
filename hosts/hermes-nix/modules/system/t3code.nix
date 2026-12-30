{ config, lib, pkgs, ... }:

# t3 code on this vm, for hermes with mistral on mimir. in t3 code on mjolnir:
#   settings → environments → add environment → ssh → hermes@10.0.20.25
#   there: add provider → set up manually → run a local command → hermes-t3
# the server runs as hermes, not as me: one owner for the projects and their git files, and nothing
# hermes writes is ever run by my account (it has sudo without a password)
let
  # hermes over acp on the private mistral profile. it gets its own scope: hermes starts its gateway
  # from here, and t3 kills everything in an agent's scope, also a gateway my terminal is using
  hermes-t3 = pkgs.writeShellScriptBin "hermes-t3" ''
    export HOME=/var/lib/hermes HERMES_HOME=/var/lib/hermes/.hermes HERMES_MANAGED=true
    export XDG_RUNTIME_DIR=/run/user/${toString config.users.users.hermes.uid}
    exec ${pkgs.systemd}/bin/systemd-run --user --scope --quiet --collect \
      /run/current-system/sw/bin/hermes -p mimir acp "$@"
  '';
in
{
  imports = [ ../../../../modules/system/t3code-server.nix ];

  # the shared module starts it for me, here it's for hermes. t3's threads and settings are in
  # /var/lib/hermes/.t3, projects go in ~/projects (/var/lib/hermes/projects), like on my other hosts
  systemd.user.services.t3code = {
    unitConfig.ConditionUser = lib.mkForce "hermes";
    path = lib.mkForce [ "/run/current-system/sw" ];
    serviceConfig.WorkingDirectory = lib.mkForce "/var/lib/hermes/workspace";
  };
  environment.systemPackages = [ hermes-t3 ];

  # my key, from mjolnir only
  users.users.hermes.openssh.authorizedKeys.keys = map
    (key: ''from="10.0.20.100",no-agent-forwarding,no-X11-forwarding ${key}'')
    (lib.filter (lib.hasSuffix " jivsan") config.users.users.christina.openssh.authorizedKeys.keys);

  # the relay to mistral (hermes-mimir.service, from ~/my-code/hermes-nix/mimir) is a user service of
  # mine. without this it only runs while i'm logged in, and is gone after a reboot
  users.users.christina.linger = true;
}
