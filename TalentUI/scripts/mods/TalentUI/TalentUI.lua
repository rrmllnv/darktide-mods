local mod = get_mod("TalentUI")

mod.version = "1.4.0"

local TalentUIConstants = mod:io_dofile("TalentUI/scripts/mods/TalentUI/TalentUI_constants")
local TALENT_FRAME_PATH = TalentUIConstants.TALENT_FRAME_PATH
local TALENT_ABILITY_METADATA = TalentUIConstants.TALENT_ABILITY_METADATA
local WEAPON_SLOTS = TalentUIConstants.WEAPON_SLOTS

local TEAM_HUD_DEF_PATH = "scripts/ui/hud/elements/team_player_panel/hud_element_team_player_panel_definitions"

local UIWidget = require("scripts/managers/ui/ui_widget")
local UIHudSettings = require("scripts/settings/ui/ui_hud_settings")
local UIFontSettings = require("scripts/managers/ui/ui_font_settings")

local hud_body_font_settings = UIFontSettings.hud_body

local TalentUISettings = mod:io_dofile("TalentUI/scripts/mods/TalentUI/TalentUI_settings")

local NUM_ABILITY_TYPES = #TALENT_ABILITY_METADATA
local NUM_WEAPON_SLOTS = #WEAPON_SLOTS

-- Widget names are constant per slot, so build them once
local ABILITY_ICON_WIDGET_NAMES = {}
local ABILITY_TEXT_WIDGET_NAMES = {}
local WEAPON_ICON_WIDGET_NAMES = {}
local WEAPON_TEXT_WIDGET_NAMES = {}

for i = 1, NUM_ABILITY_TYPES do
	local name = TALENT_ABILITY_METADATA[i].name

	ABILITY_ICON_WIDGET_NAMES[i] = name .. "_icon"
	ABILITY_TEXT_WIDGET_NAMES[i] = name .. "_text"
end

for i = 1, NUM_WEAPON_SLOTS do
	local name = WEAPON_SLOTS[i].name

	WEAPON_ICON_WIDGET_NAMES[i] = name .. "_icon"
	WEAPON_TEXT_WIDGET_NAMES[i] = name .. "_text"
end

-- The text alignment setting as horizontal and vertical text alignment
local function get_text_alignments(text_alignment)
	if text_alignment == "left" then
		return "left", "center"
	elseif text_alignment == "right" then
		return "right", "center"
	elseif text_alignment == "top" then
		return "center", "top"
	elseif text_alignment == "bottom" then
		return "center", "bottom"
	end

	return "center", "center"
end

local function new_offsets(count)
	local offsets = {}

	for i = 1, count do
		offsets[i] = {
			0,
			0,
		}
	end

	return offsets
end

-- The teammate widgets' layout, read from the settings. The game requires the team panel definitions once per process,
-- so they only ever take the layout of that moment; each panel applies the current one again whenever it changed (see
-- apply_teammate_layout). The offsets are filled in place, so a change creates no tables.
local ability_layout = {
	icon_size = 0,
	font_size = 0,
	text_horizontal_alignment = "center",
	text_vertical_alignment = "center",
	icon_offsets = new_offsets(NUM_ABILITY_TYPES),
	text_offsets = new_offsets(NUM_ABILITY_TYPES),
}

local weapon_layout = {
	icon_width = TalentUISettings.teammate_weapon_icon_width,
	icon_height = TalentUISettings.teammate_weapon_icon_height,
	font_size = 0,
	text_horizontal_alignment = "center",
	text_vertical_alignment = "center",
	icon_offsets = new_offsets(NUM_WEAPON_SLOTS),
	text_offsets = new_offsets(NUM_WEAPON_SLOTS),
}

-- Bumped on every layout refresh; each panel compares it with the version it applied last
local layout_version = 0

