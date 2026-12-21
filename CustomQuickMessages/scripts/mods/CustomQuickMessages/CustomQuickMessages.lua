local mod = get_mod("CustomQuickMessages")

local ChatManagerConstants = require("scripts/foundation/managers/chat/chat_manager_constants")

local MESSAGE_SLOT_COUNT = 9

local function message_setting_id(slot_index)
	return "message_" .. slot_index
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

	local message = mod:get(message_setting_id(slot_index))

	if type(message) ~= "string" then
		return
	end

	send_chat_message(message)
end

for slot_index = 1, MESSAGE_SLOT_COUNT do
	mod["send_message_" .. slot_index] = function()
		send_slot_message(slot_index)
	end
end
