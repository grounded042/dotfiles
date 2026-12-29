{
  lib,
  stdenv,
  fetchzip,
}: let
  version = "0.177.0";
  target =
    if stdenv.isDarwin
    then "aarch64-apple-darwin"
    else "x86_64-unknown-linux-musl";

  hashes =
    if stdenv.isDarwin
    then {
      codex = "sha256-xLXMAdhe1jTv6Ld8zBySNsrY2jHfvAYzRxgjenv0blQ=";
      codeModeHost = "sha256-61SMvGEV4w4eLpZZziCIXGTRHuhzySV87FGWqJz5ZU0=";
    }
    else {
      codex = "sha256-o9pnp3pthNTGN+7/aZFi0VZPzsRtNZD3dLLIMUgF8a8=";
      codeModeHost = "sha256-m/XkyKvUfrsjPtxdKckImCnAs0N3UcllrOuem52oiEk=";
    };

  codeModeHost = fetchzip {
    url = "https://github.com/openai/codex/releases/download/rust-v${version}/codex-code-mode-host-${target}.tar.gz";
    hash = hashes.codeModeHost;
    stripRoot = false;
  };
in
  stdenv.mkDerivation {
    pname = "codex";
    inherit version;

    src = fetchzip {
      url = "https://github.com/openai/codex/releases/download/rust-v${version}/codex-${target}.tar.gz";
      hash = hashes.codex;
      stripRoot = false;
    };

    dontUnpack = true;

    installPhase = ''
      install -Dm755 "$src/codex-${target}" "$out/bin/codex"
      install -Dm755 \
        "${codeModeHost}/codex-code-mode-host-${target}" \
        "$out/bin/codex-code-mode-host"
    '';

    meta = with lib; {
      description = "OpenAI Codex CLI, an AI coding agent for the terminal";
      homepage = "https://github.com/openai/codex";
      license = licenses.asl20;
      mainProgram = "codex";
      platforms = ["aarch64-darwin" "x86_64-linux"];
      maintainers = [];
    };
  }
