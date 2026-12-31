local mod = get_mod("MVPOperative")

local UIWidget = mod:original_require("scripts/managers/ui/ui_widget")
local UIFontSettings = mod:original_require("scripts/managers/ui/ui_font_settings")
local EndViewStyles = mod:original_require("scripts/ui/views/end_view/end_view_styles")

local MAX_TITLE_PANELS = 8
local MVP_LABEL_FONT_SIZE = 40
local MVP_LABEL_HEIGHT = 48
local MVP_LABEL_OFFSET_Y = -92
local MVP_HEADER_HEIGHT = 85
local MVP_HEADER_OFFSET_Y = -101
local TITLE_ICON_FONT_SIZE = 56
local TITLE_ICON_HEIGHT = 64
local TITLE_NAME_FONT_SIZE = 18
local TITLE_NAME_LINE_SPACING = 1.15
local TITLE_NAME_LINE_HEIGHT = TITLE_NAME_FONT_SIZE * TITLE_NAME_LINE_SPACING
local TITLE_NAME_MAX_LINES = 2
local TITLE_PANEL_WIDTH = 128
local TITLE_PANEL_GAP = 4
local TITLE_ROW_GAP = 4
local LABEL_BLOCK_BOTTOM_Y = -52
local LABEL_WIDTH = 440
local TITLE_BACKGROUND_MATERIAL = "content/ui/materials/backgrounds/terminal_basic"
local TITLE_FRAME_TOP_MATERIAL = "content/ui/materials/frames/end_of_round/reward_default_upper"
local TITLE_FRAME_MIDDLE_MATERIAL = "content/ui/materials/frames/end_of_round/reward_default_middle"
local TITLE_FRAME_BOTTOM_MATERIAL = "content/ui/materials/frames/end_of_round/reward_default_lower"
local TITLE_FRAME_PACKAGE = "packages/ui/views/end_player_view/end_player_view"
local TITLE_FRAME_PACKAGE_REFERENCE = "MVPOperative_title_frame"
local TITLE_CARD_NATIVE_WIDTH = 530
local TITLE_CARD_MAX_WIDTH = EndViewStyles.panel_size[1]
local TITLE_CARD_CONTENT_MARGIN = 40
local TITLE_CARD_FOLDED_HEIGHT = 65
local TITLE_FRAME_TOP_HEIGHT = 200
local TITLE_FRAME_TOP_OFFSET_Y = -180
local TITLE_FRAME_MIDDLE_OFFSET_Y = -40
local TITLE_FRAME_MIDDLE_SIZE_ADDITION_Y = -20
local TITLE_FRAME_BOTTOM_HEIGHT = 53
local TITLE_CARD_RECT_OFFSET_Y = 0
local TITLE_CARD_RECT_SIZE_ADDITION_X = -30
local TITLE_CARD_RECT_SIZE_ADDITION_Y = -20
local TITLE_CARD_BG_OFFSET_Y = -6
local TITLE_CARD_BG_SIZE_ADDITION_X = -16
local TITLE_CARD_BG_SIZE_ADDITION_Y = -4
local TITLE_BACKGROUND_RECT_Z = 1
local TITLE_BACKGROUND_Z = 2
local TITLE_FRAME_MIDDLE_Z = 3
local TITLE_FRAME_EDGE_Z = 4
local TITLE_CONTENT_Z = 5
local TITLE_CARD_RECT_ID = "title_card_rect"
local TITLE_CARD_BG_ID = "title_card_bg"
local TITLE_CARD_FRAME_TOP_ID = "title_card_frame_top"
local TITLE_CARD_FRAME_MIDDLE_ID = "title_card_frame_middle"
local TITLE_CARD_FRAME_BOTTOM_ID = "title_card_frame_bottom"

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

local function title_background_id(index)
	return "title_bg_" .. index
end

local function title_background_rect_id(index)
	return "title_bg_rect_" .. index
end

local function ensure_package_loaded(package_name, reference_name)
	if not Managers.package then
		return
	end

	if Managers.package:has_loaded(package_name) then
		return
	end

	if Managers.package:is_loading(package_name) then
		return
	end

	Managers.package:load(package_name, reference_name, nil, true)
end

mod.ensure_title_frame_package = function()
	ensure_package_loaded(TITLE_FRAME_PACKAGE, TITLE_FRAME_PACKAGE_REFERENCE)
end

mod.ensure_title_preview_packages = function()
	ensure_package_loaded("packages/ui/views/end_view/end_view", "MVPOperative_title_preview_end_view")
	mod.ensure_title_frame_package()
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
	style.material = UIFontSettings.header_1.material
	style.text_color = Color.white(255, true)
	style.default_color = Color.white(255, true)
	style.color = Color.white(255, true)

	return style
