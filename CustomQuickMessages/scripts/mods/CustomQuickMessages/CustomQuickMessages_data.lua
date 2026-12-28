local mod = get_mod("CustomQuickMessages")
local ChatSettings = require("scripts/ui/constant_elements/elements/chat/constant_element_chat_settings")

local MESSAGE_SLOT_MIN = 1
local MESSAGE_SLOT_MAX = 50
local MESSAGE_MAX_LENGTH = ChatSettings.message_limit_in_characters
local VANILLA_WHEEL_OPTION_COUNT = 7
local WHEEL_SLOT_MAX = 12
local WHEEL_CUSTOM_MAX = WHEEL_SLOT_MAX - VANILLA_WHEEL_OPTION_COUNT
local WHEEL_ICON_DEFAULT = "human_positive"

local function wheel_icon_options()
	return {
		{ text = "wheel_icon_human_positive", value = "human_positive" },
		{ text = "wheel_icon_human_negative", value = "human_negative" },
		{ text = "wheel_icon_ammunition", value = "ammunition" },
		{ text = "wheel_icon_artillery_strike", value = "artillery_strike" },
		{ text = "wheel_icon_interaction_attention", value = "interaction_attention" },
		{ text = "wheel_icon_barber", value = "barber" },
		{ text = "wheel_icon_barrel_explosive", value = "barrel_explosive" },
		{ text = "wheel_icon_big_fn_grenade", value = "big_fn_grenade" },
		{ text = "wheel_icon_contracts", value = "contracts" },
		{ text = "wheel_icon_cosmetics_store", value = "cosmetics_store" },
		{ text = "wheel_icon_credits_store", value = "credits_store" },
		{ text = "wheel_icon_interaction_enemy", value = "interaction_enemy" },
		{ text = "wheel_icon_enemy_priority", value = "enemy_priority" },
		{ text = "wheel_icon_environment_alert", value = "environment_alert" },
		{ text = "wheel_icon_environment_generic", value = "environment_generic" },
		{ text = "wheel_icon_expeditions", value = "expeditions" },
		{ text = "wheel_icon_expeditions_death", value = "expeditions_death" },
		{ text = "wheel_icon_expeditions_loot", value = "expeditions_loot" },
		{ text = "wheel_icon_expeditions_salvage", value = "expeditions_salvage" },
		{ text = "wheel_icon_expeditions_zone", value = "expeditions_zone" },
		{ text = "wheel_icon_forge", value = "forge" },
		{ text = "wheel_icon_grenade", value = "grenade" },
		{ text = "wheel_icon_havoc", value = "havoc" },
		{ text = "wheel_icon_help", value = "help" },
		{ text = "wheel_icon_hud_help", value = "hud_help" },
		{ text = "wheel_icon_inbox", value = "inbox" },
		{ text = "wheel_icon_landmine_explosive", value = "landmine_explosive" },
		{ text = "wheel_icon_landmine_fire", value = "landmine_fire" },
		{ text = "wheel_icon_landmine_shock", value = "landmine_shock" },
		{ text = "wheel_icon_interaction_location", value = "interaction_location" },
		{ text = "wheel_icon_mission_board", value = "mission_board" },
		{ text = "wheel_icon_objective_main", value = "objective_main" },
		{ text = "wheel_icon_objective_secondary", value = "objective_secondary" },
		{ text = "wheel_icon_objective_side", value = "objective_side" },
		{ text = "wheel_icon_path_of_trust", value = "path_of_trust" },
		{ text = "wheel_icon_penances", value = "penances" },
		{ text = "wheel_icon_pocketable_ammo", value = "pocketable_ammo" },
		{ text = "wheel_icon_pocketable_corrupted_auspex_scanner", value = "pocketable_corrupted_auspex_scanner" },
		{ text = "wheel_icon_pocketable_default", value = "pocketable_default" },
		{ text = "wheel_icon_pocketable_medkit", value = "pocketable_medkit" },
		{ text = "wheel_icon_pocketable_syringe_ability", value = "pocketable_syringe_ability" },
		{ text = "wheel_icon_pocketable_syringe_corruption", value = "pocketable_syringe_corruption" },
		{ text = "wheel_icon_pocketable_syringe_power", value = "pocketable_syringe_power" },
		{ text = "wheel_icon_pocketable_syringe_speed", value = "pocketable_syringe_speed" },
		{ text = "wheel_icon_premium_store", value = "premium_store" },
		{ text = "wheel_icon_respawn", value = "respawn" },
		{ text = "wheel_icon_resupply", value = "resupply" },
		{ text = "wheel_icon_speak", value = "speak" },
		{ text = "wheel_icon_time", value = "time" },
		{ text = "wheel_icon_time_syringe", value = "time_syringe" },
		{ text = "wheel_icon_training_grounds", value = "training_grounds" },
		{ text = "wheel_icon_valkyrie_hover", value = "valkyrie_hover" },
		{ text = "wheel_icon_valkyrie_payload", value = "valkyrie_payload" },
		{ text = "wheel_icon_void_shield", value = "void_shield" },
	}
