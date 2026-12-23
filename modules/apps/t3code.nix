{ inputs, pkgs, ... }:

# t3 code: one window for my claude and codex threads. `t3code-desktop` is the app, `t3` the cli
let
  # use the claude and codex i already have on my path
  t3code = inputs.llm-agents.packages.${pkgs.stdenv.hostPlatform.system}.t3code.override {
    providerPackages = [ ];
  };
in
{
  # the server and its ssh runtime link use this same package
  _module.args.t3code = t3code;
  environment.systemPackages = [
    t3code.out
    t3code.desktop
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
