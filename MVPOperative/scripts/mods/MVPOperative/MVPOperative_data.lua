local mod = get_mod("MVPOperative")

mod:io_dofile("MVPOperative/scripts/mods/MVPOperative/MVPOperative_title_icons")

local title_icon_options = mod.title_icon_dropdown_options()

local function title_icon_dropdown(setting_id)
	return {
		setting_id = setting_id,
		type = "dropdown",
		default_value = mod.TITLE_ICON_DEFAULTS[setting_id],
		options = table.clone(title_icon_options),
	}
end

return {
	name = mod:localize("mod_name"),
	description = mod:localize("mod_description"),
	is_togglable = true,
	allow_rehooking = true,
	options = {
		localize = true,
		widgets = {
			{
				setting_id = "hud_settings",
				type = "group",
				sub_widgets = {
					{
						setting_id = "hud_pos_x",
						type = "numeric",
						default_value = 34.5,
						range = { 0, 100 },
						decimals_number = 1,
					},
					{
						setting_id = "hud_pos_y",
						type = "numeric",
						default_value = 85,
						range = { 0, 100 },
						decimals_number = 1,
					},
					{
						setting_id = "hud_display_mode",
						type = "dropdown",
						default_value = "always",
						options = {
							{ text = "hud_display_always", value = "always", show_widgets = {} },
							{ text = "hud_display_on_key", value = "on_key", show_widgets = { 1, 2 } },
						},
						sub_widgets = {
							{
								setting_id = "hud_display_key_mode",
								type = "dropdown",
								default_value = "toggle",
								options = {
									{ text = "hud_display_key_toggle", value = "toggle" },
									{ text = "hud_display_key_hold", value = "hold" },
								},
							},
							{
								setting_id = "hud_display_key",
								type = "keybind",
								default_value = { "left ctrl" },
								keybind_global = false,
								keybind_trigger = "held",
								keybind_type = "function_call",
								function_name = "hud_display_key",
							},
						},
					},
					{
						setting_id = "mvp_score_display",
						type = "dropdown",
						default_value = "percentage",
						options = {
							{ text = "mvp_display_percentage", value = "percentage" },
							{ text = "mvp_display_points", value = "points" },
						},
					},
					{
						setting_id = "title_display_mode",
						type = "dropdown",
						default_value = "icon_and_text",
						options = {
							{ text = "title_display_text_only", value = "text_only" },
							{ text = "title_display_icon_and_text", value = "icon_and_text" },
							{ text = "title_display_icons_only", value = "icons_only" },
						},
					},
					{
						setting_id = "hud_show_background",
						type = "checkbox",
						default_value = true,
					},
					{
						setting_id = "hud_show_column_player",
						type = "checkbox",
						default_value = true,
					},
					{
						setting_id = "hud_show_column_mvp",
						type = "checkbox",
						default_value = true,
					},
					{
						setting_id = "hud_show_column_kills",
						type = "checkbox",
						default_value = true,
					},
					{
						setting_id = "hud_show_column_damage",
						type = "checkbox",
						default_value = true,
					},
					{
						setting_id = "hud_row_filter",
						type = "dropdown",
						default_value = "all",
						options = {
							{ text = "hud_row_filter_all", value = "all" },
							{ text = "hud_row_filter_me", value = "me" },
							{ text = "hud_row_filter_teammates", value = "teammates" },
						},
					},
				},
			},
			{
				setting_id = "coefficient_settings",
				type = "group",
				sub_widgets = {
					{
						setting_id = "weight_total_damage",
						type = "numeric",
						default_value = 2.0,
						range = { 0, 2 },
						decimals_number = 1,
					},
					{
						setting_id = "weight_boss_damage",
						type = "numeric",
						default_value = 0.6,
						range = { 0, 2 },
						decimals_number = 1,
					},
					{
						setting_id = "weight_disablers",
						type = "numeric",
						default_value = 1.2,
						range = { 0, 2 },
						decimals_number = 1,
					},
					{
						setting_id = "weight_specials",
						type = "numeric",
						default_value = 1.4,
						range = { 0, 2 },
						decimals_number = 1,
					},
					{
						setting_id = "weight_elites",
						type = "numeric",
						default_value = 1.4,
						range = { 0, 2 },
						decimals_number = 1,
					},
					{
						setting_id = "weight_support",
						type = "numeric",
						default_value = 0.8,
						range = { 0, 2 },
						decimals_number = 1,
					},
					{
						setting_id = "kill_credit_weight",
						type = "numeric",
						default_value = 20,
						range = { 0, 100 },
						decimals_number = 0,
					},
					{
						setting_id = "down_penalty",
						type = "numeric",
						default_value = 12,
						range = { 0, 50 },
						decimals_number = 0,
					},
					{
						setting_id = "death_penalty",
						type = "numeric",
						default_value = 30,
						range = { 0, 100 },
						decimals_number = 0,
					},
				},
			},
			{
				setting_id = "title_icon_settings",
				type = "group",
				sub_widgets = {
					title_icon_dropdown("title_icon_mvp"),
					title_icon_dropdown("title_icon_executioner"),
					title_icon_dropdown("title_icon_monster_slayer"),
					title_icon_dropdown("title_icon_elite_hunter"),
					title_icon_dropdown("title_icon_specialist_hunter"),
					title_icon_dropdown("title_icon_guardian"),
					title_icon_dropdown("title_icon_savior"),
					title_icon_dropdown("title_icon_liberator"),
					title_icon_dropdown("title_icon_exterminator"),
				},
			},
			{
				setting_id = "debug_settings",
				type = "group",
				sub_widgets = {
					{
						setting_id = "debug_enabled",
						type = "checkbox",
						default_value = false,
					},
				},
			},
		},
	},
}