end

local function title_background_rect_style()
	return {
		horizontal_alignment = "center",
		visible = false,
		offset = {
			0,
			LABEL_BLOCK_BOTTOM_Y - TITLE_ICON_HEIGHT - TITLE_NAME_LINE_HEIGHT * TITLE_NAME_MAX_LINES,
			TITLE_BACKGROUND_RECT_Z,
		},
		size = {
			TITLE_PANEL_WIDTH,
			TITLE_ICON_HEIGHT + TITLE_NAME_LINE_HEIGHT * TITLE_NAME_MAX_LINES,
		},
		color = {
			64,
			0,
			0,
			0,
		},
	}
end

local function title_background_style()
	return {
		horizontal_alignment = "center",
		visible = false,
		offset = {
			0,
			LABEL_BLOCK_BOTTOM_Y - TITLE_ICON_HEIGHT - TITLE_NAME_LINE_HEIGHT * TITLE_NAME_MAX_LINES,
			TITLE_BACKGROUND_Z,
		},
		size = {
			TITLE_PANEL_WIDTH,
			TITLE_ICON_HEIGHT + TITLE_NAME_LINE_HEIGHT * TITLE_NAME_MAX_LINES,
		},
		color = {
			255,
			101,
			145,
			102,
		},
	}
end

local function title_card_rect_style()
	return {
		horizontal_alignment = "center",
		visible = false,
		offset = {
			0,
			LABEL_BLOCK_BOTTOM_Y,
			TITLE_BACKGROUND_RECT_Z,
		},
		size = {
			TITLE_PANEL_WIDTH,
			TITLE_ICON_HEIGHT,
		},
		color = Color.terminal_background(150, true),
	}
end

local function title_card_background_style()
	return {
		horizontal_alignment = "center",
		scale_to_material = false,
		visible = false,
		offset = {
			0,
			LABEL_BLOCK_BOTTOM_Y,
			TITLE_BACKGROUND_Z,
		},
		size = {
			TITLE_PANEL_WIDTH,
			TITLE_ICON_HEIGHT,
		},
		color = Color.terminal_grid_background(nil, true),
	}
end

local function title_card_frame_style(z)
	return {
		horizontal_alignment = "center",
		visible = false,
		offset = {
			0,
			LABEL_BLOCK_BOTTOM_Y,
			z,
		},
		size = {
			TITLE_PANEL_WIDTH,
			TITLE_ICON_HEIGHT,
		},
		color = {
			255,
			255,
			255,
			255,
		},
	}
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

local function add_background_rect_pass(player_panel_definition, style_id, style)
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
		pass_type = "rect",
		style_id = style_id,
		style = style,
	})
end

local function add_background_pass(player_panel_definition, style_id, value_id, style)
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
		pass_type = "texture",
		style_id = style_id,
		value_id = value_id,
		value = TITLE_BACKGROUND_MATERIAL,
		style = style,
	})
end

local function add_texture_pass(player_panel_definition, style_id, value_id, material, style)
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
		pass_type = "texture",
		style_id = style_id,
		value_id = value_id,
		value = material,
		style = style,
	})
end

local function install_title_panel_styles(view_styles)
	add_label_style(view_styles, "mvp_label", mvp_label_style)
	add_label_style(view_styles, TITLE_CARD_RECT_ID, title_card_rect_style)
	add_label_style(view_styles, TITLE_CARD_BG_ID, title_card_background_style)
	add_label_style(view_styles, TITLE_CARD_FRAME_TOP_ID, function()
		return title_card_frame_style(TITLE_FRAME_EDGE_Z)
	end)
	add_label_style(view_styles, TITLE_CARD_FRAME_MIDDLE_ID, function()
		return title_card_frame_style(TITLE_FRAME_MIDDLE_Z)
	end)
	add_label_style(view_styles, TITLE_CARD_FRAME_BOTTOM_ID, function()
		return title_card_frame_style(TITLE_FRAME_EDGE_Z)
	end)

	for index = 1, max_title_panels() do
		add_label_style(view_styles, title_background_rect_id(index), title_background_rect_style)
		add_label_style(view_styles, title_background_id(index), title_background_style)
		add_label_style(view_styles, title_icon_id(index), title_icon_style)
		add_label_style(view_styles, title_name_id(index), title_name_style)
	end
end

