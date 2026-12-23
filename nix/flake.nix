{
  description = "Snow flakes";

  inputs = {
    nixpkgs.url = "nixpkgs/nixos-26.05";

    # Only for packages that are too old (or absent) on the pinned
    # release branch. Currently: t3code, see modules/packages.nix.
    nixpkgs-unstable.url = "nixpkgs/nixos-unstable";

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
      pkgs = nixpkgs.legacyPackages.${system};
    in
    {
      nixosConfigurations.DELTA = nixpkgs.lib.nixosSystem {
        inherit system;
        modules = [
          ./hosts/DELTA
        ];
        specialArgs = { inherit inputs; };
      };
    };
}
