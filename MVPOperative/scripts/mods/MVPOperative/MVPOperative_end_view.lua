local mod = get_mod("MVPOperative")

local UIWidget = mod:original_require("scripts/managers/ui/ui_widget")
local UIFontSettings = mod:original_require("scripts/managers/ui/ui_font_settings")

local MVP_LABEL_FONT_SIZE = 32
local MVP_LABEL_OFFSET_Y = -62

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
		440,
		40,
	}
	style.text_color = Color.gold(255, true)
	style.default_color = Color.gold(255, true)
	style.color = Color.gold(255, true)

	return style
end

local function add_mvp_style(view_styles)
	if not view_styles then
		return
	end

	if view_styles.player_panel_victory and not view_styles.player_panel_victory.mvp_label then
		view_styles.player_panel_victory.mvp_label = mvp_label_style()
	end

	if view_styles.player_panel_defeat and not view_styles.player_panel_defeat.mvp_label then
		view_styles.player_panel_defeat.mvp_label = mvp_label_style()
	end
end

local function add_mvp_pass(player_panel_definition, style)
	if not player_panel_definition then
		return
	end

	if player_panel_definition.style and player_panel_definition.style.mvp_label then
		return
	end

	UIWidget.add_definition_pass(player_panel_definition, {
		pass_type = "text",
		style_id = "mvp_label",
		value_id = "mvp_label",
		value = "",
		style = style,
	})
end

mod.install_end_view_styles = function(view_styles)
	add_mvp_style(view_styles)
end

mod.install_end_view_definitions = function(definitions)
	if not definitions or not definitions.game_mode_condition_widget_definitions then
		return
	end

	local view_styles = mod:original_require("scripts/ui/views/end_view/end_view_styles")
	add_mvp_style(view_styles)

	local victory = definitions.game_mode_condition_widget_definitions.victory
	local defeat = definitions.game_mode_condition_widget_definitions.defeat

	if victory and victory.dynamic then
		add_mvp_pass(victory.dynamic.player_panel, view_styles.player_panel_victory.mvp_label)
	end

	if defeat and defeat.dynamic then
		add_mvp_pass(defeat.dynamic.player_panel, view_styles.player_panel_defeat.mvp_label)
	end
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

mod.apply_end_view_mvp_label = function(end_view, widget, player_info)
	if not widget or not widget.content then
		return
	end

	widget.content.mvp_label = ""

	if not mod:is_enabled() or not player_info or not player_info.account_id then
		return
	end

	local account_id = player_info:account_id()
	if not account_id then
		return
	end

	local winners = mod._end_view_mvp_account_ids
	if not winners then
		winners = mod.end_view_mvp_account_ids(end_view)
		mod._end_view_mvp_account_ids = winners
	end

	if winners[account_id] then
		widget.content.mvp_label = mod:localize("end_view_mvp_label")
	end
end
