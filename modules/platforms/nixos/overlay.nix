# NixOS-specific overlay - adds nixos packages to platformPackages
final: prev: {
  platformPackages = (prev.platformPackages or {}) // {
    # GUI applications (manually installed via Homebrew/App Store on macOS)
    inherit (prev) brave firefox ghostty wofi;
    google-chrome = prev.google-chrome.override {
      commandLineArgs = "--ozone-platform=wayland";
    };
  };
}
