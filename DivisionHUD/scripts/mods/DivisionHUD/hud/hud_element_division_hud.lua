local mod = get_mod("DivisionHUD")

require("scripts/ui/hud/elements/hud_element_base")
local UIWidget = require("scripts/managers/ui/ui_widget")
local UIHudSettings = require("scripts/settings/ui/ui_hud_settings")
local Ammo = require("scripts/utilities/ammo")
local PlayerCharacterConstants = require("scripts/settings/player_character/player_character_constants")
local Text = require("scripts/utilities/ui/text")

require("scripts/foundation/utilities/color")

local DIVISION_STIMM_TIMER_ACTIVE_COLOR = UIHudSettings.color_tint_main_2
local DIVISION_STIMM_TIMER_COOLDOWN_COLOR = UIHudSettings.color_tint_alert_2
local DIVISION_SLOT_COUNTER_TEXT_COLOR_DEFAULT = UIHudSettings.color_tint_main_1

local DIVISION_STIMM_SLOT_TYPE_COLORS = {
	syringe_corruption_pocketable = { 255, 38, 205, 26 },
	syringe_ability_boost_pocketable = { 255, 230, 192, 13 },
	syringe_power_boost_pocketable = { 255, 205, 51, 26 },
	syringe_speed_boost_pocketable = { 255, 0, 127, 218 },
	syringe_broker_pocketable = { 255, 208, 69, 255 },
}

local Definitions = mod:io_dofile("DivisionHUD/scripts/mods/DivisionHUD/hud/definitions/main_hud_definitions")
local SlotData = mod:io_dofile("DivisionHUD/scripts/mods/DivisionHUD/hud/data/slot_data")
local DangerZoneWidget = mod:io_dofile("DivisionHUD/scripts/mods/DivisionHUD/hud/widgets/danger_zone")
local EnemyTargetWidget = mod:io_dofile("DivisionHUD/scripts/mods/DivisionHUD/hud/widgets/enemy_target")
local ExpeditionSalvageWidget = mod:io_dofile("DivisionHUD/scripts/mods/DivisionHUD/hud/widgets/expedition_salvage")
local StaminaDodgeWidget = mod:io_dofile("DivisionHUD/scripts/mods/DivisionHUD/hud/widgets/stamina_dodge")
local ToughnessHealthWidget = mod:io_dofile("DivisionHUD/scripts/mods/DivisionHUD/hud/widgets/toughness_health")
local CombatAbilityBar = mod:io_dofile("DivisionHUD/scripts/mods/DivisionHUD/hud/widgets/combat_ability_bar")
local AbilityIconWidget = mod:io_dofile("DivisionHUD/scripts/mods/DivisionHUD/hud/widgets/ability_icon")
local DivisionBuffs = mod:io_dofile("DivisionHUD/scripts/mods/DivisionHUD/hud/widgets/division_buffs")
local ProximitySlotsWidget = mod:io_dofile("DivisionHUD/scripts/mods/DivisionHUD/hud/widgets/proximity_slots")
local DivisionHUDSettingsDefaults = mod:io_dofile("DivisionHUD/scripts/mods/DivisionHUD/settings/defaults")
local MainStripBackgroundPresets = mod:io_dofile("DivisionHUD/scripts/mods/DivisionHUD/config/strip_bg")

if type(DivisionHUDSettingsDefaults) ~= "table" then
	DivisionHUDSettingsDefaults = {}
end

if type(MainStripBackgroundPresets) ~= "table" or type(MainStripBackgroundPresets.apply_strip_background_to_widget) ~= "function" then
	MainStripBackgroundPresets = {
		normalize_mode_main = function()
			return 0
		end,
		normalize_mode_proximity = function()
			return 1
		end,
		apply_strip_background_to_widget = function() end,
		resolve_preset = function()
			return { id = "noop" }
		end,
	}
end

local DynamicHudContext = mod:io_dofile("DivisionHUD/scripts/mods/DivisionHUD/context/dynamic_hud")
local GameFlowContext = mod:io_dofile("DivisionHUD/scripts/mods/DivisionHUD/context/game_flow")
local AutoSwitchHud = mod:io_dofile("DivisionHUD/scripts/mods/DivisionHUD/context/auto_switch_hud")
local DangerZoneRuntime = mod.danger_zone_runtime or mod:io_dofile("DivisionHUD/scripts/mods/DivisionHUD/runtime/danger_zone_runtime")
local EnemyTargetRuntime = mod.enemy_target_runtime or mod:io_dofile("DivisionHUD/scripts/mods/DivisionHUD/runtime/enemy_target_runtime")
local ProximityScan = mod:io_dofile("DivisionHUD/scripts/mods/DivisionHUD/runtime/proximity_runtime")
local TacticalAdvisorRuntime = mod.tactical_advisor_runtime or mod:io_dofile("DivisionHUD/scripts/mods/DivisionHUD/runtime/tactical_advisor_runtime")
local ThreatAdvisorRuntime = mod.threat_advisor_runtime or mod:io_dofile("DivisionHUD/scripts/mods/DivisionHUD/runtime/threat_advisor_runtime")
local HudUtils = mod.hud_utils or {}

local HudElementDivisionHUD = class("HudElementDivisionHUD", "HudElementBase")

local ROOT_LAYOUT_OFFSET_X = Definitions.ROOT_LAYOUT_OFFSET_X
local ROOT_LAYOUT_OFFSET_Y = Definitions.ROOT_LAYOUT_OFFSET_Y
local ROOT_LAYOUT_OFFSET_Z = Definitions.ROOT_LAYOUT_OFFSET_Z

local RIGHT_SLOT_COUNT = Definitions.RIGHT_SLOT_COUNT
local right_slot_widget_names = Definitions.right_slot_widget_names
local ALERTS_MAX_SLOTS = Definitions.ALERTS_MAX_SLOTS or 5
local alert_slot_widget_names = Definitions.alert_slot_widget_names or {}
local ALERT_BAR_WIDTH = Definitions.BAR_WIDTH or 1
local ALERT_PALETTE_DEFAULT = Definitions.ALERT_PALETTE_DEFAULT
local ALERT_PALETTE_BOSS = Definitions.ALERT_PALETTE_BOSS
local ALERT_PALETTE_MISSION_OBJECTIVE = Definitions.ALERT_PALETTE_MISSION_OBJECTIVE
local ALERT_PALETTE_TEAM = Definitions.ALERT_PALETTE_TEAM
local ALERT_PALETTE_TACTICAL_ADVISOR = Definitions.ALERT_PALETTE_TACTICAL_ADVISOR
local ALERT_PALETTE_THREAT_ADVISOR = Definitions.ALERT_PALETTE_THREAT_ADVISOR
local ALERTS_STRIP_HEIGHT = Definitions.ALERTS_STRIP_HEIGHT
local ALERTS_SLOT_GAP = Definitions.ALERTS_SLOT_GAP
local ALERTS_TOUGHNESS_GAP = Definitions.ALERTS_TOUGHNESS_GAP
local ALERTS_BODY_HEIGHT_MIN = Definitions.ALERTS_BODY_HEIGHT_MIN
local ALERTS_BODY_HEIGHT_MAX = Definitions.ALERTS_BODY_HEIGHT_MAX
local ALERTS_MESSAGE_TEXT_VERTICAL_INSET = Definitions.ALERTS_MESSAGE_TEXT_VERTICAL_INSET
local ALERTS_MESSAGE_TEXT_OFFSET_Y = Definitions.ALERTS_MESSAGE_TEXT_OFFSET_Y or 0
local ALERTS_MESSAGE_TEXT_WRAP_WIDTH = Definitions.ALERTS_MESSAGE_TEXT_WRAP_WIDTH
local DEFAULT_HUD_LAYOUT_SCALE = Definitions.HUD_LAYOUT_SCALE or 1

local COMBAT_ABILITY_TYPE = "combat_ability"
local GRENADE_ABILITY_TYPE = "grenade_ability"

local DANGER_ZONE_SCAN_INTERVAL = 0.1
local DANGER_ZONE_WARNING_MARGIN = 15
local ENEMY_TARGET_SCAN_INTERVAL = 0.1
local TACTICAL_ADVISOR_SCAN_INTERVAL = 0.1
local THREAT_ADVISOR_SCAN_INTERVAL = 0.25
local PROX_SCAN_INTERVAL = 0.5
local RIGHT_SLOT_ICON_FALLBACK = Definitions.RIGHT_SLOT_ICON_FALLBACK
local DIVISION_BUFF_ROWS_BASE_Y = Definitions.DIVISION_BUFF_ROWS_BASE_Y or 0
local DIVISION_BUFF_ROWS_HIDDEN_STAMINA_Y = Definitions.DIVISION_BUFF_ROWS_HIDDEN_STAMINA_Y or DIVISION_BUFF_ROWS_BASE_Y
local TACTICAL_ADVISOR_ALERT_RGB = { 200, 25, 25 }
local TACTICAL_ADVISOR_BLOCK_KEYS = {
	"low_ammo",
	"low_health",
	"low_grenade",
	"low_wounds",
	"high_corruption",
}
local function get_hud_layout_scale()
	local s = mod._settings

	if type(s) == "table" and type(s.hud_layout_scale) == "number" and s.hud_layout_scale == s.hud_layout_scale then
		return s.hud_layout_scale
	end

	return DEFAULT_HUD_LAYOUT_SCALE
end

local function get_hud_layout_runtime_ratio(instance)
	local desired = get_hud_layout_scale()
	local applied = instance and instance._division_runtime_hud_layout_scale or DEFAULT_HUD_LAYOUT_SCALE

	if type(applied) ~= "number" or applied == 0 then
		applied = DEFAULT_HUD_LAYOUT_SCALE
	end

	return (applied ~= 0) and (desired / applied) or 1
end

local SLOT_TEXT_FULL_OFFSET_X = Definitions.SLOT_TEXT_FULL_OFFSET_X
local SLOT_TEXT_MAIN_OFFSET_X = Definitions.SLOT_TEXT_MAIN_OFFSET_X
local FRACTION_COLOR_GT_MAIN = Definitions.AMMO_TEXT_COLOR_FRACTION_GT_MAIN or 0.75
local FRACTION_COLOR_GT_LOW_BAND = Definitions.AMMO_TEXT_COLOR_FRACTION_GT_LOW_BAND or 0.5
local FRACTION_COLOR_GT_MEDIUM_BAND = Definitions.AMMO_TEXT_COLOR_FRACTION_GT_MEDIUM_BAND or 0.25
local AMMO_BIG_DISPLAY_VALUE_MAX = Definitions.AMMO_BIG_DISPLAY_VALUE_MAX or 9999

local RESOURCE_ZERO_DIM_ALPHA_MUL = 0.45

local function resource_stack_effective_opacity(hud_row_opacity, is_at_zero)
	if type(hud_row_opacity) ~= "number" or hud_row_opacity ~= hud_row_opacity then
		return 0
	end

	if is_at_zero then
		return hud_row_opacity * RESOURCE_ZERO_DIM_ALPHA_MUL
	end

	return hud_row_opacity
end

local function format_ammo_big_display_count(raw)
	if type(raw) ~= "number" or raw ~= raw then
		return "0"
	end

	local v = math.floor(raw + 0.5)

	if v < 0 then
		v = 0
	elseif v > AMMO_BIG_DISPLAY_VALUE_MAX then
		v = AMMO_BIG_DISPLAY_VALUE_MAX
	end

	return string.format("%d", v)
end

local function read_mod_numeric_setting(key)
	local settings = mod._settings
	local v = settings and settings[key]

	if type(v) == "number" and v == v then
		return v
	end

	local fallback = DivisionHUDSettingsDefaults[key]

	if type(fallback) == "number" and fallback == fallback then
		return fallback
	end

	return 0
end

