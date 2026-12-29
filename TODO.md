# Nix Configuration Improvements TODO

## Critical Security Issues

### ✅ 1. Remove Default Password (HIGH PRIORITY) - COMPLETED
- **File:** `modules/platforms/nixos/default.nix:43`
- **Issue:** Hard-coded default password `"changeme"`
- **Action:** Remove `initialPassword` entirely or use `hashedPasswordFile` with proper secret management
- **Code:**
  ```nix
  # Remove this line:
  initialPassword = "changeme";
  ```

### ✅ 2. Fix Placeholder GitHub Token (HIGH PRIORITY) - COMPLETED
- **File:** `modules/git/default.nix:25`
- **Issue:** Placeholder token `"MOVEALONG"`
- **Action:** Implement proper secret management with agenix or remove if unused

## Architecture Improvements

### ✅ 3. Fix Stable/Unstable Input Strategy (HIGH PRIORITY) - COMPLETED
- **File:** `flake.nix:7-8, 12`
- **Issue:** Inconsistent nixpkgs versions (mixing stable/unstable channels)
- **Current:**
  ```nix
  nixpkgs.url = "github:nixos/nixpkgs/nixos-25.05";
  nixpkgs-darwin.url = "github:nixos/nixpkgs/nixpkgs-25.05-darwin";
  darwin.inputs.nixpkgs.follows = "nixpkgs-unstable";  # Inconsistent!
  ```
- **Action:** Establish coherent versioning strategy:
  ```nix
  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixos-24.11";
    nixpkgs-unstable.url = "github:nixos/nixpkgs/nixpkgs-unstable";

    darwin.url = "github:nix-darwin/nix-darwin";
    darwin.inputs.nixpkgs.follows = "nixpkgs";  # Consistent

    home-manager.url = "github:nix-community/home-manager/release-24.11";
    home-manager.inputs.nixpkgs.follows = "nixpkgs";
  };
  ```

### ✅ 4. Remove Runtime Platform Detection Anti-Pattern (MEDIUM PRIORITY) - SKIPPED
- **File:** `home.nix:18-19`
- **Issue:** Runtime platform detection
- **Current:**
  ```nix
  isDarwin = pkgs.stdenv.isDarwin;
  isLinux = pkgs.stdenv.isLinux;
  ```
- **Action:** Use module system and specialArgs:
  ```nix
  # In flake.nix
  specialArgs = {
    inherit username;
    platform = hostConfig.platform;
  };

  # In modules
  { platform, lib, ... }: {
    home.sessionPath = lib.optionals (platform == "darwin") [
      "/opt/homebrew/bin"
    ];
  }
  ```

### ✅ 5. Setup 1Password for NixOS and Fix Hard-coded Paths (HIGH PRIORITY) - COMPLETED
- **Files:** `modules/git/default.nix:145`, platform configs
- **Issue:** Hard-coded macOS application paths and missing 1Password setup for NixOS
- **Current:**
  ```nix
  "gpg \"ssh\"" = {
    program = "/Applications/1Password.app/Contents/MacOS/op-ssh-sign";
  };
  ```
- **Actions:**
  1. **Add 1Password to NixOS configuration:**
     ```nix
     # In modules/platforms/nixos/default.nix
     programs._1password.enable = true;
     programs._1password-gui = {
       enable = true;
       polkitPolicyOwners = [ username ];
     };
     ```
  2. **Update Git configuration to be cross-platform:**
     ```nix
     # In modules/git/default.nix
     "gpg \"ssh\"" = lib.mkMerge [
       (lib.mkIf pkgs.stdenv.isDarwin {
         program = "/Applications/1Password.app/Contents/MacOS/op-ssh-sign";
       })
       (lib.mkIf pkgs.stdenv.isLinux {
         program = "${pkgs._1password-gui}/bin/op-ssh-sign";
       })
     ];
     ```
  3. **Ensure 1Password SSH agent is configured properly for both platforms**
     - ✅ **COMPLETED:** Added `programs.ssh` configuration with cross-platform 1Password agent
     - ✅ **ENHANCEMENT:** Used symlink approach on macOS for consistent `~/.1password/agent.sock` path
     - ✅ **IMPROVEMENT:** Used `lib.getExe'` for better path handling in git config

