local mod = get_mod("MVPOperative")

local UIWidget = mod:original_require("scripts/managers/ui/ui_widget")
local UIFontSettings = mod:original_require("scripts/managers/ui/ui_font_settings")
local Text = mod:original_require("scripts/utilities/ui/text")

local MAX_TITLE_PANELS = 8
local MVP_LABEL_FONT_SIZE = 40
local MVP_LABEL_HEIGHT = 48
local MVP_LABEL_OFFSET_Y = -92
local MVP_SCORE_FONT_SIZE = 28
local MVP_SCORE_HEIGHT = 36
local MVP_SCORE_GAP = 10
local TITLE_ICON_FONT_SIZE = 56
local TITLE_ICON_HEIGHT = 64
local TITLE_ICON_GAP = 4
local TITLE_BLOCK_GAP = 6
local TITLE_NAME_FONT_SIZE = 18
local TITLE_NAME_LINE_SPACING = 1.15
local TITLE_NAME_LINE_HEIGHT = TITLE_NAME_FONT_SIZE * TITLE_NAME_LINE_SPACING
local TITLE_NAME_MAX_LINES = 2
local TITLE_NAME_SEPARATOR = " · "
local TITLE_NAMES_PER_LINE_MAX = 3
local TITLE_WORDS_PER_LINE_MAX = 4
local TITLE_PANEL_WIDTH = 128
local LABEL_BLOCK_BOTTOM_Y = -52
local LABEL_WIDTH = 440
local TITLE_CONTENT_Z = 5
local TITLE_NAMES_ID = "title_names_line"
local MVP_SCORE_ID = "mvp_score"
local apply_title_label_visibility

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

local function definition_has_pass(player_panel_definition, style_id)
	local passes = player_panel_definition and player_panel_definition.passes
	if not passes then
		return false
	end

	for i = 1, #passes do
		if passes[i] and passes[i].style_id == style_id then
			return true
		end
	end

	return false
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
		TITLE_CONTENT_Z,
	}
	style.size = {
		LABEL_WIDTH,
		MVP_LABEL_HEIGHT,
	}
	style.drop_shadow = true
	style.material = UIFontSettings.header_1.material
	style.text_color = Color.white(255, true)
	style.default_color = Color.white(255, true)
	style.color = Color.white(255, true)

	return style
end

local function mvp_score_style()
	local style = table.clone(UIFontSettings.body)

	style.font_size = MVP_SCORE_FONT_SIZE
	style.font_type = "proxima_nova_bold"
	style.drop_shadow = true
	style.text_horizontal_alignment = "left"
	style.text_vertical_alignment = "center"
	style.horizontal_alignment = "center"
	style.offset = {
		0,
		MVP_LABEL_OFFSET_Y,
		TITLE_CONTENT_Z,
	}
	style.size = {
		LABEL_WIDTH,
		MVP_SCORE_HEIGHT,
	}
	style.material = UIFontSettings.header_1.material
	style.text_color = Color.white(255, true)
	style.default_color = Color.white(255, true)
	style.color = Color.white(255, true)

	return style
end

local function title_icon_style()
	local style = table.clone(UIFontSettings.body)

	style.font_size = TITLE_ICON_FONT_SIZE
	style.font_type = "proxima_nova_bold"
	style.drop_shadow = true
	style.text_horizontal_alignment = "center"
	style.text_vertical_alignment = "center"
	style.horizontal_alignment = "center"
	style.offset = {
		0,
		LABEL_BLOCK_BOTTOM_Y - TITLE_ICON_HEIGHT,
		TITLE_CONTENT_Z,
	}
	style.size = {
		TITLE_PANEL_WIDTH,
		TITLE_ICON_HEIGHT,
	}
	style.material = UIFontSettings.header_1.material
	style.text_color = Color.white(255, true)
	style.default_color = Color.white(255, true)
	style.color = Color.white(255, true)

	return style
end