local function read_mod_bool_setting(key, fallback)
	local settings = mod._settings
	local v = settings and settings[key]

	if v == false or v == 0 then
		return false
	end

	if v == true or v == 1 then
		return true
	end

	local default_value = DivisionHUDSettingsDefaults[key]

	if default_value == false or default_value == 0 then
		return false
	end

	if default_value == true or default_value == 1 then
		return true
	end

	return fallback
end

local function wrapped_angle_delta(prev_rad, curr_rad)
	return (curr_rad - prev_rad + math.pi) % (math.pi * 2) - math.pi
end

local function format_stimm_timer_seconds_as_whole_seconds(seconds)
	local whole = math.ceil(seconds)

	if whole < 0 then
		return string.format("%.0f", whole)
	end

	return string.format("%02d", whole)
end

local function format_stimm_timer_text_as_whole_seconds(text)
	if type(text) ~= "string" or text == "" then
		return text
	end

	local n = tonumber(text)

	if n == nil or n ~= n then
		return text
	end

	return format_stimm_timer_seconds_as_whole_seconds(n)
end

local function format_stimm_timer_display_as_whole_seconds(display)
	local remaining_time = display.remaining_time

	if type(remaining_time) == "number" and remaining_time == remaining_time and remaining_time ~= math.huge and remaining_time ~= -math.huge then
		return format_stimm_timer_seconds_as_whole_seconds(remaining_time)
	end

	return format_stimm_timer_text_as_whole_seconds(display.text)
end

local function split_lead_zero(raw_display)
	if type(raw_display) == "string" and string.match(raw_display, "^0[0-9]$") then
		return "0", string.sub(raw_display, 2, 2)
	end

	return nil, raw_display
end

local function is_valid_argb_255(c)
	return HudUtils.is_valid_argb_255 and HudUtils.is_valid_argb_255(c) or false
end

local function resolve_ammo_total_fraction(slot_component)
	if not slot_component then
		return 0
	end

	local max_reserve = Ammo.max_ammo_in_reserve(slot_component) or 0
	local current_reserve = Ammo.current_ammo_in_reserve(slot_component) or 0
	local total_current_ammo = current_reserve
	local total_max_ammo = max_reserve

	for i = 1, NetworkConstants.clips_in_use.max_size do
		local max_clip = Ammo.max_ammo_in_clips(slot_component, i) or 0
		local current_clip = Ammo.current_ammo_in_clips(slot_component, i) or 0

		total_current_ammo = total_current_ammo + current_clip
		total_max_ammo = total_max_ammo + max_clip
	end

	local weapon_ammo_fraction = 0

	if total_max_ammo > 0 then
		weapon_ammo_fraction = total_current_ammo / total_max_ammo
	end

	return weapon_ammo_fraction
end

local function ammo_text_fraction_coloring_enabled()
	local s = mod._settings

	if type(s) ~= "table" then
		return true
	end

	local v = s.ammo_text_color_by_fraction

	if v == false or v == 0 then
		return false
	end

	return true
end

local function grenade_slot_fraction_coloring_enabled()
	local s = mod._settings

	if type(s) ~= "table" then
		return true
	end

	local v = s.grenade_color_by_fraction

	if v == false or v == 0 then
		return false
	end

	return true
end

local function resolve_ammo_palette_color_from_fraction(fraction)
	if fraction > FRACTION_COLOR_GT_MAIN then
		return UIHudSettings.color_tint_main_1
	elseif fraction > FRACTION_COLOR_GT_LOW_BAND then
		return UIHudSettings.color_tint_ammo_low
	elseif fraction > FRACTION_COLOR_GT_MEDIUM_BAND then
		return UIHudSettings.color_tint_ammo_medium
	else
		return UIHudSettings.color_tint_ammo_high
	end
end

local function apply_tinted_icon_color_from_palette(c, palette_argb, hud_row_opacity, is_at_zero)
	if not c or not is_valid_argb_255(palette_argb) then
		return
	end

	local eff = resource_stack_effective_opacity(hud_row_opacity, is_at_zero)

	c[1] = math.floor((palette_argb[1] or 255) * eff)
	c[2] = palette_argb[2] or 255
	c[3] = palette_argb[3] or 255
	c[4] = palette_argb[4] or 255
end

local function tactical_advisor_alert_alpha(opacity)
	local gameplay_time = HudUtils.safe_gameplay_time and HudUtils.safe_gameplay_time() or 0
	local wave = (math.sin(gameplay_time * math.pi * 2) + 1) * 0.5
	local alpha = 80 + 120 * wave
	local settings = mod._settings
	local intensity_percent = type(settings) == "table" and settings.tactical_advisor_blink_intensity or 100

	if type(intensity_percent) ~= "number" or intensity_percent ~= intensity_percent then
		intensity_percent = 100
	end

	alpha = math.clamp(alpha * math.clamp(intensity_percent, 25, 200) / 100, 0, 255)

	return math.floor(math.clamp(alpha * opacity, 0, 255) + 0.5)
end

local function apply_tactical_advisor_slot_background(widget, visible, opacity)
	if not widget or not widget.content then
		return
	end

	widget.content.tactical_advisor_alert_visible = visible == true

	local style = widget.style and widget.style.tactical_advisor_alert_background
	local color = style and style.color

	if color then
		color[1] = visible and tactical_advisor_alert_alpha(opacity) or 0
		color[2] = TACTICAL_ADVISOR_ALERT_RGB[1]
		color[3] = TACTICAL_ADVISOR_ALERT_RGB[2]
		color[4] = TACTICAL_ADVISOR_ALERT_RGB[3]
	end

	widget.dirty = true
end

local function tactical_advisor_slot_highlight_active(data, widget_name)
	if not data or type(widget_name) ~= "string" then
		return false
	end

	for i = 1, #TACTICAL_ADVISOR_BLOCK_KEYS do
		local advisor_block = data[TACTICAL_ADVISOR_BLOCK_KEYS[i]]

		if
			advisor_block
			and advisor_block.active == true
			and advisor_block.highlight_slots
			and advisor_block.highlight_slots[widget_name] == true
		then
			return true
		end
	end

	return false
end

local TACTICAL_ADVISOR_ALERT_CONFIG = {
	{
		block_key = "low_ammo",
		setting_id = "tactical_advisor_low_ammo_alert_enabled",
		find_message_key = "tactical_advisor_alert_low_ammo_find",
		use_message_keys = {
			ammo_crate = "tactical_advisor_alert_low_ammo_use_ammo_crate",
		},
	},
	{
		block_key = "low_health",
		setting_id = "tactical_advisor_low_health_alert_enabled",
		find_message_key = "tactical_advisor_alert_low_health_find",
		use_message_keys = {
			health_stimm = "tactical_advisor_alert_low_health_use_health_stimm",
			medical_crate = "tactical_advisor_alert_low_health_use_medical_crate",
		},
		nearby_message_priority = { "medical_station", "medical_deployed", "medical", "stimm_corruption" },
		nearby_message_keys = {
			medical_station = "tactical_advisor_alert_low_health_near_health_station",
			medical_deployed = "tactical_advisor_alert_low_health_near_medical_crate",
			medical = "tactical_advisor_alert_low_health_near_medical_pickup",
			stimm_corruption = "tactical_advisor_alert_low_health_near_health_stimm",
		},
	},
	{
		block_key = "low_wounds",
		setting_id = "tactical_advisor_low_wounds_alert_enabled",
		find_message_key = "tactical_advisor_alert_low_wounds_find",
		use_message_keys = {
			health_stimm = "tactical_advisor_alert_low_wounds_use_health_stimm",
			medical_crate = "tactical_advisor_alert_low_wounds_use_medical_crate",
		},
		nearby_message_priority = { "medical_station", "medical_deployed", "medical", "stimm_corruption" },
		nearby_message_keys = {
			medical_station = "tactical_advisor_alert_low_wounds_near_health_station",
			medical_deployed = "tactical_advisor_alert_low_wounds_near_medical_crate",
			medical = "tactical_advisor_alert_low_wounds_near_medical_pickup",
			stimm_corruption = "tactical_advisor_alert_low_wounds_near_health_stimm",
		},
	},
	{
		block_key = "high_corruption",
		setting_id = "tactical_advisor_high_corruption_alert_enabled",
		find_message_key = "tactical_advisor_alert_high_corruption_find",
		use_message_keys = {
			health_stimm = "tactical_advisor_alert_high_corruption_use_health_stimm",
			medical_crate = "tactical_advisor_alert_high_corruption_use_medical_crate",
		},
		nearby_message_priority = { "medical_station", "medical_deployed", "medical", "stimm_corruption" },
		nearby_message_keys = {
			medical_station = "tactical_advisor_alert_high_corruption_near_health_station",
			medical_deployed = "tactical_advisor_alert_high_corruption_near_medical_crate",
			medical = "tactical_advisor_alert_high_corruption_near_medical_pickup",
			stimm_corruption = "tactical_advisor_alert_high_corruption_near_health_stimm",
		},
	},
	{
		block_key = "low_grenade",
		setting_id = "tactical_advisor_low_grenade_alert_enabled",
		find_message_key = "tactical_advisor_alert_low_grenade_find",
	},
}

local THREAT_ADVISOR_ALERT_MESSAGE_KEYS = {
	monster = {
		teammate_target = "alerts_message_threat_target_teammate",
	},
}

local function tactical_advisor_alert_message_key(config, block, proximity_data)
	if type(config) ~= "table" or type(block) ~= "table" then
		return nil
	end

	local recommended_item_type = block.recommended_item_type
	local use_message_keys = config.use_message_keys

	if type(recommended_item_type) == "string" and type(use_message_keys) == "table" then
		local message_key = use_message_keys[recommended_item_type]

		if message_key then
			return message_key
		end
	end

	local nearby_message_priority = config.nearby_message_priority
	local nearby_message_keys = config.nearby_message_keys

	if type(proximity_data) == "table" and type(nearby_message_priority) == "table" and type(nearby_message_keys) == "table" then
		for i = 1, #nearby_message_priority do
			local proximity_category = nearby_message_priority[i]

			if proximity_data[proximity_category] ~= nil and nearby_message_keys[proximity_category] then
				return nearby_message_keys[proximity_category]
			end
		end
	end

	return config.find_message_key
end

local function tactical_advisor_alert_gameplay_time()
	if HudUtils and type(HudUtils.safe_time_for_alerts) == "function" then
		local t = HudUtils.safe_time_for_alerts()

		if type(t) == "number" and t == t then
			return t
		end
	end

	if HudUtils and type(HudUtils.safe_gameplay_time) == "function" then
		local t = HudUtils.safe_gameplay_time()

		if type(t) == "number" and t == t then
			return t
		end
	end

	return nil
end

local function player_unit_health_alive(player_unit)
	if not player_unit or not Unit.alive(player_unit) then
		return false
	end

	local health_extension = ScriptUnit.has_extension(player_unit, "health_system")

	if not health_extension or type(health_extension.is_alive) ~= "function" then
		return false
	end

	return health_extension:is_alive() == true
end

local function tactical_advisor_suppressed(local_player, player_unit)
	if not player_unit_health_alive(player_unit) then
		return true
	end

	local camera_handler = local_player and local_player.camera_handler

	if camera_handler and type(camera_handler.is_observing) == "function" and camera_handler:is_observing() then
		return true
	end

	return false
end

local function localize_non_empty(key)
	local text = mod:localize(key)

	if type(text) == "string" and text ~= "" and not string.find(text, "^<unlocalized") then
		return text
	end

	return nil
end

local function resolve_grenade_charge_fraction_from_player_unit(player_unit)
	if not player_unit then
		return 1
	end

	local ability_extension = ScriptUnit.has_extension(player_unit, "ability_system")

	if not ability_extension then
		return 1
	end

	local max_charges = ability_extension:max_ability_charges(GRENADE_ABILITY_TYPE)
	local remaining_charges = ability_extension:remaining_ability_charges(GRENADE_ABILITY_TYPE)

	if type(max_charges) ~= "number" or max_charges <= 0 or type(remaining_charges) ~= "number" then
		return 1
	end

	return math.clamp(remaining_charges / max_charges, 0, 1)
