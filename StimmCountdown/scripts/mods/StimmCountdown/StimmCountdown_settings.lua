local mod = get_mod("StimmCountdown")

local UIHudSettings = require("scripts/settings/ui/ui_hud_settings")

local StimmCountdownSettings = {}

local DEFAULT_COLOR_ALPHA = 255
local NOTIFICATION_BACKGROUND_ALPHA = 180
local OFFSET_STEP_SIZE = 5

local COLOR_SETTINGS = {
	{ setting_id = "ready_icon_color", color_name = "ui_hud_green_light", alpha = DEFAULT_COLOR_ALPHA, has_alpha = false },
	{ setting_id = "active_countdown_color", color_name = "ui_terminal_highlight", alpha = DEFAULT_COLOR_ALPHA, has_alpha = false },
	{ setting_id = "active_icon_color", color_name = "ui_terminal_highlight", alpha = DEFAULT_COLOR_ALPHA, has_alpha = false },
	{ setting_id = "cooldown_countdown_color", color_name = "ui_interaction_critical", alpha = DEFAULT_COLOR_ALPHA, has_alpha = false },
	{ setting_id = "cooldown_icon_color", color_name = "ui_interaction_critical", alpha = DEFAULT_COLOR_ALPHA, has_alpha = false },
	{ setting_id = "notification_text_color", color_name = "terminal_text_body", alpha = DEFAULT_COLOR_ALPHA, has_alpha = false },
	{ setting_id = "notification_icon_color", color_name = "terminal_text_body", alpha = DEFAULT_COLOR_ALPHA, has_alpha = false },
	{ setting_id = "notification_background_color", color_name = "terminal_grid_background", alpha = NOTIFICATION_BACKGROUND_ALPHA, has_alpha = true },
	{ setting_id = "notification_line_color", color_name = "terminal_corner_selected", alpha = DEFAULT_COLOR_ALPHA, has_alpha = false },
}

local color_settings_by_id = {}

for i = 1, #COLOR_SETTINGS do
	local color_setting = COLOR_SETTINGS[i]

	color_settings_by_id[color_setting.setting_id] = color_setting
end

local LEGACY_RESET_SETTINGS = {
	"reset_color_settings",
	"reset_font_settings",
	"reset_sound_settings",
}

-- Every wwise_event resource must be stored inside packages/boot_assets so that it is always loaded.
-- Its routing must also ignore the Wwise state "options" = "ingame_menu", which muffles gameplay sounds
-- while a menu is open and would make the preview inaudible.
local sound_options = {
	{
		text = "sound_option_stimm_component_unlocked",
		value = "wwise/events/ui/play_ui_stimm_talents_unlock",
	},
	{
		text = "sound_option_stimm_component_selected",
		value = "wwise/events/ui/play_ui_stimm_talents_keystone_select",
	},
	{
		text = "sound_option_objective_updated",
		value = "wwise/events/ui/play_hud_objective_part_done",
	},
	{
		text = "sound_option_objective_completed",
		value = "wwise/events/ui/play_hud_tg_objective_complete",
	},
	{
		text = "sound_option_new_objective",
		value = "wwise/events/ui/play_hud_tg_new_objective",
	},
	{
		text = "sound_option_penance_completed",
		value = "wwise/events/ui/play_hud_notifications_item_tier_1",
	},
	{
		text = "sound_option_currency_received",
		value = "wwise/events/ui/play_hud_notifications_credits_received",
	},
	{
		text = "sound_option_warning",
		value = "wwise/events/ui/play_hud_notifications_warning",
	},
	{
		text = "sound_option_ability_selected",
		value = "wwise/events/ui/play_ui_talents_ability_select",
	},
	{
		text = "sound_option_keystone_selected",
		value = "wwise/events/ui/play_ui_talents_keystone_select",
	},
	{
		text = "sound_option_blessing_unlocked",
		value = "wwise/events/ui/play_ui_mastery_trait_unlocked",
	},
	{
		text = "sound_option_mastery_level_up",
		value = "wwise/events/ui/play_ui_eor_mastery_xp_level_up",
	},
	{
		text = "sound_option_invitation_received",
		value = "wwise/events/ui/play_ui_social_receive",
	},
}

local font_type_options = {
	{
		text = "font_option_machine_medium",
		value = "machine_medium",
	},
	{
		text = "font_option_proxima_nova_bold",
		value = "proxima_nova_bold",
	},
	{
		text = "font_option_proxima_nova_medium",
		value = "proxima_nova_medium",
	},
	{
		text = "font_option_itc_novarese_medium",
		value = "itc_novarese_medium",
	},
	{
		text = "font_option_itc_novarese_bold",
		value = "itc_novarese_bold",
	},
}

