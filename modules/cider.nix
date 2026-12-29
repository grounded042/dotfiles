{ config, lib, pkgs, ... }:

{
  nixpkgs.overlays = [
    (final: prev: {
      cider-2 = prev.appimageTools.wrapType2 {
        pname = "cider-2";
        version = "3.1.8";
        src = /nix/store/7nvdv4qb1ndy8q4p0y4k0f6fhd71j938-cider-linux-x64.AppImage;

        nativeBuildInputs = [ prev.makeWrapper ];

        extraInstallCommands = let
          contents = prev.appimageTools.extract {
            version = "3.1.8";
            src = /nix/store/7nvdv4qb1ndy8q4p0y4k0f6fhd71j938-cider-linux-x64.AppImage;
            pname = "Cider";
          };
        in ''
          wrapProgram $out/bin/cider-2 \
            --add-flags "''${NIXOS_OZONE_WL:+''${WAYLAND_DISPLAY:+--ozone-platform-hint=auto --enable-features=WaylandWindowDecorations --enable-wayland-ime=true}}" \
            --add-flags "--no-sandbox --disable-gpu-sandbox"

          install -m 444 -D ${contents}/Cider.desktop $out/share/applications/cider-2.desktop
          substituteInPlace $out/share/applications/cider-2.desktop \
            --replace-warn 'Exec=Cider' 'Exec=cider-2'
          install -Dm444 ${contents}/usr/share/icons/hicolor/256x256/apps/Cider.png \
            $out/share/icons/hicolor/256x256/apps/cider.png
        '';

        meta = {
          description = "Powerful music player that allows you listen to your favorite tracks with style";
          homepage = "https://cider.sh";
          license = prev.lib.licenses.unfree;
          mainProgram = "cider-2";
          platforms = [ "x86_64-linux" ];
        };
      };
    })
  ];

  environment.systemPackages = with pkgs; [
    cider-2
  ];
}
