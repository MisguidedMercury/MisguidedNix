-- Settings for the plugins loaded in home/hyprland/hyprland.nix.
-- Each block only runs when its plugin is loaded.
local theme = require("00-theme")

if hl.plugin.overview then -- Hyprspace
  hl.config({
    plugin = {
      overview = {
        panelColor = theme.overview_bg,
        panelBorderColor = theme.overview_border,
        workspaceActiveBorder = theme.active,
        autoDrag = true,
      },
    },
  })
end

if hl.plugin.dynamic_cursors then
  hl.config({
    plugin = {
      dynamic_cursors = {
        enabled = true,
        mode = "tilt",
        shake = { enabled = true },
      },
    },
  })
end
