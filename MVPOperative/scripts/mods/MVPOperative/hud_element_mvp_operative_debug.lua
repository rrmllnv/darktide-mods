local mod = get_mod("MVPOperative")

local UIWorkspaceSettings = mod:original_require("scripts/settings/ui/ui_workspace_settings")
local UIHudSettings = mod:original_require("scripts/settings/ui/ui_hud_settings")

local PREVIEW_COUNT = 4
local PREVIEW_WIDTH = 440
local PREVIEW_HEIGHT = 280
local PREVIEW_GAP_X = 20
local PREVIEW_BOTTOM = -40

local function preview_id(index)
	return "preview_" .. index
end

local function preview_position_x(index)
	local total_width = PREVIEW_COUNT * PREVIEW_WIDTH + (PREVIEW_COUNT - 1) * PREVIEW_GAP_X
	local start_x = -total_width / 2 + PREVIEW_WIDTH / 2

	return start_x + (index - 1) * (PREVIEW_WIDTH + PREVIEW_GAP_X)
end

local function build_definitions()
	local scenegraph_definition = {
		screen = UIWorkspaceSettings.screen,
	}
	local widget_definitions = {}

	for index = 1, PREVIEW_COUNT do
		local id = preview_id(index)

		scenegraph_definition[id] = {
			parent = "screen",
			horizontal_alignment = "center",
			vertical_alignment = "bottom",
			size = {
				PREVIEW_WIDTH,
				PREVIEW_HEIGHT,
			},
			position = {
				preview_position_x(index),
				PREVIEW_BOTTOM,
				20,
			},
		}
		widget_definitions[id] = mod.create_title_preview_definition(id)
	end

	return {
		scenegraph_definition = scenegraph_definition,
		widget_definitions = widget_definitions,
	}
end

HudElementMvpOperativeDebug = class("HudElementMvpOperativeDebug", "HudElementBase")

HudElementMvpOperativeDebug.init = function(self, parent, draw_layer, start_scale)
	HudElementMvpOperativeDebug.super.init(self, parent, draw_layer, start_scale, build_definitions())
	self._draw_layer = UIHudSettings.element_draw_layers.HudElementTeamPanelHandler
	self._preview_visible = false
	mod.ensure_debug_preview_packages()
	self:_apply_preview()
end

HudElementMvpOperativeDebug._apply_preview = function(self)
	local samples = mod.debug_preview_samples

	for index = 1, PREVIEW_COUNT do
		local widget = self._widgets_by_name[preview_id(index)]
		local sample = samples[index]

		if widget then
			widget.visible = self._preview_visible == true
			if self._preview_visible and sample then
				mod.apply_title_preview(widget, sample.title_ids, sample.has_mvp, self._ui_renderer)
			elseif widget.content then
				mod.clear_end_view_widget_labels(widget)
			end
		end
	end
end

HudElementMvpOperativeDebug.update = function(self, dt, t, ui_renderer, render_settings, input_service)
	self._ui_renderer = ui_renderer
	HudElementMvpOperativeDebug.super.update(self, dt, t, ui_renderer, render_settings, input_service)
	mod.place_debug_hud_under_tactical_overlay(self._parent)

	if not mod.debug_preview_available() then
		if self._preview_visible then
			self._preview_visible = false
			self:_apply_preview()
		end
		return
	end

	if mod.debug_space_pressed() and not mod.debug_preview_input_blocked() then
		self._preview_visible = not self._preview_visible
		if self._preview_visible then
			mod.ensure_debug_preview_packages()
		end
		self:_apply_preview()
	elseif self._preview_visible then
		self:_apply_preview()
	end
end

return HudElementMvpOperativeDebug
