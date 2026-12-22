local localization = {
	mod_name = {
		en = "Custom Quick Messages",
		ru = "Custom Quick Messages",
	},
	mod_description = {
		en = "Lets you write your own chat messages and send each one with a hotkey.",
		ru = "Позволяет написать свои сообщения в чат и отправлять каждое по горячей клавише.",
	},
	message_placeholder = {
		en = "Write your message",
		ru = "Напишите своё сообщение",
	},
	message_slots_controls = {
		en = "Message slots",
		ru = "Слоты сообщений",
	},
	add_message_slot = {
		en = "Add message",
		ru = "Добавить сообщение",
	},
	add_message_slot_button = {
		en = "Add",
		ru = "Добавить",
	},
	remove_message_slot = {
		en = "Remove last message",
		ru = "Удалить последнее сообщение",
	},
	remove_message_slot_button = {
		en = "Remove",
		ru = "Удалить",
	},
	message_slots_status = {
		en = "Added slots %d of %d",
		ru = "Добавлено слотов %d из %d",
	},
}

for slot_index = 1, 50 do
	localization["message_group_" .. slot_index] = {
		en = "Message " .. slot_index,
		ru = "Сообщение " .. slot_index,
	}
	localization["message_" .. slot_index] = {
		en = "Message text " .. slot_index,
		ru = "Текст сообщения " .. slot_index,
	}
	localization["message_hotkey_" .. slot_index] = {
		en = "Send message " .. slot_index,
		ru = "Отправить сообщение " .. slot_index,
	}
end

return localization
