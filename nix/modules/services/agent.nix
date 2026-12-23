# DuskyElf's Pi agent setup (https://github.com/DuskyElf/agent), without
# home-manager. The agent repo's own flake supplies the agent whole and the
# custom-tooling service; this module installs them system-wide and runs the
# service as a systemd user unit. The live config tree at ~/.pi/agent is a
# symlink to the dotfiles submodule at apps/pi/agent.
{ pkgs, lib, inputs, ... }:

let
  system = pkgs.stdenv.hostPlatform.system;
  agentPackages = inputs.agent.packages.${system};
  orca = inputs.llm-agents.packages.${system}.orca;

  orcaDesktopItem = pkgs.makeDesktopItem {
    name = "orca-ide";
    desktopName = "Orca";
    genericName = "Agentic Development Environment";
    comment = "Next-gen IDE for parallel agentic development";
    exec = "${lib.getExe orca} %U";
    icon = "${orca}/share/icons/hicolor/512x512/apps/orca-ide.png";
    categories = [ "Development" ];
    mimeTypes = [
      "text/markdown"
      "text/csv"
      "text/tab-separated-values"
      "x-scheme-handler/orca"
    ];
    startupWMClass = "orca";
    terminal = false;
    type = "Application";
  };
in
{
  # custom-tooling-service is a single script file, not a package tree, so
  # it is referenced only by the unit's ExecStart below (buildEnv rejects
  # merging a file into systemPackages).
  environment.systemPackages = [
    agentPackages.agent
    agentPackages.custom-tooling
    orcaDesktopItem
  ];

  # The old manual Pi install left a ~/.local/bin/pi symlink into
  # ~/.pi/agent/bin/pi. It sits before the system profile on PATH and would
  # shadow the nix `pi` wrapper, so drop it when it still points there.
  system.activationScripts.removeOldPiShim = ''
    if [ -L /home/thatmagicalcat/.local/bin/pi ]; then
      case "$(readlink /home/thatmagicalcat/.local/bin/pi)" in
        */.pi/agent/bin/pi) rm -f /home/thatmagicalcat/.local/bin/pi ;;
      esac
    fi
  '';

  systemd.user.services.custom-tooling = {
    description = "custom-tooling service (Pi tool socket)";
    after = [ "network-online.target" ];
    wants = [ "network-online.target" ];
    wantedBy = [ "default.target" ];
    serviceConfig = {
      ExecStart = "${agentPackages.custom-tooling-service}";
      WorkingDirectory = "/home/thatmagicalcat/.pi/agent";
      Restart = "always";
      RestartSec = 10;
      UMask = "0077";
    };
  };
}