end

local function get_message_slot_count()
	local saved_count = mod:get("message_slot_count")

	if type(saved_count) == "number" then
		return math.clamp(math.floor(saved_count), MESSAGE_SLOT_MIN, MESSAGE_SLOT_MAX)
	end

	return MESSAGE_SLOT_MIN
end

local function radial_checkbox_enabled_count()
	local enabled_count = 0
	local slot_count = get_message_slot_count()

	for slot_index = 1, slot_count do
		if mod:get("message_radial_" .. slot_index) == true then
			enabled_count = enabled_count + 1
		end
	end

	return enabled_count
end

local function build_message_groups()
	local widgets = {}
	local slot_count = get_message_slot_count()
	local radial_count = radial_checkbox_enabled_count()
	local status_text = mod:localize("message_slots_status", slot_count, MESSAGE_SLOT_MAX)
	local radial_status_text = mod:localize("message_radial_status", radial_count, WHEEL_CUSTOM_MAX)

	if type(status_text) ~= "string" then
		status_text = tostring(slot_count) .. " / " .. tostring(MESSAGE_SLOT_MAX)
	end

	if type(radial_status_text) ~= "string" then
		radial_status_text = tostring(radial_count) .. " / " .. tostring(WHEEL_CUSTOM_MAX)
	end

	widgets[#widgets + 1] = {
		setting_id = "message_slots_status",
		type = "group",
		localize = false,
		title = status_text,
		sub_widgets = {
			{
				setting_id = "message_slots_status_anchor",
				type = "button",
				localize = false,
				title = "",
				button_text = "",
				button_trigger = "pressed",
				function_name = "message_slots_status_anchor",
			},
		},
	}

	widgets[#widgets + 1] = {
		setting_id = "message_radial_status",
		type = "group",
		localize = false,
		title = radial_status_text,
		sub_widgets = {
			{
				setting_id = "message_radial_status_anchor",
				type = "button",
				localize = false,
				title = "",
				button_text = "",
				button_trigger = "pressed",
				function_name = "message_slots_status_anchor",
			},
		},
	}

	for slot_index = 1, slot_count do
		widgets[#widgets + 1] = {
			setting_id = "message_group_" .. slot_index,
			type = "group",
			title = "message_group_" .. slot_index,
			sub_widgets = {
				{
					setting_id = "message_" .. slot_index,
					type = "text",
					default_value = "",
					title = "message_" .. slot_index,
					placeholder_text = "message_placeholder",
					max_length = MESSAGE_MAX_LENGTH,
				},
				{
					setting_id = "message_hotkey_" .. slot_index,
					type = "keybind",
					default_value = {},
					title = "message_hotkey_" .. slot_index,
					keybind_trigger = "pressed",
					keybind_type = "function_call",
					function_name = "send_message_" .. slot_index,
				},
				{
					setting_id = "message_radial_" .. slot_index,
					type = "checkbox",
					default_value = false,
					title = "message_radial_" .. slot_index,
				},
				{
					setting_id = "message_icon_" .. slot_index,
					type = "dropdown",
					default_value = WHEEL_ICON_DEFAULT,
					title = "message_icon_" .. slot_index,
					options = wheel_icon_options(),
				},
			},
		}
	end

	widgets[#widgets + 1] = {
		setting_id = "message_slots_controls",
		type = "group",
		title = "message_slots_controls",
		sub_widgets = {
			{
				setting_id = "add_message_slot",
				type = "button",
				title = "add_message_slot",
				button_text = "add_message_slot_button",
				button_trigger = "pressed",
				function_name = "add_message_slot",
			},
		},
	}

	if slot_count > MESSAGE_SLOT_MIN then
		widgets[#widgets].sub_widgets[#widgets[#widgets].sub_widgets + 1] = {
			setting_id = "remove_message_slot",
			type = "button",
			title = "remove_message_slot",
			button_text = "remove_message_slot_button",
			button_trigger = "pressed",
			function_name = "remove_message_slot",
		}
	end

	widgets[#widgets].sub_widgets[#widgets[#widgets].sub_widgets + 1] = {
		setting_id = "reset_wheel_order",
		type = "button",
		title = "reset_wheel_order",
		button_text = "reset_wheel_order_button",
		button_trigger = "pressed",
		function_name = "reset_wheel_order",
	}

	return widgets
end

return {
	name = mod:localize("mod_name"),
	description = mod:localize("mod_description"),
	is_togglable = true,
	options = {
		widgets = build_message_groups(),
	},
}
