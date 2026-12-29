# Hyprland Cheatsheet (macOS Migration Guide)

**Main Modifier:** `SUPER` (Windows/Command key)

## Core Applications
- **Terminal:** Ghostty
- **File Manager:** Dolphin
- **Launcher:** Wofi (like Spotlight)
- **Status Bar:** Waybar

---

## Essential Shortcuts

### Application Management
| Action | Shortcut | macOS Equivalent |
|--------|----------|------------------|
| Quit/Close Window | `SUPER + Q` | `Cmd + Q` |
| Close Window (alt) | `SUPER + W` | `Cmd + W` |
| Exit Hyprland | `SUPER + Shift + Q` | `Cmd + Q` (logout) |
| Open Terminal | `SUPER + Return` | `Cmd + Space` → "Terminal" |
| Open File Manager | `SUPER + E` | `Cmd + Space` → "Finder" |
| App Launcher | `SUPER + Space` | `Cmd + Space` (Spotlight) |

### Window Management
| Action | Shortcut | macOS Equivalent |
|--------|----------|------------------|
| Fullscreen | `SUPER + F` | `Ctrl + Cmd + F` |
| Toggle Floating | `SUPER + Shift + F` | N/A |
| Toggle Split | `SUPER + T` | N/A |
| Pseudo-tile | `SUPER + P` | N/A |

### Window Navigation (Vim-style)
| Action | Shortcut |
|--------|----------|
| Focus Left | `SUPER + H` |
| Focus Right | `SUPER + L` |
| Focus Up | `SUPER + K` |
| Focus Down | `SUPER + J` |

### Window Navigation (Arrow Keys)
| Action | Shortcut |
|--------|----------|
| Focus Left | `SUPER + ←` |
| Focus Right | `SUPER + →` |
| Focus Up | `SUPER + ↑` |
| Focus Down | `SUPER + ↓` |

---

## Workspaces (like macOS Spaces)

### Switch Workspace
| Workspace | Shortcut | macOS Equivalent |
|-----------|----------|------------------|
| 1-10 | `SUPER + [1-0]` | `Ctrl + [1-9]` |
| Next Workspace | `SUPER + Ctrl + →` | `Ctrl + →` |
| Previous Workspace | `SUPER + Ctrl + ←` | `Ctrl + ←` |
| Scroll Next | `SUPER + Mouse Wheel Down` | N/A |
| Scroll Previous | `SUPER + Mouse Wheel Up` | N/A |

### Move Window to Workspace
| Action | Shortcut | macOS Equivalent |
|--------|----------|------------------|
| Move to 1-10 | `SUPER + Shift + [1-0]` | `Ctrl + Shift + [1-9]` |

### Special Workspace (Scratchpad)
| Action | Shortcut | macOS Equivalent |
|--------|----------|------------------|
| Toggle Special | `SUPER + S` | Mission Control |
| Move to Special | `SUPER + Shift + S` | N/A |

---

## Mouse Controls
| Action | Shortcut |
|--------|----------|
| Move Window | `SUPER + Left Click + Drag` |
| Resize Window | `SUPER + Right Click + Drag` |

---

## Media Keys (Function Keys)
| Action | Key |
|--------|-----|
| Volume Up | `F3` (XF86AudioRaiseVolume) |
| Volume Down | `F2` (XF86AudioLowerVolume) |
| Mute | `F1` (XF86AudioMute) |
| Mic Mute | `XF86AudioMicMute` |
| Brightness Up | `F6` (XF86MonBrightnessUp) |
| Brightness Down | `F5` (XF86MonBrightnessDown) |
| Play/Pause | `Play` key |
| Next Track | `Next` key |
| Previous Track | `Previous` key |

---

## Key Differences from macOS

### Tiling vs Stacking
- **macOS:** Windows stack/overlap (stacking window manager)
- **Hyprland:** Windows automatically tile (tiling window manager)
  - New windows split existing ones
  - Layout mode: `dwindle` (spiral tiling)

### Virtual Desktops (Workspaces)
- **macOS Spaces:** Mission Control (3-finger swipe up)
- **Hyprland:** 10 workspaces + special workspace
  - Switch instantly with `SUPER + [1-0]`
  - No transition animation delay

### Window Controls
- **macOS:** Traffic lights (red/yellow/green) at top-left
- **Hyprland:** Keyboard-driven
  - No title bar decorations by default
  - Use `SUPER + Q` to close

### App Launcher
- **macOS:** Spotlight (`Cmd + Space`)
- **Hyprland:** Wofi (`SUPER + Space`)
  - Shows installed applications
  - Type to filter

### Floating Windows
- Windows can be toggled between tiling and floating
- Use `SUPER + Shift + F` to float/unfloat
- Floating windows behave like macOS windows

---

## Tips for macOS Users

1. **Mental Model Shift:** Think "workspaces" instead of "multiple windows"
   - Each workspace is like a full-screen app on macOS
   - Spread apps across workspaces 1-9

2. **Keyboard-First:** Unlike macOS, mouse usage is minimal
   - Learn vim-style navigation (`H/J/K/L`)
   - Or use arrow keys with `SUPER`

3. **No Dock:** Use `SUPER + Space` (Wofi) to launch apps

4. **Window Management:**
   - Windows tile automatically
   - Use floating mode for dialogs/preferences

5. **Special Workspace:** Like a scratchpad
   - Toggle with `SUPER + S`
   - Great for music players, chat apps

---

## Configuration Location
`/home/joncarl/dotfiles/modules/hyprland.nix`

## Monitor Setup
- Primary: HDMI-A-1 @ 3440x1440 with 1.25x scaling