local function install_title_panel_passes(player_panel_definition, view_styles)
	if not player_panel_definition or not view_styles then
		return
	end

	for index = 1, max_title_panels() do
		local background_rect_id = title_background_rect_id(index)
		local background_id = title_background_id(index)

		add_background_rect_pass(player_panel_definition, background_rect_id, view_styles[background_rect_id])
		add_background_pass(player_panel_definition, background_id, background_id, view_styles[background_id])
	end

	add_background_rect_pass(player_panel_definition, TITLE_CARD_RECT_ID, view_styles[TITLE_CARD_RECT_ID])
	add_texture_pass(player_panel_definition, TITLE_CARD_BG_ID, TITLE_CARD_BG_ID, TITLE_BACKGROUND_MATERIAL, view_styles[TITLE_CARD_BG_ID])
	add_texture_pass(player_panel_definition, TITLE_CARD_FRAME_MIDDLE_ID, TITLE_CARD_FRAME_MIDDLE_ID, TITLE_FRAME_MIDDLE_MATERIAL, view_styles[TITLE_CARD_FRAME_MIDDLE_ID])
	add_texture_pass(player_panel_definition, TITLE_CARD_FRAME_TOP_ID, TITLE_CARD_FRAME_TOP_ID, TITLE_FRAME_TOP_MATERIAL, view_styles[TITLE_CARD_FRAME_TOP_ID])
	add_texture_pass(player_panel_definition, TITLE_CARD_FRAME_BOTTOM_ID, TITLE_CARD_FRAME_BOTTOM_ID, TITLE_FRAME_BOTTOM_MATERIAL, view_styles[TITLE_CARD_FRAME_BOTTOM_ID])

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

local function show_title_card_background()
	return mod:get("end_view_show_title_background") ~= false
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
	local pair_count = 0

	if title_count <= 0 then
		return slots, 0
	end

	pair_count = math.floor(title_count / 2)

	for pair_index = 1, pair_count do
		slots[next_index] = {
			column = "left",
			row = row_index,
		}
		next_index = next_index + 1

		slots[next_index] = {
			column = "right",
			row = row_index,
		}
		next_index = next_index + 1
		row_index = row_index + 1
	end

	if title_count % 2 == 1 then
		slots[next_index] = {
			column = "center",
			row = row_index,
		}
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

local function hide_title_card(widget)
	if not widget or not widget.style then
		return
	end

	local card_ids = {
		TITLE_CARD_RECT_ID,
		TITLE_CARD_BG_ID,
		TITLE_CARD_FRAME_TOP_ID,
		TITLE_CARD_FRAME_MIDDLE_ID,
		TITLE_CARD_FRAME_BOTTOM_ID,
	}

	for i = 1, #card_ids do
		local card_style = widget.style[card_ids[i]]
		if card_style then
			card_style.visible = false
		end
	end
end

local function clear_title_panels(widget)
	if not widget or not widget.content or not widget.style then
		return
	end

	hide_title_card(widget)

	widget.content[TITLE_CARD_BG_ID] = TITLE_BACKGROUND_MATERIAL
	widget.content[TITLE_CARD_FRAME_TOP_ID] = TITLE_FRAME_TOP_MATERIAL
	widget.content[TITLE_CARD_FRAME_MIDDLE_ID] = TITLE_FRAME_MIDDLE_MATERIAL
	widget.content[TITLE_CARD_FRAME_BOTTOM_ID] = TITLE_FRAME_BOTTOM_MATERIAL

	for index = 1, max_title_panels() do
		local icon_id = title_icon_id(index)
		local name_id = title_name_id(index)
		local background_id = title_background_id(index)
		local background_rect_id = title_background_rect_id(index)

		widget.content[icon_id] = ""
		widget.content[name_id] = ""
		widget.content[background_id] = TITLE_BACKGROUND_MATERIAL

		if widget.style[background_rect_id] then
			widget.style[background_rect_id].visible = false
		end

		if widget.style[background_id] then
			widget.style[background_id].visible = false
		end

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

local function title_card_width()
	local content_width = 2 * TITLE_PANEL_WIDTH + TITLE_PANEL_GAP
	local card_width = content_width + TITLE_CARD_CONTENT_MARGIN * 2

	if card_width > TITLE_CARD_MAX_WIDTH then
		card_width = TITLE_CARD_MAX_WIDTH
	end

	return card_width
end

local function title_card_scale(card_width)
	return card_width / TITLE_CARD_NATIVE_WIDTH
end

local function title_card_height(content_height, scale)
	local card_height = TITLE_CARD_CONTENT_MARGIN * scale + content_height + TITLE_FRAME_BOTTOM_HEIGHT * scale
	local folded_height = TITLE_CARD_FOLDED_HEIGHT * scale

	if card_height < folded_height then
		card_height = folded_height
	end

	return card_height
