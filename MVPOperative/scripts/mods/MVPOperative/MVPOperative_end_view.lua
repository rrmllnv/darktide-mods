local mod = get_mod("MVPOperative")

local UIWidget = mod:original_require("scripts/managers/ui/ui_widget")
local UIFontSettings = mod:original_require("scripts/managers/ui/ui_font_settings")

local MAX_TITLE_PANELS = 8
local MVP_LABEL_FONT_SIZE = 32
local MVP_LABEL_HEIGHT = 40
local MVP_LABEL_OFFSET_Y = -62
local MVP_GAP_ABOVE_TITLES = 8
local TITLE_ICON_FONT_SIZE = 36
local TITLE_ICON_HEIGHT = 42
local TITLE_NAME_FONT_SIZE = 18
local TITLE_NAME_LINE_SPACING = 1.15
local TITLE_NAME_LINE_HEIGHT = TITLE_NAME_FONT_SIZE * TITLE_NAME_LINE_SPACING
local TITLE_NAME_MAX_LINES = 2
local TITLE_PANEL_WIDTH = 128
local TITLE_PANEL_GAP = 4
local TITLE_ROW_GAP = 4
local LABEL_BLOCK_BOTTOM_Y = -22
local LABEL_WIDTH = 440

local function max_title_panels()
	if mod.TITLE_DEFINITIONS then
		return #mod.TITLE_DEFINITIONS
	end

	return MAX_TITLE_PANELS
end

local function title_icon_id(index)
	return "title_icon_" .. index
end

local function title_name_id(index)
	return "title_name_" .. index
end

local function mvp_label_style()
	local style = table.clone(UIFontSettings.body)

	style.font_size = MVP_LABEL_FONT_SIZE
	style.font_type = "proxima_nova_bold"
	style.text_horizontal_alignment = "center"
	style.text_vertical_alignment = "center"
	style.horizontal_alignment = "center"
	style.offset = {
		0,
		MVP_LABEL_OFFSET_Y,
		3,
	}
	style.size = {
		LABEL_WIDTH,
		MVP_LABEL_HEIGHT,
	}
	style.text_color = Color.gold(255, true)
	style.default_color = Color.gold(255, true)
	style.color = Color.gold(255, true)

	return style
end

local function title_icon_style()
	local style = table.clone(UIFontSettings.body)

	style.font_size = TITLE_ICON_FONT_SIZE
	style.font_type = "proxima_nova_bold"
	style.text_horizontal_alignment = "center"
	style.text_vertical_alignment = "center"
	style.horizontal_alignment = "center"
	style.offset = {
		0,
		LABEL_BLOCK_BOTTOM_Y - TITLE_ICON_HEIGHT,
		3,
	}
	style.size = {
		TITLE_PANEL_WIDTH,
		TITLE_ICON_HEIGHT,
	}
	style.text_color = Color.gold(255, true)
	style.default_color = Color.gold(255, true)
	style.color = Color.gold(255, true)

	return style
end

local function title_name_style()
	local style = table.clone(UIFontSettings.body)

	style.font_size = TITLE_NAME_FONT_SIZE
	style.font_type = "proxima_nova_bold"
	style.line_spacing = TITLE_NAME_LINE_SPACING
	style.text_horizontal_alignment = "center"
	style.text_vertical_alignment = "center"
	style.horizontal_alignment = "center"
	style.offset = {
		0,
		LABEL_BLOCK_BOTTOM_Y - TITLE_NAME_LINE_HEIGHT,
		3,
	}
	style.size = {
		TITLE_PANEL_WIDTH,
		TITLE_NAME_LINE_HEIGHT * TITLE_NAME_MAX_LINES,
	}
	style.text_color = Color.text_default(255, true)
	style.default_color = Color.text_default(255, true)

	return style
end

local function add_label_style(view_styles, style_id, style_factory)
	if not view_styles then
		return
	end

	if view_styles.player_panel_victory then
		view_styles.player_panel_victory[style_id] = style_factory()
	end

	if view_styles.player_panel_defeat then
		view_styles.player_panel_defeat[style_id] = style_factory()
	end
end