end

local function apply_ammo_big_text_colors(widget, opacity, palette_argb)
	local st = widget and widget.style

	if not st or not is_valid_argb_255(palette_argb) then
		return
	end

	local a = palette_argb[1] or 255
	local r = palette_argb[2] or 255
	local g = palette_argb[3] or 255
	local bch = palette_argb[4] or 255
	local alpha_scaled = math.floor(a * opacity)

	local function apply_pass(pass_name)
		local tc = st[pass_name] and st[pass_name].text_color

		if not tc then
			return
		end

		tc[1] = alpha_scaled
		tc[2] = r
		tc[3] = g
		tc[4] = bch
	end

	apply_pass("text")
	apply_pass("text_reserve")
end

local function resolve_stimm_slot_main_argb_255(stimm_template_id, s_cfg)
	if type(stimm_template_id) ~= "string" or stimm_template_id == "" then
		return nil
	end

	local use_recolor = type(s_cfg) == "table" and s_cfg.integration_recolor_stimms == true
	local fallback = DIVISION_STIMM_SLOT_TYPE_COLORS[stimm_template_id]
	local bridge = mod.recolor_stimms_bridge

	if use_recolor and bridge and type(bridge.stimm_argb255) == "function" then
		return bridge.stimm_argb255(stimm_template_id, fallback)
	end

	return fallback
end

local function get_stimm_countdown_display_for_player_unit(player_unit)
	if not player_unit then
		return nil
	end

	local s_cfg = mod._settings

	if type(s_cfg) ~= "table" or s_cfg.integration_stimm_countdown == false or s_cfg.integration_stimm_countdown == 0 then
		return nil
	end

	local get_mod_fn = rawget(_G, "get_mod")
	local sm = type(get_mod_fn) == "function" and get_mod_fn("StimmCountdown") or nil
	local stimm_api = sm and type(sm.stimm_countdown_api) == "table" and sm.stimm_countdown_api or nil
	local get_timer_fn = stimm_api and stimm_api.get_display_for_unit

	if
		not stimm_api
		or type(get_timer_fn) ~= "function"
		or type(sm.is_enabled) ~= "function"
		or not sm:is_enabled()
	then
		return nil
	end

	local r = get_timer_fn(player_unit)

	if type(r) == "table" and r.visible and type(r.text) == "string" and r.text ~= "" then
		return r
	end

	return nil
end

local function apply_right_slot_icon_color(widget, widget_name, entry, opacity, s_cfg, player_unit, stimm_cd)
	local icon_style = widget and widget.style and widget.style.icon

	if not icon_style or not icon_style.color then
		return
	end

	local c = icon_style.color

	if widget_name == "slot_stimm" then
		local is_pocket_small = entry and entry.slot_id == "slot_pocketable_small"
		local has_stimm = is_pocket_small and entry.has_equipment

		if not has_stimm and not stimm_cd then
			apply_tinted_icon_color_from_palette(c, UIHudSettings.color_tint_main_1, opacity, true)

			return
		end

		if not has_stimm and stimm_cd then
			c[1] = math.floor(255 * opacity)
			c[2] = 255
			c[3] = 255
			c[4] = 255

			return
		end

		local tint_on = type(s_cfg) ~= "table" or s_cfg.stimm_slot_icon_tint_by_type ~= false

		if not tint_on then
			c[1] = math.floor(255 * opacity)
			c[2] = 255
			c[3] = 255
			c[4] = 255

			return
		end

		local item = entry.item
		local stimm_id = item and type(item.weapon_template) == "string" and item.weapon_template or nil
		local main = stimm_id and resolve_stimm_slot_main_argb_255(stimm_id, s_cfg) or nil

		if is_valid_argb_255(main) then
			c[1] = math.floor((main[1] or 255) * opacity)
			c[2] = main[2] or 255
			c[3] = main[3] or 255
			c[4] = main[4] or 255
		else
			c[1] = math.floor(255 * opacity)
			c[2] = 255
			c[3] = 255
			c[4] = 255
		end

		return
	end

	if widget_name == "slot_pickup" and entry and entry.slot_id == "slot_pocketable" then
		if not entry.has_equipment then
			apply_tinted_icon_color_from_palette(c, UIHudSettings.color_tint_main_1, opacity, true)
		else
			c[1] = math.floor(255 * opacity)
			c[2] = 255
			c[3] = 255
			c[4] = 255
		end

		return
	end

	if widget_name == "slot_blitz" and entry and entry.slot_id == "slot_grenade_ability" and player_unit then
		local fraction = resolve_grenade_charge_fraction_from_player_unit(player_unit)
		local is_zero = fraction <= 0

		if grenade_slot_fraction_coloring_enabled() then
			if is_zero then
				apply_tinted_icon_color_from_palette(c, UIHudSettings.color_tint_main_1, opacity, true)
			else
				local palette_argb = resolve_ammo_palette_color_from_fraction(fraction)

				apply_tinted_icon_color_from_palette(c, palette_argb, opacity, false)
			end
		else
			if is_zero then
				apply_tinted_icon_color_from_palette(c, UIHudSettings.color_tint_main_1, opacity, true)
			else
				c[1] = math.floor(255 * opacity)
				c[2] = 255
				c[3] = 255
				c[4] = 255
			end
		end

		return
	end

	if widget_name == "slot_weapon_wielded" then
		local try_fn = mod.divisionhud_try_apply_wielded_weapon_icon_state_colors

		if type(try_fn) == "function" and try_fn(widget, widget_name, entry, opacity, s_cfg, player_unit) then
			return
		end
	end

	c[1] = math.floor(255 * opacity)
	c[2] = 255
	c[3] = 255
	c[4] = 255
end

HudElementDivisionHUD._reset_dynamic_offset_state = function(self)
	self._dyn_prev_yaw = nil
	self._dyn_prev_pitch = nil
	self._dyn_ox = 0
	self._dyn_oy = 0
end

HudElementDivisionHUD._compute_dynamic_root_offset = function(self, dt, player)
	local strength = read_mod_numeric_setting("dynamic_hud_strength")
	local pitch_ratio = read_mod_numeric_setting("dynamic_hud_pitch_ratio")
	local decay_hz = read_mod_numeric_setting("dynamic_hud_decay")
	local max_off = read_mod_numeric_setting("dynamic_hud_max_offset")

	if not player or player.get_orientation == nil then
		self:_reset_dynamic_offset_state()

		return 0, 0
	end

	local orientation = player:get_orientation()

	if not orientation or type(orientation.yaw) ~= "number" or type(orientation.pitch) ~= "number" then
		self:_reset_dynamic_offset_state()

		return 0, 0
	end

	local yaw = orientation.yaw
	local pitch = orientation.pitch
	local ox = self._dyn_ox or 0
	local oy = self._dyn_oy or 0
	local decay = math.exp(-decay_hz * dt)

	ox = ox * decay
	oy = oy * decay

	local prev_yaw = self._dyn_prev_yaw

	if prev_yaw then
		local dyaw = wrapped_angle_delta(prev_yaw, yaw)

		ox = ox - strength * dyaw
	end

	local prev_pitch = self._dyn_prev_pitch

	if prev_pitch then
		local dpitch = wrapped_angle_delta(prev_pitch, pitch)

		oy = oy + strength * pitch_ratio * dpitch
	end

	self._dyn_prev_yaw = yaw
	self._dyn_prev_pitch = pitch
	ox = math.clamp(ox, -max_off, max_off)
	oy = math.clamp(oy, -max_off, max_off)
	self._dyn_ox = ox
	self._dyn_oy = oy

	return ox, oy
end

HudElementDivisionHUD._build_extensions = function(self, player_unit)
	local unit_data = ScriptUnit.has_extension(player_unit, "unit_data_system")
	local visual_loadout = ScriptUnit.has_extension(player_unit, "visual_loadout_system")
	local ability = ScriptUnit.has_extension(player_unit, "ability_system")

	if not unit_data or not visual_loadout or not ability then
		return nil
	end

	return {
		unit_data = unit_data,
		visual_loadout = visual_loadout,
		ability = ability,
	}
end

local function icon_is_texture_bitmap_path(icon_path)
	return type(icon_path) == "string" and string.find(icon_path, "/textures/", 1, true) ~= nil
end

local function icon_must_skip_create_material(icon_path)
	if type(icon_path) ~= "string" then
		return false
	end

	if string.find(icon_path, "/materials/icons/weapons/flat/", 1, true) then
		return true
	end

	return false
end

HudElementDivisionHUD._apply_slot_icon_material = function(self, widget, entry)
	if not widget or not widget.content then
		return
	end

	local slot_id = entry and entry.slot_id
	local icon = entry and entry.icon

	if slot_id == "slot_auspex_display" then
		if type(icon) ~= "string" or icon == "" or icon == "content/ui/materials/base/ui_default_base" then
			return
		end
	elseif type(icon) ~= "string" or icon == "" or icon == "content/ui/materials/base/ui_default_base" then
		icon = Definitions.RIGHT_SLOT_ICON_FALLBACK
	end

	local icon_style = widget.style and widget.style.icon

	if slot_id == "slot_auspex_display" and icon_style then
		if icon_is_texture_bitmap_path(icon) then
			widget.content.icon = Definitions.HUD_WEAPON_ICON_CONTAINER

			if not icon_style.material_values then
				icon_style.material_values = {}
			end

			icon_style.material_values.texture_map = icon
			icon_style.material_values.use_placeholder_texture = 0
		elseif icon_must_skip_create_material(icon) then
			widget.content.icon = icon
			icon_style.material_values = nil
		else
			widget.content.icon = icon
			icon_style.material_values = {}
		end

		local auspex_sz = Definitions.AUSPEX_ICON_SIZE

		icon_style.size[1] = auspex_sz
		icon_style.size[2] = auspex_sz
		icon_style.default_size[1] = auspex_sz
		icon_style.default_size[2] = auspex_sz
		icon_style.aspect_ratio = 1
	elseif slot_id == "slot_wielded_display" and icon_style then
		if icon_is_texture_bitmap_path(icon) then
			widget.content.icon = Definitions.HUD_WEAPON_ICON_CONTAINER

			if not icon_style.material_values then
				icon_style.material_values = {}
			end

			icon_style.material_values.texture_map = icon
			icon_style.material_values.use_placeholder_texture = 0
		elseif icon_must_skip_create_material(icon) then
			widget.content.icon = icon
			icon_style.material_values = nil
		else
			widget.content.icon = icon
			icon_style.material_values = {}
		end

		local real_wield_slot = entry.wielded_source_slot_id
		local use_wide_weapon_strip = real_wield_slot == "slot_primary" or real_wield_slot == "slot_secondary"

		if use_wide_weapon_strip then
			icon_style.size[1] = Definitions.WEAPON_STRIP_ICON_W
			icon_style.size[2] = Definitions.WEAPON_STRIP_ICON_H
			icon_style.default_size[1] = Definitions.WEAPON_STRIP_ICON_W
			icon_style.default_size[2] = Definitions.WEAPON_STRIP_ICON_H
			icon_style.aspect_ratio = Definitions.WEAPON_STRIP_ICON_ASPECT_RATIO
		else
			local sq = Definitions.WIELDED_STRIP_SQUARE_ICON

			icon_style.size[1] = sq
			icon_style.size[2] = sq
			icon_style.default_size[1] = sq
			icon_style.default_size[2] = sq
			icon_style.aspect_ratio = 1
		end
	else
		widget.content.icon = icon

		if icon_style and icon_style.material_values ~= nil then
			icon_style.material_values = nil
		end
	end

	widget.dirty = true
end

