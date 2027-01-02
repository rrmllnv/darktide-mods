local mod = get_mod("StimmCountdown")

require("scripts/ui/hud/elements/hud_element_base")

local HudElementPlayerWeaponHandlerSettings = require("scripts/ui/hud/elements/player_weapon_handler/hud_element_player_weapon_handler_settings")
local MasterItems = require("scripts/backend/master_items")
local UIFontSettings = require("scripts/managers/ui/ui_font_settings")
local UIWidget = require("scripts/managers/ui/ui_widget")
local UIWorkspaceSettings = require("scripts/settings/ui/ui_workspace_settings")

local modules = mod._stimm_countdown_modules
local StimmCountdownSettings = modules.settings
local StimmCountdownCore = modules.core
local StimmCountdownNotify = modules.notify
local StimmCountdownCompat = modules.compat
local set_existing_color = modules.colors.set_existing_color
local settings_cache = StimmCountdownSettings.cache

local WEAPON_HANDLER_NAME = "HudElementPlayerWeaponHandler"
local PIVOT_ID = "weapon_pivot"
local ROW_ID = "stimm_row"
local MAX_ROWS = 2
local ITEM_PATH_PREFIX = "content/items/pocketable/"
local TEXT_OFFSET_X = -60
local TEXT_WIDTH = 300
local TEXT_HEIGHT = 80

local PICKUP_STIMMS = {
	syringe_speed_boost_buff = { item = "syringe_speed_boost_pocketable", color = { 255, 0, 127, 218 } },
	syringe_power_boost_buff = { item = "syringe_power_boost_pocketable", color = { 255, 205, 51, 26 } },
	syringe_ability_boost_buff = { item = "syringe_ability_boost_pocketable", color = { 255, 230, 192, 13 } },
	syringe_heal_corruption_buff = { item = "syringe_corruption_pocketable", color = { 255, 38, 205, 26 } },
	syringe_broker_buff = { item = "syringe_broker_pocketable", color = { 255, 208, 69, 255 } },
}

local row_size = HudElementPlayerWeaponHandlerSettings.size_small
local row_spacing = HudElementPlayerWeaponHandlerSettings.weapon_spacing[2]
local icon_scale = 1 - HudElementPlayerWeaponHandlerSettings.icon_shrink_scale
local icon_width = HudElementPlayerWeaponHandlerSettings.icon_size[1] * icon_scale
local icon_height = HudElementPlayerWeaponHandlerSettings.icon_size[2] * icon_scale

local scenegraph_definition = {
	screen = UIWorkspaceSettings.screen,
	weapon_pivot = {
		horizontal_alignment = "right",
		parent = "screen",
		vertical_alignment = "bottom",
		size = table.clone(HudElementPlayerWeaponHandlerSettings.size),
		position = table.clone(HudElementPlayerWeaponHandlerSettings.screen_offset),
	},
	stimm_row = {
		horizontal_alignment = "right",
		parent = PIVOT_ID,
		vertical_alignment = "bottom",
		size = table.clone(row_size),
		position = { 0, 0, 0 },
	},
}

local function create_row_widget_definition()
	local text_style = table.clone(UIFontSettings.hud_body)

	text_style.font_type = settings_cache.font_type
	text_style.font_size = settings_cache.font_size
	text_style.drop_shadow = true
	text_style.horizontal_alignment = "right"
	text_style.vertical_alignment = "center"
	text_style.text_horizontal_alignment = "right"
	text_style.text_vertical_alignment = "center"
	text_style.text_color = table.clone(StimmCountdownSettings.hud_colors.active)
	text_style.size = { TEXT_WIDTH, TEXT_HEIGHT }
	text_style.offset = { TEXT_OFFSET_X, 0, 10 }

	return UIWidget.create_definition({
		{
			pass_type = "texture",
			style_id = "icon",
			value_id = "icon",
			style = {
				horizontal_alignment = "right",
				vertical_alignment = "center",
				size = { icon_width, icon_height },
				offset = { 0, 0, 4 },
				color = table.clone(StimmCountdownSettings.hud_colors.active),
			},
			visibility_function = function(content)
				return content.icon_visible
			end,
		},
		{
			pass_type = "text",
			style_id = "text",
			value = "",
			value_id = "text",
			style = text_style,
		},
	}, ROW_ID, { visible = false, icon_visible = false })
end

local widget_definitions = {}
local row_widget_names = {}

for i = 1, MAX_ROWS do
	local widget_name = "stimm_row_" .. i

	row_widget_names[i] = widget_name
	widget_definitions[widget_name] = create_row_widget_definition()
end

local function resolve_icon(stimm)
	if stimm.icon_resolved then
		return stimm.icon
	end

	if not Managers.backend or not MasterItems.has_data() then
		return nil
	end

	stimm.icon_resolved = true

	local item = rawget(MasterItems.get_cached(), ITEM_PATH_PREFIX .. stimm.item)
	local hud_icon = item and item.hud_icon

	if type(hud_icon) == "string" and hud_icon ~= "" and StimmCountdownNotify.hold_package(hud_icon) then
		stimm.icon = hud_icon
	end

	return stimm.icon
end

local function preload_icons()
	for _, stimm in pairs(PICKUP_STIMMS) do
		resolve_icon(stimm)
	end
end

