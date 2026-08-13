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

  nix.settings.experimental-features = [
    "nix-command"
    "flakes"
  ];

  system.stateVersion = "25.05";
}