end

local function apply_title_card(widget, card_top, card_width, card_height, scale)
	if not widget or not widget.style then
		hide_title_card(widget)
		return card_top
	end

	local rect_style = widget.style[TITLE_CARD_RECT_ID]
	local background_style = widget.style[TITLE_CARD_BG_ID]
	local frame_top_style = widget.style[TITLE_CARD_FRAME_TOP_ID]
	local frame_middle_style = widget.style[TITLE_CARD_FRAME_MIDDLE_ID]
	local frame_bottom_style = widget.style[TITLE_CARD_FRAME_BOTTOM_ID]
	local middle_height = card_height + TITLE_FRAME_MIDDLE_SIZE_ADDITION_Y * scale
	local bottom_height = TITLE_FRAME_BOTTOM_HEIGHT * scale

	if middle_height < 1 then
		middle_height = 1
	end

	if widget.content then
		widget.content[TITLE_CARD_BG_ID] = TITLE_BACKGROUND_MATERIAL
		widget.content[TITLE_CARD_FRAME_TOP_ID] = TITLE_FRAME_TOP_MATERIAL
		widget.content[TITLE_CARD_FRAME_MIDDLE_ID] = TITLE_FRAME_MIDDLE_MATERIAL
		widget.content[TITLE_CARD_FRAME_BOTTOM_ID] = TITLE_FRAME_BOTTOM_MATERIAL
	end

	if rect_style then
		rect_style.visible = true
		rect_style.offset[1] = 0
		rect_style.offset[2] = card_top + TITLE_CARD_RECT_OFFSET_Y * scale
		rect_style.size[1] = card_width + TITLE_CARD_RECT_SIZE_ADDITION_X * scale
		rect_style.size[2] = card_height + TITLE_CARD_RECT_SIZE_ADDITION_Y * scale
	end

	if background_style then
		background_style.visible = true
		background_style.offset[1] = 0
		background_style.offset[2] = card_top + TITLE_CARD_BG_OFFSET_Y * scale
		background_style.size[1] = card_width + TITLE_CARD_BG_SIZE_ADDITION_X * scale
		background_style.size[2] = card_height + TITLE_CARD_BG_SIZE_ADDITION_Y * scale
	end

	if frame_top_style then
		frame_top_style.visible = true
		frame_top_style.offset[1] = 0
		frame_top_style.offset[2] = card_top + TITLE_FRAME_TOP_OFFSET_Y * scale
		frame_top_style.size[1] = card_width
		frame_top_style.size[2] = TITLE_FRAME_TOP_HEIGHT * scale
	end

	if frame_middle_style then
		frame_middle_style.visible = true
		frame_middle_style.offset[1] = 0
		frame_middle_style.offset[2] = card_top + card_height + TITLE_FRAME_MIDDLE_OFFSET_Y * scale - middle_height
		frame_middle_style.size[1] = card_width
		frame_middle_style.size[2] = middle_height
	end

	if frame_bottom_style then
		frame_bottom_style.visible = true
		frame_bottom_style.offset[1] = 0
		frame_bottom_style.offset[2] = card_top + card_height - bottom_height
		frame_bottom_style.size[1] = card_width
		frame_bottom_style.size[2] = bottom_height
	end

	return card_top + TITLE_FRAME_TOP_OFFSET_Y * scale
end

