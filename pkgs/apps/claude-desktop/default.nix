{
  lib,
  stdenv,
  fetchurl,
  dpkg,
  autoPatchelfHook,
  makeWrapper,
  wrapGAppsHook3,
  alsa-lib,
  at-spi2-atk,
  cairo,
  cups,
  dbus,
  expat,
  glib,
  gtk3,
  libdrm,
  libGL,
  libnotify,
  libpulseaudio,
  libsecret,
  libuuid,
  libxkbcommon,
  libayatana-appindicator,
  libseccomp,
  libcap_ng,
  mesa,
  nspr,
  nss,
  pango,
  pipewire,
  systemd,
  wayland,
  libxcb,
  libx11,
  libxcomposite,
  libxdamage,
  libxext,
  libxfixes,
  libxrandr,
  libxtst,
  libxshmfence,
  xdg-utils,
  bubblewrap,
  socat,
  openssh,
  trash-cli,
}:
let
  runtimeLibs = [
    libGL
    libnotify
    libpulseaudio
    libsecret
    libayatana-appindicator
    pipewire
    systemd
    wayland
  ];
in
stdenv.mkDerivation (finalAttrs: {
  pname = "claude-desktop";
  version = "18.35363.2";

  # Official Linux (beta) build from Anthropic's apt repo.
  # Index: https://downloads.claude.ai/claude-desktop/apt/stable/dists/stable/main/binary-amd64/Packages
  src = fetchurl {
    url = "https://downloads.claude.ai/claude-desktop/apt/stable/pool/main/c/claude-desktop/claude-desktop_${finalAttrs.version}_amd64.deb";
    hash = "sha256-Uk8SNfPVtJvNc1FWne91xXRBVdgdtPHC0FxC6U9A6kA=";
  };

  nativeBuildInputs = [
    dpkg
    autoPatchelfHook
    makeWrapper
    wrapGAppsHook3
  ];

  buildInputs = [
    alsa-lib
    at-spi2-atk
    cairo
    cups
    dbus
    expat
    glib
    gtk3
    libdrm
    libuuid
    libseccomp
    libcap_ng
    libxkbcommon
    mesa
    nspr
    nss
    pango
    libxcb
    libx11
    libxcomposite
    libxdamage
    libxext
    libxfixes
    libxrandr
    libxtst
    libxshmfence
  ]
  ++ runtimeLibs;

  dontBuild = true;
  dontConfigure = true;
  dontWrapGApps = true;

  installPhase = ''
    runHook preInstall

    mkdir -p $out
    cp -r usr/lib usr/share $out/
    rm -rf $out/share/lintian

    install -Dm644 $out/lib/claude-desktop/resources/linux-mime/com.anthropic.Claude.xml \
      $out/share/mime/packages/com.anthropic.Claude.xml

    install -Dm644 $out/lib/claude-desktop/resources/gnome-search-provider/com.anthropic.Claude.search-provider.ini \
      $out/share/gnome-shell/search-providers/com.anthropic.Claude.search-provider.ini

    runHook postInstall
  '';

  postFixup = ''
    makeWrapper $out/lib/claude-desktop/claude-desktop $out/bin/claude-desktop \
      "''${gappsWrapperArgs[@]}" \
      --prefix LD_LIBRARY_PATH : ${lib.makeLibraryPath runtimeLibs} \
      --suffix PATH : ${
        lib.makeBinPath [
          xdg-utils
          bubblewrap
          socat
          openssh
          trash-cli
        ]
      } \
      --add-flags "\''${NIXOS_OZONE_WL:+\''${WAYLAND_DISPLAY:+--ozone-platform-hint=auto --enable-features=WaylandWindowDecorations --enable-wayland-ime=true}}"

    substituteInPlace $out/share/applications/com.anthropic.Claude.desktop \
      --replace-fail "Exec=claude-desktop" "Exec=$out/bin/claude-desktop"
  '';

  meta = {
    description = "Desktop application for Claude.ai (official Linux beta)";
    homepage = "https://claude.ai/download";
    license = lib.licenses.unfree;
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
    mainProgram = "claude-desktop";
    platforms = [ "x86_64-linux" ];
  };
})
