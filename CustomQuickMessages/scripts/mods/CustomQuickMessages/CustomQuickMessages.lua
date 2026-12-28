local mod = get_mod("CustomQuickMessages")

local ChatManagerConstants = require("scripts/foundation/managers/chat/chat_manager_constants")

local MESSAGE_SLOT_MIN = 1
local MESSAGE_SLOT_MAX = 50
local VANILLA_WHEEL_SLOTS = 8
local VANILLA_WHEEL_OPTION_COUNT = 7
local WHEEL_SLOT_MAX = 12
local WHEEL_CUSTOM_MAX = WHEEL_SLOT_MAX - VANILLA_WHEEL_OPTION_COUNT
local WHEEL_ICON_DEFAULT = "human_positive"
local WHEEL_ICON_MATERIALS = {
	ammunition = "content/ui/materials/hud/interactions/icons/ammunition",
	artillery_strike = "content/ui/materials/hud/interactions/icons/artillery_strike",
	interaction_attention = "content/ui/materials/hud/interactions/icons/attention",
	barber = "content/ui/materials/hud/interactions/icons/barber",
	barrel_explosive = "content/ui/materials/hud/interactions/icons/barrel_explosive",
	big_fn_grenade = "content/ui/materials/hud/interactions/icons/big_fn_grenade",
	contracts = "content/ui/materials/hud/interactions/icons/contracts",
	cosmetics_store = "content/ui/materials/hud/interactions/icons/cosmetics_store",
	credits_store = "content/ui/materials/hud/interactions/icons/credits_store",
	interaction_enemy = "content/ui/materials/hud/interactions/icons/enemy",
	enemy_priority = "content/ui/materials/hud/interactions/icons/enemy_priority",
	environment_alert = "content/ui/materials/hud/interactions/icons/environment_alert",
	environment_generic = "content/ui/materials/hud/interactions/icons/environment_generic",
	expeditions = "content/ui/materials/hud/interactions/icons/expeditions",
	expeditions_death = "content/ui/materials/hud/interactions/icons/expeditions_death",
	expeditions_loot = "content/ui/materials/hud/interactions/icons/expeditions_loot",
	expeditions_salvage = "content/ui/materials/hud/interactions/icons/expeditions_salvage",
	expeditions_zone = "content/ui/materials/hud/interactions/icons/expeditions_zone",
	forge = "content/ui/materials/hud/interactions/icons/forge",
	grenade = "content/ui/materials/hud/interactions/icons/grenade",
	havoc = "content/ui/materials/hud/interactions/icons/havoc",
	help = "content/ui/materials/hud/interactions/icons/help",
	hud_help = "content/ui/materials/hud/interactions/icons/hud_help",
	inbox = "content/ui/materials/hud/interactions/icons/inbox",
	landmine_explosive = "content/ui/materials/hud/interactions/icons/landmine_explosive",
	landmine_fire = "content/ui/materials/hud/interactions/icons/landmine_fire",
	landmine_shock = "content/ui/materials/hud/interactions/icons/landmine_shock",
	interaction_location = "content/ui/materials/hud/interactions/icons/location",
	mission_board = "content/ui/materials/hud/interactions/icons/mission_board",
	objective_main = "content/ui/materials/hud/interactions/icons/objective_main",
	objective_secondary = "content/ui/materials/hud/interactions/icons/objective_secondary",
	objective_side = "content/ui/materials/hud/interactions/icons/objective_side",
	path_of_trust = "content/ui/materials/hud/interactions/icons/path_of_trust",
	penances = "content/ui/materials/hud/interactions/icons/penances",
	pocketable_ammo = "content/ui/materials/hud/interactions/icons/pocketable_ammo",
	pocketable_corrupted_auspex_scanner = "content/ui/materials/hud/interactions/icons/pocketable_corrupted_auspex_scanner",
	pocketable_default = "content/ui/materials/hud/interactions/icons/pocketable_default",
	pocketable_medkit = "content/ui/materials/hud/interactions/icons/pocketable_medkit",
	pocketable_syringe_ability = "content/ui/materials/hud/interactions/icons/pocketable_syringe_ability",
	pocketable_syringe_corruption = "content/ui/materials/hud/interactions/icons/pocketable_syringe_corruption",
	pocketable_syringe_power = "content/ui/materials/hud/interactions/icons/pocketable_syringe_power",
	pocketable_syringe_speed = "content/ui/materials/hud/interactions/icons/pocketable_syringe_speed",
	premium_store = "content/ui/materials/hud/interactions/icons/premium_store",
	respawn = "content/ui/materials/hud/interactions/icons/respawn",
	resupply = "content/ui/materials/hud/interactions/icons/resupply",
	speak = "content/ui/materials/hud/interactions/icons/speak",
	time = "content/ui/materials/hud/interactions/icons/time",
	time_syringe = "content/ui/materials/hud/interactions/icons/time_syringe",
	training_grounds = "content/ui/materials/hud/interactions/icons/training_grounds",
	valkyrie_hover = "content/ui/materials/hud/interactions/icons/valkyrie_hover",
	valkyrie_payload = "content/ui/materials/hud/interactions/icons/valkyrie_payload",
	void_shield = "content/ui/materials/hud/interactions/icons/void_shield",
}
local WHEEL_ICON_BASE_MATERIAL = "content/ui/materials/base/ui_default_base"
local WHEEL_ICON_PACKAGE_REFERENCE = "CustomQuickMessages"
local WHEEL_ICON_TEXTURES = {
	human_negative = "content/ui/textures/icons/emotes/human_negative",
	human_positive = "content/ui/textures/icons/emotes/human_positive",
}
local wheel_icon_package_load_ids = {}
local WHEEL_ICON_SIZE = 128
local WHEEL_SLICE_WIDTH = 190
local WHEEL_SLICE_HEIGHT = 140
local WHEEL_LINE_WIDTH = 190
local WHEEL_LINE_HEIGHT = 140
local OPTIONS_DATA_PATH = "CustomQuickMessages/scripts/mods/CustomQuickMessages/CustomQuickMessages_data"
local scroll_to_bottom_after_refresh = false
local vanilla_wheel_options = nil
local HudElementSmartTaggingSettings = nil
local HudElementSmartTaggingDefinitions = nil

