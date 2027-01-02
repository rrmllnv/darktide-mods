local mod = get_mod("StimmCountdown")

local MODULES_PATH = "StimmCountdown/scripts/mods/StimmCountdown/"

local function load_module(module_name)
	return mod:io_dofile(MODULES_PATH .. module_name)
end

local StimmCountdownSettings = mod._stimm_countdown_settings or load_module("StimmCountdown_settings")
local StimmCountdownCore = load_module("StimmCountdown_core")
local StimmCountdownApi = load_module("StimmCountdown_api")
local StimmCountdownColors = load_module("StimmCountdown_colors")
local StimmCountdownNotify = load_module("StimmCountdown_notify")
local StimmCountdownCompat = load_module("StimmCountdown_compat")

local UIWidget = require("scripts/managers/ui/ui_widget")
local UIHudSettings = require("scripts/settings/ui/ui_hud_settings")
local UIFontSettings = require("scripts/managers/ui/ui_font_settings")

local STIMM_SLOT_NAME = "slot_pocketable_small"
local STIMM_ABILITY_TYPE = StimmCountdownCore.default_ability_type
local WEAPON_HANDLER_NAME = "HudElementPlayerWeaponHandler"
local TIMER_WIDGET_NAME = "stimm_timer"
local TIMER_WIDGET_VERSION = 2
local TIMER_BASE_OFFSET_X = -60
local TIMER_LAYER_OFFSET = 10
local TIMER_TEXT_WIDTH = 300
local TIMER_TEXT_HEIGHT = 80
local CHARGES_FONT_SCALE = 0.7
local HUD_ELEMENT_CLASS_NAME = "HudElementStimmCountdown"
local HUD_ELEMENT_DRAW_LAYER = 301

local settings_cache = StimmCountdownSettings.cache
local hud_colors = StimmCountdownSettings.hud_colors
local set_existing_color = StimmCountdownColors.set_existing_color

local slot_context = StimmCountdownCore.create_context()
local slot_result = StimmCountdownCore.create_internal_result()
local charges_text_cache = {}

StimmCountdownSettings.refresh_settings()
StimmCountdownNotify.init(StimmCountdownSettings)

mod._stimm_countdown_settings = StimmCountdownSettings
mod._stimm_countdown_modules = {
	settings = StimmCountdownSettings,
	core = StimmCountdownCore,
	colors = StimmCountdownColors,
	notify = StimmCountdownNotify,
	compat = StimmCountdownCompat,
}
mod.stimm_countdown_api = StimmCountdownApi.init(StimmCountdownCore, StimmCountdownSettings)

local function get_slot_element_from_handler(handler)
	local slot_data = handler and handler._player_weapons and handler._player_weapons[STIMM_SLOT_NAME]

	return slot_data and slot_data.hud_element_player_weapon
end

local function get_stimm_slot_element()
	local hud = Managers.ui and Managers.ui:get_hud()
	local handler = hud and hud:element(WEAPON_HANDLER_NAME)

	return get_slot_element_from_handler(handler)
end

local function get_charges_font_size(font_size)
	return math.round(font_size * CHARGES_FONT_SCALE)
end

local function create_text_style(font_size, color)
	local style = table.clone(UIFontSettings.hud_body)

	style.font_type = settings_cache.font_type
	style.font_size = font_size
	style.drop_shadow = true
	style.horizontal_alignment = "right"
	style.vertical_alignment = "center"
	style.text_horizontal_alignment = "right"
	style.text_vertical_alignment = "center"
	style.text_color = table.clone(color)
	style.size = { TIMER_TEXT_WIDTH, TIMER_TEXT_HEIGHT }
	style.offset = { 0, 0, TIMER_LAYER_OFFSET }

	return style
end

