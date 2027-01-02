local state_folder = os.getenv("HOME") .. "/.local/state/bureau/"
local scripts = "~/.config/hypr/scripts/"

local colors_found, colors = pcall(dofile, state_folder .. "hyprland.lua")
if not colors_found then
	colors = { background = "rgba(fcf8ffff)", accent = "rgba(5e5791ff)", muted = "rgba(c9c5d0ff)" }
end

local internal_monitors = {
	["eDP-1"] = { mode = "preferred", scale = 1.25 },
	["Virtual-1"] = { mode = "1920x1080@60", scale = 1 },
}

local function monitor_id(monitor)
	return monitor.description ~= "" and monitor.description or monitor.name
end

local function saved_layout(monitor)
	local file = io.open(state_folder .. "monitor-layouts")
	if not file then
		return nil
	end

	local layout
	for line in file:lines() do
		local saved, id = line:match("^(%S+) (.+)$")
		if id == monitor_id(monitor) then
			layout = saved
		end
	end
	file:close()

	return layout
end

local function is_lid_closed()
	local file = io.open("/proc/acpi/button/lid/LID0/state")
	if not file then
		return false
	end

	local closed = file:read("a"):find("closed") ~= nil
	file:close()

	return closed
end

local function find_external_monitor(removed_name)
	for _, monitor in ipairs(hl.get_monitors({ all = true })) do
		local ignored = internal_monitors[monitor.name] or monitor.name == "FALLBACK" or monitor.name == removed_name

		if not ignored then
			return monitor
		end
	end
end

local function apply_monitor_layout(removed_name)
	local external = find_external_monitor(removed_name)
	local layout = external and saved_layout(external) or "right"
	local external_only = external ~= nil and (layout == "external-only" or is_lid_closed())

	for name, internal in pairs(internal_monitors) do
		hl.monitor({
			output = name,
			mode = internal.mode,
			position = "0x0",
			scale = internal.scale,
			disabled = external_only,
		})

		if external and layout == "mirror" and not external_only and hl.get_monitor(name) then
			hl.monitor({ output = external.name, mode = "preferred", position = "auto", scale = 1, mirror = name })
			return
		end
	end

	hl.monitor({
		output = "",
		mode = "preferred",
		position = layout == "left" and "auto-left" or "auto-right",
		scale = 1,
	})
end

function choose_monitor_layout(layout)
	local external = find_external_monitor()
	if not external then
		return
	end

	local file = io.open(state_folder .. "monitor-layouts", "a")
	if file then
		file:write(layout, " ", monitor_id(external), "\n")
		file:close()
	end

	apply_monitor_layout()
end

apply_monitor_layout()

hl.on("monitor.added", function(monitor)
	apply_monitor_layout()

	if not internal_monitors[monitor.name] and not saved_layout(monitor) then
		hl.exec_cmd(scripts .. "choose-monitor-layout.sh")
	end
end)

hl.on("monitor.removed", function(monitor)
	apply_monitor_layout(monitor.name)
end)

for _, lid_state in ipairs({ "on", "off" }) do
	hl.bind("switch:" .. lid_state .. ":Lid Switch", function()
		apply_monitor_layout()
	end, { locked = true })
end

hl.env("XCURSOR_THEME", "Bibata-Modern-Classic")
hl.env("XCURSOR_SIZE", "24")
hl.env("STEAM_SCREEN_SCALE", "1.25")
hl.env(
	"NEWT_COLORS",
	"root=white,black;window=white,black;border=magenta,black;shadow=black,black;"
		.. "title=magenta,black;label=white,black;textbox=white,black;entry=white,black;helpline=white,black;"
		.. "listbox=white,black;sellistbox=magenta,black;actlistbox=black,magenta;actsellistbox=black,magenta;"
		.. "button=white,black;compactbutton=white,black;actbutton=black,magenta;checkbox=white,black;actcheckbox=black,magenta"
)

hl.on("hyprland.start", function()
	hl.exec_cmd("gnome-keyring-daemon --start --components=secrets")
	hl.exec_cmd(scripts .. "set-wallpaper.sh; waybar & mako & qs -d")
	hl.exec_cmd("hyprsunset")
	hl.exec_cmd("wl-paste --watch cliphist store")
	hl.exec_cmd("fcitx5 -d --replace")
	hl.exec_cmd("udiskie")
	hl.exec_cmd("systemctl --user start hypridle hyprpolkitagent telecommande")
end)

hl.on("hyprland.shutdown", function()
	os.execute("systemctl --user stop hypridle telecommande")
end)

