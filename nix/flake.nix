{
  description = "Snow flakes";

  inputs = {
    nixpkgs.url = "nixpkgs/nixos-26.05";

    zen-browser = {
      url = "github:0xc000022070/zen-browser-flake/beta";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # The agent whole from the dots' apps/pi/agent submodule, now tracking
    # thatmagicalcat's fork. Its nixpkgs is overridden to unstable-small
    # below so Pi tracks the latest (1.11.0); 26.11 only ships 1.6.x.
    agent = {
      url = "github:thatmagicalcat/agent";
      inputs.nixpkgs.follows = "nixpkgs-unstable-small";
    };
    nixpkgs-unstable-small.url = "github:NixOS/nixpkgs/nixos-unstable-small";
    # Same rev the agent flake pins, so this Orca package is the exact one
    # the agent wrapper puts on Pi's PATH. Only used for the launcher here.
    llm-agents.url = "github:numtide/llm-agents.nix/413e23fe4d8be2d4316dfb80a2049beefc77c26a";
  };

  outputs =
    {
      self,
      nixpkgs,
      ...
    }@inputs:
    let
      system = "x86_64-linux";
      # allowUnfree matches the host config (modules/core/nix.nix); the
      # packages output below needs it for Discord's license.
      pkgs = import nixpkgs {
        inherit system;
        config.allowUnfree = true;
      };
    in
    {
      packages.${system}.sunbird-discord-phoenix =
        pkgs.callPackage ./pkgs/sunbird-discord-phoenix.nix { };

      nixosConfigurations.DELTA = nixpkgs.lib.nixosSystem {
        inherit system;
        modules = [
          ./hosts/DELTA
        ];
        specialArgs = { inherit inputs; };
      };
    };
}
