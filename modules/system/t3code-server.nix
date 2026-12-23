{ lib, pkgs, ... }:

# an always-on t3 code server (yggdrasil, mimir). it only listens on its own machine, mjolnir's app
# gets in over ssh, so no open port and no pairing codes over the lan
let
  t3code = pkgs.t3code.override { enableCodex = false; };
  # the app looks for its own version of t3 here and downloads one if it is missing, so give it
  # nix's. all hosts need the same version as mjolnir, so deploy them together after an update
  runtime = pkgs.writeShellScript "t3code-runtime" ''
    dir="$HOME/.t3/runtime/versions/${t3code.version}"
    mkdir -p "$dir"
    ln -sfn ${lib.getExe' t3code "t3"} "$dir/t3"
    echo ${t3code.version} > "$dir/.install-complete"
  '';
in
{
  imports = [ ../apps/t3code.nix ];

  # my user services run without me logged in
  users.users.christina.linger = true;

  systemd.user.services.t3code = {
    description = "t3 code server";
    wantedBy = [ "default.target" ];
    unitConfig.ConditionUser = "christina";
    # claude, codex, git and the rest of what i have in a shell
    path = [ "/run/current-system/sw" "/etc/profiles/per-user/christina" ];
    serviceConfig = {
      ExecStartPre = runtime;
      ExecStart = "${lib.getExe' t3code "t3"} serve --host 127.0.0.1 --port 3773 --base-dir %h/.t3";
      WorkingDirectory = "%h";
      # it prints a pairing code when it starts, keep that out of the journal
      StandardOutput = "null";
      Restart = "on-failure";
      RestartSec = "10s";
    };
  };
}
