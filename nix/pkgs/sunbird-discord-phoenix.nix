# Sunbird for Discord Phoenix, from upstream's prebuilt Linux x86_64
# artifacts.
#
# Upstream ships a shell installer that unpacks Discord Phoenix into
# ~/.local/opt and preloads Sunbird's loader (libphoenix.so) into it.
# That cannot run on NixOS: there is no FHS loader path, so the binary's
# libraries (libxkbcommon, libstdc++) and its dlopened libwayland-client
# are not found. This derivation pins the same two artifacts the
# installer fetches today (the build Sunbird's discord.json recommends,
# and the current stable Sunbird loader), patches their library closure
# into the Nix store, and launches Discord with the loader preloaded.
#
# Pins: bump discordVersion following https://assets.sunbird.tools/discord.json
# (distros.linux-x86_64) and sunbirdVersion following the matching loader
# release at https://github.com/sunbird-tools/sunbird/releases. The hashes
# below are the sha256 fields from discord.json and the GitHub asset.
#
# Judgement calls:
# - Prebuilt artifacts, not upstream's flake. Its x86_64-linux outputs
#   are patcher, sigscan, patcher-web, plugins and the site bundles;
#   none is a runnable Phoenix or Sunbird launcher, and Discord
#   Phoenix itself is closed-source and only distributed as the
#   distro tarball below (upstream's own checks fetchurl the same
#   pin). The only loader-bearing output is `site`, a release bundle
#   that builds every platform's loader from source, so using it for
#   one .so would mean a full crane/fenix CI build for a file the
#   release already publishes. The pinned loader asset here is that
#   same CI-built file.
# - The loader is pinned and preloaded from the store, instead of
#   running upstream's generated launcher script, which downloads a
#   fresh loader into ~/.local/share/sunbird on launch. The wrapper
#   keeps upstream's preload behaviour and its --no-runtime /
#   --gate-only access-gate mode, without mutating state outside the
#   store.
# - Updates are Nix rebuilds bumping the pins above. Discord does not
#   self-update out of the read-only store tree, as it does in
#   upstream's writable ~/.local/opt install.

{
  lib,
  stdenv,
  fetchurl,
  autoPatchelfHook,
  brotli,
  makeWrapper,
  makeDesktopItem,

  # Library closure. The DT_NEEDED entries are patched in by
  # autoPatchelfHook; the rest is for libraries the client dlopens at
  # runtime (wayland, Vulkan, pipewire, VA-API, EGL), which patchelf
  # cannot fix up, so the wrapper also carries them on LD_LIBRARY_PATH.
  glib,
  nss,
  atk,
  at-spi2-atk,
  at-spi2-core,
  cairo,
  pango,
  cups,
  expat,
  dbus,
  mesa,
  alsa-lib,
  libpulseaudio,
  systemd, # provides libudev.so.1 via its lib output
  libva,
  pipewire,
  vulkan-loader,
  wayland,
  libxkbcommon,
  libx11,
  libxcomposite,
  libxdamage,
  libxext,
  libxfixes,
  libxrandr,
  libxcb,
}:

let
  discordVersion = "2.0.101652";
  sunbirdVersion = "0.8.7";

  runtimeLibs = [
    stdenv.cc.cc.lib
    glib
    nss
    atk
    at-spi2-atk
    at-spi2-core
    cairo
    pango
    cups
    expat
    dbus
    mesa
    alsa-lib
    libpulseaudio
    (lib.getLib systemd)
    libva
    pipewire
    vulkan-loader
    wayland
    libxkbcommon
    libx11
    libxcomposite
    libxdamage
    libxext
    libxfixes
    libxrandr
    libxcb
  ];

  sunbird = makeDesktopItem {
    name = "sunbird";
    desktopName = "Sunbird";
    comment = "Discord with Sunbird";
    exec = "sunbird %U";
    icon = "sunbird";
    categories = [ "Network" "InstantMessaging" ];
    mimeTypes = [ "x-scheme-handler/discord" ];
  };

  sunbirdGateOnly = makeDesktopItem {
    name = "sunbird-gate-only";
    desktopName = "Sunbird (access gate only)";
    comment = "Discord past the access gate, without plugins";
    exec = "sunbird --no-runtime %U";
    icon = "sunbird";
    categories = [ "Network" "InstantMessaging" ];
  };
