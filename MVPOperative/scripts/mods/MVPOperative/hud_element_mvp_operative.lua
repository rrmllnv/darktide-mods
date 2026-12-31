local mod = get_mod("MVPOperative")

local UIWorkspaceSettings = mod:original_require("scripts/settings/ui/ui_workspace_settings")
local UIWidget = mod:original_require("scripts/managers/ui/ui_widget")
local UIRenderer = mod:original_require("scripts/managers/ui/ui_renderer")
local Text = mod:original_require("scripts/utilities/ui/text")

local Z = 60
local MAX_PLAYERS = mod.HUD_MAX_PLAYERS
local ICON_SIZE = 18
local ICON_GAP = 4
local ICON_FONT_TYPE = "proxima_nova_bold"
local ICON_FONT_SIZE = 16
local NAME_MAX_WIDTH = 148
local KILLS_RESERVED_TEXT = "999.9K"
local DAMAGE_RESERVED_TEXT = "999.99M"
local MVP_PERCENT_RESERVED_TEXT = "100.00%"
local MVP_POINTS_RESERVED_TEXT = "9999.99"
local TEAM_PANEL_PACKAGE = "packages/ui/hud/team_player_panel/team_player_panel"
local TEAM_PANEL_PACKAGE_REFERENCE = "MVPOperative_team_panel_background"
local TEAM_PANEL_BACKGROUND = "content/ui/materials/hud/backgrounds/terminal_background_team_panels"
local BORDER_WIDTH = 4

local function text_pass(id)
	return {
		pass_type = "text",
		value_id = id,
		value = "",
		style_id = id,
		style = {
			offset = { 0, 0, Z + 2 },
			size = { 10, 10 },
			font_type = "mono_tide_bold",
			font_size = 14,
			text_horizontal_alignment = "left",
			text_vertical_alignment = "center",
			text_color = { 255, 240, 240, 240 },
		},
	}
end

local function icon_pass(id)
	return {
		pass_type = "text",
		value_id = id,
		value = "",
		style_id = id,
		style = {
			offset = { 0, 0, Z + 2 },
			size = { ICON_SIZE, ICON_SIZE },
			font_type = ICON_FONT_TYPE,
			font_size = ICON_FONT_SIZE,
			text_horizontal_alignment = "center",
			text_vertical_alignment = "center",
			text_color = { 255, 240, 240, 240 },
		},
	}
end

local function background_pass(id, z)
	return {
		pass_type = "texture",
		style_id = id,
		value = TEAM_PANEL_BACKGROUND,
		style = {
			horizontal_alignment = "left",
			vertical_alignment = "top",
			offset = { 0, 0, z },
			size = { 10, 10 },
			color = Color.terminal_background_gradient(178.5, true),
		},
	}
end

local function line_pass(id, z)
	return {
		pass_type = "rect",
		style_id = id,
		style = {
			horizontal_alignment = "left",
			vertical_alignment = "top",
			offset = { 0, 0, z },
			size = { BORDER_WIDTH, 10 },
			color = Color.terminal_corner(nil, true),
			default_color = Color.terminal_corner(nil, true),
			highlight_color = Color.terminal_corner_hover(nil, true),
		},
	}
end

local function ensure_team_panel_package()
	if not Managers.package then
		return false
	end

	if Managers.package:has_loaded(TEAM_PANEL_PACKAGE) then
		return true
	end

	if not Managers.package:is_loading(TEAM_PANEL_PACKAGE) then
		Managers.package:load(TEAM_PANEL_PACKAGE, TEAM_PANEL_PACKAGE_REFERENCE, nil, true)
	end

	return false
end

local function node(w, h)
	return {
		parent = "screen",
		vertical_alignment = "center",
		horizontal_alignment = "center",
		size = { w, h },
		position = { 0, 0, Z },
	}
end

