hl.window_rule({
  name = "suppress-maximize-events",
  match = { class = ".*" },
  suppress_event = "maximize",
})

hl.window_rule({
  name = "fix-xwayland-drags",
  match = { class = "^$", title = "^$", xwayland = true, float = true, fullscreen = false, pin = false },
  no_focus = true,
})

-- Small utility windows float, centred.
local floating = {
  "org.pulseaudio.pavucontrol",
  "blueman-manager",
  ".blueman-manager-wrapped",
  "nm-connection-editor",
  "com.gabm.satty",
  "org.gnome.Calculator",
  "org.gnome.FileRoller",
  "xdg-desktop-portal-gtk",
  "com.wayle.settings",
}
for i, class in ipairs(floating) do
  hl.window_rule({
    name = "float-utility-" .. i,
    match = { class = "^" .. class:gsub("%.", "\\.") .. "$" },
    float = true,
    center = true,
  })
end

hl.window_rule({
  name = "picture-in-picture",
  match = { title = "^Picture-in-Picture$" },
  float = true,
  pin = true,
})