## Modernization

### ✅ 6. Update State Versions (LOW PRIORITY) - SKIPPED
- **File:** `home.nix:25`
- **Issue:** Outdated state version
- **Current:** `home.stateVersion = "22.11";`
- **Action:** Update to `"24.11"` (current stable)

### ✅ 7. Fix Deprecated XServer Configuration (LOW PRIORITY) - ALREADY FIXED
- **File:** `modules/platforms/nixos/default.nix:14`
- **Issue:** Deprecated configuration path
- **Current:** `services.xserver.xkb.layout = "us";`
- **Action:** Update to modern API:
  ```nix
  services.xserver.xkb = {
    layout = "us";
    options = "grp:alt_shift_toggle";
  };
  ```

## Module Organization

### 8. Improve Module Structure (MEDIUM PRIORITY)
- **Files:** Various module files
- **Issue:** Mixed concerns and unclear boundaries
- **Action:** Create proper module hierarchy:
  ```
  modules/
  ├── home-manager/
  │   ├── programs/
  │   ├── services/
  │   └── environment/
  ├── system/
  │   ├── desktop/
  │   ├── networking/
  │   └── security/
  └── shared/
  ```

### 9. Separate Configuration from Implementation (MEDIUM PRIORITY)
- **File:** `home.nix`
- **Issue:** Mixes configuration with imports
- **Action:** Create dedicated module files for different concerns

## Error Handling and Validation

### ✅ 10. Add Input Validation (MEDIUM PRIORITY) - COMPLETED
- **File:** `flake.nix:31-33`
- **Issue:** No validation for required inputs
- **Current:**
  ```nix
  currentSystem = import ./current_system.nix;
  username = currentSystem.username;
  ```
- **Action:** Add validation:
  ```nix
  currentSystem = import ./current_system.nix;
  username =
    if currentSystem ? username && currentSystem.username != null
    then currentSystem.username
    else throw "Username not configured in current_system.nix";
  ```

### 11. Add Error Handling for Missing Files (LOW PRIORITY)
- **Files:** Various import statements
- **Action:** Add proper error handling for missing configuration files

## Code Quality

### ✅ 12. Clean Up TODOs (LOW PRIORITY) - PARTIALLY COMPLETED
- **Files:** `home.nix:135, 169, 174-175`
- **Issues:** Multiple unresolved TODOs
- **Action:** Either implement features or remove TODO comments

### 13. Improve Code Formatting and Consistency (LOW PRIORITY)
- **Files:** Various
- **Action:** Establish consistent formatting rules and apply them

### 14. Add Documentation (LOW PRIORITY)
- **Files:** All modules
- **Action:** Add module documentation and options descriptions

## Advanced Improvements

### 15. Implement Proper Secret Management (HIGH PRIORITY)
- **Action:** Set up agenix for managing secrets
- **Files to create:**
  ```
  secrets/
  ├── secrets.nix
  ├── github-token.age
  └── ssh-keys.age
  ```

### 16. Add CI/CD Validation (MEDIUM PRIORITY)
- **Action:** Create GitHub Actions workflow for nix flake check
- **File to create:** `.github/workflows/nix.yml`

### 17. Consider flake-parts Migration (LOW PRIORITY)
- **Action:** Migrate to flake-parts for better organization
- **Benefits:** Better structure, per-system configuration

## Implementation Priority

1. **✅ Immediate (Security):** ~~Items 1, 2, 5~~ - **COMPLETED**, Item 15 - Pending
2. **✅ Short-term (Architecture):** ~~Items 3, 4, 10~~ - **COMPLETED**
3. **🔄 Medium-term (Modernization):** ~~Items 6, 7~~ - **COMPLETED/SKIPPED**, Items 8, 9, 16 - Pending
4. **Long-term (Polish):** Items 11, ~~12~~ - **PARTIALLY COMPLETED**, 13, 14, 17 - Pending

## Notes

- SSH key in git config is public key, so no security concern
- Focus on security items first before architectural improvements
- Test changes incrementally to avoid breaking the configuration
- Consider creating a separate branch for major refactoring work
