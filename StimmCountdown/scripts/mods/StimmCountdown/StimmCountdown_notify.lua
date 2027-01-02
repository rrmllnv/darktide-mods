local mod = get_mod("StimmCountdown")

local StimmCountdownNotify = {}

local STIMM_ICON_MATERIAL = "content/ui/materials/icons/pocketables/hud/syringe_broker"

local settings_cache = nil
local hud_colors = nil
local requested_packages = {}
local missing_packages = {}
local loaded_packages = {}
local stimm_icon_available = false
local pending_preview = false

local function on_package_loaded(package_name)
	loaded_packages[package_name] = true
end

function StimmCountdownNotify.init(settings)
	settings_cache = settings.cache
	hud_colors = settings.hud_colors
end

-- Requests a package once and keeps it until the mod is unloaded. Returns false if the package does not exist.
function StimmCountdownNotify.hold_package(package_name)
	if type(package_name) ~= "string" or package_name == "" then
		return false
	end

	if missing_packages[package_name] then
		return false
	end

	if requested_packages[package_name] then
		return true
	end

	if not Application.can_get_resource("package", package_name) then
		missing_packages[package_name] = true

		mod:warning("Package '%s' was not found, the icon will be hidden.", package_name)

		return false
	end

	requested_packages[package_name] = true

	if mod:package_status(package_name) == nil then
		mod:load_package(package_name, on_package_loaded)
	end

	return true
end

function StimmCountdownNotify.is_package_loaded(package_name)
	if not package_name then
		return false
	end

	if loaded_packages[package_name] then
		return true
	end

	if requested_packages[package_name] and mod:package_status(package_name) == "loaded" then
		loaded_packages[package_name] = true

		return true
	end

	return false
end

function StimmCountdownNotify.load_stimm_icon_package()
	stimm_icon_available = StimmCountdownNotify.hold_package(STIMM_ICON_MATERIAL)
end

function StimmCountdownNotify.release_packages()
	for package_name in pairs(requested_packages) do
		if mod:package_status(package_name) ~= nil then
			mod:unload_package(package_name)
		end

		requested_packages[package_name] = nil
		loaded_packages[package_name] = nil
	end

	stimm_icon_available = false
end

local function play_sound_event(event_name)
	if type(event_name) ~= "string" or event_name == "" or not Managers.ui then
		return
	end

	Managers.ui:play_2d_sound(event_name)
end

local function show_ready_notification(sound_event)
	local use_custom_colors = settings_cache.enable_notification_override
	local line_color = use_custom_colors and settings_cache.notification_line_color or hud_colors.notification_line
	local icon_color = use_custom_colors and settings_cache.notification_icon_color or hud_colors.notification_icon
	local background_color = use_custom_colors and settings_cache.notification_background_color or hud_colors.notification_background
	local text_color = use_custom_colors and settings_cache.notification_text_color or hud_colors.notification_text

	local data = {
		icon = stimm_icon_available and STIMM_ICON_MATERIAL or nil,
		icon_size = "currency",
		color = table.clone(background_color),
		line_color = table.clone(line_color),
		icon_color = table.clone(icon_color),
		line_1 = mod:localize("stimm_ready_notification"),
		line_1_color = table.clone(text_color),
		show_shine = true,
	}

	Managers.event:trigger("event_add_notification_message", "custom", data, nil, sound_event)
end

function StimmCountdownNotify.on_stimm_became_ready()
	local sound_event = settings_cache.enable_ready_sound and settings_cache.ready_sound_event or nil

	if settings_cache.show_ready_notification then
		show_ready_notification(sound_event)
	elseif sound_event then
		play_sound_event(sound_event)
	end
end

function StimmCountdownNotify.preview_ready_sound()
	pending_preview = false

	play_sound_event(settings_cache.ready_sound_event)
end

function StimmCountdownNotify.request_preview()
	pending_preview = true
end

function StimmCountdownNotify.cancel_preview()
	pending_preview = false
end

function StimmCountdownNotify.update()
	if not pending_preview then
		return
	end

	pending_preview = false

	if settings_cache.enable_ready_sound then
		play_sound_event(settings_cache.ready_sound_event)
	end
end

return StimmCountdownNotify
