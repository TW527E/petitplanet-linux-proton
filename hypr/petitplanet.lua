-- Petit Planet / HoYoPlay window rules for Hyprland (Lua config).
-- Copy to ~/.config/hypr/petitplanet.lua and add  require("hypr.petitplanet")
-- to ~/.config/hypr/hyprland.lua.

-- Scale of the monitor HoYoPlay opens on (hyprctl monitors). HoYoPlay's
-- content is a fixed 1280x720 physical pixels, i.e. 1280/scale logical.
local scale = 1.25

-- HoYoPlay is a fixed-size CEF window. Tiled, it only paints the top part
-- and leaves the rest black, so float it at its own size. Under Steam
-- the game shares the launcher's class, so also check the window title.
for name, match in pairs({
  hoyoplay = { class = "^hyp\\.exe$" },
  ["hoyoplay-steam"] = { class = "^steam_app_[0-9]+$", title = "^(Dialog - )?HoYoPlay$" },
}) do
  hl.window_rule({
    name = name,
    match = match,
    float = true,
    center = true,
    ["hyprbars:no_bar"] = hl.plugin.hyprbars and true,
  })
end

-- Under native Wayland (winewayland) the main window is created 30 px taller
-- than its content (a caption that HoYoPlay never draws), leaving a black
-- strip at the bottom. Pin it to the content size. Title-matched so the
-- small announcement popups ("Dialog - HoYoPlay") keep their own size.
hl.window_rule({
  name = "hoyoplay-main-size",
  match = { class = "^(hyp\\.exe|steam_app_[0-9]+)$", title = "^HoYoPlay$" },
  size = { math.floor(1280 / scale + 0.5), math.floor(720 / scale + 0.5) },
})
