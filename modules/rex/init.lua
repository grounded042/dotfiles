-- Preserve the tmux navigation and prefix bindings used elsewhere in these
-- dotfiles while leaving Rex's native shortcuts available.
local prefix = "ctrl+s>"

-- Apply the dotfiles theme, typography, and client preferences. Run once per client from the
-- Command Palette ("Apply Dotfiles Settings") whenever these settings change.
rex.action({
  name = "apply_dotfiles_settings",
  title = "Apply Dotfiles Settings",
  category = "Settings",
  run = function()
    local home = os.getenv("HOME")
    if home == nil then
      error("HOME is not set", 0)
    end

    -- Import and activate the Ghostty-format dotfiles color scheme.
    rex.client.queue("client.theme.import", {
      path = home .. "/.config/rex/themes/joncarl",
    })
    rex.client.queue("client.theme.change", { name = "joncarl" })

    -- Dark Glass interface with Comfortable pane spacing.
    rex.client.queue("client.setting.interface.appearance.scheme", { value = "dark" })
    rex.client.queue("client.setting.interface.appearance.style", { value = "glass" })
    rex.client.queue("client.setting.interface.panes.density", { value = "comfortable" })

    -- Typography matching Ghostty (Monaco 12pt).
    rex.client.queue("client.setting.terminal.typography.font", { value = "Monaco" })
    rex.client.queue("client.setting.terminal.typography.size", { value = 12 })

    -- Copy on select without copy shine animation (matching Ghostty's
    -- copy-on-select = clipboard + app-notifications = no-clipboard-copy).
    rex.client.queue("client.setting.terminal.selection.copy_on_select", { value = true })
    rex.client.queue("client.setting.terminal.selection.play_animation_on_copy", { value = false })
  end,
})

-- Pane navigation. tmux stops at the edge, so disable Rex's default wrapping.
rex.bind("ctrl+h", "pane.focus", { direction = "left", wrap = false })
rex.bind("ctrl+j", "pane.focus", { direction = "down", wrap = false })
rex.bind("ctrl+k", "pane.focus", { direction = "up", wrap = false })
rex.bind("ctrl+l", "pane.focus", { direction = "right", wrap = false })

-- Fine and coarse pane resizing. Rex measures amounts as percentages rather
-- than terminal cells, so these retain the relative small/large steps.
rex.bind("alt+left", "pane.resize", { direction = "left", amount = 2 })
rex.bind("alt+right", "pane.resize", { direction = "right", amount = 2 })
rex.bind("alt+down", "pane.resize", { direction = "down", amount = 2 })
rex.bind("alt+up", "pane.resize", { direction = "up", amount = 2 })

rex.bind("ctrl+left", "pane.resize", { direction = "left", amount = 10 })
rex.bind("ctrl+right", "pane.resize", { direction = "right", amount = 10 })
rex.bind("ctrl+down", "pane.resize", { direction = "down", amount = 5 })
rex.bind("ctrl+up", "pane.resize", { direction = "up", amount = 5 })

-- Sticky resize mode (Ctrl+S r, then h/j/k/l or arrows; Esc/Enter/q exits).
rex.mode("resize", { exclusive = true })
rex.bind(prefix .. "r", "client.mode.enter", { name = "resize" })
rex.bind("resize/h", "pane.resize", { direction = "left", amount = 5 })
rex.bind("resize/j", "pane.resize", { direction = "down", amount = 5 })
rex.bind("resize/k", "pane.resize", { direction = "up", amount = 5 })
rex.bind("resize/l", "pane.resize", { direction = "right", amount = 5 })
rex.bind("resize/left", "pane.resize", { direction = "left", amount = 2 })
rex.bind("resize/down", "pane.resize", { direction = "down", amount = 2 })
rex.bind("resize/up", "pane.resize", { direction = "up", amount = 2 })
rex.bind("resize/right", "pane.resize", { direction = "right", amount = 2 })
rex.bind("resize/q", "client.mode.exit")
rex.bind("resize/enter", "client.mode.exit")

-- tmux-compatible prefix sequences.
rex.bind(prefix .. "c", "client.tab.new")
rex.bind(prefix .. "n", "client.tab.next")
rex.bind(prefix .. "p", "client.tab.previous")
for index = 1, 9 do
  rex.bind(prefix .. tostring(index), "client.tab.goto", { index = index })
end
rex.bind(prefix .. "-", "pane.split", { direction = "down" })
rex.bind(prefix .. "[Backslash]", "pane.split", { direction = "right" })
rex.bind(prefix .. "z", "pane.zoom")
rex.bind(prefix .. "x", "pane.close")
rex.bind(prefix .. "u", "session.undo_close")
rex.bind(prefix .. "b", "pane.move_to_new_tab")
rex.bind(prefix .. "[BracketLeft]", "pane.copy_mode.enter")
rex.bind(prefix .. "ctrl+j", "session.switch")

-- Once Ctrl+S starts a sequence, provide a way to send it to the terminal.
rex.bind(prefix .. "ctrl+s", "pane.send_key", { key = "ctrl+s" })
