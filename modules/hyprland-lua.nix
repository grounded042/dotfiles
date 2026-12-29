{...}: {
  # Hyprland 0.57 removed the legacy hyprlang/.conf loader. Keep the
  # configuration declarative, but manage the native Lua file directly.
  home.file.".config/hypr/hyprland.lua".source = ./hyprland.lua;

  programs.fuzzel = {
    enable = true;
    settings = {
      main = {
        anchor = "center";
        font = "sans-serif:size=14";
        placeholder = "Search apps";
        prompt = "› ";
        terminal = "ghostty -e";
        lines = 7;
        width = 38;
        horizontal-pad = 18;
        vertical-pad = 14;
        inner-pad = 8;
        line-height = 28;
        layer = "overlay";
      };
      colors = {
        background = "101010ff";
        text = "ffffffff";
        match = "ff7575ff";
        selection = "302020ff";
        selection-text = "ffffffff";
        selection-match = "ff7575ff";
        border = "353535ff";
      };
      border = {
        width = 1;
        radius = 15;
      };
    };
  };
}
