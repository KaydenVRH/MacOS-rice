-- Hyprland on the A15: AeroSpace's keys, kshell's themes.
--
-- The keys are the Mac's: alt-1…9 workspaces, alt-hjkl focus, alt-shift-hjkl
-- move, alt-shift-; service mode. Colours come from theme.lua, which
-- scripts/linux-theme.sh writes from the active kshell theme and then reloads
-- this file; without one it falls back to Eclipse.
--
-- Check after editing: Hyprland --verify-config

local home = os.getenv("HOME")
local dotfiles = home .. "/dotfiles"

-- dofile, not require: require would cache the old theme across reloads.
local ok, theme = pcall(dofile, home .. "/.config/hypr/theme.lua")
if not ok then
    theme = { accent = "#E9C46A", highlight = "#C8D3F5", dim = "#6A7193", blur = 12 }
end

-- "#RRGGBB" (or "#RRGGBBAA") to Hyprland's rgba(), with our own alpha.
local function rgba(hex, alpha)
    return "rgba(" .. hex:sub(2, 7) .. alpha .. ")"
end


------------------
---- MONITORS ----
------------------

hl.monitor({
    output   = "",
    mode     = "preferred",
    position = "auto",
    scale    = "auto",
})


-------------------
---- AUTOSTART ----
-------------------

-- qs is the Quickshell shell (the bar, so far); mako stands in for its
-- notifications until it has them.
hl.on("hyprland.start", function()
    hl.exec_cmd("qs")
    hl.exec_cmd("hyprpaper")
    hl.exec_cmd("mako")
    hl.exec_cmd("systemctl --user start hyprpolkitagent")
end)


-------------------------------
---- ENVIRONMENT VARIABLES ----
-------------------------------

-- Arch ships no cursor theme; without one the pointer is invisible.
hl.env("XCURSOR_THEME", "Adwaita")
hl.env("XCURSOR_SIZE", "24")
hl.env("HYPRCURSOR_SIZE", "24")
-- yt-tui lives in ~/.cargo/bin; the Mac's configs call scripts in ~/.local/bin.
hl.env("PATH", os.getenv("PATH") .. ":" .. home .. "/.cargo/bin:" .. home .. "/.local/bin")


-----------------------
---- LOOK AND FEEL ----
-----------------------

-- AeroSpace's gaps: 10 between windows (5 a side) and round the edge. The bar
-- reserves its own space, so the top needs no more.
hl.config({
    general = {
        gaps_in  = 5,
        gaps_out = 10,

        border_size = 2,
        col = {
            -- The accent running into the highlight, like the Mac's borders.
            active_border   = { colors = { rgba(theme.accent, "ee"), rgba(theme.highlight, "ee") }, angle = 45 },
            inactive_border = rgba(theme.dim, "55"),
        },

        resize_on_border = false,
        allow_tearing    = false,
        layout           = "dwindle",
    },

    decoration = {
        rounding       = 10,
        rounding_power = 2,

        active_opacity   = 1.0,
        inactive_opacity = 1.0,

        shadow = {
            enabled      = true,
            range        = 4,
            render_power = 3,
            color        = 0xee1a1a1a,
        },

        -- kitty's own see-through background, frosted here: kshell themes give
        -- the Mac's blur radius, which maps to about a quarter of that in size.
        blur = {
            enabled  = (theme.blur or 0) > 0,
            size     = math.max(2, math.min(16, math.floor((theme.blur or 0) / 4))),
            passes   = 2,
            vibrancy = 0.1696,
        },
    },

    animations = {
        enabled = true,
    },
})

hl.curve("easeOutQuint", { type = "bezier", points = { {0.23, 1},  {0.32, 1} } })
hl.curve("linear",       { type = "bezier", points = { {0, 0},     {1, 1}    } })
hl.curve("almostLinear", { type = "bezier", points = { {0.5, 0.5}, {0.75, 1} } })
hl.curve("quick",        { type = "bezier", points = { {0.15, 0},  {0.1, 1}  } })
hl.curve("easy",         { type = "spring", mass = 1, stiffness = 238.1191, damping = 24.21279333 })

