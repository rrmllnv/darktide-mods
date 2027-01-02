local mod = get_mod("HolyLight")
local dmf = get_mod("DMF")

local MODULES_PATH = "HolyLight/scripts/mods/HolyLight/"

local function load_module(module_name)
	return mod:io_dofile(MODULES_PATH .. module_name)
end

local HolyLightCategories = mod._holy_light_categories or load_module("HolyLight_categories")

mod._holy_light_categories = HolyLightCategories

local HolyLightSettings = mod._holy_light_settings or load_module("HolyLight_settings")
local HolyLightCore = load_module("HolyLight_core")

mod._holy_light_settings = HolyLightSettings

HolyLightSettings.refresh_settings()
HolyLightCore.init(HolyLightSettings, HolyLightCategories)

local MOD_NAME = mod:get_name()
local KEYBIND_HOOKS = { "check_keybinds", "mod_state_changed" }

local checking_keybinds = false

local function refresh_all_settings()
	HolyLightSettings.refresh_settings()
	HolyLightCore.request_sync()
end

local function can_toggle_glow()
	return HolyLightCore.is_gameplay_running() and not Managers.ui:using_input()
end

-- The hotkey switches the same state as the built-in mod toggle, so it keeps working while the mod is off.
-- Only changes coming from the hotkey are filtered and announced.
mod:hook(dmf, "check_keybinds", function(func)
	checking_keybinds = true

	func()

	checking_keybinds = false
end)

mod:hook(dmf, "mod_state_changed", function(func, mod_name, is_enabled)
	if not checking_keybinds or mod_name ~= MOD_NAME then
		return func(mod_name, is_enabled)
	end

	if not can_toggle_glow() then
		return
	end

	func(mod_name, is_enabled)

	local message_key = is_enabled and "glow_enabled_message" or "glow_disabled_message"

	mod:notify("%s", mod:localize(message_key))
end)

mod.on_enabled = function(initial_call)
	refresh_all_settings()
end

mod.on_disabled = function(initial_call)
	-- These hooks must stay active, otherwise the hotkey would bypass its checks while the mod is off.
	for i = 1, #KEYBIND_HOOKS do
		mod:hook_enable(dmf, KEYBIND_HOOKS[i])
	end

	if not initial_call then
		HolyLightCore.stop_all_effects()
	end
end

mod.on_unload = function(exit_game)
	if not exit_game then
		HolyLightCore.clear_mission_state()
	end
end

mod.on_game_state_changed = function(status, state_name)
	if status == "exit" and state_name == "StateGameplay" then
		HolyLightCore.clear_mission_state()
	end
end

mod.on_setting_changed = function(setting_id)
	if HolyLightSettings.refresh_setting(setting_id) then
		HolyLightCore.request_sync()
	end
end

mod.on_settings_reset = function()
	refresh_all_settings()
end

mod.update = function(dt)
	HolyLightCore.update(dt)
end