hl.config({
	general = {
		gaps_in = 5,
		gaps_out = 10,
		border_size = 2,
		resize_on_border = true,
		layout = "dwindle",
		col = {
			active_border = colors.accent,
			inactive_border = colors.muted,
		},
	},
	decoration = {
		rounding = 14,
		shadow = { enabled = true, range = 12, render_power = 3, color = "rgba(00000033)" },
		blur = { enabled = true, size = 6, passes = 3 },
	},
	dwindle = { preserve_split = true },
	input = {
		kb_layout = "fr",
		kb_variant = "oss",
		tablet = { output = "current" },
	},
	xwayland = { force_zero_scaling = true },
	ecosystem = { no_update_news = true, no_donation_nag = true },
	misc = {
		disable_hyprland_logo = true,
		force_default_wallpaper = 0,
		background_color = colors.background,
		key_press_enables_dpms = true,
		mouse_move_enables_dpms = true,
		allow_session_lock_restore = true,
	},
})

hl.device({ name = "telecommande", kb_layout = "us", kb_variant = "" })

hl.curve("smooth", { type = "bezier", points = { { 0.2, 1 }, { 0.3, 1 } } })
hl.animation({ leaf = "windows", enabled = true, speed = 4, bezier = "smooth", style = "popin 85%" })
hl.animation({ leaf = "fade", enabled = true, speed = 3, bezier = "smooth" })
hl.animation({ leaf = "layers", enabled = true, speed = 3, bezier = "smooth", style = "fade" })
hl.animation({ leaf = "workspaces", enabled = true, speed = 4, bezier = "smooth", style = "slide" })

hl.gesture({ fingers = 3, direction = "horizontal", action = "workspace" })

local category

local function bind(keys, description, action, options)
	options = options or {}
	options.description = category .. ": " .. description
	hl.bind(keys, action, options)
end

local function run(command)
	return hl.dsp.exec_cmd(command)
end

local function run_script(script)
	return run(scripts .. script)
end

local function ask_desktop(request)
	return run("qs ipc call desktop " .. request)
end

local function open_krita()
	local windows = hl.get_windows({ class = "krita" })

	for _, window in ipairs(windows) do
		hl.dispatch(hl.dsp.window.move({ workspace = 4, window = "address:" .. window.address }))
	end
	hl.dispatch(hl.dsp.focus({ workspace = 4 }))

	if #windows == 0 then
		hl.exec_cmd("pgrep krita || krita")
	end
end

category = "Applications"
bind("SUPER + Return", "Terminal", run("kitty"))
bind("SUPER + W", "Navigateur web", run("ladybird"))
bind("SUPER + E", "Fichiers", run("thunar"))
bind("SUPER + R", "Lanceur d'applications", run("pkill fuzzel || fuzzel"))
bind("SUPER + CTRL + ALT + K", "Krita", open_krita)

category = "Bureau"
bind("SUPER + N", "Menu d'options et notifications", ask_desktop("toggleQuickSettings"))
bind("SUPER + SHIFT + N", "Ne pas déranger", run_script("toggle-do-not-disturb.sh"))
bind("SUPER + H", "Aide-Mémoire", ask_desktop("toggleShortcuts"))
bind("SUPER + P", "Écran externe", run_script("choose-monitor-layout.sh"))
bind("SUPER + G", "Cacher ou Montrer les widgets", ask_desktop("toggleWidgets"))
bind("SUPER + SHIFT + G", "Arranger les widgets et autocollants", ask_desktop("toggleArranging"))
bind("SUPER + CTRL + T", "Fonds d'écran, autocollants et widgets", ask_desktop("toggleAppearance"))
bind("SUPER + CTRL + ALT + T", "Choisir un fond d'écran au hasard", run_script("set-wallpaper.sh random"))
bind("SUPER + B", "Lumière douce", run_script("toggle-night-light.sh"))

category = "Session"
bind("SUPER + L", "Verrouiller la session", run("loginctl lock-session"), { locked = true })
bind("SUPER + SHIFT + L", "Empêcher la veille", run_script("toggle-keep-awake.sh"))
bind("SUPER + Escape", "Menu de session", run_script("session-menu.sh"))
bind(
	"SUPER + CTRL + R",
	"Recharger la config",
	run("hyprctl reload; pkill -USR2 waybar; makoctl reload; qs kill; qs -d")
)

