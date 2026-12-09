local mainMod = "SUPER"
local step = 40
local launchPrefix = "uwsm app -- " -- if you are not using UWSM, make this empty (e.g. "")
---------------------------
---- WINDOW MANAGEMENT ----
---------------------------
-- Window manipulation
hl.bind(mainMod .. " + 1", hl.dsp.focus({ monitor = "DP-3" }))
hl.bind(mainMod .. " + 2", hl.dsp.focus({ monitor = "DP-1" }))
hl.bind("SUPER + SHIFT + Q",         hl.dsp.exec_cmd("kill -9 $(hyprctl activewindow -j | jq -r .pid)"))
hl.bind(mainMod .. " + Q",           hl.dsp.window.close())
hl.bind(mainMod .. " + ALT + Space", hl.dsp.window.float({ action = "toggle" }))
hl.bind(mainMod .. " + D",           hl.dsp.window.fullscreen({ mode = 1 }))
hl.bind(mainMod .. " + F",           hl.dsp.window.fullscreen())
hl.bind(mainMod .. " + ALT + J",     hl.dsp.layout("togglesplit"))
-- Change focus
hl.bind(mainMod .. " + H",           hl.dsp.focus({ direction = "left" }))
hl.bind(mainMod .. " + L",           hl.dsp.focus({ direction = "right" }))
hl.bind(mainMod .. " + K",           hl.dsp.focus({ direction = "up" }))
hl.bind(mainMod .. " + J",           hl.dsp.focus({ direction = "down" }))
-- Change size
hl.bind(mainMod .. " + minus",       hl.dsp.window.resize({ x = -step, y = 0, relative = true }), { repeating = true })
hl.bind(mainMod .. " + equal",       hl.dsp.window.resize({ x =  step, y = 0, relative = true }), { repeating = true })
hl.bind(mainMod .. " + ALT + minus", hl.dsp.window.resize({ x = 0, y = -step, relative = true }), { repeating = true })
hl.bind(mainMod .. " + ALT + equal", hl.dsp.window.resize({ x = 0, y =  step, relative = true }), { repeating = true })
-- Move active window around workspaces & monitors
hl.bind(mainMod .. " + SHIFT + K",  hl.dsp.window.move({ direction = "u" }))
hl.bind(mainMod .. " + SHIFT + L",  hl.dsp.window.move({ direction = "r" }))
hl.bind(mainMod .. " + SHIFT + H",  hl.dsp.window.move({ direction = "l" }))
hl.bind(mainMod .. " + SHIFT + J",  hl.dsp.window.move({ direction = "d" }))
hl.bind(mainMod .. " + SHIFT + 1",  hl.dsp.window.move({ monitor = MONITOR1 }))
hl.bind(mainMod .. " + SHIFT + 2",  hl.dsp.window.move({ monitor = MONITOR2 }))
hl.bind(mainMod .. " + CONTROL + SHIFT + L",      hl.dsp.window.move({ workspace = "m+1" }))
hl.bind(mainMod .. " + CONTROL + SHIFT + H",      hl.dsp.window.move({ workspace = "m-1" }))
hl.bind(mainMod .. " + CONTROL + L",  hl.dsp.focus({ workspace = "m+1" }))
hl.bind(mainMod .. " + CONTROL + H",  hl.dsp.focus({ workspace = "m-1" }))
------------------
---- LAUNCHER ----
------------------
hl.bind(mainMod .. " + Space",      hl.dsp.exec_cmd(launchPrefix .. LAUNCHER))
hl.bind(mainMod .. " + Return",     hl.dsp.exec_cmd(launchPrefix .. TERMINAL))
hl.bind(mainMod .. " + W",          hl.dsp.exec_cmd(launchPrefix .. BROWSER))
hl.bind("CONTROL + SHIFT + Escape", hl.dsp.exec_cmd(launchPrefix .. TERMINAL .. " -e btop"))
hl.bind(mainMod .. "+ O",           hl.dsp.exec_cmd(launchPrefix .. OBSIDIAN))
hl.bind(mainMod .. " + E",          hl.dsp.exec_cmd("kitty -e yazi"))
hl.bind(mainMod .. "+ N",           hl.dsp.exec_cmd("kitty -e /home/vix/.local/bin/nvimbg"))
hl.bind(mainMod .. "+ SHIFT + N",   hl.dsp.exec_cmd("kitty -e nvim"))
hl.bind(mainMod .. " + M",          hl.dsp.exec_cmd("kitty --class deezer-tui -e deezer-tui"))
hl.bind(mainMod .. " + C",           hl.dsp.exec_cmd("/home/vix/.local/bin/agenda"))
hl.bind(mainMod .. " + T",           hl.dsp.exec_cmd("sh -c '/home/vix/.cargo/bin/pomodoro-cli start --duration 25m --notify; pkill -SIGRTMIN+11 waybar'"))
hl.bind(mainMod .. " + SHIFT + T",   hl.dsp.exec_cmd("sh -c '/home/vix/.cargo/bin/pomodoro-cli pause; pkill -SIGRTMIN+11 waybar'"))
hl.bind(mainMod .. " + CONTROL + T", hl.dsp.exec_cmd("sh -c '/home/vix/.cargo/bin/pomodoro-cli stop; pkill -SIGRTMIN+11 waybar'"))
---------------------------
---- HARDWARE CONTROLS ----
---------------------------
--- Clipboard
hl.bind(mainMod .. " + V",  hl.dsp.exec_cmd("sh -c 'cliphist list | rofi -dmenu -p \"Clipboard\" | cliphist decode | wl-copy'"))
--Audio
hl.bind("XF86AudioPlay", hl.dsp.exec_cmd("rmpc togglepause"))
hl.bind("XF86AudioNext", hl.dsp.exec_cmd("rmpc next"))
hl.bind("XF86AudioPrev", hl.dsp.exec_cmd("rmpc prev"))
hl.bind("XF86AudioRaiseVolume", hl.dsp.exec_cmd("wpctl set-volume -l 1.0 @DEFAULT_AUDIO_SINK@ 5%+"))

