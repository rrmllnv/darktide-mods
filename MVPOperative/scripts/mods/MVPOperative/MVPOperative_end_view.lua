local mod = get_mod("MVPOperative")

local UIWidget = mod:original_require("scripts/managers/ui/ui_widget")
local UIFontSettings = mod:original_require("scripts/managers/ui/ui_font_settings")
local Text = mod:original_require("scripts/utilities/ui/text")

local MVP_LABEL_FONT_SIZE = 32
local MVP_LABEL_HEIGHT = 40
local MVP_LABEL_OFFSET_Y = -62
local TITLE_LABEL_FONT_SIZE = 24
local TITLE_LABEL_LINE_SPACING = 1.2
local TITLE_LABEL_LINE_HEIGHT = TITLE_LABEL_FONT_SIZE * TITLE_LABEL_LINE_SPACING
local LABEL_BLOCK_BOTTOM_Y = -22
local LABEL_WIDTH = 440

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

local function title_label_style()
	local style = table.clone(UIFontSettings.body)

	style.font_size = TITLE_LABEL_FONT_SIZE
	style.font_type = "proxima_nova_bold"
	style.line_spacing = TITLE_LABEL_LINE_SPACING
	style.text_horizontal_alignment = "center"
	style.text_vertical_alignment = "bottom"
	style.horizontal_alignment = "center"
	style.offset = {
		0,
		LABEL_BLOCK_BOTTOM_Y - TITLE_LABEL_LINE_HEIGHT,
		3,
	}
	style.size = {
		LABEL_WIDTH,
		TITLE_LABEL_LINE_HEIGHT,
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

mod.install_end_view_styles = function(view_styles)
	add_label_style(view_styles, "mvp_label", mvp_label_style)
	add_label_style(view_styles, "title_label", title_label_style)
end

mod.install_end_view_definitions = function(definitions)
	if not definitions or not definitions.game_mode_condition_widget_definitions then
		return
	end

	local view_styles = mod:original_require("scripts/ui/views/end_view/end_view_styles")
	add_label_style(view_styles, "mvp_label", mvp_label_style)
	add_label_style(view_styles, "title_label", title_label_style)

	local victory = definitions.game_mode_condition_widget_definitions.victory
	local defeat = definitions.game_mode_condition_widget_definitions.defeat

	if victory and victory.dynamic then
		add_label_pass(victory.dynamic.player_panel, "mvp_label", "mvp_label", view_styles.player_panel_victory.mvp_label)
		add_label_pass(victory.dynamic.player_panel, "title_label", "title_label", view_styles.player_panel_victory.title_label)
	end

	if defeat and defeat.dynamic then
		add_label_pass(defeat.dynamic.player_panel, "mvp_label", "mvp_label", view_styles.player_panel_defeat.mvp_label)
		add_label_pass(defeat.dynamic.player_panel, "title_label", "title_label", view_styles.player_panel_defeat.title_label)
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

local function prefixed_label_text(glyph, text)
	if glyph and glyph ~= "" then
		return glyph .. " " .. text
	end

	return text
end

local function localized_title_text(title_ids)
	if not title_ids or #title_ids == 0 then
		return ""
	end

	local display_mode = mod.title_display_mode()
	local localized_titles = {}

	if display_mode == mod.TITLE_DISPLAY_MODE_ICONS_ONLY then
		for i = 1, #title_ids do
			local glyph = mod.title_icon_glyph_for_title(title_ids[i])
			if glyph ~= "" then
				localized_titles[#localized_titles + 1] = glyph
			end
		end

		return table.concat(localized_titles, " ")
	end

	for i = 1, #title_ids do
		local title_text = mod:localize(title_ids[i])
		if display_mode == mod.TITLE_DISPLAY_MODE_ICON_AND_TEXT then
			title_text = prefixed_label_text(mod.title_icon_glyph_for_title(title_ids[i]), title_text)
		end

		localized_titles[i] = title_text
	end

	return table.concat(localized_titles, "\n")
end

local function localized_mvp_text()
	local mvp_text = mod:localize("end_view_mvp_label")
	if mod.title_display_mode() == mod.TITLE_DISPLAY_MODE_ICON_AND_TEXT then
		return prefixed_label_text(mod.title_icon_glyph_for_setting("title_icon_mvp"), mvp_text)
	end

	return mvp_text
end

local function title_layout_line_count(title_ids, title_text)
	if not title_ids or #title_ids == 0 or not title_text or title_text == "" then
		return 0
	end

	if mod.title_display_mode() == mod.TITLE_DISPLAY_MODE_ICONS_ONLY then
		return 1
	end

	return #title_ids
end

local function measure_label_width(ui_renderer, style, text)
	if not ui_renderer or not style or not text or text == "" then
		return 0
	end

	local text_width = Text.text_width(ui_renderer, text, style)
	if not text_width then
		return 0
	end

	return text_width
end

local function icon_prefix_width(ui_renderer, style, glyph)
	if not glyph or glyph == "" then
		return 0
	end

	return measure_label_width(ui_renderer, style, glyph .. " ")
end

local function max_title_icon_prefix_width(ui_renderer, style, title_ids)
	if mod.title_display_mode() ~= mod.TITLE_DISPLAY_MODE_ICON_AND_TEXT then
		return 0
	end

	if not title_ids or #title_ids == 0 then
		return 0
	end

	local max_prefix_width = 0

	for i = 1, #title_ids do
		local prefix_width = icon_prefix_width(ui_renderer, style, mod.title_icon_glyph_for_title(title_ids[i]))
		if prefix_width > max_prefix_width then
			max_prefix_width = prefix_width
		end
	end

	return max_prefix_width
end

local function mvp_icon_prefix_width(ui_renderer, style, has_mvp)
	if not has_mvp then
		return 0
	end

	if mod.title_display_mode() ~= mod.TITLE_DISPLAY_MODE_ICON_AND_TEXT then
		return 0
	end

	return icon_prefix_width(ui_renderer, style, mod.title_icon_glyph_for_setting("title_icon_mvp"))
end

local function icon_center_shift(prefix_width)
	if not prefix_width or prefix_width <= 0 then
		return 0
	end

	return -prefix_width / 2
end

local function apply_title_color(widget)
	if not widget or not widget.style or not widget.style.title_label then
		return
	end

	local character_name_style = widget.style.character_name
	local title_style = widget.style.title_label
	local source_color = nil

	if character_name_style and character_name_style.text_color then
		source_color = character_name_style.text_color
	else
		source_color = Color.text_default(255, true)
	end

	title_style.text_color = table.clone(source_color)
	title_style.default_color = table.clone(source_color)
end

local function apply_label_layout(widget, has_mvp, title_count, title_icon_prefix_width, mvp_icon_prefix_width)
	if not widget or not widget.style then
		return
	end

	local mvp_style = widget.style.mvp_label
	local title_style = widget.style.title_label
	local title_block_height = title_count * TITLE_LABEL_LINE_HEIGHT

	if title_style then
		title_style.size[2] = math.max(title_block_height, TITLE_LABEL_LINE_HEIGHT)
		title_style.offset[1] = icon_center_shift(title_icon_prefix_width)
		title_style.offset[2] = LABEL_BLOCK_BOTTOM_Y - title_style.size[2]
	end

	if mvp_style then
		mvp_style.offset[1] = icon_center_shift(mvp_icon_prefix_width)

		if has_mvp and title_count > 0 then
			mvp_style.offset[2] = MVP_LABEL_OFFSET_Y - title_block_height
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
	widget.content.title_label = ""
	apply_label_layout(widget, false, 0, 0, 0)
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
	local title_text = localized_title_text(title_ids)
	local title_count = title_layout_line_count(title_ids, title_text)

	if has_mvp then
		widget.content.mvp_label = localized_mvp_text()
	end

	if title_count > 0 then
		widget.content.title_label = title_text
	end

	local ui_renderer = end_view and end_view._ui_renderer
	local title_icon_prefix_width = 0
	local mvp_prefix_width = 0

	if title_count > 0 then
		title_icon_prefix_width = max_title_icon_prefix_width(ui_renderer, widget.style.title_label, title_ids)
	end

	if has_mvp then
		mvp_prefix_width = mvp_icon_prefix_width(ui_renderer, widget.style.mvp_label, has_mvp)
	end

	apply_label_layout(widget, has_mvp, title_count, title_icon_prefix_width, mvp_prefix_width)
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
