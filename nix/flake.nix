{
  description = "Snow flakes";

  inputs = {
    nixpkgs.url = "nixpkgs/nixos-26.05";

    zen-browser = {
      url = "github:0xc000022070/zen-browser-flake/beta";
      inputs.nixpkgs.follows = "nixpkgs";
    };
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
