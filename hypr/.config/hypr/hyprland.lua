-- CachyOS Hyprland Configuration

require("config.animations")
require("config.autostart")
require("config.colors")
require("config.decorations")
require("config.variables")
require("config.environment")
require("config.inputs")
require("config.systembinds")
require("config.misc")
require("config.monitors")
require("config.windowrules")
require("config.workspaces")

hl.dsp.exec_cmd("hyprctl setcursor Adwaita 24")
hl.config({
    general = { allow_tearing = false },
    misc    = { vrr = 2 },   -- 2 = só em tela cheia
})