local function get_weapon_stack_height(handler)
	local player_weapons_array = handler and handler._player_weapons_array

	if not player_weapons_array then
		return 0
	end

	local height_offset = 0

	for i = 1, #player_weapons_array do
		local data = player_weapons_array[i]
		local weapon = data.hud_element_player_weapon

		if weapon then
			local wield_progress = data.wield_progress or 0
			local is_weapon = weapon:is_weapon()
			local size = is_weapon and HudElementPlayerWeaponHandlerSettings.weapon_size or HudElementPlayerWeaponHandlerSettings.size
			local size_small = is_weapon and HudElementPlayerWeaponHandlerSettings.weapon_size_small or HudElementPlayerWeaponHandlerSettings.size_small
			local height = size_small[2] + (size[2] - size_small[2]) * wield_progress

			height_offset = height_offset + height + row_spacing
		end
	end

	return height_offset
end

local HudElementStimmCountdown = class("HudElementStimmCountdown", "HudElementBase")

HudElementStimmCountdown.init = function(self, parent, draw_layer, start_scale)
	HudElementStimmCountdown.super.init(self, parent, draw_layer, start_scale, {
		scenegraph_definition = scenegraph_definition,
		widget_definitions = widget_definitions,
	})

	self._context = StimmCountdownCore.create_context()
	self._active_buffs = {}
	self._row_widgets = {}
	self._icons_preloaded = false

	for i = 1, MAX_ROWS do
		self._row_widgets[i] = self._widgets_by_name[row_widget_names[i]]
	end
end

HudElementStimmCountdown._hide_rows = function(self, first_row)
	local row_widgets = self._row_widgets

	for i = first_row, MAX_ROWS do
		row_widgets[i].content.visible = false
	end
end

HudElementStimmCountdown._sync_pivot = function(self, handler)
	local handler_scenegraph = handler and handler._ui_scenegraph
	local source = handler_scenegraph and rawget(handler_scenegraph, PIVOT_ID)

	if not source then
		return
	end

	local pivot = self._ui_scenegraph[PIVOT_ID]
	local source_position = source.position
	local position = pivot.position

	if position[1] ~= source_position[1]
		or position[2] ~= source_position[2]
		or pivot.horizontal_alignment ~= source.horizontal_alignment
		or pivot.vertical_alignment ~= source.vertical_alignment
	then
		self:set_scenegraph_position(PIVOT_ID, source_position[1], source_position[2], nil, source.horizontal_alignment, source.vertical_alignment)
	end
end

HudElementStimmCountdown._update_row = function(self, widget, active_buff, offset_x, offset_y)
	local stimm = PICKUP_STIMMS[active_buff.template]
	local color = settings_cache.pickup_stimm_color_by_type and stimm.color or StimmCountdownSettings.get_active_timer_color()
	local content = widget.content
	local text_style = widget.style.text
	local icon = resolve_icon(stimm)
	local icon_visible = icon ~= nil and StimmCountdownNotify.is_package_loaded(icon)

	content.visible = true
	content.text = StimmCountdownCore.format_seconds(active_buff.remaining_time, settings_cache.show_decimals)
	content.icon_visible = icon_visible

	text_style.font_type = settings_cache.font_type
	text_style.font_size = settings_cache.font_size
	text_style.offset[1] = icon_visible and TEXT_OFFSET_X or 0
	set_existing_color(text_style.text_color, color, false)

	if icon_visible then
		content.icon = icon
		set_existing_color(widget.style.icon.color, color, false)
	end

	widget.offset[1] = offset_x
	widget.offset[2] = offset_y
end

HudElementStimmCountdown.update = function(self, dt, t, ui_renderer, render_settings, input_service)
	local parent = self._parent
	local handler = parent:element(WEAPON_HANDLER_NAME)
	local count = 0

	if settings_cache.show_pickup_stimms and not StimmCountdownCompat.should_hide_pickup_timer() then
		if not self._icons_preloaded then
			self._icons_preloaded = true

			preload_icons()
		end

		local player = parent:player()
		local extensions = parent:player_extensions()

		if player and extensions and extensions.buff and player:unit_is_alive() then
			local context = StimmCountdownCore.fill_context(self._context, player, player.player_unit, extensions.ability, extensions.buff)
			count = StimmCountdownCore.collect_pickup_buffs(context, self._active_buffs, MAX_ROWS, settings_cache)

			StimmCountdownCore.clear_context(context)
		end
	end

	if count > 0 then
		self:_sync_pivot(handler)

		local offset_x = settings_cache.pickup_stimm_offset_x
		local offset_y = settings_cache.pickup_stimm_offset_y - get_weapon_stack_height(handler)
		local row_step = row_size[2] + row_spacing

		for i = 1, count do
			self:_update_row(self._row_widgets[i], self._active_buffs[i], offset_x, offset_y - (i - 1) * row_step)
		end
	end

	self:_hide_rows(count + 1)

	HudElementStimmCountdown.super.update(self, dt, t, ui_renderer, render_settings, input_service)
end

HudElementStimmCountdown.destroy = function(self, ui_renderer)
	self._row_widgets = nil
	self._active_buffs = nil
	self._context = nil

	HudElementStimmCountdown.super.destroy(self, ui_renderer)
end

return HudElementStimmCountdown
