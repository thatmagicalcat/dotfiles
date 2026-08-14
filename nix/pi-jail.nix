{ pkgs ? import <nixpkgs> {}, jail-nix ? (import (pkgs.fetchFromGitHub {
  owner = "alexdavid";
  repo = "jail.nix";
  rev = "main";
  sha256 = "sha256-AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA=";
})) }:

let
  jailLib = jail-nix.lib.init pkgs;
  piAgent = pkgs.pi-coding-agent;

  piJail = jailLib.jail "pi" piAgent (with jailLib.combinators; [
    network
    mount-cwd
    (readwrite "$HOME/.pi")
    (readonly "/nix/store")
    (readonly "/run/current-system/sw/bin")
    (readonly "/home/$USER/.nix-profile/bin")
    (readonly "/home/$USER/.deploy-system/")
    (set-env "PATH" "/run/current-system/sw/bin:/home/$USER/.nix-profile/bin")
    (set-env "EDITOR" "nvim")
  ]);
in
{
  packages.x86_64-linux.pi-jail = piJail;
  inherit piJail;
}
