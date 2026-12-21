local mod = get_mod("CustomQuickMessages")
local ChatSettings = require("scripts/ui/constant_elements/elements/chat/constant_element_chat_settings")

local MESSAGE_SLOT_COUNT = 9
local MESSAGE_MAX_LENGTH = ChatSettings.message_limit_in_characters

local function build_message_groups()
	local widgets = {}

	for slot_index = 1, MESSAGE_SLOT_COUNT do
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