HudElementDivisionHUD._slot_numeric_text = function(self, slot_id, entry, player_unit)
	if slot_id == "slot_grenade_ability" then
		local ability_extension = ScriptUnit.has_extension(player_unit, "ability_system")

		if not ability_extension then
			return "00"
		end

		local remaining_charges = ability_extension:remaining_ability_charges(GRENADE_ABILITY_TYPE)

		return string.format("%02d", remaining_charges or 0)
	end

	if slot_id == "slot_pocketable" or slot_id == "slot_pocketable_small" then
		if not entry.has_equipment or type(entry.weapon_template) ~= "table" then
			return "00"
		end

		local unit_data_extension = player_unit and ScriptUnit.has_extension(player_unit, "unit_data_system")

		if not unit_data_extension then
			return "01"
		end

		local slot_component = unit_data_extension:read_component(slot_id)

		if not slot_component then
			return "01"
		end

		local hud_configuration = entry.weapon_template.hud_configuration

		if type(hud_configuration) == "table" and hud_configuration.uses_weapon_special_charges == true then
			local num_special_charges = slot_component.num_special_charges

			if type(num_special_charges) == "number" then
				return string.format("%02d", math.max(0, math.floor(num_special_charges + 0.5)))
			end

			return "00"
		end

		if type(hud_configuration) == "table" and hud_configuration.uses_ammunition == true then
			local total_current = Ammo.current_ammo_in_reserve(slot_component) or 0

			for ci = 1, NetworkConstants.clips_in_use.max_size do
				total_current = total_current + (Ammo.current_ammo_in_clips(slot_component, ci) or 0)
			end

			return string.format("%02d", math.max(0, math.floor(total_current + 0.5)))
		end

		return "01"
	end

	return "0"
end

HudElementDivisionHUD._wielded_weapon_counter_text = function(self, extensions, entry)
	if type(entry) ~= "table" or entry.slot_id ~= "slot_wielded_display" or not entry.has_equipment then
		return ""
	end

	local wielded_slot_id = entry.wielded_source_slot_id
	local weapon_template = entry.weapon_template
	local hud_configuration = weapon_template and weapon_template.hud_configuration
	local uses_weapon_special_charges = hud_configuration and hud_configuration.uses_weapon_special_charges
	local hud_ammo_icon = hud_configuration and hud_configuration.hud_ammo_icon

	if wielded_slot_id == nil or type(hud_configuration) ~= "table" or hud_configuration.uses_ammunition ~= true then
		return ""
	end

	if wielded_slot_id ~= "slot_primary" then
		return ""
	end

	if hud_ammo_icon ~= "content/ui/materials/icons/throwables/hud/zealot_throwing_knives_ammo_counter" then
		return ""
	end

	local unit_data_extension = extensions and extensions.unit_data

	if not unit_data_extension then
		return ""
	end

	local slot_component = unit_data_extension:read_component(wielded_slot_id)

	if not slot_component then
		return ""
	end

	if uses_weapon_special_charges == true then
		local num_special_charges = slot_component.num_special_charges

		if type(num_special_charges) ~= "number" then
			return ""
		end

		return string.format("x%d", math.max(0, num_special_charges))
	end

	local ok, current_clip = pcall(function()
		return Ammo.current_ammo_in_clips(slot_component)
	end)

	if not ok then
		return ""
	end

	return string.format("x%d", math.max(0, current_clip or 0))
end

HudElementDivisionHUD._slot_has_ranged_ammunition = function(self, unit_data_extension, visual_loadout_extension, slot_id)
	if not unit_data_extension or not visual_loadout_extension then
		return false
	end

	local slot_configuration = PlayerCharacterConstants.slot_configuration
	local slot_settings = slot_configuration and slot_configuration[slot_id]

	if not slot_settings or slot_settings.slot_type ~= "weapon" then
		return false
	end

	local inventory_component = unit_data_extension:read_component("inventory")

	if not inventory_component or inventory_component[slot_id] == "not_equipped" then
		return false
	end

	local weapon_template = visual_loadout_extension:weapon_template_from_slot(slot_id)

	if not weapon_template then
		return false
	end

	local hud_configuration = weapon_template.hud_configuration

	if not hud_configuration or not hud_configuration.uses_ammunition then
		return false
	end

	local slot_component = unit_data_extension:read_component(slot_id)

	if not slot_component then
		return false
	end

	local max_reserve = slot_component.max_ammunition_reserve

	return max_reserve ~= nil and max_reserve > 0
end

HudElementDivisionHUD._read_weapon_slot_clip_reserve = function(self, unit_data_extension, visual_loadout_extension, slot_id)
	if not unit_data_extension or not visual_loadout_extension then
		return 0, 0
	end

	if not self:_slot_has_ranged_ammunition(unit_data_extension, visual_loadout_extension, slot_id) then
		return 0, 0
	end

	local slot_component = unit_data_extension:read_component(slot_id)
	local ok, clip = pcall(function()
		return Ammo.current_ammo_in_clips(slot_component)
	end)

	if not ok then
		return 0, 0
	end

	local reserve = slot_component.current_ammunition_reserve or 0

	return clip or 0, reserve
end

HudElementDivisionHUD._pick_ranged_ammo_slot_id = function(self, unit_data_extension, visual_loadout_extension)
	if self:_slot_has_ranged_ammunition(unit_data_extension, visual_loadout_extension, "slot_primary") then
		return "slot_primary"
	end

	if self:_slot_has_ranged_ammunition(unit_data_extension, visual_loadout_extension, "slot_secondary") then
		return "slot_secondary"
	end

	return nil
end

HudElementDivisionHUD._update_ammo_big = function(self, player_unit, widget, opacity)
	local unit_data_extension = ScriptUnit.has_extension(player_unit, "unit_data_system")
	local visual_loadout_extension = ScriptUnit.has_extension(player_unit, "visual_loadout_system")

	if not unit_data_extension or not visual_loadout_extension then
		widget.content.visible = false
		return
	end

	widget.content.visible = true

	local ammo_slot_id = self:_pick_ranged_ammo_slot_id(unit_data_extension, visual_loadout_extension)

	if not ammo_slot_id then
		widget.content.text = ""
		widget.content.text_reserve = ""
		apply_ammo_big_text_colors(widget, opacity, UIHudSettings.color_tint_main_1)
		widget.dirty = true
		return
	end

	local clip, reserve = self:_read_weapon_slot_clip_reserve(unit_data_extension, visual_loadout_extension, ammo_slot_id)

	widget.content.text = format_ammo_big_display_count(clip)
	widget.content.text_reserve = format_ammo_big_display_count(reserve)

	local slot_component = unit_data_extension:read_component(ammo_slot_id)
	local fraction = resolve_ammo_total_fraction(slot_component)
	local is_zero = fraction <= 0
	local eff_opacity = resource_stack_effective_opacity(opacity, is_zero)
	local palette

	if is_zero then
		palette = UIHudSettings.color_tint_main_1
	elseif ammo_text_fraction_coloring_enabled() then
		palette = resolve_ammo_palette_color_from_fraction(fraction)
	else
		palette = UIHudSettings.color_tint_main_1
	end

	apply_ammo_big_text_colors(widget, eff_opacity, palette)
	widget.dirty = true
end

HudElementDivisionHUD._update_expedition_salvage = function(self, local_player, widget, opacity)
	if self._enemy_target_data and self._enemy_target_data.active == true then
		if widget and widget.content then
			widget.content.visible = false
			widget.alpha_multiplier = 0
			widget.dirty = true
		end

		return
	end

	ExpeditionSalvageWidget.update(self, local_player, widget, opacity)
end

HudElementDivisionHUD._update_enemy_target_scan = function(self, player_unit, dt)
	if not player_unit or not Unit.alive(player_unit) then
		self._enemy_target_scan_timer = 0
		self._enemy_target_data = {}
		return
	end

	self._enemy_target_scan_timer = (self._enemy_target_scan_timer or 0) + dt

	if self._enemy_target_scan_timer < ENEMY_TARGET_SCAN_INTERVAL then
		return
	end

	self._enemy_target_scan_timer = 0

	local debug_override = type(mod.divisionhud_debug_get_enemy_target_override) == "function" and mod.divisionhud_debug_get_enemy_target_override() or nil

	if type(debug_override) == "table" then
		self._enemy_target_data = debug_override

		return
	end

	local enemy_target_runtime = mod.enemy_target_runtime or EnemyTargetRuntime

	if enemy_target_runtime and type(enemy_target_runtime.scan) == "function" then
		self._enemy_target_data = enemy_target_runtime.scan(player_unit)
	else
		self._enemy_target_data = {}
	end
end

HudElementDivisionHUD._update_enemy_target_widget = function(self, widgets, opacity, dt)
	local data = self._enemy_target_data
	local debuffs = data and data.debuffs

	self._enemy_target_overflow_active = data and data.active == true and type(debuffs) == "table" and #debuffs > 2 or false

	EnemyTargetWidget.update(self, widgets.enemy_target, opacity, dt)
end

HudElementDivisionHUD._update_threat_advisor_scan = function(self, player_unit, dt)
	local local_player = Managers.player and Managers.player.local_player and Managers.player:local_player(1)

	if tactical_advisor_suppressed(local_player, player_unit) then
		self._threat_advisor_scan_timer = 0
		self._threat_advisor_data = {}

		return
	end

	self._threat_advisor_scan_timer = (self._threat_advisor_scan_timer or 0) + dt

	if self._threat_advisor_scan_timer < THREAT_ADVISOR_SCAN_INTERVAL then
		return
	end

	self._threat_advisor_scan_timer = 0

	local threat_advisor_runtime = mod.threat_advisor_runtime or ThreatAdvisorRuntime

	if threat_advisor_runtime and type(threat_advisor_runtime.scan) == "function" then
		self._threat_advisor_data = threat_advisor_runtime.scan(player_unit)
	else
		self._threat_advisor_data = {}
	end

	self:_update_threat_advisor_alerts(self._threat_advisor_data)
end

HudElementDivisionHUD._update_threat_advisor_alerts = function(self, threat_advisor_data)
	if type(threat_advisor_data) ~= "table" or type(threat_advisor_data.events) ~= "table" then
		return
	end

	if type(mod.alerts_enqueue_strip_body) ~= "function" then
		return
	end

	local gt = tactical_advisor_alert_gameplay_time()

	if type(gt) ~= "number" or gt ~= gt then
		return
	end

	local strip_label = localize_non_empty("alerts_threat_strip") or "Attention threat"

	for i = 1, #threat_advisor_data.events do
		local event = threat_advisor_data.events[i]
		local threat_type = event and event.threat_type
		local config = threat_type and THREAT_ADVISOR_ALERT_MESSAGE_KEYS[threat_type]
		local message_key = config and config.teammate_target
		local enemy_name = event and event.enemy_name or ""
		local target_player_name = event and event.target_player_name or ""
		local body_text = nil

		if message_key then
			if type(target_player_name) == "string" and target_player_name ~= "" then
				body_text = mod:localize(message_key, enemy_name, target_player_name)
			end
		end

		if type(body_text) == "string" and body_text ~= "" and not string.find(body_text, "^<unlocalized") then
			mod.alerts_enqueue_strip_body(
				strip_label,
				body_text,
				gt,
				"threat_advisor",
				{ instance_id = "threat_advisor:" .. tostring(event.enemy_unit) .. ":" .. tostring(event.target_unit) }
			)
		end
	end
end

HudElementDivisionHUD._update_auspex_slot = function(self, player_unit, widgets, opacity)
	local widget = widgets.slot_auspex

	if not widget or not widget.style then
		return
	end

	local extensions = self:_build_extensions(player_unit)

	if not extensions then
		widget.content.visible = false

		if widget.style.icon.material_values ~= nil then
			widget.style.icon.material_values = nil
		end

		widget.dirty = true
		return
	end

	local entry = SlotData.resolve_auspex_display_entry(extensions)

	if entry.has_equipment and type(entry.icon) == "string" and entry.icon ~= "" and entry.icon ~= "content/ui/materials/base/ui_default_base" then
		widget.content.visible = true

		if entry.icon ~= self._cached_auspex_icon then
			self._cached_auspex_icon = entry.icon
			self:_apply_slot_icon_material(widget, entry)
		end

		widget.style.icon.color[1] = 255 * opacity
		widget.style.icon.color[4] = 255
	else
		if self._cached_auspex_icon ~= nil then
			self._cached_auspex_icon = nil
		end

		widget.content.visible = false

		if widget.style.icon.material_values ~= nil then
			widget.style.icon.material_values = nil
		end
	end

	widget.dirty = true
