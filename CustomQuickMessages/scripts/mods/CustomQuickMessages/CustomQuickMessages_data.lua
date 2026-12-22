local mod = get_mod("CustomQuickMessages")
local ChatSettings = require("scripts/ui/constant_elements/elements/chat/constant_element_chat_settings")

local MESSAGE_SLOT_MIN = 1
local MESSAGE_SLOT_MAX = 50
local MESSAGE_MAX_LENGTH = ChatSettings.message_limit_in_characters

local function get_message_slot_count()
	local saved_count = mod:get("message_slot_count")

	if type(saved_count) == "number" then
		return math.clamp(math.floor(saved_count), MESSAGE_SLOT_MIN, MESSAGE_SLOT_MAX)
	end

	return MESSAGE_SLOT_MIN
end

local function build_message_groups()
	local widgets = {}
	local slot_count = get_message_slot_count()
	local status_text = mod:localize("message_slots_status", slot_count, MESSAGE_SLOT_MAX)

	if type(status_text) ~= "string" then
		status_text = tostring(slot_count) .. " / " .. tostring(MESSAGE_SLOT_MAX)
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