local function message_setting_id(slot_index)
	return "message_" .. slot_index
end

local function hotkey_setting_id(slot_index)
	return "message_hotkey_" .. slot_index
end

local function radial_setting_id(slot_index)
	return "message_radial_" .. slot_index
end

local function icon_setting_id(slot_index)
	return "message_icon_" .. slot_index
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
		if mod:get(radial_setting_id(slot_index)) == true then
			enabled_count = enabled_count + 1
		end
	end

	return enabled_count
end

local function ensure_message_slot_count()
	local slot_count = get_message_slot_count()

	if mod:get("message_slot_count") ~= slot_count then
		mod:set("message_slot_count", slot_count)
	end

	return slot_count
end

local function wheel_display_name(slot_index)
	return "cqm_wheel_message_" .. slot_index
end

local function wheel_icon_id(slot_index)
	local icon_id = mod:get(icon_setting_id(slot_index))

	if type(icon_id) ~= "string" then
		return WHEEL_ICON_DEFAULT
	end

	if WHEEL_ICON_MATERIALS[icon_id] or WHEEL_ICON_TEXTURES[icon_id] then
		return icon_id
	end

	return WHEEL_ICON_DEFAULT
end

local function wheel_icon_material(slot_index)
	local icon_id = wheel_icon_id(slot_index)

	if WHEEL_ICON_TEXTURES[icon_id] then
		return WHEEL_ICON_BASE_MATERIAL
	end

	return WHEEL_ICON_MATERIALS[icon_id]
end

local function wheel_icon_texture(slot_index)
	return WHEEL_ICON_TEXTURES[wheel_icon_id(slot_index)]
end

local function on_wheel_icon_package_loaded()
	if not mod:is_enabled() then
		return
	end

	if mod.refresh_communication_wheel then
		mod.refresh_communication_wheel()
	end
end