category = "Captures"
bind("Print", "Capturer tout l'écran", run_script("take-screenshot.sh"))
bind("SUPER + SHIFT + S", "Capturer une zone de l'écran", run_script("take-screenshot.sh region"))
bind("SUPER + CTRL + S", "Annoter une zone", run_script("take-screenshot.sh annotate"))
bind("SUPER + SHIFT + R", "Commencer/Arrêter l'enregistrement de l'écran", run_script("record-screen.sh"))
bind("SUPER + SHIFT + X", "Copier le texte ou le QR code d'une zone", run_script("copy-text-from-screen.sh"))

category = "Outils"
bind("SUPER + V", "Presse-papiers", run_script("clipboard-history.sh"))
bind("SUPER + SHIFT + C", "Pipette de couleur", run("hyprpicker -a -n"))
bind("SUPER + SHIFT + A", "Recherche inversée d'image", run_script("search-image-online.sh"))

local function zoom_by(factor)
	return function()
		local zoom = hl.get_config("cursor:zoom_factor") * factor
		hl.config({ cursor = { zoom_factor = math.max(1, math.min(zoom, 8)) } })
	end
end

for _, keys in ipairs({ "SUPER + equal", "SUPER + SHIFT + mouse_up" }) do
	bind(keys, "Zoomer", zoom_by(1.2), { repeating = true })
end
for _, keys in ipairs({ "SUPER + parenright", "SUPER + SHIFT + mouse_down" }) do
	bind(keys, "Dézoomer", zoom_by(1 / 1.2), { repeating = true })
end

-- Fenêtres

local function toggle_floating()
	hl.dispatch(hl.dsp.window.float({ action = "toggle" }))

	local window, monitor = hl.get_active_window(), hl.get_active_monitor()
	if not monitor or not window or not window.floating then
		return
	end

	hl.dispatch(hl.dsp.window.resize({
		x = math.floor(monitor.width / monitor.scale * 0.6),
		y = math.floor(monitor.height / monitor.scale * 0.7),
	}))
	hl.dispatch(hl.dsp.window.center())
end

local maximized_by_key = {}

local function toggle_maximized()
	local window = hl.get_active_window()
	if window then
		maximized_by_key[window.address] = true
		hl.dispatch(hl.dsp.window.fullscreen({ mode = "maximized" }))
	end
end

category = "Fenêtres"
bind("SUPER + Q", "Fermer la fenêtre active", hl.dsp.window.close())
bind("SUPER + SHIFT + Q", "Forcer la fermeture de la fenêtre", run("hyprctl kill"))
bind("SUPER + F", "Fenêtre en plein écran", hl.dsp.window.fullscreen({ mode = "fullscreen" }))
bind("SUPER + D", "Agrandir la fenêtre", toggle_maximized)
bind("SUPER + ALT + Space", "Fenêtre flottante ou rangée", toggle_floating)
bind("ALT + Tab", "Fenêtre suivante", hl.dsp.window.cycle_next())
bind("SUPER + mouse:272", "Déplacer fenêtre", hl.dsp.window.drag(), { mouse = true })
bind("SUPER + mouse:273", "Redimensionner fenêtre", hl.dsp.window.resize(), { mouse = true })

for _, direction in ipairs({ "left", "right", "up", "down" }) do
	bind("SUPER + " .. direction, "Changer de fenêtre", hl.dsp.focus({ direction = direction }))
	bind("SUPER + SHIFT + " .. direction, "Déplacer la fenêtre", hl.dsp.window.move({ direction = direction }))
end

local function toggle_window_hidden()
	local window = hl.get_active_window()
	if not window then
		return
	end

	if window.workspace.name ~= "special:hidden" then
		hl.dispatch(hl.dsp.window.move({ workspace = "special:hidden", follow = false }))
		return
	end

	hl.dispatch(hl.dsp.window.move({ workspace = hl.get_active_workspace().id, follow = false }))
	hl.dispatch(hl.dsp.workspace.toggle_special("hidden"))
	hl.dispatch(hl.dsp.focus({ window = "address:" .. window.address }))
end

local function toggle_desktop()
	local target = hl.get_active_workspace().is_empty and "previous" or "empty"
	hl.dispatch(hl.dsp.focus({ workspace = target }))
end

category = "Bureaux"
bind("SUPER + M", "Voir le bureau, ou revenir", toggle_desktop)
bind("SUPER + Tab", "Vue du bureau", ask_desktop("toggleOverview"))
bind("SUPER + S", "Montrer ou refermer le bureau caché", hl.dsp.workspace.toggle_special("hidden"))
bind("SUPER + ALT + S", "Cacher la fenêtre, ou la ressortir", toggle_window_hidden)

