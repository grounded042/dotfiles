{
  lib,
  stdenv,
  fetchzip,
}: let
  version = "0.169.0";

  codeModeHost = fetchzip {
    url = "https://github.com/openai/codex/releases/download/rust-v${version}/codex-code-mode-host-aarch64-apple-darwin.tar.gz";
    hash = "sha256-qYdWf3tTppo+KrBwYfZ8j3Gr3s3djJ3VZTqmayBceX4=";
    stripRoot = false;
  };
in
  stdenv.mkDerivation {
    pname = "codex";
    inherit version;

    src = fetchzip {
      url = "https://github.com/openai/codex/releases/download/rust-v${version}/codex-aarch64-apple-darwin.tar.gz";
      hash = "sha256-K9ng+pkUlJXESLNL57qyksqELFxdm9HviAfaOhzJrH4=";
      stripRoot = false;
    };

    dontUnpack = true;

    installPhase = ''
      install -Dm755 "$src/codex-aarch64-apple-darwin" "$out/bin/codex"
      install -Dm755 \
        "${codeModeHost}/codex-code-mode-host-aarch64-apple-darwin" \
        "$out/bin/codex-code-mode-host"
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
