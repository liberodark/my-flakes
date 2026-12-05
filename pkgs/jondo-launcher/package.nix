{
  lib,
  buildDotnetModule,
  buildFHSEnv,
  dotnetCorePackages,
  fetchFromGitHub,
  writeShellScript,
  makeDesktopItem,
  imagemagick,
  fontconfig,
  libGL,
  libice,
  libsm,
  libx11,
  libxcursor,
  libxext,
  libxi,
  libxrandr,
  mpv-unwrapped,
}:

let
  version = "1.0.47";

  unwrapped = buildDotnetModule {
    pname = "jondo-launcher-unwrapped";
    inherit version;

    src = fetchFromGitHub {
      owner = "Keka-Bron";
      repo = "JondoEmu";
      tag = "v${version}";
      hash = "sha256-wWGAUZpY96FZBzRvPP4sNqdhYOLQHYemAWBGgEjs16U=";
    };

    projectFile = "Jondo.Unity.Launcher/Jondo.Unity.Launcher.csproj";
    nugetDeps = ./deps.json;

    dotnet-sdk = dotnetCorePackages.sdk_10_0;
    dotnet-runtime = dotnetCorePackages.runtime_10_0;

    selfContainedBuild = false;
    dotnetFlags = [
      "-p:SkipRootDeploy=true"
      "-p:PublishSingleFile=false"
      "-p:IncludeNativeLibrariesForSelfExtract=false"
      "-p:EnableCompressionInSingleFile=false"
    ];

    env.AVALONIA_TELEMETRY_OPTOUT = "1";

    executables = [ ];

    runtimeDeps = [
      fontconfig
      libGL
      libice
      libsm
      libx11
      libxcursor
      libxext
      libxi
      libxrandr
      mpv-unwrapped
    ];

    postInstall = ''
      mkdir -p $out/share/jondo
      cp -r .jondo-root launcher_assets $out/share/jondo/
    '';

    postFixup = ''
      wrapDotnetProgram "$out/lib/$pname/Jondo Emulator Launcher" "$out/bin/jondo-launcher-unwrapped"
    '';
  };

  start = writeShellScript "jondo-launcher-start" ''
    set -eu
    root=''${JONDO_EMULATOR_ROOT:-''${XDG_DATA_HOME:-$HOME/.local/share}/jondo}
    mkdir -p "$root"
    for entry in .jondo-root launcher_assets; do
      if [ -L "$root/$entry" ] || [ ! -e "$root/$entry" ]; then
        ln -sfn ${unwrapped}/share/jondo/$entry "$root/$entry"
      fi
    done
    export JONDO_EMULATOR_ROOT="$root"
    exec ${unwrapped}/bin/jondo-launcher-unwrapped "$@"
  '';

  desktopItem = makeDesktopItem {
    name = "jondo-launcher";
    desktopName = "Jondo Emulator Launcher";
    comment = "Play Dofus 3 on a JondoEmu server";
    exec = "jondo-launcher";
    icon = "jondo-launcher";
    categories = [ "Game" ];
    terminal = false;
  };
in
buildFHSEnv {
  pname = "jondo-launcher";
  inherit version;

  targetPkgs =
    pkgs: with pkgs; [
      unwrapped
      alsa-lib
      dbus
      fontconfig
      freetype
      glib
      gtk3
      libGL
      libdrm
      libgbm
      libpulseaudio
      libudev0-shim
      libuuid
      libxkbcommon
      udev
      vulkan-loader
      wayland
      zlib
      libice
      libsm
      libx11
      libxcb
      libxcursor
      libxext
      libxfixes
      libxi
      libxinerama
      libxrandr
      libxrender
      libxscrnsaver
      libxxf86vm
      icu
      krb5
      openssl
      mpv-unwrapped
      xdg-utils
    ];

  runScript = start;

  profile = ''
    export LIBGL_DRIVERS_PATH=/run/opengl-driver/lib/dri
    export __EGL_VENDOR_LIBRARY_DIRS=/run/opengl-driver/share/glvnd/egl_vendor.d
    export AVALONIA_TELEMETRY_OPTOUT=1
  '';

  extraInstallCommands = ''
    install -Dm444 ${desktopItem}/share/applications/*.desktop -t $out/share/applications
    mkdir -p $out/share/icons/hicolor/256x256/apps
    ${lib.getExe' imagemagick "magick"} '${unwrapped}/share/jondo/launcher_assets/icon.ico[8]' \
      $out/share/icons/hicolor/256x256/apps/jondo-launcher.png
  '';

  passthru = {
    inherit unwrapped;
    inherit (unwrapped) fetch-deps;
  };

  meta = {
    description = "Launcher for JondoEmu, a Dofus 3 server emulator, with what the client needs to run";
    homepage = "https://github.com/Keka-Bron/JondoEmu";
    changelog = "https://github.com/Keka-Bron/JondoEmu/releases/tag/v${version}";
    sourceProvenance = [ lib.sourceTypes.fromSource ];
    maintainers = with lib.maintainers; [ liberodark ];
    mainProgram = "jondo-launcher";
    platforms = [ "x86_64-linux" ];
  };
}
