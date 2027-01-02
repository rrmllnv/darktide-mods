local mod = get_mod("StimmCountdown")

local StimmCountdownSettings = mod:io_dofile("StimmCountdown/scripts/mods/StimmCountdown/StimmCountdown_settings")

mod._stimm_countdown_settings = StimmCountdownSettings

StimmCountdownSettings.migrate_settings()

local get_default = StimmCountdownSettings.get_default
local get_options = StimmCountdownSettings.get_options
local get_range = StimmCountdownSettings.get_range

local function create_color_widget(setting_id)
	return {
		setting_id = setting_id,
		type = "color",
		default_value = get_default(setting_id),
		has_alpha = StimmCountdownSettings.color_has_alpha(setting_id),
	}
end

local function create_offset_widget(setting_id)
	return {
		setting_id = setting_id,
		type = "numeric",
		default_value = get_default(setting_id),
		range = get_range(setting_id),
		step_size_value = StimmCountdownSettings.offset_step_size,
	}
end

local function create_reset_button(setting_id)
	return {
		setting_id = setting_id,
		type = "button",
		button_text = "reset_button",
		button_trigger = "held",
		function_name = setting_id,
	}
end

return {
	name = mod:localize("mod_name"),
	description = mod:localize("mod_description"),
	is_togglable = true,
	options = {
		widgets = {
			{
				setting_id = "display_group",
				type = "group",
				sub_widgets = {
					{
						setting_id = "show_active",
						type = "checkbox",
						default_value = get_default("show_active"),
						tooltip = "show_active_tooltip",
					},
					{
						setting_id = "show_cooldown",
						type = "checkbox",
						default_value = get_default("show_cooldown"),
						tooltip = "show_cooldown_tooltip",
					},
					{
						setting_id = "show_decimals",
						type = "checkbox",
						default_value = get_default("show_decimals"),
						tooltip = "show_decimals_tooltip",
					},
					{
						setting_id = "show_charges",
						type = "checkbox",
						default_value = get_default("show_charges"),
						tooltip = "show_charges_tooltip",
					},
					{
						setting_id = "show_next_charge_timer",
						type = "checkbox",
						default_value = get_default("show_next_charge_timer"),
						tooltip = "show_next_charge_timer_tooltip",
					},
				},
			},
			{
				setting_id = "pickup_stimms_group",
				type = "group",
				sub_widgets = {
					{
						setting_id = "show_pickup_stimms",
						type = "checkbox",
						default_value = get_default("show_pickup_stimms"),
						tooltip = "show_pickup_stimms_tooltip",
						sub_widgets = {
							{
								setting_id = "pickup_stimm_color_by_type",
								type = "checkbox",
								default_value = get_default("pickup_stimm_color_by_type"),
								tooltip = "pickup_stimm_color_by_type_tooltip",
							},
							create_offset_widget("pickup_stimm_offset_x"),
							create_offset_widget("pickup_stimm_offset_y"),
						},
					},
					{
						setting_id = "show_heal_stimm",
						type = "checkbox",
						default_value = get_default("show_heal_stimm"),
						tooltip = "show_heal_stimm_tooltip",
					},
				},
			},
			{
				setting_id = "colors_group",
				type = "group",
				sub_widgets = {
					{
						setting_id = "ready_timer_color_group",
						type = "group",
						sub_widgets = {
							{
								setting_id = "enable_ready_color_override",
								type = "checkbox",
								default_value = get_default("enable_ready_color_override"),
								tooltip = "enable_ready_color_override_tooltip",
								sub_widgets = {
									create_color_widget("ready_icon_color"),
								},
							},
						},
					},
					{
						setting_id = "active_timer_color_group",
						type = "group",
						sub_widgets = {
							{
								setting_id = "enable_active_color_override",
								type = "checkbox",
								default_value = get_default("enable_active_color_override"),
								tooltip = "enable_active_color_override_tooltip",
								sub_widgets = {
									create_color_widget("active_countdown_color"),
									create_color_widget("active_icon_color"),
								},
							},
						},
					},
					{
						setting_id = "cooldown_timer_color_group",
						type = "group",
						sub_widgets = {
							{
								setting_id = "enable_cooldown_color_override",
								type = "checkbox",
								default_value = get_default("enable_cooldown_color_override"),
								tooltip = "enable_cooldown_color_override_tooltip",
								sub_widgets = {
									create_color_widget("cooldown_countdown_color"),
									create_color_widget("cooldown_icon_color"),
								},
							},
						},
					},
					{
						setting_id = "slot_color_group",
						type = "group",
						sub_widgets = {
							{
								setting_id = "slot_background_mode",
								type = "dropdown",
								default_value = get_default("slot_background_mode"),
								options = get_options("slot_background_mode"),
								tooltip = "slot_background_mode_tooltip",
							},
							{
								setting_id = "color_compat_mode",
								type = "dropdown",
								default_value = get_default("color_compat_mode"),
								options = get_options("color_compat_mode"),
								tooltip = "color_compat_mode_tooltip",
							},
						},
					},
				},
			},
			{
				setting_id = "notification_group",
				type = "group",
				sub_widgets = {
					{
						setting_id = "show_ready_notification",
						type = "checkbox",
						default_value = get_default("show_ready_notification"),
						tooltip = "show_ready_notification_tooltip",
						sub_widgets = {
							{
								setting_id = "enable_notification_color_override",
								type = "checkbox",
								default_value = get_default("enable_notification_color_override"),
								tooltip = "enable_notification_color_override_tooltip",
								sub_widgets = {
									create_color_widget("notification_text_color"),
									create_color_widget("notification_icon_color"),
									create_color_widget("notification_background_color"),
									create_color_widget("notification_line_color"),
								},
							},
						},
					},
				},
			},
			{
				setting_id = "fonts_group",
				type = "group",
				sub_widgets = {
					{
						setting_id = "font_type",
						type = "dropdown",
						default_value = get_default("font_type"),
						options = get_options("font_type"),
					},
					{
						setting_id = "font_size",
						type = "numeric",
						default_value = get_default("font_size"),
						range = get_range("font_size"),
					},
				},
			},
			{
				setting_id = "position_group",
				type = "group",
				sub_widgets = {
					create_offset_widget("timer_offset_x"),
					create_offset_widget("timer_offset_y"),
				},
			},
			{
				setting_id = "sounds_group",
				type = "group",
				sub_widgets = {
					{
						setting_id = "enable_ready_sound",
						type = "checkbox",
						default_value = get_default("enable_ready_sound"),
						tooltip = "enable_ready_sound_tooltip",
						sub_widgets = {
							{
								setting_id = "ready_sound_event",
								type = "dropdown",
								default_value = get_default("ready_sound_event"),
								options = get_options("ready_sound_event"),
							},
							{
								setting_id = "preview_ready_sound",
								type = "button",
								button_text = "preview_button",
								button_trigger = "pressed",
								function_name = "preview_ready_sound",
							},
						},
					},
				},
			},
			{
				setting_id = "system_settings_group",
				type = "group",
				sub_widgets = {
					create_reset_button("reset_color_settings"),
					create_reset_button("reset_font_settings"),
					create_reset_button("reset_position_settings"),
					create_reset_button("reset_sound_settings"),
				},
			},
		},
	},
}
