{
  lib,
  stdenv,
  fetchurl,
  appimageTools,
  autoPatchelfHook,
  makeWrapper,
  dbus,
  libGL,
  libx11,
  libxcb,
  libxcursor,
  libxi,
  libxkbcommon,
  libxrandr,
  udev,
  vulkan-loader,
  wayland,
}: let
  pname = "benchup";
  version = "0.8.4";

  src = fetchurl {
    url = "https://github.com/zerobuck3d/benchup/releases/download/v${version}/io.github.BenchUp3D.BenchUp-linux-x64.AppImage";
    hash = "sha256-yW6to3UaVRJxubPjI8ZGsESEEjydCEyj8Xw+r/ZME1Y=";
  };

  appimageContents = appimageTools.extractType2 {
    inherit pname version src;
  };

  runtimeLibs = [
    dbus
    libGL
    libx11
    libxcb
    libxcursor
    libxi
    libxkbcommon
    libxrandr
    udev
    vulkan-loader
    wayland
  ];
in
  stdenv.mkDerivation {
    inherit pname version;
    src = appimageContents;

    nativeBuildInputs = [
      autoPatchelfHook
      makeWrapper
    ];

    buildInputs = [
      stdenv.cc.cc.lib
      udev
    ];

    dontConfigure = true;
    dontBuild = true;
    dontStrip = true;

    installPhase = ''
      runHook preInstall

      install -Dm755 usr/bin/benchup "$out/bin/benchup"
      install -Dm755 usr/bin/benchup-app "$out/bin/benchup-app"

      install -Dm644 io.github.BenchUp3D.BenchUp.desktop \
        "$out/share/applications/io.github.BenchUp3D.BenchUp.desktop"
      install -Dm644 io.github.BenchUp3D.BenchUp.png \
        "$out/share/icons/hicolor/256x256/apps/io.github.BenchUp3D.BenchUp.png"
      install -Dm644 io.github.BenchUp3D.BenchUp.png \
        "$out/share/pixmaps/io.github.BenchUp3D.BenchUp.png"

      runHook postInstall
    '';

    postFixup = ''
      wrapProgram "$out/bin/benchup-app" \
        --prefix LD_LIBRARY_PATH : "${lib.makeLibraryPath runtimeLibs}"
    '';

    meta = with lib; {
      description = "3D woodworking and furniture design app and CLI";
      homepage = "https://github.com/zerobuck3d/benchup";
      license = licenses.mit;
      platforms = ["x86_64-linux"];
      mainProgram = "benchup";
    };
  }