end

HudElementDivisionHUD._update_right_slot_grid = function(self, player_unit, widgets, opacity)
	local extensions = self:_build_extensions(player_unit)

	if not extensions then
		for i = 1, RIGHT_SLOT_COUNT do
			local name = right_slot_widget_names[i]
			local widget = widgets[name]

			if widget then
				widget.content.visible = false
				apply_tactical_advisor_slot_background(widget, false, opacity)
			end
		end

		if widgets.slot_auspex then
			widgets.slot_auspex.content.visible = false
		end

		return
	end

	local row = SlotData.build_division_right_slots(extensions, self._cached_wielded_slot_id)

	for i = 1, RIGHT_SLOT_COUNT do
		local name = right_slot_widget_names[i]
		local widget = widgets[name]
		local entry = row[i]

		if not widget or not entry then
			if widget then
				widget.content.visible = false
				apply_tactical_advisor_slot_background(widget, false, opacity)
			end
		else
			local slot_id = entry.slot_id

			widget.content.visible = true

			if name == "slot_weapon_wielded" then
				local resolved_slot = entry.wielded_source_slot_id

				if resolved_slot then
					self._cached_wielded_slot_id = resolved_slot
				end

				local new_icon = entry.icon

				if new_icon ~= self._cached_wielded_icon then
					self._cached_wielded_icon = new_icon
					self:_apply_slot_icon_material(widget, entry)
				end
			else
				self:_apply_slot_icon_material(widget, entry)
			end

			local stimm_cd_for_colors = name == "slot_stimm" and get_stimm_countdown_display_for_player_unit(player_unit) or nil

			apply_right_slot_icon_color(widget, name, entry, opacity, mod._settings, player_unit, stimm_cd_for_colors)

			if widget.style.text then
				local raw_display

				if name == "slot_weapon_wielded" then
					raw_display = self:_wielded_weapon_counter_text(extensions, entry)
					widget.content.text = raw_display or ""
				else
					if name == "slot_stimm" then
						if stimm_cd_for_colors then
							raw_display = format_stimm_timer_display_as_whole_seconds(stimm_cd_for_colors)
						else
							raw_display = self:_slot_numeric_text(slot_id, entry, player_unit)
						end
					else
						raw_display = self:_slot_numeric_text(slot_id, entry, player_unit)
					end

				if name == "slot_blitz" or name == "slot_stimm" or name == "slot_pickup" then
					local lead_char, main_str = split_lead_zero(raw_display)

					widget.content.text_lead = lead_char or ""
					widget.content.text = main_str or ""

					local text_style = widget.style.text

					if text_style and text_style.offset then
						if lead_char and SLOT_TEXT_MAIN_OFFSET_X then
							text_style.offset[1] = SLOT_TEXT_MAIN_OFFSET_X
						elseif SLOT_TEXT_FULL_OFFSET_X then
							text_style.offset[1] = SLOT_TEXT_FULL_OFFSET_X
						end
					end
				else
					widget.content.text = raw_display or ""
				end
			end

			local tc = widget.style.text.text_color
			local default_tc = DIVISION_SLOT_COUNTER_TEXT_COLOR_DEFAULT

			tc[1] = math.floor((default_tc[1] or 255) * opacity)
			tc[2] = default_tc[2]
			tc[3] = default_tc[3]
			tc[4] = default_tc[4]

			local tl_tc = widget.style.text_lead and widget.style.text_lead.text_color

			if tl_tc then
				local pal = DIVISION_SLOT_COUNTER_TEXT_COLOR_DEFAULT
				local eff = resource_stack_effective_opacity(opacity, true)

				tl_tc[1] = math.floor((pal[1] or 255) * eff)
				tl_tc[2] = pal[2] or 255
				tl_tc[3] = pal[3] or 255
				tl_tc[4] = pal[4] or 255
			end

			if name == "slot_stimm" then
				if stimm_cd_for_colors then
					local base = stimm_cd_for_colors.phase == "active" and DIVISION_STIMM_TIMER_ACTIVE_COLOR or DIVISION_STIMM_TIMER_COOLDOWN_COLOR

					tc[1] = math.floor((base[1] or 255) * opacity)
					tc[2] = base[2]
					tc[3] = base[3]
					tc[4] = base[4]
				elseif slot_id == "slot_pocketable_small" and not entry.has_equipment then
					local pal = UIHudSettings.color_tint_main_1
					local eff = resource_stack_effective_opacity(opacity, true)

					tc[1] = math.floor((pal[1] or 255) * eff)
					tc[2] = pal[2] or 255
					tc[3] = pal[3] or 255
					tc[4] = pal[4] or 255
				end
			elseif name == "slot_blitz" and slot_id == "slot_grenade_ability" then
				local fraction = resolve_grenade_charge_fraction_from_player_unit(player_unit)
				local is_zero = fraction <= 0

				if grenade_slot_fraction_coloring_enabled() then
					if is_zero then
						local pal = UIHudSettings.color_tint_main_1
						local eff = resource_stack_effective_opacity(opacity, true)

						tc[1] = math.floor((pal[1] or 255) * eff)
						tc[2] = pal[2] or 255
						tc[3] = pal[3] or 255
						tc[4] = pal[4] or 255
					else
						local palette_argb = resolve_ammo_palette_color_from_fraction(fraction)
						local eff = resource_stack_effective_opacity(opacity, false)

						if is_valid_argb_255(palette_argb) then
							tc[1] = math.floor((palette_argb[1] or 255) * eff)
							tc[2] = palette_argb[2] or 255
							tc[3] = palette_argb[3] or 255
							tc[4] = palette_argb[4] or 255
						end
					end
				elseif is_zero then
					local pal = UIHudSettings.color_tint_main_1
					local eff = resource_stack_effective_opacity(opacity, true)

					tc[1] = math.floor((pal[1] or 255) * eff)
					tc[2] = pal[2] or 255
					tc[3] = pal[3] or 255
					tc[4] = pal[4] or 255
				end
			elseif name == "slot_pickup" and slot_id == "slot_pocketable" and not entry.has_equipment then
				local pal = UIHudSettings.color_tint_main_1
				local eff = resource_stack_effective_opacity(opacity, true)

				tc[1] = math.floor((pal[1] or 255) * eff)
				tc[2] = pal[2] or 255
				tc[3] = pal[3] or 255
				tc[4] = pal[4] or 255
			else
				widget.style.text.text_color[1] = 255 * opacity
			end
			end

			apply_tactical_advisor_slot_background(
				widget,
				tactical_advisor_slot_highlight_active(self._tactical_advisor_data, name),
				opacity
			)

			widget.dirty = true
		end
	end
end

local function apply_alert_color_channel4(dst, src, opacity)
	if not dst or type(src) ~= "table" or type(opacity) ~= "number" then
		return
	end

	local a = type(src[1]) == "number" and src[1] or 230
	local r = type(src[2]) == "number" and src[2] or 255
	local gch = type(src[3]) == "number" and src[3] or 255
	local bch = type(src[4]) == "number" and src[4] or 255

	dst[1] = math.floor(a * opacity)
	dst[2] = r
	dst[3] = gch
	dst[4] = bch
end

local function apply_alert_pass_colors(st, palette, opacity)
	if not st or type(palette) ~= "table" or type(opacity) ~= "number" then
		return
	end

	if type(palette.upper) == "table" then
		apply_alert_color_channel4(st.alert_slot_upper_background and st.alert_slot_upper_background.color, palette.upper, opacity)
	end

	if type(palette.emitter) == "table" then
		apply_alert_color_channel4(st.alert_slot_upper_emitter and st.alert_slot_upper_emitter.color, palette.emitter, opacity)
	elseif type(palette.upper) == "table" then
		apply_alert_color_channel4(st.alert_slot_upper_emitter and st.alert_slot_upper_emitter.color, palette.upper, opacity)
	end

	if type(palette.strip) == "table" then
		apply_alert_color_channel4(st.alert_strip_background and st.alert_strip_background.color, palette.strip, opacity)
	end

	if type(palette.strip_text) == "table" then
		apply_alert_color_channel4(st.alert_strip_label_text and st.alert_strip_label_text.text_color, palette.strip_text, opacity)
	end

	if type(palette.duration_bar) == "table" then
		apply_alert_color_channel4(st.alert_duration_bar and st.alert_duration_bar.color, palette.duration_bar, opacity)
	end
end

local ALERT_ANIM_ENTER_DUR = 0.12
local ALERT_ANIM_EXIT_DUR  = 0.15
local ALERT_ANIM_ENTER_QUEUE_GAP = 0.5
local ALERT_ANIM_DROP_PX_BASE  = 20
local ALERT_ANIM_SLIDE_PX_BASE = 20

local function _div_alert_drop_px()
	return math.max(1, math.floor(ALERT_ANIM_DROP_PX_BASE + 0.5))
end

local function _div_alert_slide_px()
	return math.max(1, math.floor(ALERT_ANIM_SLIDE_PX_BASE + 0.5))
end

local function _div_alert_line_key(line)
	if not line then
		return nil
	end

	local t = line.text

	if type(t) ~= "string" or t == "" then
		return nil
	end

	local category = tostring(line.alert_line_category or "")
	local strip_label = tostring(line.strip_label or "")

	if line.alert_instance_id ~= nil then
		return category .. "\x1f" .. strip_label .. "\x1f" .. tostring(line.alert_instance_id)
	end

	return category .. "\x1f" .. strip_label .. "\x1f" .. t
end

local function _div_alert_init(self)
	self._div_alert_by_key = {}
	self._div_alert_feed_key_to_line = {}
	self._div_alert_stack = {}
	self._div_alert_to_remove = {}
	self._div_alert_render_list = {}
	self._div_alert_text_height_size = {
		ALERTS_MESSAGE_TEXT_WRAP_WIDTH,
		4096,
	}
	self._div_alert_col_h  = 0
	self._div_alert_next_enter_t = nil
end

local function _div_alert_clear_slot_widget(w)
	if not w or not w.content then
		return
	end

	w.content.visible = false

	local st = w.style

	if not st then
		return
	end

	if st.alert_message_text and st.alert_message_text.size then
		st.alert_message_text.size[2] = 0
	end

	if st.alert_slot_upper_background and st.alert_slot_upper_background.size then
		st.alert_slot_upper_background.size[2] = 0
	end

	if st.alert_slot_upper_emitter and st.alert_slot_upper_emitter.size then
		st.alert_slot_upper_emitter.size[2] = 0
	end

	if st.alert_duration_bar and st.alert_duration_bar.size then
		st.alert_duration_bar.size[1] = 0
	end

	w.dirty = true
end

