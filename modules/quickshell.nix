{ pkgs, ... }:

{
  home.packages = [ pkgs.quickshell ];

  # Create quickshell config directory
  xdg.configFile."quickshell" = {
    source = ./quickshell;
    recursive = true;
  };
}