local function add_label_pass(player_panel_definition, style_id, value_id, style)
	if not player_panel_definition then
		return
	end

	if player_panel_definition.style and player_panel_definition.style[style_id] then
		player_panel_definition.style[style_id] = style
		return
	end

	UIWidget.add_definition_pass(player_panel_definition, {
		pass_type = "text",
		style_id = style_id,
		value_id = value_id,
		value = "",
		style = style,
	})
end

local function install_title_panel_styles(view_styles)
	add_label_style(view_styles, "mvp_label", mvp_label_style)

	for index = 1, max_title_panels() do
		add_label_style(view_styles, title_icon_id(index), title_icon_style)
		add_label_style(view_styles, title_name_id(index), title_name_style)
	end
end

local function install_title_panel_passes(player_panel_definition, view_styles)
	if not player_panel_definition or not view_styles then
		return
	end

	add_label_pass(player_panel_definition, "mvp_label", "mvp_label", view_styles.mvp_label)

	for index = 1, max_title_panels() do
		local icon_id = title_icon_id(index)
		local name_id = title_name_id(index)

		add_label_pass(player_panel_definition, icon_id, icon_id, view_styles[icon_id])
		add_label_pass(player_panel_definition, name_id, name_id, view_styles[name_id])
	end
end

mod.install_end_view_styles = function(view_styles)
	install_title_panel_styles(view_styles)
end

mod.install_end_view_definitions = function(definitions)
	if not definitions or not definitions.game_mode_condition_widget_definitions then
		return
	end

	local view_styles = mod:original_require("scripts/ui/views/end_view/end_view_styles")
	install_title_panel_styles(view_styles)

	local victory = definitions.game_mode_condition_widget_definitions.victory
	local defeat = definitions.game_mode_condition_widget_definitions.defeat

	if victory and victory.dynamic then
		install_title_panel_passes(victory.dynamic.player_panel, view_styles.player_panel_victory)
	end

	if defeat and defeat.dynamic then
		install_title_panel_passes(defeat.dynamic.player_panel, view_styles.player_panel_defeat)
	end
end

mod.reset_end_view_label_cache = function()
	mod._end_view_mvp_account_ids = nil
	mod._end_view_titles_by_account = nil
	mod._end_view_present_key = nil
end

local function slot_account_id(slot)
	if not slot then
		return nil
	end

	if slot.account_id then
		return slot.account_id
	end

	if slot.player_info and slot.player_info.account_id then
		return slot.player_info:account_id()
	end

	return nil
end

local function account_id_is_bot(account_id)
	if not account_id or not Managers.player then
		return false
	end

	local players = Managers.player:players()
	if not players then
		return false
	end

	for _, player in pairs(players) do
		if player and player.account_id and player:account_id() == account_id then
			return mod.is_bot_player(player)
		end
	end

	return false
end