local slot_background_mode_options = {
	{
		text = "slot_background_mode_default",
		value = "default",
	},
	{
		text = "slot_background_mode_dimmed",
		value = "dimmed",
	},
	{
		text = "slot_background_mode_full",
		value = "full",
	},
}

local color_compat_mode_options = {
	{
		text = "color_compat_mode_override",
		value = "override",
	},
	{
		text = "color_compat_mode_yield",
		value = "yield",
	},
}

local dropdown_options = {
	ready_sound_event = sound_options,
	font_type = font_type_options,
	slot_background_mode = slot_background_mode_options,
	color_compat_mode = color_compat_mode_options,
}

local dropdown_values = {}

for setting_id, options in pairs(dropdown_options) do
	local values = {}

	for i = 1, #options do
		values[options[i].value] = true
	end

	dropdown_values[setting_id] = values
end

local numeric_ranges = {
	font_size = { 20, 50 },
	timer_offset_x = { -300, 300 },
	timer_offset_y = { -300, 300 },
	pickup_stimm_offset_x = { -1800, 100 },
	pickup_stimm_offset_y = { -900, 100 },
}

local defaults = {
	show_active = true,
	show_cooldown = true,
	show_decimals = true,
	show_charges = true,
	show_next_charge_timer = true,

	show_pickup_stimms = true,
	show_heal_stimm = false,
	pickup_stimm_color_by_type = true,
	pickup_stimm_offset_x = 0,
	pickup_stimm_offset_y = 0,

	slot_background_mode = "default",
	color_compat_mode = "override",
	enable_ready_color_override = false,
	enable_active_color_override = false,
	enable_cooldown_color_override = false,

	show_ready_notification = true,
	enable_notification_color_override = false,

	font_type = "machine_medium",
	font_size = 30,

	timer_offset_x = 0,
	timer_offset_y = 0,

	enable_ready_sound = false,
	ready_sound_event = "wwise/events/ui/play_ui_stimm_talents_unlock",
}

for i = 1, #COLOR_SETTINGS do
	local color_setting = COLOR_SETTINGS[i]

	defaults[color_setting.setting_id] = Color[color_setting.color_name](color_setting.alpha, true)
end

local cache_keys = {
	enable_ready_color_override = "enable_ready_override",
	enable_active_color_override = "enable_active_override",
	enable_cooldown_color_override = "enable_cooldown_override",
	enable_notification_color_override = "enable_notification_override",
}

local reset_groups = {
	color = {
		"slot_background_mode",
		"enable_ready_color_override",
		"ready_icon_color",
		"enable_active_color_override",
		"active_countdown_color",
		"active_icon_color",
		"enable_cooldown_color_override",
		"cooldown_countdown_color",
		"cooldown_icon_color",
		"enable_notification_color_override",
		"notification_text_color",
		"notification_icon_color",
		"notification_background_color",
		"notification_line_color",
	},
	font = {
		"font_type",
		"font_size",
	},
	sound = {
		"enable_ready_sound",
		"ready_sound_event",
	},
	position = {
		"timer_offset_x",
		"timer_offset_y",
		"pickup_stimm_offset_x",
		"pickup_stimm_offset_y",
	},
}

local hud_colors = {
	active = UIHudSettings.color_tint_main_1,
	cooldown = UIHudSettings.color_tint_alert_2,
	charges = UIHudSettings.color_tint_main_2,
	notification_line = UIHudSettings.color_tint_main_2,
	notification_icon = UIHudSettings.color_tint_main_2,
	notification_text = UIHudSettings.color_tint_main_1,
	notification_background = Color.terminal_grid_background(NOTIFICATION_BACKGROUND_ALPHA, true),
}

local settings_cache = {}

local function is_finite_number(value)
	return type(value) == "number" and value == value and value ~= math.huge and value ~= -math.huge
end

local function is_color_table(value)
	if type(value) ~= "table" then
		return false
	end

	for i = 1, 4 do
		if not is_finite_number(value[i]) then
			return false
		end
	end

	return true
end

local function is_valid_stored_color(value)
	if not is_color_table(value) then
		return false
	end

	for i = 1, 4 do
		local channel = value[i]

		if channel < 0 or channel > 255 then
			return false
		end
	end

	return true
end