local function apply_title_panel_layout(widget, title_panels, has_mvp)
	if not widget or not widget.style then
		return
	end

	local title_count = title_panels and #title_panels or 0
	local slots, row_count = title_grid_slots(title_count)
	local row_name_lines = {}
	local row_heights = {}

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

	local content_height = 0
	for row = 1, row_count do
		content_height = content_height + row_heights[row]
		if row > 1 then
			content_height = content_height + TITLE_ROW_GAP
		end
	end

	local card_bottom = LABEL_BLOCK_BOTTOM_Y
	local card_width = 0
	local card_height = 0
	local card_scale = 1
	local card_top = card_bottom
	local current_bottom = card_bottom

	if title_count > 0 then
		card_width = title_card_width()
		card_scale = title_card_scale(card_width)
		card_height = title_card_height(content_height, card_scale)
		card_top = card_bottom - card_height
		current_bottom = card_bottom - TITLE_FRAME_BOTTOM_HEIGHT * card_scale
	end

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

				if title_count <= 1 then
					offset_x = 0
				end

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
	end

	if title_count > 0 and show_title_card_background() then
		apply_title_card(widget, card_top, card_width, card_height, card_scale)
	else
		hide_title_card(widget)
	end

	local mvp_style = widget.style.mvp_label
	if mvp_style then
		mvp_style.offset[1] = 0

		if has_mvp and title_count > 0 then
			local header_center_y = card_top + (MVP_HEADER_OFFSET_Y + MVP_HEADER_HEIGHT * 0.5) * card_scale

			mvp_style.font_size = MVP_LABEL_FONT_SIZE
			mvp_style.size[1] = card_width
			mvp_style.size[2] = MVP_LABEL_HEIGHT
			mvp_style.offset[2] = header_center_y - MVP_LABEL_HEIGHT * 0.5
		elseif has_mvp then
			mvp_style.font_size = MVP_LABEL_FONT_SIZE
			mvp_style.size[1] = LABEL_WIDTH
			mvp_style.size[2] = MVP_LABEL_HEIGHT
			mvp_style.offset[2] = LABEL_BLOCK_BOTTOM_Y - MVP_LABEL_HEIGHT
		else
			mvp_style.font_size = MVP_LABEL_FONT_SIZE
			mvp_style.size[1] = LABEL_WIDTH
			mvp_style.size[2] = MVP_LABEL_HEIGHT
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

mod.apply_title_preview = function(widget, title_ids, has_mvp)
	if not widget or not widget.content then
		return
	end

	mod.clear_end_view_widget_labels(widget)

	if not mod:is_enabled() then
		return
	end

	apply_title_color(widget)

	title_ids = title_ids or {}
	local title_panels = {}
	local panel_limit = math.min(#title_ids, max_title_panels())

	if has_mvp then
		widget.content.mvp_label = localized_mvp_text()
	end

	for index = 1, panel_limit do
		local title_id = title_ids[index]
		local icon_id = title_icon_id(index)
		local name_id = title_name_id(index)
		local background_id = title_background_id(index)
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
		widget.content[background_id] = TITLE_BACKGROUND_MATERIAL
		title_panels[index] = {
			title_id = title_id,
			name_line_count = name_line_count,
		}
	end

	apply_title_panel_layout(widget, title_panels, has_mvp == true)
end

mod.create_title_preview_definition = function(scenegraph_id)
	local passes = {}
	local panel_count = max_title_panels()

	for index = 1, panel_count do
		passes[#passes + 1] = {
			pass_type = "rect",
			style_id = title_background_rect_id(index),
			style = title_background_rect_style(),
		}
		passes[#passes + 1] = {
			pass_type = "texture",
			style_id = title_background_id(index),
			value_id = title_background_id(index),
			value = TITLE_BACKGROUND_MATERIAL,
			style = title_background_style(),
		}
	end

	passes[#passes + 1] = {
		pass_type = "rect",
		style_id = TITLE_CARD_RECT_ID,
		style = title_card_rect_style(),
	}
	passes[#passes + 1] = {
		pass_type = "texture",
		style_id = TITLE_CARD_BG_ID,
		value_id = TITLE_CARD_BG_ID,
		value = TITLE_BACKGROUND_MATERIAL,
		style = title_card_background_style(),
	}
	passes[#passes + 1] = {
		pass_type = "texture",
		style_id = TITLE_CARD_FRAME_MIDDLE_ID,
		value_id = TITLE_CARD_FRAME_MIDDLE_ID,
		value = TITLE_FRAME_MIDDLE_MATERIAL,
		style = title_card_frame_style(TITLE_FRAME_MIDDLE_Z),
	}
	passes[#passes + 1] = {
		pass_type = "texture",
		style_id = TITLE_CARD_FRAME_TOP_ID,
		value_id = TITLE_CARD_FRAME_TOP_ID,
		value = TITLE_FRAME_TOP_MATERIAL,
		style = title_card_frame_style(TITLE_FRAME_EDGE_Z),
	}
	passes[#passes + 1] = {
		pass_type = "texture",
		style_id = TITLE_CARD_FRAME_BOTTOM_ID,
		value_id = TITLE_CARD_FRAME_BOTTOM_ID,
		value = TITLE_FRAME_BOTTOM_MATERIAL,
		style = title_card_frame_style(TITLE_FRAME_EDGE_Z),
	}
	passes[#passes + 1] = {
		pass_type = "text",
		style_id = "mvp_label",
		value_id = "mvp_label",
		value = "",
		style = mvp_label_style(),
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
		TITLE_CARD_MAX_WIDTH,
		200,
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
		local background_id = title_background_id(index)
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
		widget.content[background_id] = TITLE_BACKGROUND_MATERIAL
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