local function build()
	local d = {
		pad = 8,
		gap = 14,
		row_h = 22,
		node_w = 460,
		icon_size = ICON_SIZE,
		icon_gap = ICON_GAP,
		name_max_width = NAME_MAX_WIDTH,
	}
	d.live_h = d.row_h * (MAX_PLAYERS + 1) + d.pad

	local live_passes = {
		background_pass("bg", Z),
		line_pass("line", Z + 1),
		text_pass("label_player"),
		text_pass("label_mvp"),
		text_pass("label_kills"),
		text_pass("label_damage"),
	}

	for r = 1, MAX_PLAYERS do
		live_passes[#live_passes + 1] = icon_pass("icon_" .. r)
		live_passes[#live_passes + 1] = text_pass("name_" .. r)
		live_passes[#live_passes + 1] = text_pass("mvp_" .. r)
		live_passes[#live_passes + 1] = text_pass("kills_" .. r)
		live_passes[#live_passes + 1] = text_pass("damage_" .. r)
	end

	return {
		scenegraph_definition = {
			screen = UIWorkspaceSettings.screen,
			live = node(d.node_w, d.live_h),
		},
		widget_definitions = {
			live = UIWidget.create_definition(live_passes, "live"),
		},
	}, d
end

local function hud_pos(setting_id, fallback)
	local value = tonumber(mod:get(setting_id))
	if value == nil then
		value = fallback
	end

	return math.clamp(value, 0, 100)
end

local function place(widget, node_w, node_h, w, h)
	local sw, sh = 1920, 1080
	if RESOLUTION_LOOKUP and RESOLUTION_LOOKUP.width then
		local inv = RESOLUTION_LOOKUP.inverse_scale or 1
		sw, sh = RESOLUTION_LOOKUP.width * inv, RESOLUTION_LOOKUP.height * inv
	end

	local px = hud_pos("hud_pos_x", mod.HUD_POS_X)
	local py = hud_pos("hud_pos_y", mod.HUD_POS_Y)
	widget.offset[1] = (sw - w) * px / 100 - (sw - node_w) / 2
	widget.offset[2] = (sh - h) * py / 100 - (sh - node_h) / 2
end

local function measure(ui_renderer, style, text)
	if not text or text == "" then
		return 0
	end

	local width = UIRenderer.text_size(ui_renderer, text, style.font_type, style.font_size)
	return (width or 0) * 1.12
end

local BOX = 2000
local function cell(style, x, y, w, h, align)
	style.offset[2] = y
	style.size[1] = BOX
	style.size[2] = h
	style.offset[1] = align == "right" and (x + w - BOX) or x
	style.text_horizontal_alignment = align or "left"
end

local function rect(style, x, y, w, h)
	style.offset[1] = x
	style.offset[2] = y
	style.size[1] = w
	style.size[2] = h
end

local function place_icon(style, x, y, row_h, icon_size)
	style.offset[1] = x
	style.offset[2] = y
	style.size[1] = icon_size
	style.size[2] = row_h
	style.text_horizontal_alignment = "center"
	style.text_vertical_alignment = "center"
end

local function hide_empty(widget)
	local content = widget.content
	for id, style in pairs(widget.style) do
		if style.font_type then
			style.visible = content[id] ~= nil and content[id] ~= ""
		end
	end
end

local function cached_font_icon(account_id, player)
	if not account_id then
		return nil
	end

	if not mod._hud_icon_cache then
		mod._hud_icon_cache = {}
	end

	local archetype_name, font_icon = mod.player_archetype_font_icon(player)
	local cached = mod._hud_icon_cache[account_id]
	if cached and cached.archetype_name == archetype_name and cached.font_icon == font_icon then
		return cached.font_icon
	end

	if (not font_icon or font_icon == "") and cached and cached.font_icon and cached.font_icon ~= "" then
		return cached.font_icon
	end

	mod._hud_icon_cache[account_id] = {
		archetype_name = archetype_name,
		font_icon = font_icon,
	}

	return font_icon
end

local function cropped_name(ui_renderer, style, name, max_width)
	if not name or name == "" then
		return ""
	end

	if measure(ui_renderer, style, name) <= max_width then
		return name
	end

	return Text.crop_text_width(ui_renderer, name, style, max_width) or name
end

HudElementMvpOperative = class("HudElementMvpOperative", "HudElementBase")

HudElementMvpOperative.init = function(self, parent, draw_layer, start_scale)
	local definitions
	definitions, self._dims = build()
	HudElementMvpOperative.super.init(self, parent, draw_layer, start_scale, definitions)
	self._refresh_in = 0
	self._team_panel_package_loaded = false
	mod._hud_icon_cache = {}
	ensure_team_panel_package()
end

HudElementMvpOperative.update = function(self, dt, t, ui_renderer, render_settings, input_service)
	self._refresh_in = self._refresh_in - dt
	local due = self._refresh_in <= 0
	if due then
		self._refresh_in = mod.HUD_REFRESH_INTERVAL
	end

	HudElementMvpOperative.super.update(self, dt, t, ui_renderer, render_settings, input_service)

	local live = self._widgets_by_name.live
	local visible = mod.hud_should_show()

	if live.visible ~= visible then
		live.visible = visible
		live.dirty = true

		if visible then
			self._refresh_in = 0
			due = true
		end
	end

	local package_loaded = ensure_team_panel_package()
	if package_loaded and not self._team_panel_package_loaded then
		self._team_panel_package_loaded = true
		self._refresh_in = 0
		due = true
	end

	if not due or not ui_renderer or not live.visible then
		return
	end

	mod.update_all_player_life_states()
	self:_update_live(live, ui_renderer)
	hide_empty(live)
end

HudElementMvpOperative._update_live = function(self, live, ui_renderer)
	local d = self._dims
	local content = live.content
	local style = live.style
	local rows = mod.hud_rows()
	local show_player = mod:get("hud_show_column_player") ~= false
	local show_mvp = mod:get("hud_show_column_mvp") ~= false
	local show_kills = mod:get("hud_show_column_kills") ~= false
	local show_damage = mod:get("hud_show_column_damage") ~= false
	local row_filter = mod:get("hud_row_filter") or "all"

	local local_account_id = nil
	if Managers.player then
		local local_player = Managers.player:local_player(1)
		if mod.is_player_available(local_player) then
			local_account_id = mod.player_account_id(local_player)
		end
	end

	if row_filter == "me" or row_filter == "teammates" then
		local filtered_rows = {}

		for i = 1, #rows do
			local row = rows[i]
			local is_local = local_account_id ~= nil and row.account_id == local_account_id

			if row_filter == "me" and is_local then
				filtered_rows[#filtered_rows + 1] = row
			elseif row_filter == "teammates" and not is_local then
				filtered_rows[#filtered_rows + 1] = row
			end
		end

		rows = filtered_rows
	end

	local row_count = math.min(#rows, MAX_PLAYERS)

	content.label_player = show_player and mod:localize("hud_label_player") or ""
	content.label_mvp = show_mvp and mod:localize("hud_label_mvp") or ""
	content.label_kills = show_kills and mod:localize("hud_label_kills") or ""
	content.label_damage = show_damage and mod:localize("hud_label_damage") or ""

	local name_w = 0
	if show_player then
		name_w = math.min(d.name_max_width, measure(ui_renderer, style.label_player, content.label_player))
	end

	local mvp_w = 0
	if show_mvp then
		mvp_w = math.max(
			measure(ui_renderer, style.label_mvp, content.label_mvp),
			measure(ui_renderer, style.mvp_1, MVP_PERCENT_RESERVED_TEXT),
			measure(ui_renderer, style.mvp_1, MVP_POINTS_RESERVED_TEXT)
		)
	end

	local kills_w = 0
	if show_kills then
		kills_w = math.max(
			measure(ui_renderer, style.label_kills, content.label_kills),
			measure(ui_renderer, style.kills_1, KILLS_RESERVED_TEXT)
		)
	end

	local damage_w = 0
	if show_damage then
		damage_w = math.max(
			measure(ui_renderer, style.label_damage, content.label_damage),
			measure(ui_renderer, style.damage_1, DAMAGE_RESERVED_TEXT)
		)
	end

	for r = 1, MAX_PLAYERS do
		local row = rows[r]
		content["icon_" .. r] = ""
		content["name_" .. r] = ""
		content["mvp_" .. r] = ""
		content["kills_" .. r] = ""
		content["damage_" .. r] = ""

		if row then
			local player = mod.player_by_account_id(row.account_id)
			if show_player then
				content["icon_" .. r] = cached_font_icon(row.account_id, player) or ""
				content["name_" .. r] = cropped_name(ui_renderer, style["name_" .. r], row.name, d.name_max_width)
			end
			if show_mvp then
				content["mvp_" .. r] = row.mvp_text or ""
			end
			if show_kills then
				content["kills_" .. r] = row.kills_text or ""
			end
			if show_damage then
				content["damage_" .. r] = row.damage_text or ""
			end
		end

		local color = { 255, 240, 240, 240 }
		if row and local_account_id and row.account_id == local_account_id then
			color = { 255, 255, 183, 44 }
		end

		style["icon_" .. r].text_color = color
		style["name_" .. r].text_color = color
		style["mvp_" .. r].text_color = color
		style["kills_" .. r].text_color = color
		style["damage_" .. r].text_color = color

		if show_player then
			name_w = math.max(name_w, math.min(d.name_max_width, measure(ui_renderer, style["name_" .. r], content["name_" .. r])))
		end
		if show_mvp then
			mvp_w = math.max(mvp_w, measure(ui_renderer, style["mvp_" .. r], content["mvp_" .. r]))
		end
		if show_kills then
			kills_w = math.max(kills_w, measure(ui_renderer, style["kills_" .. r], content["kills_" .. r]))
		end
		if show_damage then
			damage_w = math.max(damage_w, measure(ui_renderer, style["damage_" .. r], content["damage_" .. r]))
		end
	end

	local pad = d.pad
	local gap = d.gap
	local row_h = d.row_h
	local icon_size = d.icon_size
	local icon_gap = d.icon_gap
	local x0 = pad + BORDER_WIDTH
	local y0 = pad / 2
	local name_x = x0 + icon_size + icon_gap
	local player_col_w = icon_size + icon_gap + name_w
	local next_x = x0
	local mvp_x = next_x
	local kills_x = next_x
	local damage_x = next_x

	if show_player then
		next_x = next_x + player_col_w
	end
	if show_mvp then
		if next_x > x0 then
			next_x = next_x + gap
		end
		mvp_x = next_x
		next_x = next_x + mvp_w
	end
	if show_kills then
		if next_x > x0 then
			next_x = next_x + gap
		end
		kills_x = next_x
		next_x = next_x + kills_w
	end
	if show_damage then
		if next_x > x0 then
			next_x = next_x + gap
		end
		damage_x = next_x
		next_x = next_x + damage_w
	end

	style.label_player.text_color = { 255, 200, 200, 200 }
	style.label_mvp.text_color = { 255, 200, 200, 200 }
	style.label_kills.text_color = { 255, 200, 200, 200 }
	style.label_damage.text_color = { 255, 200, 200, 200 }

	if show_player then
		cell(style.label_player, x0, y0, player_col_w, row_h)
	end
	if show_mvp then
		cell(style.label_mvp, mvp_x, y0, mvp_w, row_h, "right")
	end
	if show_kills then
		cell(style.label_kills, kills_x, y0, kills_w, row_h, "right")
	end
	if show_damage then
		cell(style.label_damage, damage_x, y0, damage_w, row_h, "right")
	end

	for r = 1, MAX_PLAYERS do
		local y = y0 + r * row_h
		if show_player then
			place_icon(style["icon_" .. r], x0, y, row_h, icon_size)
			cell(style["name_" .. r], name_x, y, name_w, row_h)
		end
		if show_mvp then
			cell(style["mvp_" .. r], mvp_x, y, mvp_w, row_h, "right")
		end
		if show_kills then
			cell(style["kills_" .. r], kills_x, y, kills_w, row_h, "right")
		end
		if show_damage then
			cell(style["damage_" .. r], damage_x, y, damage_w, row_h, "right")
		end
	end

	local w = next_x + pad
	local h = row_h * (row_count + 1) + pad
	local package_loaded = Managers.package and Managers.package:has_loaded(TEAM_PANEL_PACKAGE)
	local show_background = mod:get("hud_show_background") ~= false

	rect(style.bg, 0, 0, w, h)
	style.bg.visible = show_background and package_loaded and true or false
	rect(style.line, 0, 0, BORDER_WIDTH, h)
	style.line.visible = show_background
	place(live, d.node_w, d.live_h, w, h)
	live.dirty = true
end

return HudElementMvpOperative