local function normalize_color_channel(channel)
	return math.round(math.clamp(channel, 0, 255))
end

local function resolve_color_from_setting_value(value, fallback)
	if not is_color_table(value) then
		return table.clone(fallback)
	end

	return {
		normalize_color_channel(value[1]),
		normalize_color_channel(value[2]),
		normalize_color_channel(value[3]),
		normalize_color_channel(value[4]),
	}
end

local function resolve_setting_value(setting_id, value)
	local default_value = defaults[setting_id]
	local default_type = type(default_value)

	if default_type == "table" then
		return resolve_color_from_setting_value(value, default_value)
	elseif default_type == "boolean" then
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

	local allowed_values = dropdown_values[setting_id]

	if allowed_values and value ~= nil and allowed_values[value] then
		return value
	end

	return default_value
end

local function migrate_color_settings()
	local known_color_names = nil

	for i = 1, #COLOR_SETTINGS do
		local color_setting = COLOR_SETTINGS[i]
		local setting_id = color_setting.setting_id
		local value = mod:get(setting_id)

		if value ~= nil and not is_valid_stored_color(value) then
			local migrated_value = defaults[setting_id]

			if type(value) == "string" then
				known_color_names = known_color_names or table.set(Color.list)

				if known_color_names[value] then
					migrated_value = Color[value](color_setting.alpha, true)
				end
			end

			mod:set(setting_id, migrated_value)
		end
	end
end

local function migrate_sound_setting()
	local value = mod:get("ready_sound_event")

	if value == nil then
		return
	end

	if not dropdown_values.ready_sound_event[value] then
		mod:set("ready_sound_event", defaults.ready_sound_event)
	end
end

local function remove_legacy_reset_settings()
	for i = 1, #LEGACY_RESET_SETTINGS do
		local setting_id = LEGACY_RESET_SETTINGS[i]

		if mod:get(setting_id) ~= nil then
			mod:set(setting_id, nil)
		end
	end
end

function StimmCountdownSettings.migrate_settings()
	migrate_color_settings()
	migrate_sound_setting()
	remove_legacy_reset_settings()
end

function StimmCountdownSettings.get_default(setting_id)
	local default_value = defaults[setting_id]

	if type(default_value) == "table" then
		return table.clone(default_value)
	end

	return default_value
end

function StimmCountdownSettings.get_options(setting_id)
	return table.clone(dropdown_options[setting_id])
end

function StimmCountdownSettings.get_range(setting_id)
	return table.clone(numeric_ranges[setting_id])
end

function StimmCountdownSettings.color_has_alpha(setting_id)
	local color_setting = color_settings_by_id[setting_id]

	return color_setting ~= nil and color_setting.has_alpha
end

function StimmCountdownSettings.refresh_setting(setting_id)
	if defaults[setting_id] == nil then
		return false
	end

	local cache_key = cache_keys[setting_id] or setting_id

	settings_cache[cache_key] = resolve_setting_value(setting_id, mod:get(setting_id))

	return true
end

function StimmCountdownSettings.refresh_settings()
	for setting_id in pairs(defaults) do
		StimmCountdownSettings.refresh_setting(setting_id)
	end
end

function StimmCountdownSettings.reset_group(group_name)
	local group = reset_groups[group_name]

	if not group then
		return
	end

	for i = 1, #group do
		local setting_id = group[i]

		mod:set(setting_id, defaults[setting_id])
	end

	StimmCountdownSettings.refresh_settings()
end

function StimmCountdownSettings.get_active_timer_color()
	return settings_cache.enable_active_override and settings_cache.active_countdown_color or hud_colors.active
end

function StimmCountdownSettings.get_cooldown_timer_color()
	return settings_cache.enable_cooldown_override and settings_cache.cooldown_countdown_color or hud_colors.cooldown
end

function StimmCountdownSettings.get_state_icon_color(state)
	if state == "active" then
		return settings_cache.enable_active_override and settings_cache.active_icon_color or nil
	elseif state == "cooldown" then
		return settings_cache.enable_cooldown_override and settings_cache.cooldown_icon_color or nil
	elseif state == "ready" then
		return settings_cache.enable_ready_override and settings_cache.ready_icon_color or nil
	end

	return nil
end

StimmCountdownSettings.cache = settings_cache
StimmCountdownSettings.hud_colors = hud_colors
StimmCountdownSettings.offset_step_size = OFFSET_STEP_SIZE
StimmCountdownSettings.resolve_color_from_setting_value = resolve_color_from_setting_value

return StimmCountdownSettings
