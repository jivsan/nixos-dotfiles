{
  description = "NixOS configuration";
  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.11";
    nixpkgs-unstable.url = "github:NixOS/nixpkgs/nixpkgs-unstable";
    home-manager = {
      url = "github:nix-community/home-manager/release-26.11";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    hyprland.url = "github:hyprwm/Hyprland/v0.55.0";
    oxwm = {
      url = "github:tonybanters/oxwm";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    helium = {
      url = "github:AlvaroParker/helium-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    claude-code = {
      url = "github:sadjow/claude-code-nix";
    };
    llm-agents = {
      url = "github:numtide/llm-agents.nix";
    };
    hermes-agent.url = "github:NousResearch/hermes-agent";
  };
  outputs = { nixpkgs, nixpkgs-unstable, home-manager, claude-code, ... }@inputs:
    let
      system = "x86_64-linux";
      mkHost = hostPath: homeFile: nixpkgs.lib.nixosSystem {
        inherit system;
        specialArgs = {
          inherit inputs;
          pkgs-unstable = import nixpkgs-unstable {
            inherit system;
            config.allowUnfree = true;
          };
        };
        modules = [
          hostPath
          home-manager.nixosModules.home-manager
          {
            nixpkgs.hostPlatform = system;
            nixpkgs.overlays = [ claude-code.overlays.default ];
            home-manager = {
              useGlobalPkgs = true;
              useUserPackages = true;
              users.christina = import homeFile;
              backupFileExtension = "backup";
              extraSpecialArgs = { inherit inputs; };
            };
          }
        ];
      };
    in
    {
      nixosConfigurations = {
        mjolnir  = mkHost ./hosts/mjolnir/default.nix  ./hosts/mjolnir/home.nix;
        heimdall = mkHost ./hosts/heimdall/default.nix ./hosts/heimdall/home.nix;
        mimir    = mkHost ./hosts/mimir/default.nix    ./hosts/mimir/home.nix;
        njord    = mkHost ./hosts/njord/default.nix    ./hosts/njord/home.nix;
        yggdrasil = mkHost ./hosts/yggdrasil/default.nix ./hosts/yggdrasil/home.nix;
        elitebook = mkHost ./hosts/elitebook/default.nix ./hosts/elitebook/home.nix;
        hermes-nix = mkHost ./hosts/hermes-nix/default.nix ./hosts/hermes-nix/home.nix;
        openbot  = mkHost ./hosts/openbot/default.nix  ./hosts/openbot/home.nix;
      };
    };
}