in
stdenv.mkDerivation {
  pname = "sunbird-discord-phoenix";
  version = "${discordVersion}+sunbird${sunbirdVersion}";

  src = fetchurl {
    url = "https://stable.dl2.discordapp.net/distro/phoenix/stable/linux/x64/${discordVersion}/full.distro";
    hash = "sha256-UXd5pUiBUTFOCiiwI3ZQm+iWwF7L/iNf0GJpO/kaZN0=";
  };

  libphoenix = fetchurl {
    name = "libphoenix-linux-x86_64.so";
    url = "https://github.com/sunbird-tools/sunbird/releases/download/v${sunbirdVersion}/libphoenix-linux-x86_64.so";
    hash = "sha256-1jDMrnetupFr+vohsyFXzsV6aSYYzQ1JDnBsc3xcq5w=";
  };

  nativeBuildInputs = [
    autoPatchelfHook
    brotli
    makeWrapper
  ];

  buildInputs = runtimeLibs;

  # Discord's distro is one brotli-compressed tar holding everything
  # under files/. Strip that prefix so bin/ and lib/ land as upstream's
  # installer lays them out; the binary finds its libraries relative
  # to itself from there.
  unpackPhase = ''
    runHook preUnpack
    mkdir unpacked
    brotli -d -c $src | tar -xf - -C unpacked --strip-components=1 files
    runHook postUnpack
  '';
  sourceRoot = "unpacked";

  installPhase = ''
    runHook preInstall

    mkdir -p $out/share/sunbird-discord-phoenix/lib \
             $out/share/icons/hicolor/scalable/apps \
             $out/bin
    cp -a bin lib Discord discord-packaging.json $out/share/sunbird-discord-phoenix/
    cp $libphoenix $out/share/sunbird-discord-phoenix/lib/libphoenix.so
    chmod +x $out/share/sunbird-discord-phoenix/lib/libphoenix.so

    # Icon geometry is upstream's, from the menu icon its installer writes.
    cat > $out/share/icons/hicolor/scalable/apps/sunbird.svg <<'EOF'
    <svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 120 120">
      <rect x="4" y="4" width="112" height="112" rx="26" fill="#2b2d31"/>
      <circle cx="74" cy="36" r="17" fill="#f2b04e"/>
      <path d="M16 82 C 35 56, 52 56, 63 74 C 74 56, 91 54, 105 66" fill="none" stroke="#f2f2f0" stroke-width="9" stroke-linecap="round" stroke-linejoin="round"/>
    </svg>
    EOF

    # The wrapped binary carries the library closure for dlopened
    # libraries (pipewire and libpulseaudio included, for the voice
    # engine, and libva for the encoder probe); SPA_PLUGIN_DIR points
    # at this pipewire's spa-0.2 plugins so the client never loads a
    # mismatched plugin dir. The launcher around it adds the Sunbird
    # preload, except in access-gate mode, mirroring upstream's launcher.
    makeWrapper $out/share/sunbird-discord-phoenix/bin/discord-phoenix \
      $out/bin/.discord-phoenix-wrapped \
      --prefix LD_LIBRARY_PATH : ${lib.makeLibraryPath runtimeLibs} \
      --set SPA_PLUGIN_DIR ${pipewire}/lib/spa-0.2

    cat > $out/bin/sunbird <<EOF
    #!/bin/sh
    # Runtime-dir defaults the client needs to find Wayland and the
    # PipeWire/PulseAudio servers; each only fills an unset variable.
    [ -n "\$XDG_RUNTIME_DIR" ] || XDG_RUNTIME_DIR=/run/user/\$(id -u)
    export XDG_RUNTIME_DIR
    case \$WAYLAND_DISPLAY in
      */*) ;;
      ?*) WAYLAND_DISPLAY=\$XDG_RUNTIME_DIR/\$WAYLAND_DISPLAY; export WAYLAND_DISPLAY ;;
    esac
    [ -n "\$PIPEWIRE_RUNTIME_DIR" ] || PIPEWIRE_RUNTIME_DIR=\$XDG_RUNTIME_DIR
    export PIPEWIRE_RUNTIME_DIR
    if [ -z "\$PULSE_SERVER" ] && [ -S "\$XDG_RUNTIME_DIR/pulse/native" ]; then
      PULSE_SERVER=unix:\$XDG_RUNTIME_DIR/pulse/native; export PULSE_SERVER
    fi
    if [ -z "\$PULSE_COOKIE" ]; then
      if [ -n "\$XDG_CONFIG_HOME" ]; then
        cookie_dir=\$XDG_CONFIG_HOME
      else
        cookie_dir=\$HOME/.config
      fi
      [ -f "\$cookie_dir/pulse/cookie" ] && PULSE_COOKIE=\$cookie_dir/pulse/cookie
    fi
    [ -z "\$PULSE_COOKIE" ] || export PULSE_COOKIE
    case \$1 in
      --no-runtime|--gate-only)
        shift
        export SUNBIRD_GATE_ONLY=1
        exec $out/bin/.discord-phoenix-wrapped "\$@"
        ;;
    esac
    export LD_PRELOAD="$out/share/sunbird-discord-phoenix/lib/libphoenix.so\''${LD_PRELOAD:+:\$LD_PRELOAD}"
    exec $out/bin/.discord-phoenix-wrapped "\$@"
    EOF
    chmod +x $out/bin/sunbird

    mkdir -p $out/share/applications
    cp ${sunbird}/share/applications/*.desktop $out/share/applications/
    cp ${sunbirdGateOnly}/share/applications/*.desktop $out/share/applications/

    runHook postInstall
  '';

  meta = {
    description = "Discord Phoenix with the Sunbird plugin loader preloaded";
    homepage = "https://sunbird.tools/";
    license = lib.licenses.unfree;
    platforms = [ "x86_64-linux" ];
    mainProgram = "sunbird";
  };
}
