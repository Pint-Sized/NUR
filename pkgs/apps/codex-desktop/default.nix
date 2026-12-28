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
  at-spi2-core,
  cairo,
  cups,
  dbus,
  expat,
  gdk-pixbuf,
  glib,
  gtk3,
  libdrm,
  libgbm,
  libGL,
  libnotify,
  libpulseaudio,
  libsecret,
  libusb1,
  libxkbcommon,
  nspr,
  nss,
  openssl,
  pango,
  pipewire,
  systemd,
  tpm2-tss,
  vulkan-loader,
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
  xz,
  git,
}:
let
  # Loaded with dlopen at runtime, so autoPatchelf can't see them.
  runtimeLibs = [
    libGL
    libnotify
    libpulseaudio
    libsecret
    pipewire
    systemd
    vulkan-loader
    wayland
  ];

  # Official Linux (preview) build from OpenAI's apt repo. Codex ships inside
  # the ChatGPT desktop app.
  # Index: https://persistent.oaistatic.com/codex-app-prod/linux/deb/dists/stable/main/binary-amd64/Packages
  arches = {
    x86_64-linux = {
      arch = "amd64";
      hash = "sha256-yyNjmfhOfHH1UHvzxfG+vtXh0j5pyUH/0zaJmgBEQgE=";
    };
    aarch64-linux = {
      arch = "arm64";
      hash = "sha256-te63elVq6DvFc+Ghx1bfHkoSbo0eNKuXd2iKXi7r7CY=";
    };
  };
  platform =
    arches.${stdenv.hostPlatform.system}
      or (throw "codex-desktop: unsupported system ${stdenv.hostPlatform.system}");
in
stdenv.mkDerivation (finalAttrs: {
  pname = "codex-desktop";
  version = "26.1218.51550";

  src = fetchurl {
    url = "https://persistent.oaistatic.com/codex-app-prod/linux/deb/pool/main/c/chatgpt/chatgpt_${finalAttrs.version}_${platform.arch}.deb";
    inherit (platform) hash;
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
    at-spi2-core
    cairo
    cups
    dbus
    expat
    gdk-pixbuf
    glib
    gtk3
    libdrm
    libgbm
    libusb1
    libxkbcommon
    nspr
    nss
    openssl
    pango
    stdenv.cc.cc.lib
    tpm2-tss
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

  # Chromium's optional Qt file-dialog shims; GTK is used instead.
  autoPatchelfIgnoreMissingDeps = [
    "libQt5Core.so.5"
    "libQt5Gui.so.5"
    "libQt5Widgets.so.5"
    "libQt6Core.so.6"
    "libQt6Gui.so.6"
    "libQt6Widgets.so.6"
  ];

  dontBuild = true;
  dontConfigure = true;
  dontWrapGApps = true;

  installPhase = ''
    runHook preInstall

    mkdir -p $out/lib $out/share
    cp -r usr/lib/chatgpt $out/lib/
    cp -r usr/share/applications usr/share/metainfo usr/share/pixmaps $out/share/
    install -Dm644 usr/share/pixmaps/chatgpt.png $out/share/icons/hicolor/512x512/apps/chatgpt.png

    runHook postInstall
  '';

  postFixup = ''
    makeWrapper $out/lib/chatgpt/ChatGPT $out/bin/codex-desktop \
      "''${gappsWrapperArgs[@]}" \
      --prefix LD_LIBRARY_PATH : ${lib.makeLibraryPath runtimeLibs} \
      --suffix PATH : ${
        lib.makeBinPath [
          xdg-utils
          xz
          git
        ]
      } \
      --add-flags "\''${NIXOS_OZONE_WL:+\''${WAYLAND_DISPLAY:+--ozone-platform-hint=auto --enable-features=WaylandWindowDecorations --enable-wayland-ime=true}}"
    ln -s codex-desktop $out/bin/chatgpt

    substituteInPlace $out/share/applications/chatgpt.desktop \
      --replace-fail "Exec=chatgpt" "Exec=$out/bin/codex-desktop"
  '';

  meta = {
    description = "OpenAI Codex desktop app, shipped as the ChatGPT desktop app (official Linux preview)";
    homepage = "https://developers.openai.com/codex/app";
    license = lib.licenses.unfree;
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
    mainProgram = "codex-desktop";
    platforms = builtins.attrNames arches;
  };
})