local function refresh_teammate_layout()
	local icon_size = mod:get("teammate_ability_icon_size") or TalentUISettings.teammate_ability_icon_size
	local icon_text_alignment = mod:get("teammate_ability_text_alignment") or TalentUISettings.teammate_ability_text_alignment
	local ability_spacing = mod:get("teammate_ability_spacing") or TalentUISettings.teammate_ability_spacing
	local horizontal_offset = mod:get("teammate_ability_horizontal_offset") or TalentUISettings.teammate_ability_horizontal_offset
	local vertical_offset = mod:get("teammate_ability_vertical_offset") or TalentUISettings.teammate_ability_vertical_offset
	local is_horizontal = (mod:get("teammate_ability_orientation") or TalentUISettings.teammate_ability_orientation) == "horizontal"
	local text_offset = TalentUISettings.teammate_ability_text_offset

	ability_layout.icon_size = icon_size
	ability_layout.font_size = mod:get("teammate_ability_cooldown_font_size") or TalentUISettings.teammate_ability_cooldown_font_size
	ability_layout.text_horizontal_alignment, ability_layout.text_vertical_alignment = get_text_alignments(icon_text_alignment)

	for i = 1, NUM_ABILITY_TYPES do
		local offset_x, offset_y

		if is_horizontal then
			offset_x = horizontal_offset + ability_spacing + (i - 1) * (icon_size + ability_spacing)
			offset_y = vertical_offset
		else
			offset_x = horizontal_offset + ability_spacing
			offset_y = vertical_offset + ability_spacing + (i - 1) * (icon_size + ability_spacing)
		end

		local text_offset_x = offset_x
		local text_offset_y = offset_y

		if icon_text_alignment == "left" then
			text_offset_x = offset_x - text_offset
		elseif icon_text_alignment == "right" then
			text_offset_x = offset_x + text_offset
		elseif icon_text_alignment == "top" then
			text_offset_y = offset_y - text_offset
		elseif icon_text_alignment == "bottom" then
			text_offset_y = offset_y + text_offset
		end

		local icon_offset = ability_layout.icon_offsets[i]
		local ability_text_offset = ability_layout.text_offsets[i]

		icon_offset[1], icon_offset[2] = offset_x, offset_y
		ability_text_offset[1], ability_text_offset[2] = text_offset_x, text_offset_y
	end

	local weapon_icon_width = weapon_layout.icon_width
	local weapon_icon_height = weapon_layout.icon_height
	local weapon_spacing = mod:get("teammate_weapon_spacing") or TalentUISettings.teammate_weapon_spacing
	local weapon_horizontal_offset = mod:get("teammate_weapon_horizontal_offset") or TalentUISettings.teammate_weapon_horizontal_offset
	local weapon_vertical_offset = mod:get("teammate_weapon_vertical_offset") or TalentUISettings.teammate_weapon_vertical_offset
	local is_horizontal_weapon = (mod:get("teammate_weapon_orientation") or TalentUISettings.teammate_weapon_orientation) == "horizontal"
	local weapon_text_alignment = mod:get("teammate_weapon_text_alignment") or TalentUISettings.teammate_weapon_text_alignment
	local weapon_ammo_text_offset_x = mod:get("teammate_weapon_ammo_text_offset_x") or TalentUISettings.teammate_weapon_ammo_text_offset_x
	local weapon_ammo_text_offset_y = mod:get("teammate_weapon_ammo_text_offset_y") or TalentUISettings.teammate_weapon_ammo_text_offset_y

	weapon_layout.font_size = mod:get("teammate_weapon_ammo_font_size") or TalentUISettings.teammate_weapon_ammo_font_size
	weapon_layout.text_horizontal_alignment, weapon_layout.text_vertical_alignment = get_text_alignments(weapon_text_alignment)

	for i = 1, NUM_WEAPON_SLOTS do
		local offset_x, offset_y

		if is_horizontal_weapon then
			offset_x = weapon_horizontal_offset + weapon_spacing + (i - 1) * (weapon_icon_width + weapon_spacing)
			offset_y = weapon_vertical_offset
		else
			offset_x = weapon_horizontal_offset + weapon_spacing
			offset_y = weapon_vertical_offset + (i - 1) * (weapon_icon_height + weapon_spacing)
		end

		local text_offset_x = offset_x
		local text_offset_y = offset_y

		if weapon_text_alignment == "left" then
			text_offset_x = offset_x - weapon_ammo_text_offset_x
		elseif weapon_text_alignment == "right" then
			text_offset_x = offset_x + weapon_ammo_text_offset_x
		elseif weapon_text_alignment == "top" then
			text_offset_y = offset_y - weapon_ammo_text_offset_y
		elseif weapon_text_alignment == "bottom" then
			text_offset_y = offset_y + weapon_ammo_text_offset_y
		end

		local icon_offset = weapon_layout.icon_offsets[i]
		local weapon_text_offset = weapon_layout.text_offsets[i]

		icon_offset[1], icon_offset[2] = offset_x, offset_y
		weapon_text_offset[1], weapon_text_offset[2] = text_offset_x, text_offset_y
	end

	layout_version = layout_version + 1
end

refresh_teammate_layout()