hl.animation({ leaf = "global",        enabled = true, speed = 10,   bezier = "default" })
hl.animation({ leaf = "border",        enabled = true, speed = 5.39, bezier = "easeOutQuint" })
hl.animation({ leaf = "windows",       enabled = true, speed = 4.79, spring = "easy" })
hl.animation({ leaf = "windowsIn",     enabled = true, speed = 4.1,  spring = "easy",         style = "popin 87%" })
hl.animation({ leaf = "windowsOut",    enabled = true, speed = 1.49, bezier = "linear",       style = "popin 87%" })
hl.animation({ leaf = "fadeIn",        enabled = true, speed = 1.73, bezier = "almostLinear" })
hl.animation({ leaf = "fadeOut",       enabled = true, speed = 1.46, bezier = "almostLinear" })
hl.animation({ leaf = "fade",          enabled = true, speed = 3.03, bezier = "quick" })
hl.animation({ leaf = "layers",        enabled = true, speed = 3.81, bezier = "easeOutQuint" })
hl.animation({ leaf = "layersIn",      enabled = true, speed = 4,    bezier = "easeOutQuint", style = "fade" })
hl.animation({ leaf = "layersOut",     enabled = true, speed = 1.5,  bezier = "linear",       style = "fade" })
hl.animation({ leaf = "fadeLayersIn",  enabled = true, speed = 1.79, bezier = "almostLinear" })
hl.animation({ leaf = "fadeLayersOut", enabled = true, speed = 1.39, bezier = "almostLinear" })
-- Workspaces slide, as kshell's do.
hl.animation({ leaf = "workspaces",    enabled = true, speed = 3.5,  bezier = "easeOutQuint", style = "slide" })
hl.animation({ leaf = "zoomFactor",    enabled = true, speed = 7,    bezier = "quick" })

hl.config({
    dwindle = {
        preserve_split = true,
    },
    misc = {
        force_default_wallpaper = 0,
        disable_hyprland_logo   = true,
    },
    layers = {
        allow_new_top_layers_over_existing_fullscreen = true,
    },
})


---------------
---- INPUT ----
---------------

hl.config({
    input = {
        kb_layout    = "us",
        follow_mouse = 1,
        sensitivity  = 0,
        touchpad = {
            natural_scroll = true,
        },
    },
})

hl.gesture({
    fingers   = 3,
    direction = "horizontal",
    action    = "workspace",
})


---------------------
---- KEYBINDINGS ----
---------------------

local mod = "ALT"
local terminal = "kitty"

-- What kshell's menus do on the Mac, until Quickshell has them.
hl.bind(mod .. " + R",      hl.dsp.exec_cmd("fuzzel"))
hl.bind(mod .. " + T",      hl.dsp.exec_cmd("kitty --class theme-picker " .. dotfiles .. "/scripts/linux-theme.sh"))
hl.bind(mod .. " + N",      hl.dsp.exec_cmd("makoctl restore"))
hl.bind(mod .. " + SHIFT + M",         hl.dsp.exec_cmd("playerctl play-pause"))
hl.bind(mod .. " + CTRL + M",          hl.dsp.exec_cmd("playerctl next"))
hl.bind(mod .. " + CTRL + SHIFT + M",  hl.dsp.exec_cmd("playerctl previous"))

-- The Mac has Cmd for these; here they need keys of their own.
hl.bind(mod .. " + Return",    hl.dsp.exec_cmd(terminal))
hl.bind(mod .. " + SHIFT + Q", hl.dsp.window.close())
hl.bind(mod .. " + SHIFT + F", hl.dsp.window.fullscreen())
hl.bind(mod .. " + SHIFT + X", hl.dsp.exit())
hl.bind("Print", hl.dsp.exec_cmd([[grim -g "$(slurp)" - | wl-copy]]))

-- Layout
hl.bind(mod .. " + slash",         hl.dsp.layout("togglesplit"))
hl.bind(mod .. " + SHIFT + space", hl.dsp.window.float({ action = "toggle" }))
hl.bind(mod .. " + minus", hl.dsp.window.resize({ x = -50, y = -50, relative = true }), { repeating = true })
hl.bind(mod .. " + equal", hl.dsp.window.resize({ x = 50, y = 50, relative = true }),   { repeating = true })

