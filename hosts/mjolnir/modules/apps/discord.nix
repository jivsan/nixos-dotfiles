{ pkgs-unstable, ... }:

{
  environment.systemPackages = [
    # discord 1.0.171 dropped its old module updater, so it only finds its modules when
    # build_info.json points at them (nixpkgs#587050). drop this once nixpkgs fixes it
    (pkgs-unstable.discord.override {
      unwrappedDiscord = pkgs-unstable.discord.unwrappedDiscord.overrideAttrs (old: {
        nativeBuildInputs = (old.nativeBuildInputs or [ ]) ++ [ pkgs-unstable.jq ];
        postInstall = (old.postInstall or "") + ''
          for app in $out/opt/*/; do
            jq --arg root "''${app}modules" '. + { disableUpdater: true, localModulesRoot: $root }' \
              "$app/resources/build_info.json" > build_info.json
            install -m444 build_info.json "$app/resources/build_info.json"
          done
        '';
      });
    })
  ];
}