mod:hook_require(TEAM_HUD_DEF_PATH, function(instance)
	local icon_size = ability_layout.icon_size

	for i = 1, NUM_ABILITY_TYPES do
		local ability_type = TALENT_ABILITY_METADATA[i]
		local icon_offset = ability_layout.icon_offsets[i]
		local text_offset = ability_layout.text_offsets[i]

		instance.widget_definitions[ABILITY_ICON_WIDGET_NAMES[i]] = UIWidget.create_definition({
			{
				pass_type = "texture",
				style_id = "icon",
				value = "content/ui/materials/frames/talents/talent_icon_container",
				style = {
					horizontal_alignment = "left",
					vertical_alignment = "top",
					scale_to_material = true,
					material_values = {
						frame = TALENT_FRAME_PATH .. ability_type.frame,
						icon_mask = TALENT_FRAME_PATH .. ability_type.mask,
						icon = nil,
						gradient_map = nil,
						intensity = 0,
						saturation = 1,
					},
					offset = {
						icon_offset[1],
						icon_offset[2],
						3,
					},
					size = {
						icon_size,
						icon_size,
					},
					color = UIHudSettings.color_tint_main_2,
				},
			},
		}, "background")

		instance.widget_definitions[ABILITY_TEXT_WIDGET_NAMES[i]] = UIWidget.create_definition({
			{
				pass_type = "text",
				style_id = "text",
				value_id = "text",
				value = "",
				style = {
					horizontal_alignment = "left",
					vertical_alignment = "top",
					text_horizontal_alignment = ability_layout.text_horizontal_alignment,
					text_vertical_alignment = ability_layout.text_vertical_alignment,
					font_type = hud_body_font_settings.font_type or "machine_medium",
					font_size = ability_layout.font_size,
					line_spacing = 1.2,
					text_color = UIHudSettings.color_tint_main_1,
					drop_shadow = true,
					offset = {
						text_offset[1],
						text_offset[2],
						4,
					},
					size = {
						icon_size,
						icon_size,
					},
				},
			},
		}, "background")
	end

	local weapon_icon_width = weapon_layout.icon_width
	local weapon_icon_height = weapon_layout.icon_height

	for i = 1, NUM_WEAPON_SLOTS do
		local icon_offset = weapon_layout.icon_offsets[i]
		local text_offset = weapon_layout.text_offsets[i]

		instance.widget_definitions[WEAPON_ICON_WIDGET_NAMES[i]] = UIWidget.create_definition({
			{
				pass_type = "texture",
				style_id = "icon",
				value_id = "icon",
				value = "content/ui/materials/icons/weapons/hud/combat_blade_01",
				style = {
					horizontal_alignment = "left",
					vertical_alignment = "top",
					offset = {
						icon_offset[1],
						icon_offset[2],
						1,
					},
					size = {
						weapon_icon_width,
						weapon_icon_height,
					},
					color = UIHudSettings.color_tint_main_2,
				},
			},
		}, "background")

		instance.widget_definitions[WEAPON_TEXT_WIDGET_NAMES[i]] = UIWidget.create_definition({
			{
				pass_type = "text",
				style_id = "text",
				value_id = "text",
				value = "",
				style = {
					horizontal_alignment = "left",
					vertical_alignment = "top",
					text_horizontal_alignment = weapon_layout.text_horizontal_alignment,
					text_vertical_alignment = weapon_layout.text_vertical_alignment,
					font_type = hud_body_font_settings.font_type or "machine_medium",
					font_size = weapon_layout.font_size,
					line_spacing = 1.2,
					text_color = UIHudSettings.color_tint_main_1,
					drop_shadow = true,
					offset = {
						text_offset[1],
						text_offset[2],
						4,
					},
					size = {
						weapon_icon_width,
						weapon_icon_height,
					},
				},
			},
		}, "background")
	end
end)

local function set_widget_style(widget, style, offset, width, height)
	local style_offset = style.offset
	local style_size = style.size

	style_offset[1], style_offset[2] = offset[1], offset[2]
	style_size[1], style_size[2] = width, height
	widget.dirty = true
end

