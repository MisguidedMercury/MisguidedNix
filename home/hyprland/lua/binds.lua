local mod = "SUPER"

-- Apps go through uwsm so each gets its own systemd scope.
local function app(cmd)
  return hl.dsp.exec_cmd("uwsm app -- " .. cmd)
end
local function run(cmd)
  return hl.dsp.exec_cmd(cmd)
end

-- Apps
hl.bind(mod .. " + RETURN", app("kitty"))
hl.bind(mod .. " + E", app("nautilus"))
hl.bind(mod .. " + B", app("firefox"))
hl.bind(mod .. " + Z", app("zeditor"))
hl.bind(mod .. " + SPACE", run("fuzzel --launch-prefix='uwsm app -- '"))
hl.bind(mod .. " + C", run("cliphist list | fuzzel --dmenu --prompt='clipboard  ' | cliphist decode | wl-copy"))
hl.bind(mod .. " + PERIOD", run("bemoji -t"))

-- Session, shell, theming
hl.bind(mod .. " + L", run("loginctl lock-session"))
hl.bind(mod .. " + ESCAPE", run("wlogout -b 5 -p layer-shell"))
hl.bind(mod .. " + SHIFT + ESCAPE", run("uwsm stop"))
hl.bind(mod .. " + W", run("wallpaper-pick"))
hl.bind(mod .. " + SHIFT + W", run("wayle wallpaper next"))
hl.bind(mod .. " + COMMA", run("wayle panel settings"))
hl.bind(mod .. " + SHIFT + C", run("hyprpicker -a"))

-- Screenshots: region -> annotate/copy in Satty; Shift = whole monitor, Super = window
hl.bind("PRINT", run("hyprshot -m region --raw | satty --filename - --output-filename ~/Pictures/Screenshots/satty-$(date +%Y%m%d-%H%M%S).png --copy-command wl-copy"))
hl.bind("SHIFT + PRINT", run("hyprshot -m output -o ~/Pictures/Screenshots"))
hl.bind(mod .. " + PRINT", run("hyprshot -m window -o ~/Pictures/Screenshots"))

-- Windows
hl.bind(mod .. " + Q", hl.dsp.window.close())
hl.bind(mod .. " + V", hl.dsp.window.float({ action = "toggle" }))
hl.bind(mod .. " + F", hl.dsp.window.fullscreen())
hl.bind(mod .. " + SHIFT + F", hl.dsp.window.fullscreen({ mode = "maximized" }))
hl.bind(mod .. " + P", hl.dsp.window.pseudo())
hl.bind(mod .. " + J", hl.dsp.layout("togglesplit"))
hl.bind(mod .. " + G", hl.dsp.group.toggle())

hl.bind(mod .. " + TAB", function()
  if hl.plugin.overview then
    hl.plugin.overview.toggle()
  end
end, { description = "Workspace overview (Hyprspace)" })

for _, dir in ipairs({ "left", "right", "up", "down" }) do
  hl.bind(mod .. " + " .. dir, hl.dsp.focus({ direction = dir }))
  hl.bind(mod .. " + SHIFT + " .. dir, hl.dsp.window.move({ direction = dir }))
end
hl.bind(mod .. " + CTRL + right", hl.dsp.window.resize({ x = 40, y = 0, relative = true }), { repeating = true })
hl.bind(mod .. " + CTRL + left", hl.dsp.window.resize({ x = -40, y = 0, relative = true }), { repeating = true })
hl.bind(mod .. " + CTRL + down", hl.dsp.window.resize({ x = 0, y = 40, relative = true }), { repeating = true })
hl.bind(mod .. " + CTRL + up", hl.dsp.window.resize({ x = 0, y = -40, relative = true }), { repeating = true })

-- Workspaces 1-10, scratchpad, scroll through workspaces
for i = 1, 10 do
  local key = i % 10
  hl.bind(mod .. " + " .. key, hl.dsp.focus({ workspace = i }))
  hl.bind(mod .. " + SHIFT + " .. key, hl.dsp.window.move({ workspace = i }))
end
hl.bind(mod .. " + S", hl.dsp.workspace.toggle_special("magic"))
hl.bind(mod .. " + SHIFT + S", hl.dsp.window.move({ workspace = "special:magic" }))
hl.bind(mod .. " + mouse_down", hl.dsp.focus({ workspace = "e+1" }))
hl.bind(mod .. " + mouse_up", hl.dsp.focus({ workspace = "e-1" }))

-- Mouse: SUPER + drag moves, SUPER + right-drag resizes
hl.bind(mod .. " + mouse:272", hl.dsp.window.drag(), { mouse = true })
hl.bind(mod .. " + mouse:273", hl.dsp.window.resize(), { mouse = true })

-- Media keys (Wayle shows the on-screen display)
local held = { locked = true, repeating = true }
hl.bind("XF86AudioRaiseVolume", run("wpctl set-volume -l 1 @DEFAULT_AUDIO_SINK@ 5%+"), held)
hl.bind("XF86AudioLowerVolume", run("wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-"), held)
hl.bind("XF86AudioMute", run("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle"), held)
hl.bind("XF86AudioMicMute", run("wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle"), held)
hl.bind("XF86MonBrightnessUp", run("brightnessctl -e4 -n2 set 5%+"), held)
hl.bind("XF86MonBrightnessDown", run("brightnessctl -e4 -n2 set 5%-"), held)
hl.bind("XF86AudioNext", run("playerctl next"), { locked = true })
hl.bind("XF86AudioPrev", run("playerctl previous"), { locked = true })
hl.bind("XF86AudioPlay", run("playerctl play-pause"), { locked = true })
hl.bind("XF86AudioPause", run("playerctl play-pause"), { locked = true })