HudElementDivisionHUD._update_alert_slots = function(self, widgets, opacity, ui_renderer, dt)
	dt = (type(dt) == "number" and dt == dt and dt > 0) and dt or 0

	if not self._div_alert_by_key then
		_div_alert_init(self)
	end
	local s_cfg = mod._settings
	local alerts_master_off = type(s_cfg) == "table" and (s_cfg.alerts_enabled == false or s_cfg.alerts_enabled == 0)
	local mission_mirror = mod.mission_objective_mirror_wants_alerts_ui and mod.mission_objective_mirror_wants_alerts_ui()
	local team_mirror = mod.team_alerts_wants_alerts_ui and mod.team_alerts_wants_alerts_ui()
	local alerts_mirror_ui = mission_mirror or team_mirror

	if alerts_master_off and not alerts_mirror_ui then
		table.clear(self._div_alert_by_key)
		self._div_alert_col_h  = 0
		self._div_alert_next_enter_t = nil

		if mod.alerts_clear then
			mod.alerts_clear()
		end

		for si = 1, ALERTS_MAX_SLOTS do
			_div_alert_clear_slot_widget(alert_slot_widget_names[si] and widgets[alert_slot_widget_names[si]])
		end

		self:_set_scenegraph_size("alerts_column", ALERT_BAR_WIDTH, 0)
		self:set_scenegraph_position("alerts_column", nil, -ALERTS_TOUGHNESS_GAP)

		return
	end

	if alerts_master_off and alerts_mirror_ui and mod.alerts_prune_for_master_off_mirror then
		mod.alerts_prune_for_master_off_mirror(mission_mirror, team_mirror)
	end

	local Hu = mod.hud_utils
	local gt = nil

	if Hu and type(Hu.safe_time_for_alerts) == "function" then
		gt = Hu.safe_time_for_alerts()
	elseif Hu and type(Hu.safe_gameplay_time) == "function" then
		gt = Hu.safe_gameplay_time()
	end

	if type(gt) ~= "number" or gt ~= gt then
		return
	end

	if mod.alerts_sync then
		mod.alerts_sync(gt)
	end

	local lines = mod.alerts_get_lines and mod.alerts_get_lines() or {}
	local n = #lines
	local banner_raw = Localize("loc_objective_op_train_alert_header")
	local banner_upper = ""

	if type(banner_raw) == "string" and banner_raw ~= "" and not string.find(banner_raw, "^<unlocalized") then
		banner_upper = Utf8.upper(banner_raw)
	else
		banner_upper = Utf8.upper(mod:localize("alerts_ui_banner_alert"))
	end

	local show_alert_duration_bar = type(s_cfg) == "table" and (s_cfg.alerts_show_duration_bar == true or s_cfg.alerts_show_duration_bar == 1)
	local by_key = self._div_alert_by_key
	local drop_px  = _div_alert_drop_px()
	local slide_px = _div_alert_slide_px()
	local ratio = get_hud_layout_runtime_ratio(self)

	local feed_key_to_line = self._div_alert_feed_key_to_line or {}

	self._div_alert_feed_key_to_line = feed_key_to_line
	table.clear(feed_key_to_line)

	for i = 1, n do
		local k = _div_alert_line_key(lines[i])

		if k then
			feed_key_to_line[k] = lines[i]
		end
	end

	for k, item in pairs(by_key) do
		if not feed_key_to_line[k] and item.state ~= "exit" then
			item.state     = "exit"
			item.timer     = 0
			item.x_anim    = 0
			item.y_at_exit = item.y_anim or item.y_layout or 0
			self._div_alert_next_enter_t = math.max(self._div_alert_next_enter_t or gt, gt + ALERT_ANIM_EXIT_DUR)
		end
	end

	for i = 1, n do
		local line = lines[i]
		local k = _div_alert_line_key(line)

		if k then
			if not by_key[k] then
				local next_enter_t = self._div_alert_next_enter_t
				local enter_start_t = math.max(gt, type(next_enter_t) == "number" and next_enter_t or gt)

				self._div_alert_next_enter_t = enter_start_t + ALERT_ANIM_ENTER_QUEUE_GAP

				by_key[k] = {
					key              = k,
					state            = "enter",
					timer            = 0,
					enter_start_t    = enter_start_t,
					x_anim           = 0,
					y_enter_ofs      = -drop_px,
					y_anim           = 0,
					alpha            = 0,
					cached_h         = 0,
					last_line        = line,
					y_layout         = 0,
					y_at_exit        = 0,
					skip_first_frame = true,
				}
			else
				local existing = by_key[k]

				existing.last_line = line

				if existing.state == "exit" then
					local next_enter_t = self._div_alert_next_enter_t
					local enter_start_t = math.max(gt, type(next_enter_t) == "number" and next_enter_t or gt)

					self._div_alert_next_enter_t = enter_start_t + ALERT_ANIM_ENTER_QUEUE_GAP

					existing.state            = "enter"
					existing.timer            = 0
					existing.enter_start_t    = enter_start_t
					existing.x_anim           = 0
					existing.y_enter_ofs      = -drop_px
					existing.alpha            = 0
					existing.skip_first_frame = true
				end
			end
		end
	end

	local scratch_msg_st = nil

	do
		local wname0 = alert_slot_widget_names[1]
		local w0 = wname0 and widgets[wname0]

		if w0 and w0.style and w0.style.alert_message_text then
			scratch_msg_st = w0.style.alert_message_text
		end
	end

	for _, item in pairs(by_key) do
		if item.state ~= "exit" then
			local line = item.last_line

			if line and type(line.text) == "string" and line.text ~= "" then
				local body_h = ALERTS_BODY_HEIGHT_MIN

				if ui_renderer and scratch_msg_st and type(ALERTS_MESSAGE_TEXT_WRAP_WIDTH) == "number" and type(ALERTS_MESSAGE_TEXT_VERTICAL_INSET) == "number" then
					local text_height_size = self._div_alert_text_height_size or {}

					self._div_alert_text_height_size = text_height_size
					text_height_size[1] = ALERTS_MESSAGE_TEXT_WRAP_WIDTH
					text_height_size[2] = 4096

					local measured = Text.text_height(ui_renderer, line.text, scratch_msg_st, text_height_size, true)

					body_h = math.ceil(measured + ALERTS_MESSAGE_TEXT_VERTICAL_INSET + ALERTS_MESSAGE_TEXT_OFFSET_Y)
					body_h = math.clamp(body_h, ALERTS_BODY_HEIGHT_MIN, ALERTS_BODY_HEIGHT_MAX)
				end

				item.cached_h = body_h + ALERTS_STRIP_HEIGHT
			elseif item.cached_h == 0 then
				item.cached_h = ALERTS_BODY_HEIGHT_MIN + ALERTS_STRIP_HEIGHT
			end
		end
	end

	local stack = self._div_alert_stack or {}

	self._div_alert_stack = stack
	table.clear(stack)

	for i = n, 1, -1 do
		local k = _div_alert_line_key(lines[i])
		local item = k and by_key[k]
		local waiting_for_enter = item
			and item.state == "enter"
			and type(item.enter_start_t) == "number"
			and gt < item.enter_start_t

		if item and item.state ~= "exit" and not waiting_for_enter then
			stack[#stack + 1] = item
		end
	end

	local total_h_target = 0
	local y_cur = 0

	for _, item in ipairs(stack) do
		item.y_layout = y_cur

		if item.skip_first_frame then
			item.y_anim = y_cur
		end

		y_cur = y_cur + item.cached_h + ALERTS_SLOT_GAP
	end

	if y_cur > 0 then
		total_h_target = y_cur - ALERTS_SLOT_GAP
	end

	local col_lerp_k = math.min(1, 10 * dt)
	local old_col_h  = self._div_alert_col_h or 0
	local col_h

	if total_h_target >= old_col_h then
		col_h = total_h_target
	else
		local diff = total_h_target - old_col_h

		col_h = math.abs(diff) < 0.5 and total_h_target or (old_col_h + diff * col_lerp_k)
	end

	self._div_alert_col_h = col_h

	local col_delta = col_h - old_col_h

	if col_delta ~= 0 then
		for _, item in pairs(by_key) do
			if item.state == "exit" then
				item.y_at_exit = item.y_at_exit + col_delta
			elseif not item.skip_first_frame then
				item.y_anim = item.y_anim + col_delta
			end
		end
	end

	local to_remove = self._div_alert_to_remove or {}

	self._div_alert_to_remove = to_remove
	table.clear(to_remove)

	for k, item in pairs(by_key) do
		item.timer = item.timer + dt

		if item.state == "enter" then
			local enter_start_t = type(item.enter_start_t) == "number" and item.enter_start_t or gt
			local anim_t = math.max(0, gt - enter_start_t)

			if gt < enter_start_t then
				item.y_enter_ofs = -drop_px
				item.alpha       = 0
			else
				local p  = math.min(1, anim_t / ALERT_ANIM_ENTER_DUR)
				local ep = math.easeOutCubic(p)

				item.y_enter_ofs = -(drop_px * (1 - ep))
				item.alpha       = ep
			end

			local dy = item.y_layout - item.y_anim
			item.y_anim = math.abs(dy) < 0.5 and item.y_layout or (item.y_anim + dy * col_lerp_k)

			if anim_t >= ALERT_ANIM_ENTER_DUR then
				item.state       = "hold"
				item.enter_start_t = nil
				item.y_enter_ofs = 0
				item.alpha       = 1
			end
		elseif item.state == "hold" then
			item.y_enter_ofs = 0
			item.alpha       = 1

			local dy = item.y_layout - item.y_anim
			item.y_anim = math.abs(dy) < 0.5 and item.y_layout or (item.y_anim + dy * col_lerp_k)
		elseif item.state == "exit" then
			local p  = math.min(1, item.timer / ALERT_ANIM_EXIT_DUR)
			local ep = math.easeOutCubic(p)

			item.x_anim = slide_px * ep
			item.alpha  = 1 - ep

			if p >= 1 then
				to_remove[#to_remove + 1] = k
			end
		end
	end

	for _, k in ipairs(to_remove) do
		by_key[k] = nil
	end

	local col_h_int = math.max(0, math.floor(col_h + 0.5))

	self:_set_scenegraph_size("alerts_column", math.floor(ALERT_BAR_WIDTH * ratio + 0.5), math.floor(col_h_int * ratio + 0.5))
	self:set_scenegraph_position("alerts_column", nil, -math.floor((col_h_int + ALERTS_TOUGHNESS_GAP) * ratio + 0.5))

	for si = 1, ALERTS_MAX_SLOTS do
		_div_alert_clear_slot_widget(alert_slot_widget_names[si] and widgets[alert_slot_widget_names[si]])
	end

	local render_list = self._div_alert_render_list or {}

	self._div_alert_render_list = render_list
	table.clear(render_list)

	for _, item in ipairs(stack) do
		render_list[#render_list + 1] = item
	end

	for _, item in pairs(by_key) do
		if item.state == "exit" then
			render_list[#render_list + 1] = item
		end
	end

	local slot_idx = 1

	for _, item in ipairs(render_list) do
		if slot_idx > ALERTS_MAX_SLOTS then
			break
		end

		if item.skip_first_frame then
			item.skip_first_frame = false
			goto continue_render
		end

		local line = item.last_line

		if not line or type(line.text) ~= "string" or line.text == "" then
			goto continue_render
		end

		local wname = alert_slot_widget_names[slot_idx]
		local w = wname and widgets[wname]

		if not w or not w.content then
			goto continue_render
		end

		local y_pos = item.state == "exit"
			and math.floor(item.y_at_exit + 0.5)
			or  math.floor((item.y_anim + item.y_enter_ofs) + 0.5)
		local x_pos = math.floor(item.x_anim + 0.5)
		local slot_id = "alert_slot_" .. slot_idx

		local sx = math.floor((x_pos or 0) * ratio + 0.5)
		local sy = math.floor((y_pos or 0) * ratio + 0.5)

		self:set_scenegraph_position(slot_id, sx, sy)
		self:_set_scenegraph_size(slot_id, math.floor(ALERT_BAR_WIDTH * ratio + 0.5), math.floor(item.cached_h * ratio + 0.5))

		if w.content.size then
			w.content.size[1] = math.floor(ALERT_BAR_WIDTH * ratio + 0.5)
			w.content.size[2] = math.floor(item.cached_h * ratio + 0.5)
		end

		local strip_raw = line.strip_label

		if type(strip_raw) == "string" and strip_raw ~= "" then
			w.content.alert_strip_label_text = Utf8.upper(strip_raw)
		else
			w.content.alert_strip_label_text = banner_upper
		end

		w.content.alert_message_text = line.text

		local st = w.style

		if st then
			local msg_tc = st.alert_message_text and st.alert_message_text.text_color
			local cat    = line.alert_line_category
			local pal    = ALERT_PALETTE_DEFAULT

			if cat == "boss" then
				pal = ALERT_PALETTE_BOSS
			elseif cat == "mission" and type(ALERT_PALETTE_MISSION_OBJECTIVE) == "table" then
				pal = ALERT_PALETTE_MISSION_OBJECTIVE
			elseif cat == "team" and type(ALERT_PALETTE_TEAM) == "table" then
				pal = ALERT_PALETTE_TEAM
			elseif cat == "tactical_advisor" and type(ALERT_PALETTE_TACTICAL_ADVISOR) == "table" then
				pal = ALERT_PALETTE_TACTICAL_ADVISOR
			elseif cat == "threat_advisor" and type(ALERT_PALETTE_THREAT_ADVISOR) == "table" then
				pal = ALERT_PALETTE_THREAT_ADVISOR
			end

			if type(pal) == "table" then
				apply_alert_pass_colors(st, pal, opacity)
			end

			if msg_tc and type(msg_tc[1]) == "number" then
				msg_tc[1] = math.floor(255 * opacity)
			end

			local dur_bar    = st.alert_duration_bar
			local dur_bar_sz = dur_bar and dur_bar.size

			if show_alert_duration_bar then
				local line_dur = type(line.duration_sec) == "number" and line.duration_sec > 0 and line.duration_sec or nil
				local rem_t    = type(line.expire_t) == "number" and (line.expire_t - gt) or 0
				local frac     = 1

				if line_dur then
					frac = math.clamp(rem_t / line_dur, 0, 1)
				end

				if dur_bar_sz and type(dur_bar_sz[1]) == "number" and type(dur_bar_sz[2]) == "number" then
					dur_bar_sz[1] = math.max(0, math.floor(ALERT_BAR_WIDTH * frac + 0.5))
				end

				local dbc = dur_bar and dur_bar.color

				if dbc and type(pal) == "table" and type(pal.duration_bar) == "table" and type(pal.duration_bar[1]) == "number" then
					dbc[1] = math.floor(pal.duration_bar[1] * opacity)
				elseif dbc and type(dbc[1]) == "number" then
					dbc[1] = math.floor(230 * opacity)
				end
			elseif dur_bar_sz and type(dur_bar_sz[1]) == "number" then
				dur_bar_sz[1] = 0
			end

			local body_h      = item.cached_h - ALERTS_STRIP_HEIGHT
			local text_box_h  = body_h - ALERTS_MESSAGE_TEXT_VERTICAL_INSET - ALERTS_MESSAGE_TEXT_OFFSET_Y
			local msg_st      = st.alert_message_text

			if msg_st and msg_st.size then
				msg_st.size[2] = text_box_h
			end

			local ub = st.alert_slot_upper_background
			local ue = st.alert_slot_upper_emitter

			if ub and ub.size then
				ub.size[2] = body_h
			end

			if ue and ue.size then
				ue.size[2] = body_h
			end
		end

		w.content.visible  = true
		w.alpha_multiplier = opacity * math.max(0, math.min(1, item.alpha))
		w.dirty            = true

		slot_idx = slot_idx + 1

		::continue_render::
	end
end

HudElementDivisionHUD.init = function(self, parent, draw_layer, start_scale)
	local definitions = {
		scenegraph_definition = Definitions.scenegraph_definition,
		widget_definitions = Definitions.widget_definitions,
		animations = Definitions.stamina_dodge_animations,
	}

	HudElementDivisionHUD.super.init(self, parent, draw_layer, start_scale, definitions)

	DangerZoneWidget.init(self, Definitions)
	EnemyTargetWidget.init(self, Definitions)
	ExpeditionSalvageWidget.init(self)
	StaminaDodgeWidget.init(self, Definitions)
	ToughnessHealthWidget.init(self, Definitions)
	DivisionBuffs.init(self, Definitions)
	ProximitySlotsWidget.init(self, Definitions)
	AbilityIconWidget.init(self, Definitions)
	_div_alert_init(self)

	self:_reset_dynamic_offset_state()

	self._cached_wielded_slot_id = nil
	self._cached_wielded_icon = nil
	self._cached_auspex_icon = nil
	self._danger_zone_scan_timer = 0
	self._danger_zone_data = {}
	self._enemy_target_scan_timer = 0
	self._enemy_target_data = {}
	self._threat_advisor_scan_timer = 0
	self._threat_advisor_data = {}
	self._tactical_advisor_scan_timer = 0
	self._tactical_advisor_data = {}
	self._prox_scan_timer = 0
	self._prox_data = {}
	self._prox_anim = {}
	self._division_buff_rows_base_y = DIVISION_BUFF_ROWS_BASE_Y
	self._division_buff_rows_hidden_stamina_y = DIVISION_BUFF_ROWS_HIDDEN_STAMINA_Y
	self._division_buff_rows_current_y = nil
	local widgets = self._widgets_by_name
	local skip_init_hide = Definitions.STAMINA_DODGE_DRAW_LAYER_WIDGETS

	for name, widget in pairs(widgets) do
		if widget.content and not skip_init_hide[name] and name ~= "stamina_nodge" then
			widget.content.visible = false
		end
	end
	local function apply_runtime_hud_scale(instance)
		local desired = get_hud_layout_scale()
		local def_scale = DEFAULT_HUD_LAYOUT_SCALE
		if type(desired) ~= "number" then
			return
		end

		local ratio = (def_scale ~= 0) and (desired / def_scale) or 1

		instance._division_runtime_hud_layout_scale = desired
		instance._division_runtime_hud_layout_ratio = ratio

		if ratio == 1 then
			return
		end

		local sg = instance._ui_scenegraph

		if type(sg) == "table" then
			for id, node in pairs(sg) do
				if type(node) == "table" then
					if type(node.size) == "table" then
					for i = 1, #node.size do
						if type(node.size[i]) == "number" then
							node.size[i] = math.max(0, math.floor(node.size[i] * ratio + 0.5))
						end
					end
					end

					if type(node.position) == "table" then
						if type(node.position[1]) == "number" then
							node.position[1] = math.floor(node.position[1] * ratio + 0.5)
						end

						if type(node.position[2]) == "number" then
							node.position[2] = math.floor(node.position[2] * ratio + 0.5)
						end
					end
				end
			end
		end

		local widgets_list = instance._widgets

		if type(widgets_list) == "table" then
			for _, w in ipairs(widgets_list) do
				local st = w.style

				if type(st) == "table" then
					for _, v in pairs(st) do
						if type(v) == "table" then
							if type(v.size) == "table" then
								for i = 1, #v.size do
							if type(v.size[i]) == "number" then
										v.size[i] = math.max(0, math.floor(v.size[i] * ratio + 0.5))
									end
								end
							end

							if type(v.default_size) == "table" then
								for i = 1, #v.default_size do
									if type(v.default_size[i]) == "number" then
										v.default_size[i] = math.max(0, math.floor(v.default_size[i] * ratio + 0.5))
									end
								end
							end

							if type(v.font_size) == "number" then
								v.font_size = math.max(1, math.floor(v.font_size * ratio + 0.5))
							end

							if type(v.size_addition) == "table" then
								for i = 1, #v.size_addition do
									if type(v.size_addition[i]) == "number" then
										v.size_addition[i] = math.floor(v.size_addition[i] * ratio + 0.5)
									end
								end
							end

							if type(v.offset) == "table" then
								for i = 1, math.min(2, #v.offset) do
									if type(v.offset[i]) == "number" then
										v.offset[i] = math.floor(v.offset[i] * ratio + 0.5)
									end
								end
							end
						end
					end
				end
			end
		end

		if type(instance._widgets) == "table" then
			for _, w in ipairs(instance._widgets) do
				w.dirty = true
			end
		end
		instance._update_scenegraph = true
	end

	self._apply_runtime_hud_scale = apply_runtime_hud_scale
	apply_runtime_hud_scale(self)
end

HudElementDivisionHUD._update_buff_rows_position = function(self)
	local s = mod._settings
	local show_stamina = s and s.show_stamina_bar
	local buffs_enabled = type(s) ~= "table" or (s.buff_rows_enabled ~= false and s.buff_rows_enabled ~= 0)
	local target_y = self._division_buff_rows_base_y or DIVISION_BUFF_ROWS_BASE_Y
	local danger_zone_active = self._danger_zone_active == true

	if buffs_enabled and (show_stamina == false or show_stamina == 0) and not danger_zone_active then
		target_y = self._division_buff_rows_hidden_stamina_y or target_y
	end

	local ratio = get_hud_layout_runtime_ratio(self)
	local target_y_scaled = math.floor(target_y * ratio + 0.5)

	if self._division_buff_rows_current_y ~= target_y_scaled then
		self:set_scenegraph_position("division_buff_rows", nil, target_y_scaled)
		self._division_buff_rows_current_y = target_y_scaled
	end
end

HudElementDivisionHUD.update = function(self, dt, t, ui_renderer, render_settings, input_service)
	local is_in_hub = GameFlowContext.is_hub_like()
	local local_player, player_unit = GameFlowContext.local_player_alive_unit()

	if not is_in_hub and local_player and player_unit then
		local s = mod._settings
		local pos_x = (s and type(s.position_x) == "number" and s.position_x) or 0
		local pos_y = (s and type(s.position_y) == "number" and s.position_y) or 0
		local dyn_x, dyn_y = 0, 0

		local is_ads = false

		if player_unit then
			local ud = ScriptUnit.has_extension(player_unit, "unit_data_system")
			local alt_fire = ud and ud:read_component("alternate_fire")

			is_ads = alt_fire ~= nil and alt_fire.is_active == true
		end

		local freeze_on_ads = type(s) == "table" and s.dynamic_hud_freeze_on_ads ~= false and s.dynamic_hud_freeze_on_ads ~= 0

		if DynamicHudContext.dynamic_hud_enabled(mod, DivisionHUDSettingsDefaults) then
			if freeze_on_ads and is_ads then
				self._dyn_prev_yaw = nil
				self._dyn_prev_pitch = nil
			else
				dyn_x, dyn_y = self:_compute_dynamic_root_offset(dt, local_player)
			end
		else
			self:_reset_dynamic_offset_state()
		end

		local integrate_chud = type(s) == "table" and s.integration_custom_hud == true
		local HudUtils = mod.hud_utils
		local chud_has_division_nodes = integrate_chud
			and HudUtils
			and HudUtils.custom_hud_has_saved_node_settings_for_division_hud
			and HudUtils.custom_hud_has_saved_node_settings_for_division_hud()
		local chud_root_base = chud_has_division_nodes
			and HudUtils.custom_hud_get_saved_root_position_for_division_hud
			and HudUtils.custom_hud_get_saved_root_position_for_division_hud()

		local ratio = get_hud_layout_runtime_ratio(self)

		if integrate_chud and chud_has_division_nodes and chud_root_base then
			self:set_scenegraph_position(
				"root",
				(math.floor((chud_root_base.x or 0) * ratio + 0.5)) + math.floor(dyn_x * ratio + 0.5),
				(math.floor((chud_root_base.y or 0) * ratio + 0.5)) + math.floor(dyn_y * ratio + 0.5),
				chud_root_base.z or ROOT_LAYOUT_OFFSET_Z,
				"left",
				"top"
			)
		elseif integrate_chud and chud_has_division_nodes and not chud_root_base then
		else
			self:set_scenegraph_position(
				"root",
				math.floor((ROOT_LAYOUT_OFFSET_X + pos_x + dyn_x) * ratio + 0.5),
				math.floor((ROOT_LAYOUT_OFFSET_Y + pos_y + dyn_y) * ratio + 0.5),
				ROOT_LAYOUT_OFFSET_Z,
				"center",
				"center"
			)
		end
	end

	local s_op = mod._settings
	local opacity_raw = s_op and s_op.opacity
	local opacity = (type(opacity_raw) == "number" and opacity_raw) or 1.0
	local widgets = self._widgets_by_name
	local hud_enabled = AutoSwitchHud.effective_hud_visible(s_op, player_unit, DivisionHUDSettingsDefaults)

	if not is_in_hub and local_player and player_unit and hud_enabled then
		if mod.divisionhud_debug_update then
			mod.divisionhud_debug_update()
		end

		self:_update_alert_slots(widgets, opacity, ui_renderer, dt)
	end

	HudElementDivisionHUD.super.update(self, dt, t, ui_renderer, render_settings, input_service)

	if is_in_hub then
		self:_reset_dynamic_offset_state()
		self._danger_zone_active = false
		self._danger_zone_data = {}

		if mod.alerts_clear then
			mod.alerts_clear()
		end

		self:_set_all_visible(false)
		return
	end

	if not local_player or not player_unit then
		self:_reset_dynamic_offset_state()
		self._danger_zone_active = false
		self._danger_zone_data = {}

		if mod.alerts_clear then
			mod.alerts_clear()
		end

		self:_set_all_visible(false)
		return
	end

	if not hud_enabled then
		self:_reset_dynamic_offset_state()
		self._danger_zone_active = false
		self._danger_zone_data = {}

		if mod.alerts_clear then
			mod.alerts_clear()
		end

		self:_set_all_visible(false)
		return
	end

	StaminaDodgeWidget.update(self, dt, t, ui_renderer, render_settings, input_service)
	ToughnessHealthWidget.update(self, dt, t, player_unit, opacity)

	local fill_mode_main = MainStripBackgroundPresets.normalize_mode_main(
		type(mod._settings) == "table" and mod._settings.main_strip_background_fill,
		DivisionHUDSettingsDefaults.main_strip_background_fill
	)

	if self._main_strip_background_fill_mode_cache ~= fill_mode_main then
		self._main_strip_background_fill_mode_cache = fill_mode_main

		MainStripBackgroundPresets.apply_strip_background_to_widget(widgets.boxes_bg, fill_mode_main)
	end

	local fill_mode_prox = MainStripBackgroundPresets.normalize_mode_proximity(
		type(mod._settings) == "table" and mod._settings.proximity_strip_background_fill,
		DivisionHUDSettingsDefaults.proximity_strip_background_fill
	)

	if self._proximity_strip_background_fill_mode_cache ~= fill_mode_prox then
		self._proximity_strip_background_fill_mode_cache = fill_mode_prox

		for i = 1, #ProximityScan.CATEGORIES do
			local cat = ProximityScan.CATEGORIES[i]

			MainStripBackgroundPresets.apply_strip_background_to_widget(widgets["prox_" .. cat .. "_bg"], fill_mode_prox)
		end
	end

	local boxes_bg = widgets.boxes_bg

	if boxes_bg then
		boxes_bg.content.visible = true
		boxes_bg.alpha_multiplier = opacity
		boxes_bg.dirty = true
	end

	self:_update_ability_bar(player_unit, widgets.ability_bar, opacity, dt)
	self:_update_enemy_target_scan(player_unit, dt)
	self:_update_enemy_target_widget(widgets, opacity, dt)
	self:_update_threat_advisor_scan(player_unit, dt)
	self:_update_expedition_salvage(local_player, widgets.expedition_salvage, opacity)
	self:_update_ammo_big(player_unit, widgets.ammo_big, opacity)
	self:_update_auspex_slot(player_unit, widgets, opacity)
	self:_update_proximity_scan(player_unit, dt)
	self:_update_tactical_advisor_scan(player_unit, dt)
	self:_update_right_slot_grid(player_unit, widgets, opacity)
	self:_update_danger_zone_scan(player_unit, dt)
	self:_update_danger_zone_widget(opacity, dt)
	self:_update_buff_rows_position()
	self:_update_proximity_widgets(widgets, opacity, dt)

	local s_buffs = mod._settings
	local buffs_enabled = type(s_buffs) ~= "table" or (s_buffs.buff_rows_enabled ~= false and s_buffs.buff_rows_enabled ~= 0)

	if buffs_enabled then
		DivisionBuffs.update(self, dt, t, ui_renderer, opacity)
	end
end

HudElementDivisionHUD._update_danger_zone_scan = function(self, player_unit, dt)
	local s_cfg = mod._settings
	local enabled = type(s_cfg) ~= "table" or (s_cfg.danger_zone_enabled ~= false and s_cfg.danger_zone_enabled ~= 0)

	if not enabled then
		self._danger_zone_scan_timer = 0
		self._danger_zone_data = {}
		return
	end

	self._danger_zone_scan_timer = (self._danger_zone_scan_timer or 0) + dt

	if self._danger_zone_scan_timer < DANGER_ZONE_SCAN_INTERVAL then
		return
	end

	self._danger_zone_scan_timer = 0
	local warning_margin = DANGER_ZONE_WARNING_MARGIN

	if type(s_cfg) == "table" and type(s_cfg.danger_zone_radius) == "number" then
		warning_margin = math.max(0, s_cfg.danger_zone_radius)
	end

	self._danger_zone_data = DangerZoneRuntime.scan(player_unit, warning_margin, s_cfg)
end

HudElementDivisionHUD._update_danger_zone_widget = function(self, opacity, dt)
	DangerZoneWidget.update(self, opacity, dt)
end

HudElementDivisionHUD._update_proximity_scan = function(self, player_unit, dt)
	self._prox_scan_timer = (self._prox_scan_timer or 0) + dt

	if self._prox_scan_timer < PROX_SCAN_INTERVAL then
		return
	end

	self._prox_scan_timer = 0

	local s_cfg = mod._settings
	local enabled = type(s_cfg) ~= "table" or s_cfg.proximity_enabled ~= false and s_cfg.proximity_enabled ~= 0

	if not enabled then
		self._prox_data = {}
		return
	end

	local radius = (type(s_cfg) == "table" and type(s_cfg.proximity_radius) == "number") and s_cfg.proximity_radius or 15

	self._prox_data = ProximityScan.scan(player_unit, radius, s_cfg)
end

HudElementDivisionHUD._update_proximity_widgets = function(self, widgets, opacity, dt)
	ProximitySlotsWidget.update(
		self,
		widgets,
		opacity,
		dt,
		ProximityScan,
		RIGHT_SLOT_ICON_FALLBACK,
		resolve_stimm_slot_main_argb_255,
		is_valid_argb_255,
		DIVISION_SLOT_COUNTER_TEXT_COLOR_DEFAULT
	)
end

HudElementDivisionHUD._update_tactical_advisor_scan = function(self, player_unit, dt)
	local local_player = Managers.player and Managers.player.local_player and Managers.player:local_player(1)

	if tactical_advisor_suppressed(local_player, player_unit) then
		self._tactical_advisor_scan_timer = 0
		self._tactical_advisor_data = {}
		self._tactical_advisor_alert_state = {}

		return
	end

	self._tactical_advisor_scan_timer = (self._tactical_advisor_scan_timer or 0) + dt

	if self._tactical_advisor_scan_timer < TACTICAL_ADVISOR_SCAN_INTERVAL then
		return
	end

	self._tactical_advisor_scan_timer = 0

	local tactical_advisor_runtime = mod.tactical_advisor_runtime or TacticalAdvisorRuntime

	if tactical_advisor_runtime and type(tactical_advisor_runtime.scan) == "function" then
		self._tactical_advisor_data = tactical_advisor_runtime.scan(player_unit)
	else
		self._tactical_advisor_data = {}
	end

	self:_update_tactical_advisor_alerts(self._tactical_advisor_data)
end

HudElementDivisionHUD._update_tactical_advisor_alerts = function(self, tactical_advisor_data)
	self._tactical_advisor_alert_state = self._tactical_advisor_alert_state or {}

	local alert_state = self._tactical_advisor_alert_state

	if type(tactical_advisor_data) ~= "table" or tactical_advisor_data.active ~= true then
		table.clear(alert_state)

		return
	end

	if type(mod.alerts_enqueue_strip_body) ~= "function" then
		return
	end

	local gt = tactical_advisor_alert_gameplay_time()

	if type(gt) ~= "number" or gt ~= gt then
		return
	end

	local strip_label = localize_non_empty("tactical_advisor_alert_strip") or "Tactical advisor"
	local proximity_data = self._prox_data

	for i = 1, #TACTICAL_ADVISOR_ALERT_CONFIG do
		local config = TACTICAL_ADVISOR_ALERT_CONFIG[i]
		local block_key = config.block_key
		local block = tactical_advisor_data[block_key]
		local active = block and block.active == true

		if active and not alert_state[block_key] and read_mod_bool_setting(config.setting_id, true) then
			local message_key = tactical_advisor_alert_message_key(config, block, proximity_data)
			local body_text = localize_non_empty(message_key)

			if body_text then
				mod.alerts_enqueue_strip_body(
					strip_label,
					body_text,
					gt,
					"tactical_advisor",
					{ instance_id = "tactical_advisor:" .. block_key }
				)
			end
		end

		alert_state[block_key] = active == true
	end
end

HudElementDivisionHUD._update_ability_bar = function(self, player_unit, widget, opacity, dt)
	local cooldown_state, effect_active = CombatAbilityBar.update(player_unit, widget, opacity, Definitions, COMBAT_ABILITY_TYPE)

	AbilityIconWidget.update(self, player_unit, opacity, dt, cooldown_state, effect_active)
end

HudElementDivisionHUD._set_all_visible = function(self, visible)
	local widgets = self._widgets_by_name
	local skip_init_hide = Definitions.STAMINA_DODGE_DRAW_LAYER_WIDGETS

	for name, widget in pairs(widgets) do
		if widget.content and not skip_init_hide[name] and name ~= "stamina_nodge" then
			widget.content.visible = visible
		end
	end
end

HudElementDivisionHUD._draw_widgets = function(self, dt, t, input_service, ui_renderer, render_settings)
	local s_vis = mod._settings
	local _, pu_draw = GameFlowContext.local_player_alive_unit()

	if not AutoSwitchHud.effective_hud_visible(s_vis, pu_draw, DivisionHUDSettingsDefaults) then
		return
	end

	local skip = Definitions.STAMINA_DODGE_DRAW_LAYER_WIDGETS
	local widgets = self._widgets
	local n_widgets = #widgets

	for i = 1, n_widgets do
		local widget = widgets[i]

		if not skip[widget.name] then
			UIWidget.draw(widget, ui_renderer)
		end
	end

	local s_st = mod._settings
	local show_stamina = s_st and s_st.show_stamina_bar

	if (show_stamina ~= false and show_stamina ~= 0) and not self._danger_zone_active then
		StaminaDodgeWidget.draw(self, dt, t, input_service, ui_renderer, render_settings)
	end

	ToughnessHealthWidget.draw(self, dt, t, input_service, ui_renderer, render_settings)

	local s_buffs_d = mod._settings
	local buffs_enabled_d = type(s_buffs_d) ~= "table" or (s_buffs_d.buff_rows_enabled ~= false and s_buffs_d.buff_rows_enabled ~= 0)

	if buffs_enabled_d then
		DivisionBuffs.draw(self, dt, t, input_service, ui_renderer, render_settings)
	end
end

HudElementDivisionHUD.draw = function(self, dt, t, ui_renderer, render_settings, input_service)
	HudElementDivisionHUD.super.draw(self, dt, t, ui_renderer, render_settings, input_service)
end

HudElementDivisionHUD.destroy = function(self, ui_renderer)
	self:_reset_dynamic_offset_state()

	DangerZoneWidget.destroy(self)
	EnemyTargetWidget.destroy(self)
	ExpeditionSalvageWidget.destroy(self)
	StaminaDodgeWidget.destroy(self, ui_renderer)
	ToughnessHealthWidget.destroy(self, ui_renderer)
	DivisionBuffs.destroy(self, ui_renderer)
	ProximitySlotsWidget.destroy(self, ui_renderer)
	AbilityIconWidget.destroy(self)

	HudElementDivisionHUD.super.destroy(self, ui_renderer)
end

return HudElementDivisionHUD
