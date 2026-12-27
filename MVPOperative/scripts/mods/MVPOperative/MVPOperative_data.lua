local mod = get_mod("MVPOperative")

return {
	name = mod:localize("mod_name"),
	description = mod:localize("mod_description"),
	is_togglable = true,
	allow_rehooking = true,
	options = {
		localize = true,
		widgets = {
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
			{
				setting_id = "mvp_score_display",
				type = "dropdown",
				default_value = "percentage",
				options = {
					{ text = "mvp_display_percentage", value = "percentage" },
					{ text = "mvp_display_points", value = "points" },
				},
			},
		},
	},
}
