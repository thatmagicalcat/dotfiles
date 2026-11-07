{ config, pkgs, ... }:

{
  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;
  boot.tmp.useTmpfs = true;
  boot.kernelModules = [ "v4l2loopback" ];
  # boot.kernelParams = [ "video=HDMI-A-1:1280x800@60e" ];
  boot.extraModulePackages = [ config.boot.kernelPackages.v4l2loopback ];
  boot.extraModprobeConfig = ''
    options v4l2loopback exclusive_caps=1 card_label="Virtual Camera"
  '';

  hardware.uinput.enable = true;
  boot.kernelPackages = pkgs.linuxPackages_zen;
}