local function title_name_style()
	local style = table.clone(UIFontSettings.body)

	style.font_size = TITLE_NAME_FONT_SIZE
	style.font_type = "proxima_nova_bold"
	style.drop_shadow = true
	style.line_spacing = TITLE_NAME_LINE_SPACING
	style.text_horizontal_alignment = "center"
	style.text_vertical_alignment = "center"
	style.horizontal_alignment = "center"
	style.offset = {
		0,
		LABEL_BLOCK_BOTTOM_Y - TITLE_NAME_LINE_HEIGHT,
		TITLE_CONTENT_Z,
	}
	style.size = {
		LABEL_WIDTH,
		TITLE_NAME_LINE_HEIGHT * TITLE_NAME_MAX_LINES,
	}
	style.text_color = Color.text_default(255, true)
	style.default_color = Color.text_default(255, true)

	return style
end

local function title_names_line_style()
	local style = title_name_style()

	style.size = {
		LABEL_WIDTH,
		TITLE_NAME_LINE_HEIGHT,
	}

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

	if definition_has_pass(player_panel_definition, style_id) then
		if style then
			player_panel_definition.style[style_id] = style
		end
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
	add_label_style(view_styles, MVP_SCORE_ID, mvp_score_style)
	add_label_style(view_styles, TITLE_NAMES_ID, title_names_line_style)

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
	add_label_pass(player_panel_definition, MVP_SCORE_ID, MVP_SCORE_ID, view_styles[MVP_SCORE_ID])
	add_label_pass(player_panel_definition, TITLE_NAMES_ID, TITLE_NAMES_ID, view_styles[TITLE_NAMES_ID])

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
		if mod.is_player_available(player) and player.account_id and player:account_id() == account_id then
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
	local mvp_text = mod:localize("end_view_mvp_label")

	if mod.title_display_mode() ~= mod.TITLE_DISPLAY_MODE_ICON_AND_TEXT then
		return mvp_text
	end

	local glyph = mod.title_icon_glyph_for_setting("title_icon_mvp")
	if glyph and glyph ~= "" then
		return glyph .. " " .. mvp_text
	end

	return mvp_text
end

local function measure_text(ui_renderer, style, text)
	if not ui_renderer or not style or not text or text == "" then
		return 0
	end

	local width = Text.text_width(ui_renderer, text, style)

	return (width or 0) * 1.12
end

local function mvp_score_text(account_id)
	if not account_id then
		return ""
	end

	local results = mod.recalculate()
	local settings = results and results.settings
	local player_result = results and results.players and results.players[account_id]
	if not settings or not player_result then
		return ""
	end

	local total_display_score = 0
	for _, result in pairs(results.players) do
		total_display_score = total_display_score + math.max(0, result.final_score or 0)
	end

	local score_text
	if settings.mvp_score_display == "points" then
		score_text = string.format("%.2f", player_result.final_score or 0)
	elseif total_display_score <= 0 then
		score_text = "0.00%"
	else
		score_text = string.format("%.2f%%", math.max(0, player_result.final_score or 0) / total_display_score * 100)
	end

	return "x" .. score_text
end

local function preview_mvp_score_text()
	local local_player = Managers.player and Managers.player:local_player(1)
	local account_id = local_player and mod.player_account_id(local_player)

	return mvp_score_text(account_id)
end

local function title_word_count(title_name)
	local count = 0

	if not title_name or title_name == "" then
		return 0
	end

	for _ in string.gmatch(title_name, "[^%s]+") do
		count = count + 1
	end

	return count
end