mod.end_view_present_account_ids = function(end_view)
	local present_account_ids = {}
	local seen_account_ids = {}
	local spawn_slots = end_view and end_view._spawn_slots

	if not spawn_slots then
		return present_account_ids
	end

	for i = 1, #spawn_slots do
		local account_id = slot_account_id(spawn_slots[i])
		if account_id and not seen_account_ids[account_id] and not account_id_is_bot(account_id) then
			seen_account_ids[account_id] = true
			present_account_ids[#present_account_ids + 1] = account_id
		end
	end

	return present_account_ids
end

mod.end_view_present_key = function(present_account_ids)
	local sorted_account_ids = {}

	for i = 1, #present_account_ids do
		sorted_account_ids[i] = present_account_ids[i]
	end

	table.sort(sorted_account_ids)

	return table.concat(sorted_account_ids, "|")
end

mod.end_view_mvp_account_ids = function(end_view)
	local winners = {}

	if not end_view or not end_view._round_won then
		return winners
	end

	mod.update_all_player_life_states()

	local resolution = mod.resolve_mvp()
	if not resolution.awarded then
		return winners
	end

	for i = 1, #resolution.winners do
		winners[resolution.winners[i].account_id] = true
	end

	return winners
end

local function show_title_icons()
	local display_mode = mod.title_display_mode()

	return display_mode == mod.TITLE_DISPLAY_MODE_ICON_AND_TEXT or display_mode == mod.TITLE_DISPLAY_MODE_ICONS_ONLY
end

local function show_title_names()
	local display_mode = mod.title_display_mode()

	return display_mode == mod.TITLE_DISPLAY_MODE_ICON_AND_TEXT or display_mode == mod.TITLE_DISPLAY_MODE_TEXT_ONLY
end

local function localized_mvp_text()
	return mod:localize("end_view_mvp_label")
end

local function wrap_title_name(title_text)
	if not title_text or title_text == "" then
		return "", 0
	end

	local words = {}
	for word in string.gmatch(title_text, "[^%s]+") do
		words[#words + 1] = word
	end

	if #words <= 1 then
		return title_text, 1
	end

	local second_line = words[2]
	for i = 3, #words do
		second_line = second_line .. " " .. words[i]
	end

	return words[1] .. "\n" .. second_line, TITLE_NAME_MAX_LINES
end

local function title_grid_slots(title_count)
	local slots = {}
	local next_index = 1
	local row_index = 1

	if title_count <= 0 then
		return slots, 0
	end

	if title_count % 2 == 1 then
		slots[1] = {
			column = "center",
			row = 1,
		}
		next_index = 2
		row_index = 2
	end

	while next_index <= title_count do
		slots[next_index] = {
			column = "left",
			row = row_index,
		}
		next_index = next_index + 1

		if next_index <= title_count then
			slots[next_index] = {
				column = "right",
				row = row_index,
			}
			next_index = next_index + 1
		end

		row_index = row_index + 1
	end

	return slots, row_index - 1
end

local function panel_offset_x(column)
	local half_span = (TITLE_PANEL_WIDTH + TITLE_PANEL_GAP) / 2

	if column == "left" then
		return -half_span
	end

	if column == "right" then
		return half_span
	end

	return 0
end

local function title_panel_height(name_line_count)
	local height = 0

	if show_title_icons() then
		height = height + TITLE_ICON_HEIGHT
	end

	if show_title_names() then
		local used_lines = name_line_count
		if used_lines < 1 then
			used_lines = 1
		end

		height = height + used_lines * TITLE_NAME_LINE_HEIGHT
	end

	if height <= 0 then
		height = TITLE_NAME_LINE_HEIGHT
	end

	return height
end

local function apply_title_color(widget)
	if not widget or not widget.style then
		return
	end

	local character_name_style = widget.style.character_name
	local source_color = nil

	if character_name_style and character_name_style.text_color then
		source_color = character_name_style.text_color
	else
		source_color = Color.text_default(255, true)
	end

	for index = 1, max_title_panels() do
		local title_style = widget.style[title_name_id(index)]
		if title_style then
			title_style.text_color = table.clone(source_color)
			title_style.default_color = table.clone(source_color)
		end
	end
end

local function clear_title_panels(widget)
	if not widget or not widget.content or not widget.style then
		return
	end

	for index = 1, max_title_panels() do
		local icon_id = title_icon_id(index)
		local name_id = title_name_id(index)

		widget.content[icon_id] = ""
		widget.content[name_id] = ""

		if widget.style[icon_id] then
			widget.style[icon_id].offset[1] = 0
			widget.style[icon_id].offset[2] = LABEL_BLOCK_BOTTOM_Y - TITLE_ICON_HEIGHT
		end

		if widget.style[name_id] then
			widget.style[name_id].offset[1] = 0
			widget.style[name_id].offset[2] = LABEL_BLOCK_BOTTOM_Y - TITLE_NAME_LINE_HEIGHT
			widget.style[name_id].size[2] = TITLE_NAME_LINE_HEIGHT * TITLE_NAME_MAX_LINES
		end
	end
end

local function apply_title_panel_layout(widget, title_panels, has_mvp)
	if not widget or not widget.style then
		return
	end

	local title_count = title_panels and #title_panels or 0
	local slots, row_count = title_grid_slots(title_count)
	local row_name_lines = {}
	local row_heights = {}
	local title_block_top = LABEL_BLOCK_BOTTOM_Y

	for row = 1, row_count do
		row_name_lines[row] = 1
	end

	for index = 1, title_count do
		local slot = slots[index]
		local panel = title_panels[index]
		if slot and panel and panel.name_line_count and panel.name_line_count > row_name_lines[slot.row] then
			row_name_lines[slot.row] = panel.name_line_count
		end
	end

	for row = 1, row_count do
		row_heights[row] = title_panel_height(row_name_lines[row])
	end

	local current_bottom = LABEL_BLOCK_BOTTOM_Y
	for row = row_count, 1, -1 do
		local row_height = row_heights[row]
		local row_top = current_bottom - row_height

		for index = 1, title_count do
			local slot = slots[index]
			if slot and slot.row == row then
				local icon_style = widget.style[title_icon_id(index)]
				local name_style = widget.style[title_name_id(index)]
				local offset_x = panel_offset_x(slot.column)
				local name_line_count = title_panels[index].name_line_count or 1
				local name_height = name_line_count * TITLE_NAME_LINE_HEIGHT

				if icon_style then
					icon_style.offset[1] = offset_x
					icon_style.offset[2] = row_top
					icon_style.size[1] = TITLE_PANEL_WIDTH
					icon_style.size[2] = TITLE_ICON_HEIGHT
				end

				if name_style then
					name_style.offset[1] = offset_x
					name_style.size[1] = TITLE_PANEL_WIDTH
					name_style.size[2] = name_height

					if show_title_icons() then
						name_style.offset[2] = row_top + TITLE_ICON_HEIGHT
					else
						name_style.offset[2] = row_top
					end
				end
			end
		end

		current_bottom = row_top - TITLE_ROW_GAP
		title_block_top = row_top
	end

	local mvp_style = widget.style.mvp_label
	if mvp_style then
		mvp_style.offset[1] = 0

		if has_mvp and title_count > 0 then
			mvp_style.offset[2] = title_block_top - MVP_LABEL_HEIGHT - MVP_GAP_ABOVE_TITLES
		else
			mvp_style.offset[2] = MVP_LABEL_OFFSET_Y
		end
	end
end

mod.clear_end_view_widget_labels = function(widget)
	if not widget or not widget.content then
		return
	end

	widget.content.mvp_label = ""
	clear_title_panels(widget)
	apply_title_panel_layout(widget, {}, false)
end

mod.apply_end_view_player_labels = function(end_view, widget, player_info)
	if not widget or not widget.content then
		return
	end

	mod.clear_end_view_widget_labels(widget)

	if not mod:is_enabled() or not player_info or not player_info.account_id then
		return
	end

	local account_id = player_info:account_id()
	if not account_id then
		return
	end

	apply_title_color(widget)

	local winners = mod._end_view_mvp_account_ids or {}
	local titles_by_account = mod._end_view_titles_by_account or {}
	local title_ids = titles_by_account[account_id] or {}
	local has_mvp = winners[account_id] == true
	local title_panels = {}
	local panel_limit = math.min(#title_ids, max_title_panels())

	if has_mvp then
		widget.content.mvp_label = localized_mvp_text()
	end

	for index = 1, panel_limit do
		local title_id = title_ids[index]
		local icon_id = title_icon_id(index)
		local name_id = title_name_id(index)
		local glyph = ""
		local title_name = ""
		local wrapped_name = ""
		local name_line_count = 0

		if show_title_icons() then
			glyph = mod.title_icon_glyph_for_title(title_id) or ""
		end

		if show_title_names() then
			title_name = mod:localize(title_id)
			wrapped_name, name_line_count = wrap_title_name(title_name)
		end

		widget.content[icon_id] = glyph
		widget.content[name_id] = wrapped_name
		title_panels[index] = {
			title_id = title_id,
			name_line_count = name_line_count,
		}
	end

	apply_title_panel_layout(widget, title_panels, has_mvp)
end

mod.refresh_end_view_labels = function(end_view, force_refresh)
	if not end_view then
		return
	end

	local present_account_ids = mod.end_view_present_account_ids(end_view)
	local present_key = mod.end_view_present_key(present_account_ids)

	if not force_refresh and present_key == mod._end_view_present_key then
		return
	end

	mod._end_view_present_key = present_key
	mod._end_view_mvp_account_ids = mod.end_view_mvp_account_ids(end_view)
	mod._end_view_titles_by_account = mod.resolve_titles(present_account_ids)

	local spawn_slots = end_view._spawn_slots
	if not spawn_slots then
		return
	end

	for i = 1, #spawn_slots do
		local slot = spawn_slots[i]
		if slot and slot.widget then
			mod.clear_end_view_widget_labels(slot.widget)
		end
	end

	for i = 1, #spawn_slots do
		local slot = spawn_slots[i]
		if slot and slot.widget then
			mod.apply_end_view_player_labels(end_view, slot.widget, slot.player_info)
		end
	end
end
