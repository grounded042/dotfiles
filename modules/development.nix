{
  config,
  pkgs,
  lib,
  ...
}: let
  custom-curl = pkgs.curl.override {c-aresSupport = true;};
  isDarwin = pkgs.stdenv.isDarwin;
in {
  imports = [
    ./neovim
    ./tmux.nix
    ./zsh.nix
    ./ghostty.nix
    ./ghostty-shader
    ./git/shared.nix
  ];

  xdg.enable = true;

  home.sessionPath =
    [
      "$GOBIN"
      "$HOME/.npm-packages/bin"
      "$HOME/.cargo/bin"
      "$HOME/.local/bin"
    ]
    ++ lib.optionals isDarwin [
      "/opt/local/bin"
      "/opt/local/sbin"
      "/opt/homebrew/bin"
    ];

  home.file.".npmrc".text = lib.mkDefault ''
    prefix=~/.npm-packages
    registry=https://registry.npmjs.org/
    ignore-scripts=true
    min-release-age=7
    strict-ssl=true
    audit=true
    engine-strict=true
    prefer-offline=true
    fund=false
  '';

  home.file.".config/pip/pip.conf".text = ''
    [global]
    index-url = https://pypi.org/simple/
    require-hashes = true
  '';

  programs.bat = {
    enable = true;
    # TODO: look at config!
  };

  programs.direnv = {
    enable = true;
    enableFishIntegration = false;
  };

  programs.eza = {
    enable = true;
  };

  programs.fzf = {
    enable = true;
    enableZshIntegration = true;
  };

  programs.go = {
    enable = true;
    package = pkgs.go;
    env = {
      GOPATH = "${config.home.homeDirectory}/go";
      GOBIN = "${config.home.homeDirectory}/go/bin";
    };
  };

  programs.jq.enable = true;

  home.sessionVariables = {
    GOPATH = "${config.home.homeDirectory}/go";
    GOBIN = "${config.home.homeDirectory}/go/bin";
  };

  home.packages = with pkgs; [
    ack
    autoconf
    automake
    awscli2
    btop
    cargo
    cmake
    custom-curl
    rtk
    c-ares
    delta
    difftastic
    dig
    duckdb
    dyff
    exiftool
    findutils
    gh
    git
    gnugrep
    gnumake
    gnupg
    gnused
    gofumpt
    gopls
    graphviz
    grpcurl
    html-tidy
    htop
    hugo
    hurl
    hwatch
    imagemagick
    kind
    iperf
    # kcat  # Temporarily disabled due to avro-c++ build issue
    kubectl
    ldns
    libtool
    (lua.withPackages (
      ps:
        with ps; [
          luacheck
          cjson
          basexx
        ]
    ))
    lua-language-server
    lynx
    miller
    moreutils
    mosh
    nginx
    niv
    nixd
    alejandra
    nmap
    openssl
    pkg-config
    protobuf
    # putty  # Temporarily disabled due to gtk+3 build issue
    pyenv
    fd
    nodejs_24
    postgresql
    redis
    ripgrep
    rustc
    rust-analyzer
    shellcheck
    sipcalc
    tailwindcss_4
    templ
    tmux
    tree-sitter
    typescript-language-server
    unbound
    vegeta
    wakeonlan
    yadm
    yarn
    yq-go
    zola
  ];
}