local function ensure_wheel_icon_packages_loaded()
	local package_manager = Managers.package

	if not mod:is_enabled() then
		return
	end

	if not package_manager or type(package_manager.load) ~= "function" then
		return
	end

	for _, texture_path in pairs(WHEEL_ICON_TEXTURES) do
		if not wheel_icon_package_load_ids[texture_path] then
			local can_load = true

			if Application and type(Application.can_get_resource) == "function" then
				can_load = Application.can_get_resource("package", texture_path)
			end

			if can_load then
				local ok, load_id = pcall(function()
					return package_manager:load(texture_path, WHEEL_ICON_PACKAGE_REFERENCE, on_wheel_icon_package_loaded, true)
				end)

				if ok and load_id then
					wheel_icon_package_load_ids[texture_path] = load_id
				end
			end
		end
	end
end

local function release_wheel_icon_packages()
	local package_manager = Managers.package

	if package_manager and type(package_manager.release) == "function" then
		for texture_path, load_id in pairs(wheel_icon_package_load_ids) do
			if load_id then
				pcall(function()
					package_manager:release(load_id)
				end)
			end

			wheel_icon_package_load_ids[texture_path] = nil
		end
	else
		for texture_path in pairs(wheel_icon_package_load_ids) do
			wheel_icon_package_load_ids[texture_path] = nil
		end
	end
end