-- Moves, resizes and realigns a panel's TalentUI widgets to the current layout
local function apply_teammate_layout(self)
	self._talentui_layout_version = layout_version

	local widgets_by_name = self._widgets_by_name
	local icon_size = ability_layout.icon_size

	for i = 1, NUM_ABILITY_TYPES do
		local icon_widget = widgets_by_name[ABILITY_ICON_WIDGET_NAMES[i]]

		if icon_widget then
			set_widget_style(icon_widget, icon_widget.style.icon, ability_layout.icon_offsets[i], icon_size, icon_size)
		end

		local text_widget = widgets_by_name[ABILITY_TEXT_WIDGET_NAMES[i]]

		if text_widget then
			local text_style = text_widget.style.text

			text_style.text_horizontal_alignment = ability_layout.text_horizontal_alignment
			text_style.text_vertical_alignment = ability_layout.text_vertical_alignment
			text_style.font_size = ability_layout.font_size
			set_widget_style(text_widget, text_style, ability_layout.text_offsets[i], icon_size, icon_size)
		end
	end

	local weapon_icon_width = weapon_layout.icon_width
	local weapon_icon_height = weapon_layout.icon_height

	for i = 1, NUM_WEAPON_SLOTS do
		local icon_widget = widgets_by_name[WEAPON_ICON_WIDGET_NAMES[i]]

		if icon_widget then
			set_widget_style(icon_widget, icon_widget.style.icon, weapon_layout.icon_offsets[i], weapon_icon_width, weapon_icon_height)
		end

		local text_widget = widgets_by_name[WEAPON_TEXT_WIDGET_NAMES[i]]

		if text_widget then
			local text_style = text_widget.style.text

			text_style.text_horizontal_alignment = weapon_layout.text_horizontal_alignment
			text_style.text_vertical_alignment = weapon_layout.text_vertical_alignment
			text_style.font_size = weapon_layout.font_size
			set_widget_style(text_widget, text_style, weapon_layout.text_offsets[i], weapon_icon_width, weapon_icon_height)
		end
	end
end

local function reset_talent_ui_settings()
	mod:set("teammate_ability_position_preset", "default")
	mod:set("teammate_ability_vertical_offset", TalentUISettings.teammate_ability_vertical_offset)
	mod:set("teammate_ability_horizontal_offset", TalentUISettings.teammate_ability_horizontal_offset)
	mod:set("teammate_ability_orientation", TalentUISettings.teammate_ability_orientation)
	mod:set("teammate_ability_spacing", TalentUISettings.teammate_ability_spacing)
	mod:set("teammate_ability_text_alignment", TalentUISettings.teammate_ability_text_alignment)
	mod:set("teammate_ability_icon_size", TalentUISettings.teammate_ability_icon_size)
	mod:set("teammate_ability_cooldown_font_size", TalentUISettings.teammate_ability_cooldown_font_size)
	mod:set("teammate_weapon_position_preset", "default")
	mod:set("teammate_weapon_horizontal_offset", TalentUISettings.teammate_weapon_horizontal_offset)
	mod:set("teammate_weapon_vertical_offset", TalentUISettings.teammate_weapon_vertical_offset)
	mod:set("teammate_weapon_orientation", TalentUISettings.teammate_weapon_orientation)
	mod:set("teammate_weapon_spacing", TalentUISettings.teammate_weapon_spacing)
	mod:set("teammate_weapon_text_alignment", TalentUISettings.teammate_weapon_text_alignment)
	mod:set("teammate_weapon_ammo_font_size", TalentUISettings.teammate_weapon_ammo_font_size)
	mod:set("teammate_weapon_ammo_text_offset_x", TalentUISettings.teammate_weapon_ammo_text_offset_x)
	mod:set("teammate_weapon_ammo_text_offset_y", TalentUISettings.teammate_weapon_ammo_text_offset_y)
end