hl.bind("XF86AudioLowerVolume", hl.dsp.exec_cmd("wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-"))
-- SUPER+SHIFT+M: deafen no Discord (aparece para os outros) + mudo no áudio do Salinha.
-- Manda Ctrl+Shift+D (atalho padrão "Ativar/desativar ensurdecer" do Discord) direto para a janela dele,
-- mesmo sem foco.
hl.bind(mainMod .. " + SHIFT + M", function()
    hl.dispatch(hl.dsp.send_shortcut({ mods = "Ctrl+Shift", key = "D", window = "class:^(discord)$" }))
    hl.dispatch(hl.dsp.exec_cmd("~/.local/bin/mute-app -q salinha"))
end)

hl.bind("XF86AudioPlay", hl.dsp.exec_cmd("playerctl play-pause"))

hl.bind("XF86AudioNext", hl.dsp.exec_cmd("playerctl next"))
hl.bind("SUPER + g", hl.dsp.exec_cmd("kitty -e wiremix"))

-- ShutdownPc
hl.bind(mainMod .. " + ALT + P", hl.dsp.exec_cmd("shutdown now"))
hl.bind("XF86AudioPrev", hl.dsp.exec_cmd("playerctl previous"))
-- Night Light
hl.bind(mainMod .. " + ALT + 4", hl.dsp.exec_cmd("sh -c 'killall hyprsunset; hyprsunset -t 2100 &'"))
hl.bind(mainMod .. " + ALT + 3", hl.dsp.exec_cmd("sh -c 'killall hyprsunset; hyprsunset -t 2500 &'"))
hl.bind(mainMod .. " + ALT + 2", hl.dsp.exec_cmd("sh -c 'killall hyprsunset; hyprsunset -t 3100 &'"))
hl.bind(mainMod .. " + ALT + 1", hl.dsp.exec_cmd("sh -c 'killall hyprsunset; hyprsunset -t 4500 &'"))

-- Brightless MONITOR1
hl.bind(mainMod .. " + SHIFT + P ", hl.dsp.exec_cmd("ddcutil --noverify --display 1 setvcp 10 + 5"))
hl.bind(mainMod .. " + SHIFT + O ", hl.dsp.exec_cmd("ddcutil --noverify --display 1 setvcp 10 - 5"))
-- Brightless MONITOR2
hl.bind(mainMod .. " + CTRL + SHIFT + P ", hl.dsp.exec_cmd("ddcutil --noverify --display 2 setvcp 10 + 10"))
hl.bind(mainMod .. " + CTRL + SHIFT + O ", hl.dsp.exec_cmd("ddcutil --noverify --display 2 setvcp 10 - 10"))
-------------------
---- UTILITIES ----
-------------------
hl.bind(mainMod .. "+ALT + M", hl.dsp.exec_cmd("qs -p ~/.config/music-player/music ipc call music toggle"))
hl.bind(mainMod .. "+SHIFT + S",     hl.dsp.exec_cmd("hyprshot -m region -o ~/Pictures/Screenshots"))
hl.bind("SHIFT + Print", hl.dsp.exec_cmd("hyprshot -m active -m output -o ~/Pictures/Screenshots"))
-- Theming and Wallpaper
hl.bind(mainMod .. "+ALT + W", hl.dsp.exec_cmd("qs -p ~/.config/wallpaper-picker ipc call wallpaper toggle"))
