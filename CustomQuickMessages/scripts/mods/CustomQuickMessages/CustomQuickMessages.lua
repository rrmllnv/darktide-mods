local mod = get_mod("CustomQuickMessages")

local ChatManagerConstants = require("scripts/foundation/managers/chat/chat_manager_constants")

local MESSAGE_SLOT_MIN = 1
local MESSAGE_SLOT_MAX = 50
local OPTIONS_DATA_PATH = "CustomQuickMessages/scripts/mods/CustomQuickMessages/CustomQuickMessages_data"
local scroll_to_bottom_after_refresh = false

local function message_setting_id(slot_index)
	return "message_" .. slot_index
end

local function hotkey_setting_id(slot_index)
	return "message_hotkey_" .. slot_index
end

local function get_message_slot_count()
	local saved_count = mod:get("message_slot_count")

	if type(saved_count) == "number" then
		return math.clamp(math.floor(saved_count), MESSAGE_SLOT_MIN, MESSAGE_SLOT_MAX)
	end

	return MESSAGE_SLOT_MIN
end

local function ensure_message_slot_count()
	local slot_count = get_message_slot_count()

	if mod:get("message_slot_count") ~= slot_count then
		mod:set("message_slot_count", slot_count)
	end

	return slot_count
end

local function scrub_chat_message(text)
	local scrubbed_text

	while text ~= scrubbed_text do
		text = scrubbed_text or text
		scrubbed_text = string.gsub(text, "{#.-}", "")
	end

	scrubbed_text = string.gsub(scrubbed_text, "{#.-$", "")

	return scrubbed_text
end

local function get_chat_channel_handle()
	if not Managers or not Managers.chat then
		return nil
	end

	local chat_manager = Managers.chat
	local channels = chat_manager:connected_chat_channels()
	local channel_handle = nil

	if channels then
		for handle, channel in pairs(channels) do
			if channel.tag == ChatManagerConstants.ChannelTag.MISSION then
				channel_handle = handle

				break
			end
		end
	end

	if not channel_handle then
		local sessions = chat_manager:sessions()

		if sessions then
			channel_handle = next(sessions)
		end
	end

	return channel_handle
end

local function send_chat_message(message)
	if not message or message == "" or not string.match(message, "%S") then
		return false
	end

	if not Managers or not Managers.chat or not Managers.ui then
		return false
	end

	if Managers.ui:chat_using_input() then
		return false
	end

	local channel_handle = get_chat_channel_handle()

	if not channel_handle then
		return false
	end

	local chat_manager = Managers.chat
	local scrubbed_message = scrub_chat_message(message)

	if not scrubbed_message or scrubbed_message == "" or not string.match(scrubbed_message, "%S") then
		return false
	end

	if chat_manager.send_channel_message then
		chat_manager:send_channel_message(channel_handle, scrubbed_message)

		return true
	end

	return false
end

local function send_slot_message(slot_index)
	if not mod:is_enabled() then
		return
	end

	if slot_index > get_message_slot_count() then
		return
	end

	local message = mod:get(message_setting_id(slot_index))

	if type(message) ~= "string" then
		return
	end

	send_chat_message(message)
end

for slot_index = 1, MESSAGE_SLOT_MAX do
	mod["send_message_" .. slot_index] = function()
		send_slot_message(slot_index)
	end
end

local function unregister_slot_keybind(slot_index)
	local dmf = get_mod("DMF")

	if dmf and dmf.add_mod_keybind then
		dmf.add_mod_keybind(mod, hotkey_setting_id(slot_index), {})
	end
end

local function replace_mod_options_widgets()
	local dmf = get_mod("DMF")
	local mod_data = mod:io_dofile(OPTIONS_DATA_PATH)
	local widgets_data = dmf and dmf.options_widgets_data

	if not dmf or not widgets_data or not mod_data or not mod_data.options then
		return false
	end

	for i = #widgets_data, 1, -1 do
		local header = widgets_data[i] and widgets_data[i][1]

		if header and header.mod_name == mod:get_name() then
			table.remove(widgets_data, i)
		end
	end

	dmf.initialize_mod_options(mod, mod_data.options)

	return true
end

local function hide_status_anchor(view)
	local category_name = mod:get_readable_name()
	local templates = view._options_templates and view._options_templates.settings
	local hidden_changed = false

	if templates then
		for i = 1, #templates do
			local template = templates[i]

			if template.setting_id == "message_slots_status_anchor" and template.hidden ~= true then
				template.hidden = true
				hidden_changed = true
			end
		end
	end

	if hidden_changed and view._selected_category == category_name and view._selected_category_entry then
		view:present_category_widgets(category_name, view._selected_category_entry)
	end
end

local function scroll_settings_to_bottom(view)
	local grid = view and view._settings_content_grid

	if not grid then
		return
	end

	local scroll_length = grid:scroll_length()

	if scroll_length > 0 then
		grid:set_scrollbar_progress(1)
		grid:_update_scroll_progress(true)
	end
end

local function refresh_open_options_view()
	local ui_manager = Managers.ui
	local view = ui_manager and ui_manager:view_instance("dmf_options_view")

	if not view or not view._options_templates then
		return
	end

	local dmf = get_mod("DMF")

	view._options_templates.settings = {}
	view._options_templates.categories = {}
	dmf:create_mod_options_settings(view._options_templates)
	dmf:update_mod_options_visibility(view._options_templates)
	view._validation_mapping = view:_map_validations(view._options_templates)
	view:_setup_settings_config(view._options_templates)
	view:_setup_category_config(view._options_templates)

	local category_name = mod:get_readable_name()
	local category_entry = view._categories_by_display_name and view._categories_by_display_name[category_name]

	if category_entry then
		view:present_category_widgets(category_name, category_entry)
	end

	hide_status_anchor(view)

	if scroll_to_bottom_after_refresh then
		scroll_settings_to_bottom(view)
	end
end

local function rebuild_message_slots()
	scroll_to_bottom_after_refresh = true

	if replace_mod_options_widgets() then
		refresh_open_options_view()
	end
end

mod.add_message_slot = function()
	local slot_count = ensure_message_slot_count()

	if slot_count >= MESSAGE_SLOT_MAX then
		return
	end

	mod:set("message_slot_count", slot_count + 1)
	rebuild_message_slots()
end

mod.message_slots_status_anchor = function()
end

mod:hook_safe(CLASS.BaseView, "update", function(self)
	if self.view_name == "dmf_options_view" then
		hide_status_anchor(self)

		if scroll_to_bottom_after_refresh then
			scroll_settings_to_bottom(self)
			scroll_to_bottom_after_refresh = false
		end
	end
end)

mod.remove_message_slot = function()
	local slot_count = ensure_message_slot_count()

	if slot_count <= MESSAGE_SLOT_MIN then
		return
	end

	unregister_slot_keybind(slot_count)
	mod:set("message_slot_count", slot_count - 1)
	rebuild_message_slots()
end

ensure_message_slot_count()
