local mod = get_mod("MVPOperative")

local UIWorkspaceSettings = mod:original_require("scripts/settings/ui/ui_workspace_settings")
local UIWidget = mod:original_require("scripts/managers/ui/ui_widget")
local UIHudSettings = mod:original_require("scripts/settings/ui/ui_hud_settings")

local PREVIEW_COUNT = 4
local PREVIEW_WIDTH = 440
local PREVIEW_HEIGHT = 280
local PREVIEW_GAP_X = 20
local PREVIEW_BOTTOM = -40

local PREVIEW_SAMPLES = {
	{
		has_mvp = false,
		title_ids = {
			"title_monster_slayer",
		},
	},
	{
		has_mvp = false,
		title_ids = {
			"title_executioner",
			"title_elite_hunter",
		},
	},
	{
		has_mvp = true,
		title_ids = {
			"title_specialist_hunter",
			"title_guardian",
			"title_savior",
		},
	},
	{
		has_mvp = false,
		title_ids = {
			"title_liberator",
			"title_exterminator",
			"title_executioner",
			"title_monster_slayer",
		},
	},
}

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

local function space_pressed()
	local keyboard = rawget(_G, "Keyboard")
	if not keyboard or not keyboard.button_index or not keyboard.pressed then
		return false
	end

	local button_index = keyboard.button_index("space")
	if not button_index then
		return false
	end

	return keyboard.pressed(button_index)
end

mod.place_title_preview_under_tactical_overlay = function(hud)
	local elements_array = hud and hud._elements_array
	if not elements_array then
		return
	end

	local preview_index
	local overlay_index

	for i = 1, #elements_array do
		local class_name = elements_array[i] and elements_array[i].__class_name

		if class_name == "HudElementMvpTitlePreview" then
			preview_index = i
		elseif class_name == "HudElementTacticalOverlay" then
			overlay_index = i
		end
	end

	if preview_index and overlay_index and preview_index > overlay_index then
		local preview = table.remove(elements_array, preview_index)

		table.insert(elements_array, overlay_index, preview)
	end
end

local function preview_input_blocked()
	if not Managers.ui then
		return true
	end

	if Managers.ui.chat_using_input and Managers.ui:chat_using_input() then
		return true
	end

	if Managers.ui.using_input and Managers.ui:using_input() then
		return true
	end

	return false
end

HudElementMvpTitlePreview = class("HudElementMvpTitlePreview", "HudElementBase")

HudElementMvpTitlePreview.init = function(self, parent, draw_layer, start_scale)
	HudElementMvpTitlePreview.super.init(self, parent, draw_layer, start_scale, build_definitions())
	self._draw_layer = UIHudSettings.element_draw_layers.HudElementTeamPanelHandler
	self._preview_visible = false
	mod.ensure_title_preview_packages()
	self:_apply_preview()
end

HudElementMvpTitlePreview._apply_preview = function(self)
	for index = 1, PREVIEW_COUNT do
		local widget = self._widgets_by_name[preview_id(index)]
		local sample = PREVIEW_SAMPLES[index]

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

HudElementMvpTitlePreview.update = function(self, dt, t, ui_renderer, render_settings, input_service)
	self._ui_renderer = ui_renderer
	HudElementMvpTitlePreview.super.update(self, dt, t, ui_renderer, render_settings, input_service)
	mod.place_title_preview_under_tactical_overlay(self._parent)

	local can_preview = mod:is_enabled() and mod.is_in_hub()
	if not can_preview then
		if self._preview_visible then
			self._preview_visible = false
			self:_apply_preview()
		end
		return
	end

	if space_pressed() and not preview_input_blocked() then
		self._preview_visible = not self._preview_visible
		if self._preview_visible then
			mod.ensure_title_preview_packages()
		end
		self:_apply_preview()
	elseif self._preview_visible then
		self:_apply_preview()
	end
end

return HudElementMvpTitlePreview