function mod.on_setting_changed(setting_id)
	if setting_id == "reset_talent_ui_settings" then
		if mod:get("reset_talent_ui_settings") == 1 then
			mod:notify("Settings Reset")
			mod:set("reset_talent_ui_settings", 0)
			reset_talent_ui_settings()
		end
	elseif setting_id == "teammate_ability_position_preset" then
		local preset = mod:get("teammate_ability_position_preset")

		if TalentUISettings.teammate_ability_position_presets and TalentUISettings.teammate_ability_position_presets[preset] then
			local preset_values = TalentUISettings.teammate_ability_position_presets[preset]
			if preset_values.vertical_offset then
				mod:set("teammate_ability_vertical_offset", preset_values.vertical_offset)
			end
			if preset_values.horizontal_offset then
				mod:set("teammate_ability_horizontal_offset", preset_values.horizontal_offset)
			end
			if preset_values.orientation then
				mod:set("teammate_ability_orientation", preset_values.orientation)
			end
			if preset_values.text_alignment then
				mod:set("teammate_ability_text_alignment", preset_values.text_alignment)
			end
			if preset_values.icon_size then
				mod:set("teammate_ability_icon_size", preset_values.icon_size)
			end
			if preset_values.spacing then
				mod:set("teammate_ability_spacing", preset_values.spacing)
			end
			if preset_values.cooldown_font_size then
				mod:set("teammate_ability_cooldown_font_size", preset_values.cooldown_font_size)
			end
			if preset_values.text_offset then
				mod:set("teammate_ability_text_offset", preset_values.text_offset)
			end
			if preset_values.show_aura_icon ~= nil then
				mod:set("show_teammate_aura_icon", preset_values.show_aura_icon)
			end
		end
	elseif setting_id == "teammate_weapon_position_preset" then
		local preset = mod:get("teammate_weapon_position_preset")

		if TalentUISettings.teammate_weapon_position_presets and TalentUISettings.teammate_weapon_position_presets[preset] then
			local preset_values = TalentUISettings.teammate_weapon_position_presets[preset]
			if preset_values.icon_width then
				mod:set("teammate_weapon_icon_width", preset_values.icon_width)
			end
			if preset_values.icon_height then
				mod:set("teammate_weapon_icon_height", preset_values.icon_height)
			end
			if preset_values.vertical_offset then
				mod:set("teammate_weapon_vertical_offset", preset_values.vertical_offset)
			end
			if preset_values.horizontal_offset then
				mod:set("teammate_weapon_horizontal_offset", preset_values.horizontal_offset)
			end
			if preset_values.orientation then
				mod:set("teammate_weapon_orientation", preset_values.orientation)
			end
			if preset_values.spacing then
				mod:set("teammate_weapon_spacing", preset_values.spacing)
			end
			if preset_values.show_ammo ~= nil then
				mod:set("teammate_weapon_show_ammo", preset_values.show_ammo)
			end
			if preset_values.text_alignment then
				mod:set("teammate_weapon_text_alignment", preset_values.text_alignment)
			end
			if preset_values.ammo_font_size then
				mod:set("teammate_weapon_ammo_font_size", preset_values.ammo_font_size)
			end
			if preset_values.ammo_text_offset_x then
				mod:set("teammate_weapon_ammo_text_offset_x", preset_values.ammo_text_offset_x)
			end
			if preset_values.ammo_text_offset_y then
				mod:set("teammate_weapon_ammo_text_offset_y", preset_values.ammo_text_offset_y)
			end
		end
	end

	-- Preset/reset handlers write settings via mod:set(), which does not re-trigger on_setting_changed
	if mod.refresh_teammate_ability_settings then
		mod.refresh_teammate_ability_settings()
	end
	if mod.refresh_teammate_weapon_settings then
		mod.refresh_teammate_weapon_settings()
	end
	if mod.refresh_local_ability_settings then
		mod.refresh_local_ability_settings()
	end

	-- the panels pick the new layout up on their next update
	refresh_teammate_layout()
end

local function update_player_features_hook(func, self, dt, t, player, ui_renderer)
	func(self, dt, t, player, ui_renderer)

	if self._talentui_layout_version ~= layout_version then
		apply_teammate_layout(self)
	end

	if mod.update_teammate_all_abilities then
		mod.update_teammate_all_abilities(self, player, dt)
	end

	if mod.update_teammate_weapons then
		mod.update_teammate_weapons(self, player, dt)
	end
end

mod:hook("HudElementTeamPlayerPanel", "_update_player_features", update_player_features_hook)

mod:hook_safe("HudElementTeamPlayerPanel", "destroy", function(self)
	local player = self._data.player
	if player then
		local success, player_name = pcall(function()
			return player:name()
		end)
		if success and player_name then
			if mod.clear_teammate_all_abilities_data then
				mod.clear_teammate_all_abilities_data(player_name)
			end
			if mod.clear_teammate_weapons_data then
				local player_peer_id = player:peer_id()
				if player_peer_id then
					local player_unique_id = player:unique_id()
					local player_identifier = player_unique_id or tostring(player_peer_id)
					mod.clear_teammate_weapons_data(player_identifier)
				end
			end
		end
	end
end)

mod:io_dofile("TalentUI/scripts/mods/TalentUI/TalentUI_teammate_ability")
mod:io_dofile("TalentUI/scripts/mods/TalentUI/TalentUI_teammate_weapons")
mod:io_dofile("TalentUI/scripts/mods/TalentUI/TalentUI_local_ability")