for workspace = 1, 10 do
	local key = "code:" .. (9 + workspace)

	bind("SUPER + " .. key, "Aller au bureau 1 à 10", hl.dsp.focus({ workspace = workspace }))
	bind(
		"SUPER + SHIFT + " .. key,
		"Envoyer la fenêtre sur le bureau 1 à 10",
		hl.dsp.window.move({ workspace = workspace })
	)
end

bind("SUPER + CTRL + left", "Bureaux précédent ou suivant", hl.dsp.focus({ workspace = "r-1" }))
bind("SUPER + CTRL + right", "Bureaux précédent ou suivant", hl.dsp.focus({ workspace = "r+1" }))
bind("SUPER + mouse_up", "Bureaux ouverts, précédent ou suivant", hl.dsp.focus({ workspace = "e-1" }))
bind("SUPER + mouse_down", "Bureaux ouverts, précédent ou suivant", hl.dsp.focus({ workspace = "e+1" }))

local held = { locked = true, repeating = true }
local pressed = { locked = true }

local function change_brightness(step)
	return ask_desktop('showBrightness "$(brightnessctl -m -e4 -n2 set ' .. step .. ' | cut -d, -f4)"')
end

hl.bind("XF86AudioRaiseVolume", run("wpctl set-volume -l 1 @DEFAULT_AUDIO_SINK@ 5%+"), held)
hl.bind("XF86AudioLowerVolume", run("wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-"), held)
hl.bind("XF86MonBrightnessUp", change_brightness("5%+"), held)
hl.bind("XF86MonBrightnessDown", change_brightness("5%-"), held)
hl.bind("XF86AudioMute", run("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle"), pressed)
hl.bind("XF86AudioMicMute", run("wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle"), pressed)
hl.bind("XF86AudioPlay", run("playerctl play-pause"), pressed)
hl.bind("XF86AudioNext", run("playerctl next"), pressed)
hl.bind("XF86AudioPrev", run("playerctl previous"), pressed)

-- Règles

hl.on("window.fullscreen", function(window)
	if window.fullscreen == 0 then
		maximized_by_key[window.address] = nil
	elseif window.fullscreen == 1 and not maximized_by_key[window.address] then
		hl.dispatch(hl.dsp.window.fullscreen({ mode = "fullscreen", window = "address:" .. window.address }))
	end
end)

hl.window_rule({
	name = "floating-settings",
	match = { class = "^(org\\.pulseaudio\\.pavucontrol|.*blueman.*|network-settings|xdg-desktop-portal-gtk)$" },
	float = true,
	size = "900 600",
})

hl.window_rule({
	name = "annotation",
	match = { class = "^com\\.gabm\\.satty$" },
	float = true,
	size = "monitor_w*0.8 monitor_h*0.8",
})

hl.window_rule({
	name = "ladybird-video",
	match = { class = "^org\\.ladybird\\.Ladybird$" },
	idle_inhibit = "fullscreen",
})

hl.window_rule({
	name = "ladybird-cartes",
	match = { class = "^org\\.ladybird\\.Ladybird$", modal = true },
	decorate = false,
	no_blur = true,
	no_shadow = true,
})

hl.window_rule({
	name = "jeux-steam",
	match = { class = "^steam_app_[0-9]+$" },
	fullscreen = true,
})

hl.window_rule({
	name = "fl-studio",
	match = { class = "^fl64\\.exe$", title = "^(.* - )?FL Studio( [0-9]+)?$" },
	tile = true,
	no_max_size = true,
})

hl.on("window.open", function(window)
	local is_empty = window.class == "fl64.exe" and window.title == ""

	if is_empty and window.size.x == 800 and window.size.y == 800 then
		local address = "address:" .. window.address
		hl.dispatch(hl.dsp.window.move({ workspace = "special:fl", follow = false, window = address }))
	end
end)

for _, layer in ipairs({
	"waybar",
	"launcher",
	"notifications",
	"widgets",
	"appearance",
	"level-popup",
	"quick-settings",
	"overview",
	"shortcuts",
}) do
	hl.layer_rule({
		name = "blur-" .. layer,
		match = { namespace = "^" .. layer .. "$" },
		blur = true,
		ignore_alpha = layer == "widgets" and 0.6 or 0.3,
	})
end

hl.layer_rule({
	name = "no-anim-selection",
	match = { namespace = "^selection$" },
	no_anim = true,
})
