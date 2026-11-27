{
  lib,
  stdenv,
  fetchzip,
}: let
  version = "0.169.0";

  codeModeHost = fetchzip {
    url = "https://github.com/openai/codex/releases/download/rust-v${version}/codex-code-mode-host-aarch64-apple-darwin.tar.gz";
    hash = "sha256-PZdNitIbLgc7thC9PVMuoBlaAo4a7m/acHmPIV6yItk=";
    stripRoot = false;
  };
in
  stdenv.mkDerivation {
    pname = "codex";
    inherit version;

    src = fetchzip {
      url = "https://github.com/openai/codex/releases/download/rust-v${version}/codex-aarch64-apple-darwin.tar.gz";
      hash = "sha256-HA+tfkbZ1zudSsOsWrMltwnqzECCCDMfZWq0HQZjTjw=";
      stripRoot = false;
    };

    dontUnpack = true;

    installPhase = ''
      mkdir -p $out/bin
      cp "$src" $out/bin/codex
      cp ${codeModeHost} $out/bin/codex-code-mode-host
      chmod +x $out/bin/codex $out/bin/codex-code-mode-host
    '';

    meta = with lib; {
      description = "OpenAI Codex CLI, an AI coding agent for the terminal";
      homepage = "https://github.com/openai/codex";
      license = licenses.asl20;
      mainProgram = "codex";
      platforms = platforms.darwin;
      maintainers = [];
    };
  }
