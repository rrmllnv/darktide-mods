local mod = get_mod("MVPOperative")

local UIWorkspaceSettings = mod:original_require("scripts/settings/ui/ui_workspace_settings")
local UIWidget = mod:original_require("scripts/managers/ui/ui_widget")
local UIRenderer = mod:original_require("scripts/managers/ui/ui_renderer")

local Z = 60
local MAX_PLAYERS = mod.HUD_MAX_PLAYERS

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

local function rect_pass(id, z)
	return {
		pass_type = "rect",
		style_id = id,
		style = {
			offset = { 0, 0, z },
			size = { 10, 10 },
			color = { 210, 10, 10, 10 },
		},
	}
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
		node_w = 400,
	}
	d.live_h = d.row_h * (MAX_PLAYERS + 1) + d.pad

	local live_passes = {
		rect_pass("bg", Z),
		rect_pass("accent", Z + 1),
		text_pass("label_player"),
		text_pass("label_mvp"),
		text_pass("label_damage"),
	}

	for r = 1, MAX_PLAYERS do
		live_passes[#live_passes + 1] = text_pass("name_" .. r)
		live_passes[#live_passes + 1] = text_pass("mvp_" .. r)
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

local function place(widget, node_w, node_h, w, h, px, py)
	local sw, sh = 1920, 1080
	if RESOLUTION_LOOKUP and RESOLUTION_LOOKUP.width then
		local inv = RESOLUTION_LOOKUP.inverse_scale or 1
		sw, sh = RESOLUTION_LOOKUP.width * inv, RESOLUTION_LOOKUP.height * inv
	end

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

local function hide_empty(widget)
	local content = widget.content
	for id, style in pairs(widget.style) do
		if style.font_type then
			style.visible = content[id] ~= nil and content[id] ~= ""
		end
	end
end

HudElementMvpOperative = class("HudElementMvpOperative", "HudElementBase")

HudElementMvpOperative.init = function(self, parent, draw_layer, start_scale)
	local definitions
	definitions, self._dims = build()
	HudElementMvpOperative.super.init(self, parent, draw_layer, start_scale, definitions)
	self._refresh_in = 0
end

HudElementMvpOperative.update = function(self, dt, t, ui_renderer, render_settings, input_service)
	local in_mission = mod:is_enabled() and mod.is_in_mission()
	self._refresh_in = self._refresh_in - dt
	local due = self._refresh_in <= 0
	if due then
		self._refresh_in = mod.HUD_REFRESH_INTERVAL
	end

	HudElementMvpOperative.super.update(self, dt, t, ui_renderer, render_settings, input_service)

	local live = self._widgets_by_name.live
	live.visible = in_mission and true or false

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
	local row_count = math.min(#rows, MAX_PLAYERS)

	content.label_player = mod:localize("hud_label_player")
	content.label_mvp = mod:localize("hud_label_mvp")
	content.label_damage = mod:localize("hud_label_damage")

	local name_w = measure(ui_renderer, style.label_player, content.label_player)
	local mvp_w = math.max(measure(ui_renderer, style.label_mvp, content.label_mvp), measure(ui_renderer, style.mvp_1, "100.00%"))
	local damage_w = math.max(measure(ui_renderer, style.label_damage, content.label_damage), measure(ui_renderer, style.damage_1, "000000"))

	local local_account_id = nil
	if Managers.player then
		local local_player = Managers.player:local_player(1)
		if local_player then
			local_account_id = mod.player_account_id(local_player)
		end
	end

	for r = 1, MAX_PLAYERS do
		local row = rows[r]
		content["name_" .. r] = row and row.name or ""
		content["mvp_" .. r] = row and row.mvp_text or ""
		content["damage_" .. r] = row and row.damage_text or ""

		local color = { 255, 240, 240, 240 }
		if row and local_account_id and row.account_id == local_account_id then
			color = { 255, 255, 183, 44 }
		end

		style["name_" .. r].text_color = color
		style["mvp_" .. r].text_color = color
		style["damage_" .. r].text_color = color

		name_w = math.max(name_w, measure(ui_renderer, style["name_" .. r], content["name_" .. r]))
		mvp_w = math.max(mvp_w, measure(ui_renderer, style["mvp_" .. r], content["mvp_" .. r]))
		damage_w = math.max(damage_w, measure(ui_renderer, style["damage_" .. r], content["damage_" .. r]))
	end

	local pad = d.pad
	local gap = d.gap
	local row_h = d.row_h
	local x0 = pad + 3
	local y0 = pad / 2

	style.label_player.text_color = { 255, 200, 200, 200 }
	style.label_mvp.text_color = { 255, 200, 200, 200 }
	style.label_damage.text_color = { 255, 200, 200, 200 }

	cell(style.label_player, x0, y0, name_w, row_h)
	cell(style.label_mvp, x0 + name_w + gap, y0, mvp_w, row_h, "right")
	cell(style.label_damage, x0 + name_w + gap + mvp_w + gap, y0, damage_w, row_h, "right")

	for r = 1, MAX_PLAYERS do
		local y = y0 + r * row_h
		cell(style["name_" .. r], x0, y, name_w, row_h)
		cell(style["mvp_" .. r], x0 + name_w + gap, y, mvp_w, row_h, "right")
		cell(style["damage_" .. r], x0 + name_w + gap + mvp_w + gap, y, damage_w, row_h, "right")
	end

	local w = x0 + name_w + gap + mvp_w + gap + damage_w + pad
	local h = row_h * (math.max(row_count, 1) + 1) + pad
	rect(style.bg, 0, 0, w, h)
	rect(style.accent, 0, 0, 3, h)
	style.accent.color = { 255, 255, 183, 44 }
	place(live, d.node_w, d.live_h, w, h, mod.HUD_POS_X, mod.HUD_POS_Y)
end

return HudElementMvpOperative