-- Focus and move: vim keys and arrows
local directions = { h = "left", j = "down", k = "up", l = "right",
                     left = "left", down = "down", up = "up", right = "right" }
for key, direction in pairs(directions) do
    hl.bind(mod .. " + " .. key,             hl.dsp.focus({ direction = direction }))
    hl.bind(mod .. " + SHIFT + " .. key,     hl.dsp.window.move({ direction = direction }))
end

-- Workspaces 1–9, always there, as AeroSpace's persistent-workspaces.
-- Moving a window leaves focus where it is, like AeroSpace's move.
for i = 1, 9 do
    hl.workspace_rule({ workspace = tostring(i), persistent = true })
    hl.bind(mod .. " + " .. i,         hl.dsp.focus({ workspace = i }))
    hl.bind(mod .. " + SHIFT + " .. i, hl.dsp.window.move({ workspace = i, follow = false }))
end
hl.bind(mod .. " + Tab",         hl.dsp.focus({ workspace = "previous" }))
hl.bind(mod .. " + SHIFT + Tab", hl.dsp.workspace.move({ monitor = "+1" }))

hl.bind(mod .. " + mouse:272", hl.dsp.window.drag(),   { mouse = true })
hl.bind(mod .. " + mouse:273", hl.dsp.window.resize(), { mouse = true })

-- Service mode (alt-shift-;): one key, then back to normal.
hl.bind(mod .. " + SHIFT + semicolon", hl.dsp.submap("service"))
hl.define_submap("service", "reset", function()
    hl.bind("escape", hl.dsp.reload_config())
    hl.bind("f",      hl.dsp.window.float({ action = "toggle" }))
end)

-- Laptop keys
hl.bind("XF86AudioRaiseVolume",  hl.dsp.exec_cmd("wpctl set-volume -l 1 @DEFAULT_AUDIO_SINK@ 5%+"), { locked = true, repeating = true })
hl.bind("XF86AudioLowerVolume",  hl.dsp.exec_cmd("wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-"),      { locked = true, repeating = true })
hl.bind("XF86AudioMute",         hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle"),     { locked = true })
hl.bind("XF86AudioMicMute",      hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle"),   { locked = true })
hl.bind("XF86MonBrightnessUp",   hl.dsp.exec_cmd("brightnessctl -e4 -n2 set 5%+"),                  { locked = true, repeating = true })
hl.bind("XF86MonBrightnessDown", hl.dsp.exec_cmd("brightnessctl -e4 -n2 set 5%-"),                  { locked = true, repeating = true })
hl.bind("XF86AudioNext",  hl.dsp.exec_cmd("playerctl next"),       { locked = true })
hl.bind("XF86AudioPause", hl.dsp.exec_cmd("playerctl play-pause"), { locked = true })
hl.bind("XF86AudioPlay",  hl.dsp.exec_cmd("playerctl play-pause"), { locked = true })
hl.bind("XF86AudioPrev",  hl.dsp.exec_cmd("playerctl previous"),   { locked = true })


--------------------------------
---- WINDOWS AND WORKSPACES ----
--------------------------------

hl.window_rule({
    name  = "suppress-maximize-events",
    match = { class = ".*" },
    suppress_event = "maximize",
})

hl.window_rule({
    -- Fix some dragging issues with XWayland
    name  = "fix-xwayland-drags",
    match = {
        class      = "^$",
        title      = "^$",
        xwayland   = true,
        float      = true,
        fullscreen = false,
        pin        = false,
    },
    no_focus = true,
})

-- The bar (quickshell/Bar.qml) frosted like kshell's; its see-through
-- background lets the blur show.
hl.layer_rule({
    name         = "bar-blur",
    match        = { namespace = "^kshell-bar$" },
    blur         = true,
    ignore_alpha = 0.1,
})

-- alt-t's picker: a small floating kitty in the middle.
hl.window_rule({
    name   = "theme-picker",
    match  = { class = "^theme-picker$" },
    float  = true,
    size   = "700 460",
    center = true,
})
