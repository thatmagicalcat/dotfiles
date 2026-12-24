{
  pkgs,
  inputs,
  ...
}:

let
  # Pins and update notes live in the package file.
  sunbirdDiscordPhoenix = pkgs.callPackage ../pkgs/sunbird-discord-phoenix.nix { };
in
{
  environment.systemPackages = with pkgs; [
    neovim
    git
    awww
    kitty
    fish
    wget
    mako
    tree
    pywal
    starship
    zoxide
    pavucontrol
    lm_sensors
    fastfetch
    eza
    bat
    ripgrep
    grim
    wayshot
    slurp
    wl-clipboard
    sccache
    libnotify
    brightnessctl
    bc
    pear-desktop
    copyq
    mpv
    eog
    imagemagick
    cava
    libqalculate
    # llvmPackages_20.bintools-unwrapped
    # llvmPackages_20.clang-unwrapped
    gcc
    mold
    kdePackages.dolphin
    papirus-icon-theme
    arc-theme
    xdg-utils
    xdg-desktop-portal-wlr
    xdg-desktop-portal-gnome
    xdg-desktop-portal
    shared-mime-info
    ffmpeg
    evil-helix
    lua
    sdl3
    yt-dlp
    python313
    python313Packages.ipykernel
    raylib
    cmake
    gnumake
    # llvmPackages_21.clang-tools
    # glfw3
    # wofi
    # fuzzel
    tofi
    qtscrcpy
    scrcpy
    ncdu
    # zig
    zls
    # signal-desktop-bin
    # winetricks
    # wineWow64Packages.full
    # tor-browser
    qpwgraph
    man-pages
    # osu-lazer-bin
    # emacs
    file
    # maturin
    weylus
    basedpyright
    pyrefly
    v4l-utils
    galculator
    easyeffects
    # qt5.qtwayland
    pkgconf
    rofi
    tealdeer
    tmux
    btop
    # sbcl
    # rlwrap
    wasm-pack
    # ghostty
    waybar
    # neovide
    hyperfine
    # inkscape
    gpu-screen-recorder-gtk
    flameshot
    alsa-lib
    vulkan-headers
    vulkan-loader
    vulkan-tools
    # gemini-cli
    wlrctl
    unzip
    unrar-wrapper
    wgsl-analyzer
    # zed-editor
    # typescript-language-server
    bun
    swaybg
    playerctl
    jq
    gnome-keyring
    pipes
    xwayland-satellite
    xwayland-run
    nasm
    # fasm
    whisper-cpp
    wtype
    # keyd
    # waydroid
    luarocks
    graphviz
    fd
    qemu
    grub2
    xorriso
    jujutsu
    # zathura
    # tinygo
    # texlab
    fzf
    vesktop
    sunbirdDiscordPhoenix
    gh
    # ormolu
    bubblewrap
    wayvnc
    nil
    lua-language-server
    # go
    # obsidian
    # telegram-desktop
    elan
    # jdk21
    # android-tools
    nodejs_26
    marksman
    # kotlin
    kdePackages.okular
    gearlever
    # arduino-ide
    # arduino-cli
    tesseract
    progress
    # spotify
    # docker
    # technitium-dns-server

    # gnirehtet

    # (texlive.withPackages (ps: with ps; [
    #     scheme-basic
    #     darkmode
    #     latexmk
    #     latexindent
    #     # other packages
    # ]))

    # inputs.ytm-player.packages.${system}.default
    inputs.zen-browser.packages."x86_64-linux".beta
    # Pinned 26.05 has t3code 0.0.24 without the `t3` command. The
    # nixos-unstable branch itself still carries 0.1.8, so use the
    # already-pinned nixpkgs-unstable-small (0.1.17+). Upstream docs:
    # https://github.com/pingdotgg/t3code/blob/main/docs/user/install.md
    # enableCodex = false: T3 Code drives the already-installed pi/opencode
    # instead of bundling Codex (several GB) on its PATH.
    (inputs.nixpkgs-unstable-small.legacyPackages."x86_64-linux".t3code.override {
      enableCodex = false;
    })
    # inputs.nil.packages."x86_64-linux".default
  ];

  qt.enable = true;

  programs.firejail.enable = true;
  programs.direnv = {
    enable = true;
    nix-direnv.enable = true;
  };

  # programs.voxtype = {
  # enable = true;
  # package = inputs.voxtype.packages."x86_64-linux".onnx;
  # };

  # virtualisation.waydroid = {
  #   enable = true;
  #   package = pkgs.waydroid.overrideAttrs (old: {
  #     postPatch = (old.postPatch or "") + ''
  #       sed -i 's/LXC_USE_NFT="false"/LXC_USE_NFT="true"/' data/scripts/waydroid-net.sh
  #     '';
  #     postFixup = (old.postFixup or "") + ''
  #       wrapProgram $out/lib/waydroid/data/scripts/waydroid-net.sh \
  #         --prefix PATH ":" ${pkgs.lib.makeBinPath [ pkgs.nftables ]}
  #     '';
  #   });
  # };

  programs.appimage.enable = true;
  programs.appimage.binfmt = true;
  programs.appimage.package = pkgs.appimage-run.override {
    extraPkgs = pkgs: [
      pkgs.alsa-lib
    ];
  };

  networking.firewall.trustedInterfaces = [ "waydroid0" ];
  boot.kernel.sysctl = {
    "net.ipv4.ip_forward" = 1;
    "net.ipv4.conf.all.forwarding" = 1;
    "net.ipv6.conf.all.forwarding" = 1;
  };
}
