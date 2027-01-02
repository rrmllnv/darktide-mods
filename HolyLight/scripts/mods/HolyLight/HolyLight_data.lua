local mod = get_mod("HolyLight")

local MODULES_PATH = "HolyLight/scripts/mods/HolyLight/"

local HolyLightCategories = mod._holy_light_categories or mod:io_dofile(MODULES_PATH .. "HolyLight_categories")

mod._holy_light_categories = HolyLightCategories

local HolyLightSettings = mod:io_dofile(MODULES_PATH .. "HolyLight_settings")

mod._holy_light_settings = HolyLightSettings

HolyLightSettings.migrate_settings()

local get_default = HolyLightSettings.get_default
local get_range = HolyLightSettings.get_range

local function create_category_widgets(group)
	local categories = HolyLightCategories.list
	local widgets = {}

	for i = 1, #categories do
		local category = categories[i]

		if category.group == group then
			widgets[#widgets + 1] = {
				setting_id = category.setting_id,
				type = "checkbox",
				default_value = get_default(category.setting_id),
			}
		end
	end

	return widgets
end

return {
	name = mod:localize("mod_name"),
	description = mod:localize("mod_description"),
	is_togglable = true,
	options = {
		widgets = {
			{
				setting_id = "general_group",
				type = "group",
				sub_widgets = {
					{
						setting_id = "toggle_glow_keybind",
						type = "keybind",
						default_value = {},
						keybind_trigger = "pressed",
						keybind_type = "mod_toggle",
					},
					{
						setting_id = "effect_height",
						type = "numeric",
						default_value = get_default("effect_height"),
						range = get_range("effect_height"),
						decimals_number = 2,
						step_size_value = 0.05,
					},
					{
						setting_id = "limit_effect_distance",
						type = "checkbox",
						default_value = get_default("limit_effect_distance"),
						sub_widgets = {
							{
								setting_id = "max_effect_distance",
								type = "numeric",
								default_value = get_default("max_effect_distance"),
								range = get_range("max_effect_distance"),
								decimals_number = 0,
								step_size_value = 5,
								unit_text = "unit_meters",
							},
						},
					},
					{
						setting_id = "hide_unneeded_supplies",
						type = "checkbox",
						default_value = get_default("hide_unneeded_supplies"),
					},
					{
						setting_id = "modes_group",
						type = "group",
						sub_widgets = {
							{
								setting_id = "show_in_missions",
								type = "checkbox",
								default_value = get_default("show_in_missions"),
							},
							{
								setting_id = "show_in_havoc_missions",
								type = "checkbox",
								default_value = get_default("show_in_havoc_missions"),
							},
							{
								setting_id = "show_in_expeditions",
								type = "checkbox",
								default_value = get_default("show_in_expeditions"),
								sub_widgets = {
									{
										setting_id = "show_in_expedition_safe_zone",
										type = "checkbox",
										default_value = get_default("show_in_expedition_safe_zone"),
									},
								},
							},
							{
								setting_id = "show_in_mortis_trials",
								type = "checkbox",
								default_value = get_default("show_in_mortis_trials"),
							},
							{
								setting_id = "show_in_psykhanium",
								type = "checkbox",
								default_value = get_default("show_in_psykhanium"),
							},
						},
					},
				},
			},
			{
				setting_id = "targets_group",
				type = "group",
				sub_widgets = create_category_widgets("targets_group"),
			},
			{
				setting_id = "expedition_group",
				type = "group",
				sub_widgets = create_category_widgets("expedition_group"),
			},
			{
				setting_id = "events_group",
				type = "group",
				sub_widgets = create_category_widgets("events_group"),
			},
		},
	},
}
