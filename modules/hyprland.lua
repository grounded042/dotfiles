local terminal = "ghostty"
local file_manager = "dolphin"
local menu = "fuzzel"

hl.monitor({ output = "HDMI-A-1", mode = "3440x1440", position = "auto", scale = 1.25 })
hl.env("XCURSOR_SIZE", "24")
hl.env("XCURSOR_THEME", "macOS")
hl.env("HYPRCURSOR_SIZE", "24")
hl.env("HYPRCURSOR_THEME", "macOS")
hl.env("EGL_PLATFORM", "wayland")
hl.env("QT_QPA_PLATFORM", "wayland")

hl.config({
  xwayland = { force_zero_scaling = true },
  input = {
    kb_layout = "us", kb_variant = "", kb_model = "", kb_options = "", kb_rules = "",
    follow_mouse = 1, sensitivity = 0, touchpad = { natural_scroll = false },
  },
  general = {
    gaps_in = 5, gaps_out = 20, border_size = 2,
    ["col.active_border"] = { colors = { "rgba(33ccffee)", "rgba(00ff99ee)" }, angle = 45 },
    ["col.inactive_border"] = "rgba(595959aa)", resize_on_border = false,
    allow_tearing = false, layout = "dwindle",
  },
  decoration = {
    rounding = 10, rounding_power = 2, active_opacity = 1.0, inactive_opacity = 1.0,
    shadow = { enabled = true, range = 4, render_power = 3, color = "rgba(1a1a1aee)" },
    blur = { enabled = true, size = 3, passes = 1, vibrancy = 0.1696 },
  },
  animations = { enabled = true },
  dwindle = { preserve_split = true },
  master = { new_status = "master" },
  misc = { force_default_wallpaper = -1, disable_splash_rendering = true, vrr = 0 },
})

local animationSpeed = 1.2 -- 120 ms
hl.curve("steady", { type = "bezier", points = { { 0, 0 }, { 1, 1 } } })
hl.animation({ leaf = "global", enabled = true, speed = animationSpeed, bezier = "steady" })
hl.animation({ leaf = "windows", enabled = true, speed = animationSpeed, bezier = "steady", style = "slide" })
hl.animation({ leaf = "layers", enabled = true, speed = animationSpeed, bezier = "steady", style = "slide" })
hl.animation({ leaf = "workspaces", enabled = true, speed = animationSpeed, bezier = "steady", style = "slide" })
hl.animation({ leaf = "fade", enabled = false })

hl.device({ name = "epic-mouse-v1", sensitivity = -0.5 })

local function cmd(command) return hl.dsp.exec_cmd(command) end

hl.bind("SUPER + Q", hl.dsp.window.close())
hl.bind("SUPER + W", hl.dsp.window.close())
hl.bind("SUPER + SHIFT + Q", hl.dsp.exit())
hl.bind("SUPER + RETURN", cmd(terminal))
hl.bind("SUPER + E", cmd(file_manager))
hl.bind("SUPER + SPACE", cmd(menu))
hl.bind("SUPER + F", hl.dsp.window.fullscreen({ action = "toggle", mode = "fullscreen" }))
hl.bind("SUPER + SHIFT + F", hl.dsp.window.float({ action = "toggle" }))
hl.bind("SUPER + mouse:272", hl.dsp.window.drag(), { mouse = true })
hl.bind("SUPER + mouse:273", hl.dsp.window.resize(), { mouse = true })

for key, direction in pairs({ H = "left", L = "right", K = "up", J = "down" }) do
  hl.bind("SUPER + " .. key, hl.dsp.focus({ direction = direction }))
end
for _, direction in ipairs({ "left", "right", "up", "down" }) do
  hl.bind("SUPER + " .. direction, hl.dsp.focus({ direction = direction }))
end
for workspace = 1, 10 do
  local key = workspace % 10
  hl.bind("SUPER + " .. key, hl.dsp.focus({ workspace = workspace }))
  hl.bind("SUPER + SHIFT + " .. key, hl.dsp.window.move({ workspace = workspace, follow = true }))
end
hl.bind("SUPER + S", hl.dsp.workspace.toggle_special("magic"))
hl.bind("SUPER + SHIFT + S", hl.dsp.window.move({ workspace = "special:magic", follow = true }))
hl.bind("SUPER + CTRL + right", hl.dsp.focus({ workspace = "e+1" }))
hl.bind("SUPER + CTRL + left", hl.dsp.focus({ workspace = "e-1" }))
hl.bind("SUPER + mouse_down", hl.dsp.focus({ workspace = "e+1" }))
hl.bind("SUPER + mouse_up", hl.dsp.focus({ workspace = "e-1" }))
hl.bind("SUPER + P", hl.dsp.window.pseudo())
hl.bind("SUPER + T", hl.dsp.layout("togglesplit"))

hl.bind("XF86AudioRaiseVolume", cmd("wpctl set-volume -l 1 @DEFAULT_AUDIO_SINK@ 5%+"), { locked = true, repeating = true })
hl.bind("XF86AudioLowerVolume", cmd("wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-"), { locked = true, repeating = true })
hl.bind("XF86AudioMute", cmd("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle"), { locked = true })
hl.bind("XF86AudioMicMute", cmd("wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle"), { locked = true })
hl.bind("XF86MonBrightnessUp", cmd("brightnessctl -e4 -n2 set 5%+"), { locked = true, repeating = true })
hl.bind("XF86MonBrightnessDown", cmd("brightnessctl -e4 -n2 set 5%-"), { locked = true, repeating = true })
hl.bind("XF86AudioNext", cmd("playerctl next"), { locked = true })
hl.bind("XF86AudioPause", cmd("playerctl play-pause"), { locked = true })
hl.bind("XF86AudioPlay", cmd("playerctl play-pause"), { locked = true })
hl.bind("XF86AudioPrev", cmd("playerctl previous"), { locked = true })

hl.window_rule({ match = { class = "^(chromium-browser)$" }, immediate = true })
hl.window_rule({ match = { class = "^(chromium)$" }, immediate = true })
hl.window_rule({ match = { class = ".*" }, suppress_event = "maximize" })
hl.window_rule({ match = { class = "^$", title = "^$", xwayland = true }, no_focus = true })
hl.window_rule({ match = { class = "^steam_app_.*" }, fullscreen = true })

hl.on("hyprland.start", function() hl.exec_cmd("quickshell --no-duplicate") end)
