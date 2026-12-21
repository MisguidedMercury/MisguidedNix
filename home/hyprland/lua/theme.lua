-- Colours: matugen writes ~/.config/hypr/theme.lua from the wallpaper
-- (template in home/hyprland/templates/hyprland-theme.lua).
-- These are the fallbacks until it has run once.
local M = {
  active = "rgba(7aa2f7ee)",
  active2 = "rgba(bb9af7ee)",
  inactive = "rgba(414868aa)",
  overview_bg = "rgba(1a1b26cc)",
  overview_border = "rgba(7aa2f7ff)",
}

local config_home = os.getenv("XDG_CONFIG_HOME") or (os.getenv("HOME") .. "/.config")
local ok, generated = pcall(dofile, config_home .. "/hypr/theme.lua")
if ok and type(generated) == "table" then
  for k, v in pairs(generated) do
    M[k] = v
  end
end

return M
