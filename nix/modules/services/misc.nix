{ pkgs, ... }:

{
  documentation.man.generateCaches = false;

  # services.nohang.enable = true;

  # services.sunshine = {
  #   enable = true;
  #   autoStart = true;
  #   capSysAdmin = true;
  #   openFirewall = true;
  # };

  services.flatpak.enable = true;
  services.xserver.xkb = {
    layout = "us";
    variant = "";
  };

  # services.gvfs.enable = true;
  # services.displayManager.ly.enable = true;

  services.avahi = {
    enable = true;
    nssmdns4 = true;
    openFirewall = true;
  };

  # services.technitium-dns-server.enable = true;

  hardware.graphics = {
    enable = true;
    extraPackages = with pkgs; [
      intel-media-driver
      mesa
    ];
  };

  programs.nix-ld = {
    enable = true;
    # Discord (installed outside Nix, via Sunbird) is dynamically linked
    # against libxkbcommon, which isn't in nix-ld's default library set.
    libraries = with pkgs; [ libxkbcommon ];
  };
  programs.gpu-screen-recorder.enable = true;
  programs.dconf.enable = true;
  programs.kdeconnect.enable = true;
}
