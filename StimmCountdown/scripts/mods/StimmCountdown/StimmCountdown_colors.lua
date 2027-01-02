local StimmCountdownColors = {}

local DIMMED_BACKGROUND_MULTIPLIER = 0.4
local DIMMED_BACKGROUND_ALPHA = 255

local COLOR_TARGETS = {
	{ widget = "icon", style = "icon", field = "color", role = "icon", animated = true },
	{ widget = "icon", style = "icon", field = "default_color", role = "icon" },
	{ widget = "icon", style = "icon_cooldown_done", field = "color", role = "icon" },
	{ widget = "background", style = "line", field = "color", role = "icon", animated = true },
	{ widget = "background", style = "line", field = "default_color", role = "icon" },
	{ widget = "background", style = "line", field = "highlight_color", role = "icon" },
	{ widget = "background", style = "background", field = "color", role = "background" },
}

local dimmed_background_color = { DIMMED_BACKGROUND_ALPHA, 0, 0, 0 }
local animated_color = { 255, 0, 0, 0 }

local function clone_color(color)
	return { color[1], color[2], color[3], color[4] }
end

local function colors_equal(a, b, include_alpha)
	if not a or not b then
		return false
	end

	local start_index = include_alpha and 1 or 2

	for i = start_index, 4 do
		if a[i] ~= b[i] then
			return false
		end
	end

	return true
end

local function set_existing_color(target, source, preserve_target_alpha)
	if not target or not source then
		return false
	end

	if colors_equal(target, source, not preserve_target_alpha) then
		return false
	end

	if not preserve_target_alpha then
		target[1] = source[1]
	end

	target[2] = source[2]
	target[3] = source[3]
	target[4] = source[4]

	return true
end

local function get_target_style(widgets_by_name, target)
	local widget = widgets_by_name[target.widget]
	local style = widget and widget.style and widget.style[target.style]

	if style and type(style[target.field]) == "table" then
		return widget, style
	end

	return nil, nil
end

local function ensure_color_state(element, widgets_by_name)
	local color_state = element._stimmcountdown_colors

	if color_state then
		return color_state
	end

	color_state = {
		originals = {},
		owned = {},
		icon_overridden = false,
		background_overridden = false,
	}

	for i = 1, #COLOR_TARGETS do
		local target = COLOR_TARGETS[i]
		local _, style = get_target_style(widgets_by_name, target)

		if style then
			color_state.originals[i] = clone_color(style[target.field])
		end
	end

	element._stimmcountdown_colors = color_state

	return color_state
end

-- Every written field gets a private table so that shared tables of other code stay untouched.
local function get_owned_color(color_state, index, style, field)
	local current = style[field]
	local owned = color_state.owned[index]

	if owned and current == owned then
		return owned
	end

	if owned then
		set_existing_color(owned, current, false)
	else
		owned = clone_color(current)
		color_state.owned[index] = owned
	end

	style[field] = owned

	return owned
end

local function write_target_color(color_state, index, widgets_by_name, color)
	local target = COLOR_TARGETS[index]
	local widget, style = get_target_style(widgets_by_name, target)

	if not style then
		return
	end

	if not color_state.originals[index] then
		color_state.originals[index] = clone_color(style[target.field])
	end

	local owned = get_owned_color(color_state, index, style, target.field)
	local preserve_alpha = target.role == "icon"

	if set_existing_color(owned, color, preserve_alpha) then
		widget.dirty = true
	end
end

local function resolve_background_color(icon_color, background_mode)
	if background_mode == "full" then
		return icon_color
	elseif background_mode == "dimmed" then
		dimmed_background_color[1] = DIMMED_BACKGROUND_ALPHA
		dimmed_background_color[2] = math.floor(icon_color[2] * DIMMED_BACKGROUND_MULTIPLIER)
		dimmed_background_color[3] = math.floor(icon_color[3] * DIMMED_BACKGROUND_MULTIPLIER)
		dimmed_background_color[4] = math.floor(icon_color[4] * DIMMED_BACKGROUND_MULTIPLIER)

		return dimmed_background_color
	end

	return nil
end

local function get_animated_color(element, widgets_by_name, target)
	local progress = element._wield_anim_progress

	if type(progress) ~= "number" then
		return nil
	end

	local widget = widgets_by_name[target.widget]
	local style = widget and widget.style and widget.style[target.style]
	local background_widget = widgets_by_name.background
	local line_style = background_widget and background_widget.style and background_widget.style.line
	local from = style and style.default_color
	-- The game blends both the icon and the line towards the line highlight color.
	local to = line_style and line_style.highlight_color

	if type(from) ~= "table" or type(to) ~= "table" then
		return nil
	end

	for i = 2, 4 do
		animated_color[i] = (to[i] - from[i]) * progress + from[i]
	end

	return animated_color
end

local function restore_role(element, color_state, widgets_by_name, role)
	local originals = color_state.originals

	for i = 1, #COLOR_TARGETS do
		local target = COLOR_TARGETS[i]

		if target.role == role and not target.animated and originals[i] then
			write_target_color(color_state, i, widgets_by_name, originals[i])
		end
	end

	for i = 1, #COLOR_TARGETS do
		local target = COLOR_TARGETS[i]

		if target.role == role and target.animated and originals[i] then
			local color = get_animated_color(element, widgets_by_name, target) or originals[i]

			write_target_color(color_state, i, widgets_by_name, color)
		end
	end
end

local function apply_role(color_state, widgets_by_name, role, color)
	for i = 1, #COLOR_TARGETS do
		if COLOR_TARGETS[i].role == role then
			write_target_color(color_state, i, widgets_by_name, color)
		end
	end
end

function StimmCountdownColors.restore(element)
	local color_state = element._stimmcountdown_colors
	local widgets_by_name = element._widgets_by_name

	if not color_state or not widgets_by_name then
		return
	end

	if color_state.icon_overridden then
		restore_role(element, color_state, widgets_by_name, "icon")

		color_state.icon_overridden = false
	end

	if color_state.background_overridden then
		restore_role(element, color_state, widgets_by_name, "background")

		color_state.background_overridden = false
	end
end

function StimmCountdownColors.apply(element, icon_color, background_mode)
	if not icon_color then
		StimmCountdownColors.restore(element)

		return
	end

	local widgets_by_name = element._widgets_by_name

	if not widgets_by_name then
		return
	end

	local color_state = ensure_color_state(element, widgets_by_name)

	apply_role(color_state, widgets_by_name, "icon", icon_color)

	color_state.icon_overridden = true

	local background_color = resolve_background_color(icon_color, background_mode)

	if background_color then
		apply_role(color_state, widgets_by_name, "background", background_color)

		color_state.background_overridden = true
	elseif color_state.background_overridden then
		restore_role(element, color_state, widgets_by_name, "background")

		color_state.background_overridden = false
	end
end

StimmCountdownColors.colors_equal = colors_equal
StimmCountdownColors.set_existing_color = set_existing_color

return StimmCountdownColors
