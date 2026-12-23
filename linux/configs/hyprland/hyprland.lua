-- SliceSoft — Hyprland config (compartida / portable), formato Lua
--
-- Desde Hyprland 0.57 la config es Lua (hyprland.lua). Si existe, Hyprland
-- ignora hyprland.conf; ese archivo se mantiene solo para versiones < 0.57.
-- Referencia de la API: /usr/share/hypr/stubs/hl.meta.lua y https://wiki.hypr.land
--
-- Lo específico de TU máquina (monitores, GPU NVIDIA, teclados, tapa) NO va
-- aquí: va en ~/.config/hypr/local.lua (no versionado). El instalador lo crea
-- desde local.lua.example si no existe.

-- ─── Entorno (universal) ─────────────────────────────────────────────────────
hl.env("XDG_SESSION_TYPE", "wayland")
hl.env("GDK_SCALE", "1")

-- ─── Overrides de máquina (monitores, GPU, teclados) ─────────────────────────
-- pcall: si local.lua no existe, la config compartida sigue funcionando.
local ok, err = pcall(require, "local")
if not ok and not tostring(err):find("module 'local' not found", 1, true) then
    hl.notification.create({ text = "local.lua: " .. tostring(err), timeout = 10000 })
end

-- ─── Variables ───────────────────────────────────────────────────────────────
local mainMod     = "SUPER"
local terminal    = "kitty"
local fileManager = "dolphin"
local menu        = "rofi -show drun"
local screenshot  = "~/.config/hypr/scripts/screenshot.sh"

-- ─── General ─────────────────────────────────────────────────────────────────
hl.config({
    general = {
        gaps_in  = 2,
        gaps_out = 4,
    },
})

-- ─── Autostart ───────────────────────────────────────────────────────────────
-- Bajo uwsm ("Hyprland (uwsm-managed)" en el login): finalize exporta
-- WAYLAND_DISPLAY / HYPRLAND_INSTANCE_SIGNATURE al gestor de usuario de systemd
-- y da por alcanzado graphical-session.target, que es quien arranca waybar.service
-- (con Restart=on-failure, así la barra revive si se cae o tras una actualización).
--
-- Si la sesión NO es uwsm, finalize falla sin más: desde Hyprland 0.57 el propio
-- compositor activa hyprland-session.target (BindsTo=graphical-session.target),
-- que también arranca waybar.service. Por eso ya no hay fallback "|| waybar":
-- lanzaba una segunda barra encima de la del servicio.
hl.on("hyprland.start", function()
    hl.exec_cmd("uwsm finalize")
end)

-- ─── Apps ────────────────────────────────────────────────────────────────────
hl.bind(mainMod .. " + Q", hl.dsp.exec_cmd(terminal))
hl.bind(mainMod .. " + C", hl.dsp.window.close())
hl.bind(mainMod .. " + M", hl.dsp.exec_cmd("command -v hyprshutdown >/dev/null 2>&1 && hyprshutdown || hyprctl dispatch 'hl.dsp.exit()'"))
hl.bind(mainMod .. " + E", hl.dsp.exec_cmd(fileManager))
hl.bind(mainMod .. " + V", hl.dsp.window.float({ action = "toggle" }))
hl.bind(mainMod .. " + R", hl.dsp.exec_cmd(menu))
hl.bind(mainMod .. " + F", hl.dsp.window.fullscreen({ action = "toggle" }))

-- ─── Foco entre ventanas (vim-style + flechas) ───────────────────────────────
local directions = {
    H = "left", L = "right", K = "up", J = "down",
    left = "left", right = "right", up = "up", down = "down",
}
for key, dir in pairs(directions) do
    hl.bind(mainMod .. " + " .. key, hl.dsp.focus({ direction = dir }))
end

-- ─── Screenshots (grim + slurp + satty) ──────────────────────────────────────
-- Print y sus modificadores, que es la convención en Linux. El equivalente
-- literal de macOS (SUPER+SHIFT+3/4/5) no se usa aquí porque esas combinaciones
-- ya mueven ventanas a los workspaces 3, 4 y 5.
--
--   Print          → seleccionar región     (≈ Cmd+Shift+4 en macOS)
--   SHIFT + Print  → monitor completo       (≈ Cmd+Shift+3)
--   CTRL  + Print  → región y luego anotar  (≈ Cmd+Shift+5)
--   ALT   + Print  → la ventana enfocada
--
-- Todas guardan en <Imágenes>/Capturas *y* copian al portapapeles.
hl.bind("Print",                         hl.dsp.exec_cmd(screenshot .. " region"))
hl.bind("SHIFT + Print",                 hl.dsp.exec_cmd(screenshot .. " full"))
hl.bind("CTRL + Print",                  hl.dsp.exec_cmd(screenshot .. " edit"))
hl.bind("ALT + Print",                   hl.dsp.exec_cmd(screenshot .. " window"))
hl.bind(mainMod .. " + SHIFT + S",       hl.dsp.exec_cmd(screenshot .. " region"))

-- ─── Volumen (wireplumber) ───────────────────────────────────────────────────
hl.bind("XF86AudioRaiseVolume", hl.dsp.exec_cmd("wpctl set-volume -l 1.0 @DEFAULT_AUDIO_SINK@ 5%+"), { locked = true, repeating = true })
hl.bind("XF86AudioLowerVolume", hl.dsp.exec_cmd("wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-"),        { locked = true, repeating = true })
hl.bind("XF86AudioMute",        hl.dsp.exec_cmd("wpctl set-mute  @DEFAULT_AUDIO_SINK@ toggle"),      { locked = true })

-- ─── Multimedia (playerctl) ──────────────────────────────────────────────────
hl.bind("XF86AudioPlay",  hl.dsp.exec_cmd("playerctl play-pause"), { locked = true })
hl.bind("XF86AudioPause", hl.dsp.exec_cmd("playerctl play-pause"), { locked = true })
hl.bind("XF86AudioNext",  hl.dsp.exec_cmd("playerctl next"),       { locked = true })
hl.bind("XF86AudioPrev",  hl.dsp.exec_cmd("playerctl previous"),   { locked = true })

-- ─── Brillo (brightnessctl) ──────────────────────────────────────────────────
hl.bind("XF86MonBrightnessUp",   hl.dsp.exec_cmd("brightnessctl set 10%+"), { locked = true, repeating = true })
hl.bind("XF86MonBrightnessDown", hl.dsp.exec_cmd("brightnessctl set 10%-"), { locked = true, repeating = true })

-- ─── Workspaces ──────────────────────────────────────────────────────────────
for i = 1, 9 do
    hl.bind(mainMod .. " + " .. i,             hl.dsp.focus({ workspace = i }))
    hl.bind(mainMod .. " + SHIFT + " .. i,     hl.dsp.window.move({ workspace = i }))
end