local function radial_message_slots()
	local slots = {}
	local slot_count = get_message_slot_count()

	if not mod:is_enabled() then
		return slots
	end

	for slot_index = 1, slot_count do
		local message = mod:get(message_setting_id(slot_index))
		local add_to_wheel = mod:get(radial_setting_id(slot_index)) == true

		if add_to_wheel and type(message) == "string" and string.match(message, "%S") then
			slots[#slots + 1] = slot_index

			if #slots >= WHEEL_CUSTOM_MAX then
				break
			end
		end
	end

	return slots
end

local function default_wheel_order(source_options)
	local order = {}
	local custom_slots = radial_message_slots()

	if source_options then
		for i = 1, #source_options do
			order[#order + 1] = source_options[i].display_name
		end
	end

	for i = 1, #custom_slots do
		order[#order + 1] = "custom_" .. custom_slots[i]
	end

	return order
end

local function resolved_wheel_order(source_options)
	local default_order = default_wheel_order(source_options)
	local saved_order = mod:get("wheel_order")
	local available = {}
	local order = {}

	for i = 1, #default_order do
		available[default_order[i]] = true
	end

	if type(saved_order) == "table" then
		for i = 1, #saved_order do
			local option_id = saved_order[i]

			if type(option_id) == "string" and available[option_id] then
				order[#order + 1] = option_id
				available[option_id] = nil
			end
		end
	end

	for i = 1, #default_order do
		local option_id = default_order[i]

		if available[option_id] then
			order[#order + 1] = option_id
		end
	end

	return order, default_order
end

local function wheel_uses_custom_layout()
	return #radial_message_slots() > 0
end

local function communication_wheel_slot_count()
	local custom_slots = radial_message_slots()

	if #custom_slots == 0 then
		return VANILLA_WHEEL_SLOTS
	end

	return math.min(WHEEL_SLOT_MAX, VANILLA_WHEEL_OPTION_COUNT + #custom_slots)
end

local function wheel_visual_scale(slot_count)
	if slot_count <= VANILLA_WHEEL_SLOTS then
		return 1
	end

	return VANILLA_WHEEL_SLOTS / slot_count
end

local function apply_wheel_definition_sizes(definitions, slot_count)
	local definition = definitions and definitions.entry_widget_definition
	local style = definition and definition.style
	local scale = wheel_visual_scale(slot_count)

	if not style then
		return
	end

	if style.style_id_2 and style.style_id_2.size then
		style.style_id_2.size[1] = WHEEL_ICON_SIZE * scale
		style.style_id_2.size[2] = WHEEL_ICON_SIZE * scale
	end

	if style.style_id_3 and style.style_id_3.size then
		style.style_id_3.size[1] = WHEEL_LINE_WIDTH * scale
		style.style_id_3.size[2] = WHEEL_LINE_HEIGHT
	end

	if style.style_id_4 and style.style_id_4.size then
		style.style_id_4.size[1] = WHEEL_SLICE_WIDTH * scale
		style.style_id_4.size[2] = WHEEL_SLICE_HEIGHT
	end

	if style.style_id_5 and style.style_id_5.size then
		style.style_id_5.size[1] = WHEEL_SLICE_WIDTH * scale
		style.style_id_5.size[2] = WHEEL_SLICE_HEIGHT
	end
end

local function apply_wheel_widget_sizes(smart_tagging, slot_count)
	local entries = smart_tagging and smart_tagging._entries
	local scale = wheel_visual_scale(slot_count)

	if not entries then
		return
	end

	for i = 1, #entries do
		local widget = entries[i] and entries[i].widget
		local style = widget and widget.style

		if style then
			if style.style_id_2 and style.style_id_2.size then
				style.style_id_2.size[1] = WHEEL_ICON_SIZE * scale
				style.style_id_2.size[2] = WHEEL_ICON_SIZE * scale
			end

			if style.style_id_3 and style.style_id_3.size then
				style.style_id_3.size[1] = WHEEL_LINE_WIDTH * scale
				style.style_id_3.size[2] = WHEEL_LINE_HEIGHT
			end

			if style.style_id_4 and style.style_id_4.size then
				style.style_id_4.size[1] = WHEEL_SLICE_WIDTH * scale
				style.style_id_4.size[2] = WHEEL_SLICE_HEIGHT
			end

			if style.style_id_5 and style.style_id_5.size then
				style.style_id_5.size[1] = WHEEL_SLICE_WIDTH * scale
				style.style_id_5.size[2] = WHEEL_SLICE_HEIGHT
			end
		end
	end
end

local function apply_wheel_icon_textures(smart_tagging)
	local entries = smart_tagging and smart_tagging._entries

	if not entries then
		return
	end

	for i = 1, #entries do
		local entry = entries[i]
		local widget = entry and entry.widget
		local option = entry and entry.option
		local icon_style = widget and widget.style and widget.style.style_id_2
		local texture_path = option and option.icon_texture

		if icon_style then
			if type(texture_path) == "string" then
				icon_style.material_values = icon_style.material_values or {}
				icon_style.material_values.texture_map = texture_path
			else
				icon_style.material_values = nil
			end
		end
	end
end

local function build_custom_wheel_options()
	local options = {}
	local custom_slots = radial_message_slots()

	for i = 1, #custom_slots do
		local slot_index = custom_slots[i]

		options[i] = {
			display_name = wheel_display_name(slot_index),
			icon = wheel_icon_material(slot_index),
			icon_texture = wheel_icon_texture(slot_index),
			custom_quick_message_slot = slot_index,
		}
	end

	return options
end

local function build_wheel_options(source_options)
	local custom_options = build_custom_wheel_options()
	local options_by_id = {}
	local options = {}
	local order

	if not wheel_uses_custom_layout() then
		return source_options
	end

	for i = 1, #source_options do
		local option = table.clone(source_options[i])

		option.start_angle = nil
		options_by_id[option.display_name] = option
	end

	for i = 1, #custom_options do
		local option = custom_options[i]

		options_by_id["custom_" .. option.custom_quick_message_slot] = option
	end

	order = resolved_wheel_order(source_options)

	for i = 1, #order do
		local option = options_by_id[order[i]]

		if option then
			options[#options + 1] = option
		end
	end

	return options
end

local function save_wheel_order(order)
	mod:set("wheel_order", order)
end

local VANILLA_WHEEL_LAYOUT = {
	{
		display_name = "loc_communication_wheel_display_name_cheer",
		start_angle = -(math.pi / 8) * 3,
	},
	{
		display_name = "loc_communication_wheel_display_name_need_health",
	},
	{
		display_name = "loc_communication_wheel_display_name_thanks",
	},
	{
		display_name = "loc_communication_wheel_display_name_need_ammo",
	},
	{
		display_name = "loc_communication_wheel_display_name_enemy",
		start_angle = -(math.pi / 8) * 2,
	},
	{
		display_name = "loc_communication_wheel_display_name_location",
	},
	{
		display_name = "loc_communication_wheel_display_name_attention",
	},
}

local function is_vanilla_wheel_options(options)
	if type(options) ~= "table" or #options ~= VANILLA_WHEEL_OPTION_COUNT then
		return false
	end

	for i = 1, VANILLA_WHEEL_OPTION_COUNT do
		local option = options[i]
		local layout = VANILLA_WHEEL_LAYOUT[i]

		if type(option) ~= "table" or option.custom_quick_message_slot or option.display_name ~= layout.display_name or option.start_angle ~= layout.start_angle then
			return false
		end
	end

	return true
end

local function rebuild_vanilla_wheel_options(options)
	local options_by_name = {}
	local rebuilt_options = {}

	if type(options) ~= "table" then
		return nil
	end

	for i = 1, #options do
		local option = options[i]

		if type(option) == "table" and not option.custom_quick_message_slot and type(option.display_name) == "string" then
			options_by_name[option.display_name] = option
		end
	end

	for i = 1, VANILLA_WHEEL_OPTION_COUNT do
		local layout = VANILLA_WHEEL_LAYOUT[i]
		local option = options_by_name[layout.display_name]

		if not option then
			return nil
		end

		rebuilt_options[i] = table.clone(option)
		rebuilt_options[i].start_angle = layout.start_angle
	end

	return rebuilt_options
end

local function store_vanilla_wheel_options(options)
	local stored_options

	if vanilla_wheel_options and is_vanilla_wheel_options(vanilla_wheel_options) then
		return
	end

	if is_vanilla_wheel_options(options) then
		stored_options = {}

		for i = 1, #options do
			stored_options[i] = table.clone(options[i])
		end
	else
		stored_options = rebuild_vanilla_wheel_options(options)
	end

	if stored_options then
		vanilla_wheel_options = stored_options
	end
end

local function capture_vanilla_wheel_options(smart_tagging)
	local options = {}

	if not smart_tagging or not smart_tagging._entries then
		return
	end

	for i = 1, #smart_tagging._entries do
		local option = smart_tagging._entries[i] and smart_tagging._entries[i].option

		if option then
			options[#options + 1] = option
		end
	end

	store_vanilla_wheel_options(options)
end

mod.refresh_communication_wheel = function()
	ensure_wheel_icon_packages_loaded()

	local slot_count = communication_wheel_slot_count()
	local hud = Managers.ui and Managers.ui.get_hud and Managers.ui:get_hud()
	local smart_tagging = hud and hud.element and hud:element("HudElementSmartTagging")

	if HudElementSmartTaggingSettings then
		HudElementSmartTaggingSettings.wheel_slots = slot_count
	end

	if HudElementSmartTaggingDefinitions then
		apply_wheel_definition_sizes(HudElementSmartTaggingDefinitions, slot_count)
	end

	capture_vanilla_wheel_options(smart_tagging)

	if not smart_tagging or not vanilla_wheel_options then
		return
	end

	smart_tagging:_setup_entries(slot_count)
	apply_wheel_widget_sizes(smart_tagging, slot_count)
	smart_tagging:_populate_wheel(vanilla_wheel_options)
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
	local settings_data = view._settings_category_widgets and view._settings_category_widgets[category_name]
	local removed = false

	if not settings_data then
		return
	end

	for i = #settings_data, 1, -1 do
		local data = settings_data[i]
		local entry = data and data.entry
		local widget = data and data.widget

		if entry and entry.widget_type == "button" and entry.display_name == "" then
			if widget and widget.name then
				view:_unregister_widget_name(widget.name)
			end

			table.remove(settings_data, i)
			removed = true
		end
	end

	if removed and view._selected_category == category_name and view._selected_category_entry then
		view:present_category_widgets(category_name, view._selected_category_entry)
	end
end

local function radial_status_text()
	local status_text = mod:localize("message_radial_status", radial_checkbox_enabled_count(), WHEEL_CUSTOM_MAX)

	if type(status_text) ~= "string" then
		status_text = tostring(radial_checkbox_enabled_count()) .. " / " .. tostring(WHEEL_CUSTOM_MAX)
	end

	return status_text
end

local function is_radial_status_label(text)
	if type(text) ~= "string" then
		return false
	end

	for enabled_count = 0, MESSAGE_SLOT_MAX do
		if text == mod:localize("message_radial_status", enabled_count, WHEEL_CUSTOM_MAX) then
			return true
		end
	end

	return false
end

local function update_radial_status_text(view)
	local category_name = mod:get_readable_name()
	local settings_data = view._settings_category_widgets and view._settings_category_widgets[category_name]
	local status_text = radial_status_text()

	if not settings_data then
		return
	end

	for i = 1, #settings_data do
		local widget = settings_data[i] and settings_data[i].widget
		local entry = widget and widget.content and widget.content.entry
		local current_text = widget and widget.content and widget.content.text

		if widget and widget.type == "group_header" and (is_radial_status_label(current_text) or (entry and is_radial_status_label(entry.display_name))) then
			widget.content.text = status_text

			if entry then
				entry.display_name = status_text
			end
		end
	end
end

local function update_radial_checkbox_states(view)
	local category_name = mod:get_readable_name()
	local settings_data = view._settings_category_widgets and view._settings_category_widgets[category_name]
	local radial_title = mod:localize("message_radial_1")
	local enabled_count = radial_checkbox_enabled_count()
	local radial_index = 0

	if not settings_data or type(radial_title) ~= "string" then
		return
	end

	for i = 1, #settings_data do
		local widget = settings_data[i] and settings_data[i].widget
		local entry = widget and widget.content and widget.content.entry

		if widget and widget.type == "checkbox" and entry and entry.display_name == radial_title then
			radial_index = radial_index + 1

			local is_enabled = mod:get(radial_setting_id(radial_index)) == true
			local should_disable = not is_enabled and enabled_count >= WHEEL_CUSTOM_MAX

			entry.disabled = should_disable
			widget.content.disabled = should_disable
		end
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
	update_radial_checkbox_states(view)
	update_radial_status_text(view)

	if scroll_to_bottom_after_refresh then
		scroll_settings_to_bottom(view)
	end
end

local function rebuild_message_slots()
	scroll_to_bottom_after_refresh = true

	if replace_mod_options_widgets() then
		refresh_open_options_view()
	end

	mod.refresh_communication_wheel()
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

mod.reset_wheel_order = function()
	save_wheel_order({})
	mod.refresh_communication_wheel()
end

mod:hook_safe(CLASS.BaseView, "update", function(self)
	if self.view_name == "dmf_options_view" then
		hide_status_anchor(self)
		update_radial_checkbox_states(self)
		update_radial_status_text(self)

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

mod:hook_require("scripts/ui/hud/elements/smart_tagging/hud_element_smart_tagging_settings", function(settings)
	HudElementSmartTaggingSettings = settings
	settings.wheel_slots = communication_wheel_slot_count()
end)

mod:hook_require("scripts/ui/hud/elements/smart_tagging/hud_element_smart_tagging_definitions", function(definitions)
	HudElementSmartTaggingDefinitions = definitions
	apply_wheel_definition_sizes(definitions, communication_wheel_slot_count())
end)

mod:hook(CLASS.LocalizationManager, "localize", function(func, self, text_id, ...)
	local slot_index = type(text_id) == "string" and tonumber(string.match(text_id, "^cqm_wheel_message_(%d+)$"))

	if slot_index then
		local message = mod:get(message_setting_id(slot_index))

		if type(message) == "string" and message ~= "" then
			return message
		end
	end

	return func(self, text_id, ...)
end)

mod:hook("HudElementSmartTagging", "_populate_wheel", function(func, self, options)
	store_vanilla_wheel_options(options)

	local source_options = vanilla_wheel_options or options
	local slot_count = communication_wheel_slot_count()

	if HudElementSmartTaggingSettings then
		HudElementSmartTaggingSettings.wheel_slots = slot_count
	end

	if HudElementSmartTaggingDefinitions then
		apply_wheel_definition_sizes(HudElementSmartTaggingDefinitions, slot_count)
	end

	if self._entries and #self._entries ~= slot_count then
		self:_setup_entries(slot_count)
	end

	apply_wheel_widget_sizes(self, slot_count)
	ensure_wheel_icon_packages_loaded()

	local result = func(self, build_wheel_options(source_options))

	apply_wheel_icon_textures(self)

	return result
end)

local function finish_com_wheel_stop(self)
	local wheel_context = self._com_wheel_context

	if not wheel_context then
		return
	end

	wheel_context.input_start_time = nil
	wheel_context.is_double_tap = nil
	wheel_context.instant_drew = nil
	wheel_context.camera_still_on_tag = nil
	wheel_context.simultaneous_press = nil
end

mod:hook("HudElementSmartTagging", "_on_com_wheel_stop_callback", function(func, self, t, ui_renderer, render_settings, input_service)
	if self.destroyed then
		return
	end

	local wheel_hovered_entry = self._wheel_active and self:_is_wheel_entry_hovered(t)
	local option = wheel_hovered_entry and wheel_hovered_entry.option
	local slot_index = option and option.custom_quick_message_slot

	if wheel_uses_custom_layout() and (Mouse.button(1) == 1 or mod.dragged_index) then
		finish_com_wheel_stop(self)
		return
	end

	if slot_index then
		send_slot_message(slot_index)
		finish_com_wheel_stop(self)
		return
	end

	return func(self, t, ui_renderer, render_settings, input_service)
end)

mod:hook("HudElementSmartTagging", "_update_wheel_presentation", function(func, self, dt, t, ui_renderer, render_settings, input_service)
	local slot_count = self._entries and #self._entries or VANILLA_WHEEL_SLOTS

	if not wheel_uses_custom_layout() then
		return func(self, dt, t, ui_renderer, render_settings, input_service)
	end

	local screen_width, screen_height = RESOLUTION_LOOKUP.width, RESOLUTION_LOOKUP.height
	local scale = render_settings.scale
	local cursor = input_service and input_service:get("cursor")
	local InputDevice = mod:original_require("scripts/managers/input/input_device")

	if input_service and InputDevice.gamepad_active then
		cursor = input_service:get("navigate_controller_right")
		cursor[1] = screen_width * 0.5 + cursor[1] * screen_width * 0.5
		cursor[2] = screen_height * 0.5 - cursor[2] * screen_height * 0.5
	end

	if not cursor then
		return
	end

	local cursor_distance_from_center = math.distance_2d(screen_width * 0.5, screen_height * 0.5, cursor[1], cursor[2])
	local cursor_angle_from_center = math.angle(screen_width * 0.5, screen_height * 0.5, cursor[1], cursor[2]) - math.pi * 0.5
	local cursor_angle_degrees_from_center = math.radians_to_degrees(cursor_angle_from_center) % 360
	local entry_hover_degrees = 360 / slot_count
	local entry_hover_degrees_half = entry_hover_degrees * 0.5
	local any_hover = false
	local hovered_entry
	local entries = self._entries

	for i = 1, #entries do
		local entry = entries[i]
		local widget = entry.widget
		local content = widget.content
		local widget_angle = content.angle
		local widget_angle_degrees = -(math.radians_to_degrees(widget_angle) - math.pi * 0.5) % 360
		local is_populated = entry.option ~= nil
		local is_hover = false

		if is_populated and cursor_distance_from_center > 130 * scale then
			local angle_diff = (widget_angle_degrees - cursor_angle_degrees_from_center + 180 + 360) % 360 - 180

			if angle_diff <= entry_hover_degrees_half and angle_diff >= -entry_hover_degrees_half then
				is_hover = true
				any_hover = true
				hovered_entry = entry
			end
		end

		widget.content.hotspot.force_hover = is_hover
	end

	local wheel_background_widget = self._widgets_by_name.wheel_background

	wheel_background_widget.content.angle = cursor_angle_from_center
	wheel_background_widget.content.force_hover = any_hover
	wheel_background_widget.style.mark.color[1] = any_hover and 255 or 0

	if hovered_entry then
		local option = hovered_entry.option
		local display_name = option.display_name

		wheel_background_widget.content.text = Localize(display_name)
	end
end)

mod:hook_safe("HudElementSmartTagging", "update", function(self, dt, t, ui_renderer, render_settings, input_service)
	if not self._wheel_active then
		mod.dragged_entry = nil
		mod.dragged_index = nil
		return
	end

	if not wheel_uses_custom_layout() then
		mod.dragged_entry = nil
		mod.dragged_index = nil
		return
	end

	local hovered_entry, hovered_index = self:_is_wheel_entry_hovered(t)

	if hovered_entry and hovered_entry.option and Mouse.button(1) == 1 then
		if not mod.dragged_entry then
			mod.dragged_entry = hovered_entry
			mod.dragged_index = hovered_index
		end

		if hovered_index ~= mod.dragged_index and vanilla_wheel_options then
			local order = resolved_wheel_order(vanilla_wheel_options)
			local replaced_option_id = order[hovered_index]

			if replaced_option_id and order[mod.dragged_index] then
				order[hovered_index] = order[mod.dragged_index]
				order[mod.dragged_index] = replaced_option_id

				mod.dragged_entry = hovered_entry
				mod.dragged_index = hovered_index

				save_wheel_order(order)
				mod.refresh_communication_wheel()
				self:_update_widget_locations()

				hovered_entry, hovered_index = self:_is_wheel_entry_hovered(t)

				if not hovered_entry and mod.dragged_index and self._entries[mod.dragged_index] then
					hovered_entry = self._entries[mod.dragged_index]
					hovered_index = mod.dragged_index
				end

				mod.dragged_entry = hovered_entry or mod.dragged_entry
				mod.dragged_index = hovered_index or mod.dragged_index
			end
		end

		local wheel_background_widget = self._widgets_by_name.wheel_background
		local dragged_option = mod.dragged_entry and mod.dragged_entry.option

		if wheel_background_widget and dragged_option then
			wheel_background_widget.content.text = Localize(dragged_option.display_name)
		end

		for i, entry in pairs(self._entries) do
			local icon = entry.widget.style.style_id_2
			local highlight = entry.widget.style.style_id_4
			local slice = entry.widget.style.style_id_5

			if icon and highlight and slice then
				if i == hovered_index and hovered_entry and hovered_entry.widget and type(hovered_entry.widget.content.angle) == "number" then
					local angle = hovered_entry.widget.content.angle
					local offset_x = math.sin(angle) * 30
					local offset_y = math.cos(angle) * 30

					if icon.offset then
						icon.offset[1] = offset_x
						icon.offset[2] = offset_y
					end

					if highlight.offset then
						highlight.offset[1] = offset_x
						highlight.offset[2] = offset_y
					end

					if slice.offset then
						slice.offset[1] = offset_x
						slice.offset[2] = offset_y
					else
						slice.offset = {
							offset_x,
							offset_y,
							1,
						}
					end

					highlight.color[1] = 200
					slice.color[1] = 200
				else
					if icon.offset then
						icon.offset[1] = 0
						icon.offset[2] = 0
					end

					if highlight.offset then
						highlight.offset[1] = 0
						highlight.offset[2] = 0
					end

					if slice.offset then
						slice.offset[1] = 0
						slice.offset[2] = 0
					end

					highlight.color[1] = 50
					slice.color[1] = 50
				end
			end
		end
	else
		for _, entry in pairs(self._entries) do
			local icon = entry.widget.style.style_id_2
			local highlight = entry.widget.style.style_id_4
			local slice = entry.widget.style.style_id_5

			if icon and highlight and slice then
				if icon.offset then
					icon.offset[1] = 0
					icon.offset[2] = 0
				end

				if highlight.offset then
					highlight.offset[1] = 0
					highlight.offset[2] = 0
				end

				if slice.offset then
					slice.offset[1] = 0
					slice.offset[2] = 0
				end

				highlight.color[1] = 150
				slice.color[1] = 150
			end
		end

		mod.dragged_entry = nil
		mod.dragged_index = nil
	end
end)

mod.on_setting_changed = function(setting_id)
	if type(setting_id) ~= "string" then
		return
	end

	local radial_slot_index = tonumber(string.match(setting_id, "^message_radial_(%d+)$"))

	if radial_slot_index and mod:get(setting_id) == true and radial_checkbox_enabled_count() > WHEEL_CUSTOM_MAX then
		mod:set(setting_id, false, true)
		return
	end

	if string.match(setting_id, "^message_") or setting_id == "message_slot_count" then
		mod.refresh_communication_wheel()
	end

	local ui_manager = Managers.ui
	local view = ui_manager and ui_manager:view_instance("dmf_options_view")

	if view then
		update_radial_checkbox_states(view)
		update_radial_status_text(view)
	end
end

mod.on_all_mods_loaded = function()
	ensure_wheel_icon_packages_loaded()
end

mod.on_enabled = function()
	ensure_wheel_icon_packages_loaded()
	mod.refresh_communication_wheel()
end

mod.on_disabled = function()
	mod.refresh_communication_wheel()
	release_wheel_icon_packages()
end

mod.on_unload = function()
	release_wheel_icon_packages()
end

ensure_wheel_icon_packages_loaded()
mod.refresh_communication_wheel()
