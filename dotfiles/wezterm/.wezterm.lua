local wezterm = require 'wezterm'
local config = wezterm.config_builder()

config.font = wezterm.font_with_fallback { 'JetBrainsMono Nerd Font', 'JetBrains Mono' }
config.font_size = 13
config.color_scheme = 'Jetbrains Darcula'
config.enable_scroll_bar = true
config.window_background_opacity = 0.9
config.macos_window_background_blur = 45
config.initial_cols = 120
config.initial_rows = 28

-- CMD+C copies WezTerm's own selection when there is one; otherwise it is
-- forwarded to the app as CTRL+SHIFT+C, so TUIs like Claude Code can act on it.
config.keys = {
  {
    key = 'c',
    mods = 'CMD',
    action = wezterm.action_callback(function(window, pane)
      if window:get_selection_text_for_pane(pane) ~= '' then
        window:perform_action(wezterm.action.CopyTo 'Clipboard', pane)
      else
        window:perform_action(wezterm.action.SendKey { key = 'C', mods = 'CTRL|SHIFT' }, pane)
      end
    end),
  },
}

return config