local function create_timer_widget_definition()
	local font_size = settings_cache.font_size

	return UIWidget.create_definition({
		{
			pass_type = "text",
			style_id = "text",
			value = "",
			value_id = "text",
			style = create_text_style(font_size, hud_colors.cooldown),
			visibility_function = function(content)
				return content.text ~= ""
			end,
		},
		{
			pass_type = "text",
			style_id = "charges",
			value = "",
			value_id = "charges",
			style = create_text_style(get_charges_font_size(font_size), hud_colors.charges),
			visibility_function = function(content)
				return content.charges ~= ""
			end,
		},
	}, "background", { visible = false, stimm_timer_version = TIMER_WIDGET_VERSION })
end

local timer_widget_definition = create_timer_widget_definition()

mod:hook_require(
	"scripts/ui/hud/elements/player_weapon/hud_element_player_weapon_definitions",
	function(definitions)
		if not definitions then
			return
		end

		definitions.widget_definitions = definitions.widget_definitions or {}
		definitions.widget_definitions[TIMER_WIDGET_NAME] = timer_widget_definition
	end
)

-- Slots created before a mod reload may carry an outdated widget or none at all.
local function ensure_timer_widget(element, ui_renderer)
	local widget = element._widgets_by_name[TIMER_WIDGET_NAME]

	if widget and widget.content.stimm_timer_version == TIMER_WIDGET_VERSION then
		return widget
	end

	local widgets = element._widgets

	if not widgets or not ui_renderer then
		return nil
	end

	local new_widget = element:_create_widget(TIMER_WIDGET_NAME, timer_widget_definition)
	local replaced = false

	if widget then
		UIWidget.destroy(ui_renderer, widget)

		for i = 1, #widgets do
			if widgets[i] == widget then
				widgets[i] = new_widget
				replaced = true

				break
			end
		end
	end

	if not replaced then
		widgets[#widgets + 1] = new_widget
	end

	return new_widget
end

local function hide_timer_widget(widget)
	local content = widget.content

	if content.visible == false and content.text == "" and (content.charges == nil or content.charges == "") then
		return
	end

	content.text = ""

	if content.charges ~= nil then
		content.charges = ""
	end

	content.visible = false
	widget.dirty = true
end

local function update_text_pass(content, style, value_id, text, color, font_type, font_size, offset_y)
	local changed = false

	if content[value_id] ~= text then
		content[value_id] = text
		changed = true
	end

	if text == "" then
		return changed
	end

	if set_existing_color(style.text_color, color, false) then
		changed = true
	end

	if style.font_type ~= font_type then
		style.font_type = font_type
		changed = true
	end

	if style.font_size ~= font_size then
		style.font_size = font_size
		changed = true
	end

	if style.offset[2] ~= offset_y then
		style.offset[2] = offset_y
		changed = true
	end

	return changed
end

local function show_timer_widget(widget, text, color, offset_x, offset_y, charges_text, charges_color)
	local content = widget.content
	local offset = widget.offset
	local font_type = settings_cache.font_type
	local font_size = settings_cache.font_size
	local charges_font_size = get_charges_font_size(font_size)
	local text_offset_y = 0
	local charges_offset_y = 0
	local changed = false

	if text ~= "" and charges_text ~= "" then
		text_offset_y = -math.round(charges_font_size * 0.5)
		charges_offset_y = math.round(font_size * 0.5)
	end

	if not content.visible then
		content.visible = true
		changed = true
	end

	if offset[1] ~= offset_x or offset[2] ~= offset_y then
		offset[1] = offset_x
		offset[2] = offset_y
		changed = true
	end

	if update_text_pass(content, widget.style.text, "text", text, color, font_type, font_size, text_offset_y) then
		changed = true
	end

	if update_text_pass(content, widget.style.charges, "charges", charges_text, charges_color, font_type, charges_font_size, charges_offset_y) then
		changed = true
	end

	if changed then
		widget.dirty = true
	end
end

local function format_charges(charges, max_charges)
	local texts_by_charges = charges_text_cache[max_charges]

	if not texts_by_charges then
		texts_by_charges = {}
		charges_text_cache[max_charges] = texts_by_charges
	end

	local text = texts_by_charges[charges]

	if not text then
		text = string.format("%d/%d", charges, max_charges)
		texts_by_charges[charges] = text
	end

	return text
end

local function reset_cooldown_tracking(element)
	if element then
		element._stimmcountdown_was_on_cooldown = false
	end
end

local function cleanup_stimm_slot_element(element)
	if not element then
		return
	end

	element._stimmcountdown_state = nil

	StimmCountdownColors.restore(element)

	local widget = element._widgets_by_name and element._widgets_by_name[TIMER_WIDGET_NAME]

	if widget then
		hide_timer_widget(widget)
	end

	reset_cooldown_tracking(element)
end

local function on_stimm_became_ready()
	StimmCountdownNotify.on_stimm_became_ready()
end

local function track_cooldown(element, result)
	if result.state == "unavailable" then
		element._stimmcountdown_was_on_cooldown = false
	elseif result.has_cooldown then
		element._stimmcountdown_was_on_cooldown = true
	elseif element._stimmcountdown_was_on_cooldown and result.is_ready then
		element._stimmcountdown_was_on_cooldown = false

		on_stimm_became_ready()
	end
end

local function apply_slot_colors(element)
	local icon_color = StimmCountdownSettings.get_state_icon_color(element._stimmcountdown_state)

	if icon_color and settings_cache.color_compat_mode == "yield" and StimmCountdownCompat.is_slot_recolored_by_other_mod(element) then
		icon_color = nil
	end

	StimmCountdownColors.apply(element, icon_color, settings_cache.slot_background_mode)
end

local function update_slot_timer(element, widget, result)
	local text = ""
	local color = hud_colors.cooldown

	if result.visible then
		text = result.text
		color = result.phase == "active" and StimmCountdownSettings.get_active_timer_color() or StimmCountdownSettings.get_cooldown_timer_color()
	elseif result.state == "ready" and result.next_charge_remaining_time > 0 and settings_cache.show_cooldown and settings_cache.show_next_charge_timer then
		text = StimmCountdownCore.format_seconds(result.next_charge_remaining_time, settings_cache.show_decimals)
		color = StimmCountdownSettings.get_cooldown_timer_color()
	end

	local charges_text = ""

	if settings_cache.show_charges and result.max_charges > 1 then
		charges_text = format_charges(result.charges, result.max_charges)
	end

	if text == "" and charges_text == "" then
		hide_timer_widget(widget)

		return
	end

	show_timer_widget(
		widget,
		text,
		color,
		TIMER_BASE_OFFSET_X + settings_cache.timer_offset_x,
		(element._height_offset or 0) + settings_cache.timer_offset_y,
		charges_text,
		text ~= "" and color or hud_colors.charges
	)
end

mod:hook_safe("HudElementPlayerWeapon", "update", function(self, dt, t, ui_renderer)
	if self._slot_name ~= STIMM_SLOT_NAME then
		return
	end

	local ability_extension = self._ability_extension

	if not ability_extension then
		cleanup_stimm_slot_element(self)

		return
	end

	if not StimmCountdownCore.validate_ability_extension(ability_extension) or not ability_extension:ability_is_equipped(STIMM_ABILITY_TYPE) then
		if self._stimmcountdown_state then
			cleanup_stimm_slot_element(self)
		end

		return
	end

	local widgets_by_name = self._widgets_by_name

	if not widgets_by_name then
		return
	end

	local widget = ensure_timer_widget(self, ui_renderer)

	if not widget then
		return
	end

	local player = self._data and self._data.player

	if not player or not player:unit_is_alive() then
		cleanup_stimm_slot_element(self)

		return
	end

	local extensions = self._parent and self._parent:player_extensions()
	local buff_extension = extensions and extensions.buff

	if not buff_extension then
		cleanup_stimm_slot_element(self)

		return
	end

	StimmCountdownCore.fill_context(slot_context, player, player.player_unit, ability_extension, buff_extension)

	local result = StimmCountdownCore.compute_pocketable_stimm_timer_state(slot_context, settings_cache, slot_result)

	StimmCountdownCore.clear_context(slot_context)

	if not result.has_matched_pocketable then
		cleanup_stimm_slot_element(self)

		return
	end

	self._stimmcountdown_state = result.state

	track_cooldown(self, result)

	if settings_cache.color_compat_mode ~= "override" then
		apply_slot_colors(self)
	end

	update_slot_timer(self, widget, result)
end)

-- Colors are applied right before drawing, after every update hook of other mods has run.
mod:hook("HudElementPlayerWeaponHandler", "draw", function(func, self, dt, t, ui_renderer, render_settings, input_service)
	if settings_cache.color_compat_mode == "override" then
		local element = get_slot_element_from_handler(self)

		if element and element._stimmcountdown_state then
			apply_slot_colors(element)
		end
	end

	return func(self, dt, t, ui_renderer, render_settings, input_service)
end)

UIHudSettings.element_draw_layers[HUD_ELEMENT_CLASS_NAME] = HUD_ELEMENT_DRAW_LAYER

mod:register_hud_element({
	class_name = HUD_ELEMENT_CLASS_NAME,
	filename = MODULES_PATH .. "hud_element_stimm_countdown",
	use_hud_scale = true,
	visibility_groups = { "alive", "communication_wheel", "tactical_overlay", "player_in_danger_zone" },
	validation_function = function(params)
		local game_mode_name = Managers.state.game_mode:game_mode_name()

		return not params.renderer_name and game_mode_name ~= "hub" and game_mode_name ~= "prologue_hub"
	end,
})

local function refresh_all_settings()
	StimmCountdownSettings.refresh_settings()
	StimmCountdownApi.clear_cache()
	StimmCountdownNotify.cancel_preview()
end

local function reset_settings_group(group_name, message_key)
	StimmCountdownSettings.reset_group(group_name)
	StimmCountdownApi.clear_cache()
	StimmCountdownNotify.cancel_preview()

	mod:notify("%s", mod:localize(message_key))
end

mod.reset_color_settings = function()
	reset_settings_group("color", "reset_color_settings_done")
end

mod.reset_font_settings = function()
	reset_settings_group("font", "reset_font_settings_done")
end

mod.reset_sound_settings = function()
	reset_settings_group("sound", "reset_sound_settings_done")
end

mod.reset_position_settings = function()
	reset_settings_group("position", "reset_position_settings_done")
end

mod.preview_ready_sound = function()
	StimmCountdownNotify.preview_ready_sound()
end

mod.on_all_mods_loaded = function()
	StimmCountdownCompat.init()
	StimmCountdownNotify.load_stimm_icon_package()
end

mod.on_enabled = function(initial_call)
	refresh_all_settings()
	reset_cooldown_tracking(get_stimm_slot_element())

	if not initial_call then
		StimmCountdownCompat.refresh()
	end
end

mod.on_disabled = function(initial_call)
	StimmCountdownApi.clear_cache()
	StimmCountdownNotify.cancel_preview()

	if not initial_call then
		cleanup_stimm_slot_element(get_stimm_slot_element())
	end
end

mod.on_unload = function(exit_game)
	StimmCountdownApi.clear_cache()
	StimmCountdownNotify.cancel_preview()

	if not exit_game then
		cleanup_stimm_slot_element(get_stimm_slot_element())
	end

	StimmCountdownNotify.release_packages()
end

mod.on_game_state_changed = function(status, state_name)
	if status == "exit" and state_name == "StateGameplay" then
		StimmCountdownApi.clear_cache()
	end
end

mod.on_setting_changed = function(setting_id)
	local previous_sound_event = settings_cache.ready_sound_event

	if not StimmCountdownSettings.refresh_setting(setting_id) then
		return
	end

	StimmCountdownApi.clear_cache()

	if setting_id == "ready_sound_event" and settings_cache.enable_ready_sound and settings_cache.ready_sound_event ~= previous_sound_event then
		StimmCountdownNotify.request_preview()
	end
end

mod.on_settings_reset = function()
	refresh_all_settings()
end

mod.update = function()
	StimmCountdownNotify.update()
end
