{ inputs, ... }:

{
  nixpkgs.config.allowUnfree = true;

  nix.registry = {
    nixpkgs.to = {
      type = "path";
      path = inputs.nixpkgs.outPath;
    };
  };

  nix.nixPath = [ "nixpkgs=${inputs.nixpkgs.outPath}" ];

  nix.settings = {
    experimental-features = [
      "nix-command"
      "flakes"
    ];
    auto-optimise-store = true;
  };

  nix.gc = {
    automatic = true;
    dates = "weekly";
    options = "--delete-older-than 14d";
  };

  system.stateVersion = "25.05";
}
