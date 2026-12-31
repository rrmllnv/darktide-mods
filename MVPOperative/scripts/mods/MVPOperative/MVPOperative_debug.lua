local mod = get_mod("MVPOperative")

local DEBUG_PREVIEW_PACKAGE = "packages/ui/views/end_view/end_view"
local DEBUG_PREVIEW_PACKAGE_REFERENCE = "MVPOperative_debug_end_view"
local DEBUG_HUD_CLASS_NAME = "HudElementMvpOperativeDebug"

mod.DEBUG_SETTING_ID = "debug_enabled"

mod.debug_preview_samples = {
	{
		has_mvp = false,
		title_ids = {
			"title_monster_slayer",
		},
	},
	{
		has_mvp = false,
		title_ids = {
			"title_executioner",
			"title_elite_hunter",
		},
	},
	{
		has_mvp = true,
		title_ids = {
			"title_specialist_hunter",
			"title_guardian",
			"title_savior",
		},
	},
	{
		has_mvp = false,
		title_ids = {
			"title_liberator",
			"title_exterminator",
			"title_executioner",
			"title_monster_slayer",
		},
	},
}

mod.debug_enabled = function()
	return mod:get(mod.DEBUG_SETTING_ID) == true
end

mod.debug_preview_available = function()
	return mod:is_enabled() and mod.debug_enabled() and mod.is_in_hub()
end

local function ensure_package_loaded(package_name, reference_name)
	if not Managers.package then
		return
	end

	if Managers.package:has_loaded(package_name) then
		return
	end

	if Managers.package:is_loading(package_name) then
		return
	end

	Managers.package:load(package_name, reference_name, nil, true)
end

mod.ensure_debug_preview_packages = function()
	ensure_package_loaded(DEBUG_PREVIEW_PACKAGE, DEBUG_PREVIEW_PACKAGE_REFERENCE)
end

mod.debug_space_pressed = function()
	local keyboard = rawget(_G, "Keyboard")
	if not keyboard or not keyboard.button_index or not keyboard.pressed then
		return false
	end

	local button_index = keyboard.button_index("space")
	if not button_index then
		return false
	end

	return keyboard.pressed(button_index)
end

mod.debug_preview_input_blocked = function()
	if not Managers.ui then
		return true
	end

	if Managers.ui.chat_using_input and Managers.ui:chat_using_input() then
		return true
	end

	if Managers.ui.using_input and Managers.ui:using_input() then
		return true
	end

	return false
end

mod.place_debug_hud_under_tactical_overlay = function(hud)
	local elements_array = hud and hud._elements_array
	if not elements_array then
		return
	end

	local debug_index
	local overlay_index

	for i = 1, #elements_array do
		local class_name = elements_array[i] and elements_array[i].__class_name

		if class_name == DEBUG_HUD_CLASS_NAME then
			debug_index = i
		elseif class_name == "HudElementTacticalOverlay" then
			overlay_index = i
		end
	end

	if debug_index and overlay_index and debug_index > overlay_index then
		local debug_element = table.remove(elements_array, debug_index)

		table.insert(elements_array, overlay_index, debug_element)
	end
end
