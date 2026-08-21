{
  unstable,
  jail-nix ? (
    import (unstable.fetchFromSourcehut {
      owner = "~alexdavid";
      repo = "jail.nix";
      rev = "404e7da9da5ab9aa643666682b2ba1312fa5fbe8";
      sha256 = "sha256-YsEjjdOsGEzTeD+iT7ONh071BqWAOQWpzYVei3okAXE=";
    }) { inherit unstable; }
  ),
  ...
}:

let
  jail = jail-nix.init unstable;
  piAgent = unstable.pi-coding-agent;

  piJail = jail "pi" piAgent (
    with jail.combinators;
    [
      network
      mount-cwd
      (readwrite "/home/thatmagicalcat/.pi")
      (readonly "/nix/store")
      (readonly "/run/current-system/sw/bin")
      (readonly "/home/thatmagicalcat/.nix-profile/bin")
      (set-env "PATH" "/run/current-system/sw/bin:/home/thatmagicalcat/.nix-profile/bin")
      (set-env "EDITOR" "nvim")
    ]
  );
in
{
  packages.x86_64-linux.pi-jail = piJail;
  inherit piJail;
}
