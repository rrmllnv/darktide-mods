local mod = get_mod("HolyLight")

local HolyLightCategories = mod._holy_light_categories or mod:io_dofile("HolyLight/scripts/mods/HolyLight/HolyLight_categories")

mod._holy_light_categories = HolyLightCategories

local HolyLightSettings = {}

local categories = HolyLightCategories.list

local numeric_ranges = {
	effect_height = { 0.1, 2.0 },
	max_effect_distance = { 10, 150 },
}

local defaults = {
	effect_height = 0.1,
	limit_effect_distance = false,
	max_effect_distance = 50,
	hide_unneeded_supplies = false,

	show_in_missions = true,
	show_in_havoc_missions = true,
	show_in_expeditions = true,
	show_in_expedition_safe_zone = false,
	show_in_mortis_trials = true,
	show_in_psykhanium = false,
}

for i = 1, #categories do
	local category = categories[i]

	defaults[category.setting_id] = category.default_value
end

local LEGACY_SETTINGS = {
	"enable_mod",
}

local settings_cache = {}

local function is_finite_number(value)
	return type(value) == "number" and value == value and value ~= math.huge and value ~= -math.huge
end

local function resolve_setting_value(setting_id, value)
	local default_value = defaults[setting_id]
	local default_type = type(default_value)

	if default_type == "boolean" then
		if type(value) == "boolean" then
			return value
		end

		return default_value
	elseif default_type == "number" then
		if not is_finite_number(value) then
			return default_value
		end

		local range = numeric_ranges[setting_id]

		if range then
			return math.clamp(value, range[1], range[2])
		end

		return value
	end

	return default_value
end

-- A category split off from another one starts with the value stored for its original category.
local function inherit_split_category_settings()
	for i = 1, #categories do
		local category = categories[i]
		local source_setting_id = category.inherit_from_setting_id

		if source_setting_id and mod:get(category.setting_id) == nil then
			local source_value = mod:get(source_setting_id)

			if type(source_value) == "boolean" then
				mod:set(category.setting_id, source_value)
			end
		end
	end
end

local function remove_legacy_settings()
	for i = 1, #LEGACY_SETTINGS do
		local setting_id = LEGACY_SETTINGS[i]

		if mod:get(setting_id) ~= nil then
			mod:set(setting_id, nil)
		end
	end
end

-- Must run before the options are registered, otherwise default values are stored first.
function HolyLightSettings.migrate_settings()
	inherit_split_category_settings()
	remove_legacy_settings()
end

function HolyLightSettings.get_default(setting_id)
	return defaults[setting_id]
end

function HolyLightSettings.get_range(setting_id)
	return table.clone(numeric_ranges[setting_id])
end

function HolyLightSettings.refresh_setting(setting_id)
	if defaults[setting_id] == nil then
		return false
	end

	settings_cache[setting_id] = resolve_setting_value(setting_id, mod:get(setting_id))

	return true
end

function HolyLightSettings.refresh_settings()
	for setting_id in pairs(defaults) do
		HolyLightSettings.refresh_setting(setting_id)
	end
end

HolyLightSettings.cache = settings_cache

return HolyLightSettings