local function pack_title_name_lines(title_ids)
	local lines = {}
	local current_names = {}
	local current_title_count = 0
	local current_word_count = 0

	for index = 1, #title_ids do
		local title_name = mod:localize(title_ids[index])
		local word_count = title_word_count(title_name)
		local next_title_count = current_title_count + 1
		local next_word_count = current_word_count + word_count
		local exceeds_line = current_title_count > 0 and (next_title_count > TITLE_NAMES_PER_LINE_MAX or next_word_count > TITLE_WORDS_PER_LINE_MAX)

		if exceeds_line then
			lines[#lines + 1] = table.concat(current_names, TITLE_NAME_SEPARATOR)
			current_names = {}
			current_title_count = 0
			current_word_count = 0
		end

		current_names[#current_names + 1] = title_name
		current_title_count = current_title_count + 1
		current_word_count = current_word_count + word_count
	end

	if current_title_count > 0 then
		lines[#lines + 1] = table.concat(current_names, TITLE_NAME_SEPARATOR)
	end

	if #lines == 0 then
		return "", 0
	end

	return table.concat(lines, "\n"), #lines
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

	local names_style = widget.style[TITLE_NAMES_ID]
	if names_style then
		names_style.text_color = table.clone(source_color)
		names_style.default_color = table.clone(source_color)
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

local function apply_title_panel_layout(widget, title_panels, has_mvp, ui_renderer)
	if not widget or not widget.style then
		return
	end

	local title_count = title_panels and #title_panels or 0
	local show_icons = show_title_icons() and title_count > 0
	local show_names = show_title_names() and widget.content and widget.content[TITLE_NAMES_ID] and widget.content[TITLE_NAMES_ID] ~= ""
	local name_line_count = 1
	if show_names and title_panels and title_panels.name_line_count and title_panels.name_line_count > 0 then
		name_line_count = title_panels.name_line_count
	end

	local names_height = 0
	if show_names then
		names_height = name_line_count * TITLE_NAME_LINE_HEIGHT
	end

	local current_bottom = LABEL_BLOCK_BOTTOM_Y

	local names_style = widget.style[TITLE_NAMES_ID]
	if names_style then
		if show_names then
			names_style.offset[1] = 0
			names_style.offset[2] = current_bottom - names_height
			names_style.size[1] = LABEL_WIDTH
			names_style.size[2] = names_height
			current_bottom = names_style.offset[2] - TITLE_BLOCK_GAP
		else
			names_style.offset[2] = LABEL_BLOCK_BOTTOM_Y
		end
	end

	local icon_count = 0
	if show_icons then
		icon_count = title_count
	end

	local icon_slot = TITLE_ICON_HEIGHT
	if icon_count > 0 then
		local available_width = LABEL_WIDTH
		local gaps_width = TITLE_ICON_GAP * math.max(icon_count - 1, 0)
		icon_slot = math.min(TITLE_ICON_HEIGHT, (available_width - gaps_width) / icon_count)
	end

	local icon_row_width = 0
	if icon_count > 0 then
		icon_row_width = icon_count * icon_slot + TITLE_ICON_GAP * math.max(icon_count - 1, 0)
	end

	local icon_row_left = -icon_row_width * 0.5
	local icon_font_size = TITLE_ICON_FONT_SIZE
	if icon_slot < TITLE_ICON_FONT_SIZE then
		icon_font_size = math.max(icon_slot - 2, 1)
	end

	for index = 1, max_title_panels() do
		local icon_style = widget.style[title_icon_id(index)]
		local name_style = widget.style[title_name_id(index)]

		if name_style then
			name_style.offset[1] = 0
			name_style.offset[2] = LABEL_BLOCK_BOTTOM_Y
		end

		if icon_style then
			if show_icons and index <= icon_count then
				icon_style.font_size = icon_font_size
				icon_style.size[1] = icon_slot
				icon_style.size[2] = TITLE_ICON_HEIGHT
				icon_style.offset[1] = icon_row_left + (index - 1) * (icon_slot + TITLE_ICON_GAP) + icon_slot * 0.5
				icon_style.offset[2] = current_bottom - TITLE_ICON_HEIGHT
			else
				icon_style.font_size = TITLE_ICON_FONT_SIZE
				icon_style.offset[1] = 0
				icon_style.offset[2] = LABEL_BLOCK_BOTTOM_Y - TITLE_ICON_HEIGHT
			end
		end
	end

	if show_icons then
		current_bottom = current_bottom - TITLE_ICON_HEIGHT - TITLE_BLOCK_GAP
	end

	local mvp_style = widget.style.mvp_label
	local score_style = widget.style[MVP_SCORE_ID]
	local mvp_text = widget.content and widget.content.mvp_label or ""
	local score_text = widget.content and widget.content[MVP_SCORE_ID] or ""

	if mvp_style then
		mvp_style.font_size = MVP_LABEL_FONT_SIZE
		mvp_style.size[2] = MVP_LABEL_HEIGHT
		mvp_style.text_horizontal_alignment = "center"
	end

	if score_style then
		score_style.font_size = MVP_SCORE_FONT_SIZE
		score_style.size[2] = MVP_SCORE_HEIGHT
		score_style.text_horizontal_alignment = "left"
	end

	if has_mvp and mvp_style then
		local mvp_width = measure_text(ui_renderer, mvp_style, mvp_text)
		local score_width = 0
		if score_text ~= "" then
			score_width = measure_text(ui_renderer, score_style or mvp_style, score_text)
		end

		if mvp_width <= 0 then
			mvp_width = LABEL_WIDTH * 0.4
		end

		local group_width = mvp_width
		if score_width > 0 then
			group_width = group_width + MVP_SCORE_GAP + score_width
		end

		local group_left = -group_width * 0.5
		local mvp_top = current_bottom - MVP_LABEL_HEIGHT

		mvp_style.size[1] = mvp_width
		mvp_style.offset[1] = group_left + mvp_width * 0.5
		mvp_style.offset[2] = mvp_top

		if score_style then
			if score_width > 0 then
				score_style.size[1] = score_width
				score_style.offset[1] = group_left + mvp_width + MVP_SCORE_GAP + score_width * 0.5
				score_style.offset[2] = mvp_top + (MVP_LABEL_HEIGHT - MVP_SCORE_HEIGHT) * 0.5
			else
				score_style.offset[1] = 0
				score_style.offset[2] = MVP_LABEL_OFFSET_Y
			end
		end
	else
		if mvp_style then
			mvp_style.size[1] = LABEL_WIDTH
			mvp_style.offset[1] = 0
			mvp_style.offset[2] = MVP_LABEL_OFFSET_Y
		end

		if score_style then
			score_style.offset[1] = 0
			score_style.offset[2] = MVP_LABEL_OFFSET_Y
		end
	end
end

mod.clear_end_view_widget_labels = function(widget)
	if not widget or not widget.content then
		return
	end

	widget.content.mvp_label = ""
	widget.content[MVP_SCORE_ID] = ""
	widget.content[TITLE_NAMES_ID] = ""
	clear_title_panels(widget)
	apply_title_panel_layout(widget, {}, false, nil)
end

local function fill_title_block(widget, title_ids, has_mvp, score_text, ui_renderer)
	apply_title_color(widget)

	title_ids = title_ids or {}
	local title_panels = {}
	local visible_title_ids = {}
	local panel_limit = math.min(#title_ids, max_title_panels())

	if has_mvp then
		widget.content.mvp_label = localized_mvp_text()
		widget.content[MVP_SCORE_ID] = score_text or ""
	end

	for index = 1, panel_limit do
		local title_id = title_ids[index]
		local icon_id = title_icon_id(index)
		local glyph = ""

		visible_title_ids[index] = title_id

		if show_title_icons() then
			glyph = mod.title_icon_glyph_for_title(title_id) or ""
		end

		widget.content[icon_id] = glyph
		widget.content[title_name_id(index)] = ""
		title_panels[index] = {
			title_id = title_id,
		}
	end

	if show_title_names() and panel_limit > 0 then
		local wrapped_names, name_line_count = pack_title_name_lines(visible_title_ids)

		widget.content[TITLE_NAMES_ID] = wrapped_names
		title_panels.name_line_count = name_line_count
	end

	apply_title_panel_layout(widget, title_panels, has_mvp == true, ui_renderer)
end

mod.apply_title_preview = function(widget, title_ids, has_mvp, ui_renderer)
	if not widget or not widget.content then
		return
	end

	mod.clear_end_view_widget_labels(widget)

	if not mod:is_enabled() then
		return
	end

	local score_text = ""
	if has_mvp then
		score_text = preview_mvp_score_text()
	end

	fill_title_block(widget, title_ids, has_mvp == true, score_text, ui_renderer)
end

mod.create_title_preview_definition = function(scenegraph_id)
	local passes = {}
	local panel_count = max_title_panels()

	passes[#passes + 1] = {
		pass_type = "text",
		style_id = "mvp_label",
		value_id = "mvp_label",
		value = "",
		style = mvp_label_style(),
	}
	passes[#passes + 1] = {
		pass_type = "text",
		style_id = MVP_SCORE_ID,
		value_id = MVP_SCORE_ID,
		value = "",
		style = mvp_score_style(),
	}
	passes[#passes + 1] = {
		pass_type = "text",
		style_id = TITLE_NAMES_ID,
		value_id = TITLE_NAMES_ID,
		value = "",
		style = title_names_line_style(),
	}

	for index = 1, panel_count do
		passes[#passes + 1] = {
			pass_type = "text",
			style_id = title_icon_id(index),
			value_id = title_icon_id(index),
			value = "",
			style = title_icon_style(),
		}
		passes[#passes + 1] = {
			pass_type = "text",
			style_id = title_name_id(index),
			value_id = title_name_id(index),
			value = "",
			style = title_name_style(),
		}
	end

	return UIWidget.create_definition(passes, scenegraph_id, nil, {
		LABEL_WIDTH,
		280,
	})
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

	local winners = mod._end_view_mvp_account_ids or {}
	local titles_by_account = mod._end_view_titles_by_account or {}
	local title_ids = titles_by_account[account_id] or {}
	local has_mvp = winners[account_id] == true
	local score_text = ""

	if has_mvp then
		score_text = mvp_score_text(account_id)
	end

	fill_title_block(widget, title_ids, has_mvp, score_text, end_view and end_view._ui_renderer)
	apply_title_label_visibility(widget, end_view)
end

local function session_stats_panel_visible(end_view)
	local session_stats_element = end_view and end_view._session_stats_element

	if not session_stats_element then
		return false
	end

	if session_stats_element.expanded and session_stats_element:expanded() then
		return true
	end

	return (session_stats_element._expand_progress or 0) > 0
end

local function set_pass_visible(widget, pass_id, visible)
	local style = widget.style and widget.style[pass_id]

	if not style then
		return
	end

	if style.visible ~= visible then
		style.visible = visible
		widget.dirty = true
	end
end

apply_title_label_visibility = function(widget, end_view)
	if not widget or not widget.content or not widget.style then
		return
	end

	local hide_for_session_stats = session_stats_panel_visible(end_view)
	local mvp_visible = not hide_for_session_stats and widget.content.mvp_label ~= nil and widget.content.mvp_label ~= ""
	local score_visible = not hide_for_session_stats and widget.content[MVP_SCORE_ID] ~= nil and widget.content[MVP_SCORE_ID] ~= ""
	local names_visible = not hide_for_session_stats and widget.content[TITLE_NAMES_ID] ~= nil and widget.content[TITLE_NAMES_ID] ~= ""

	set_pass_visible(widget, "mvp_label", mvp_visible)
	set_pass_visible(widget, MVP_SCORE_ID, score_visible)
	set_pass_visible(widget, TITLE_NAMES_ID, names_visible)

	for index = 1, max_title_panels() do
		local icon_id = title_icon_id(index)
		local name_id = title_name_id(index)
		local icon_visible = not hide_for_session_stats and widget.content[icon_id] ~= nil and widget.content[icon_id] ~= ""
		local name_visible = not hide_for_session_stats and widget.content[name_id] ~= nil and widget.content[name_id] ~= ""

		set_pass_visible(widget, icon_id, icon_visible)
		set_pass_visible(widget, name_id, name_visible)
	end
end

mod.update_end_view_title_visibility = function(end_view)
	if not end_view or not end_view._spawn_slots then
		return
	end

	local spawn_slots = end_view._spawn_slots

	for i = 1, #spawn_slots do
		local slot = spawn_slots[i]

		if slot and slot.widget then
			apply_title_label_visibility(slot.widget, end_view)
		end
	end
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
