{ pkgs, ... }:

# t3 code: one window for my claude and codex threads. `t3code-desktop` is the app, `t3` the cli
{
  environment.systemPackages = [
    # without nixpkgs' codex in front, so it runs the claude and codex i already have
    (pkgs.t3code.override { enableCodex = false; })
  ];

  # read when it starts. new threads ask before they run or change anything (t3's own default is
  # full access), i can still pick another mode per thread. no usage data sent out
  environment.etc."t3code/policy.json".text = builtins.toJSON {
    schemaVersion = 1;
    organization = "homelab";
    settings.defaultRuntimeMode = {
      value = "approval-required";
      locked = false;
    };
    limits.telemetry = false;
  };
}
