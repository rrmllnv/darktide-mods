local UIWidget = require("scripts/managers/ui/ui_widget")
local SessionStatsDisplay = require("scripts/settings/stats/session_stats_display")
local Text = require("scripts/utilities/ui/text")

local MAX_TEAMMATE_COLUMNS = 3
local NUM_VALUE_COLUMNS = 2 + MAX_TEAMMATE_COLUMNS
local VANILLA_LABEL_COLUMN_WIDTH = 330 * 1.25
local LABEL_COLUMN_PADDING = 8
local MIN_VALUE_COLUMN_WIDTH = 180
local MAX_VALUE_COLUMN_WIDTH = 220
local VALUE_COLUMN_PADDING = 10
local HEADER_FONT_SIZE = 20

local ui = {
	layout = nil,
	settings = nil,
}

local apply_live_layout

local function teammate_style_id(index)
	return "teammate_" .. index
end

local function clone_text_style(source_style, width, x, horizontal_alignment)
	local style = table.clone(source_style)

	style.size = {
		width,
		source_style.size and source_style.size[2] or style.size[2],
	}
	style.offset = {
		x,
		source_style.offset and source_style.offset[2] or 0,
		source_style.offset and source_style.offset[3] or 1,
	}
	style.text_horizontal_alignment = horizontal_alignment or source_style.text_horizontal_alignment

	return style
end

local function refresh_panel_width(settings)
	settings.panel_width = 2 * settings.panel_padding + settings.label_column_width + NUM_VALUE_COLUMNS * (settings.column_spacing + settings.value_column_width)
end

local function apply_header_font(style)
	if style then
		style.font_size = HEADER_FONT_SIZE
	end
end

function ui.apply_settings(settings)
	settings.column_spacing = 16
	settings.value_column_width = MIN_VALUE_COLUMN_WIDTH
	settings.panel_padding = 16
	settings.label_column_width = VANILLA_LABEL_COLUMN_WIDTH
	refresh_panel_width(settings)
	settings.num_value_columns = NUM_VALUE_COLUMNS
	settings.max_teammate_columns = MAX_TEAMMATE_COLUMNS
	ui.settings = settings
end

local function value_column_x(settings, column_index)
	return settings.label_column_width + settings.column_spacing + (column_index - 1) * (settings.value_column_width + settings.column_spacing)
end

function ui.apply_definitions(definitions, settings)
	local panel_width = settings.panel_width
	local padding = settings.panel_padding
	local content_width = panel_width - 2 * padding
	local header_height = settings.title_height + settings.row_height - settings.header_top_padding
	local own_x = value_column_x(settings, 1)
	local team_x = value_column_x(settings, NUM_VALUE_COLUMNS)

	ui.layout = {
		own_x = own_x,
		team_x = team_x,
		value_width = settings.value_column_width,
		max_teammate_columns = MAX_TEAMMATE_COLUMNS,
	}

	definitions.scenegraph_definition.panel.size[1] = panel_width
	definitions.scenegraph_definition.column_headers.size[1] = content_width
	definitions.scenegraph_definition.row.size[1] = content_width

	local column_headers = definitions.widget_definitions.column_headers
	local row_definition = definitions.row_definition
	local padding_definition = definitions.padding_definition

	if column_headers.style.own then
		column_headers.style.own.size[1] = settings.value_column_width
		column_headers.style.own.size[2] = header_height
		column_headers.style.own.offset[1] = own_x
		column_headers.style.own.text_horizontal_alignment = "right"
		apply_header_font(column_headers.style.own)
	end

	if column_headers.style.team then
		column_headers.style.team.size[1] = settings.value_column_width
		column_headers.style.team.size[2] = header_height
		column_headers.style.team.offset[1] = team_x
		column_headers.style.team.text_horizontal_alignment = "right"
		apply_header_font(column_headers.style.team)
	end

	if column_headers.passes then
		for i = 1, #column_headers.passes do
			local pass = column_headers.passes[i]
			local style_id = pass.style_id
			local style = style_id and column_headers.style[style_id] or pass.style

			if style and style.vertical_alignment == "bottom" and style.size then
				style.size[1] = content_width
			end
		end
	end

	local time_x = settings.header_icon_size + 10

	if column_headers.style.time_label then
		column_headers.style.time_label.size[1] = settings.label_column_width - time_x
	end

	if column_headers.style.time then
		column_headers.style.time.size[1] = settings.label_column_width - time_x
	end

	if row_definition.style.own then
		row_definition.style.own.size[1] = settings.value_column_width
		row_definition.style.own.offset[1] = own_x
		row_definition.style.own.text_horizontal_alignment = "right"
	end

	if row_definition.style.team then
		row_definition.style.team.size[1] = settings.value_column_width
		row_definition.style.team.offset[1] = team_x
		row_definition.style.team.text_horizontal_alignment = "right"
	end

	if row_definition.style.shade then
		row_definition.style.shade.size[1] = panel_width
		row_definition.style.shade.offset[1] = -padding
	end

	if row_definition.style.hotspot then
		row_definition.style.hotspot.size[1] = panel_width
		row_definition.style.hotspot.offset[1] = -padding
	end

	if row_definition.style.label then
		row_definition.style.label.size[1] = settings.label_column_width
	end

	if padding_definition.style.shade then
		padding_definition.style.shade.size[1] = panel_width
		padding_definition.style.shade.offset[1] = -padding
	end

	if padding_definition.style.text then
		padding_definition.style.text.size[1] = panel_width
		padding_definition.style.text.offset[1] = -padding
	end

	for i = 1, MAX_TEAMMATE_COLUMNS do
		local style_id = teammate_style_id(i)
		local column_x = value_column_x(settings, i + 1)
		local header_style = clone_text_style(column_headers.style.team, settings.value_column_width, column_x, "right")
		local row_style = clone_text_style(row_definition.style.team, settings.value_column_width, column_x, "right")

		header_style.size[2] = header_height
		apply_header_font(header_style)

		if not column_headers.style[style_id] then
			UIWidget.add_definition_pass(column_headers, {
				pass_type = "text",
				style_id = style_id,
				value = "",
				value_id = style_id,
				style = header_style,
			})
		else
			column_headers.style[style_id] = header_style
		end

		if not row_definition.style[style_id] then
			UIWidget.add_definition_pass(row_definition, {
				pass_type = "text",
				style_id = style_id,
				value = "",
				value_id = style_id,
				style = row_style,
			})
		else
			row_definition.style[style_id] = row_style
		end
	end
end

local function format_stat_value(row, value)
	if value == nil then
		return nil
	end

	local format_value = row.format_value or tostring

	return format_value(math.round(value))
end

local function measure_header_text_width(ui_renderer, text, style)
	if not ui_renderer or not text or text == "" or not style then
		return 0
	end

	local measure_size = {
		2000,
		style.size and style.size[2] or 40,
	}

	return Text.text_width(ui_renderer, text, style, measure_size, true) or 0
end

local function crop_header_text(ui_renderer, text, style)
	if not text or text == "" then
		return text or ""
	end

	if not ui_renderer or not style or not style.size or not style.size[1] then
		return text
	end

	local max_width = style.size[1]
	local text_width = measure_header_text_width(ui_renderer, text, style)

	if text_width <= max_width then
		return text
	end

	return Text.crop_text_width(ui_renderer, text, style, max_width)
end

local function remember_own_header_name(header_widget)
	if not header_widget or not header_widget.content then
		return ""
	end

	if not header_widget.content.own_full_name then
		header_widget.content.own_full_name = header_widget.content.own or ""
	end

	return header_widget.content.own_full_name
end

local function fit_value_columns(element, collector, ui_renderer, settings)
	if not element or not settings then
		return
	end

	local header_widget = element._widgets_by_name and element._widgets_by_name.column_headers
	local max_value_width = MIN_VALUE_COLUMN_WIDTH

	if header_widget and header_widget.style and ui_renderer then
		local own_name = remember_own_header_name(header_widget)
		local own_width = measure_header_text_width(ui_renderer, own_name, header_widget.style.own)

		if own_width > max_value_width then
			max_value_width = own_width
		end

		local team_name = header_widget.content and header_widget.content.team or ""
		local team_width = measure_header_text_width(ui_renderer, team_name, header_widget.style.team)

		if team_width > max_value_width then
			max_value_width = team_width
		end

		local teammates = collector.teammate_entries()

		for i = 1, MAX_TEAMMATE_COLUMNS do
			local teammate = teammates[i]
			local style_id = teammate_style_id(i)
			local header_style = header_widget.style[style_id]
			local teammate_name = teammate and teammate.name or ""
			local teammate_width = measure_header_text_width(ui_renderer, teammate_name, header_style)

			if teammate_width > max_value_width then
				max_value_width = teammate_width
			end
		end
	end

	settings.value_column_width = math.min(MAX_VALUE_COLUMN_WIDTH, math.ceil(max_value_width + VALUE_COLUMN_PADDING))
	refresh_panel_width(settings)
	apply_live_layout(element, settings)
end

function ui.fill_headers(element, collector, ui_renderer)
	local header_widget = element._widgets_by_name and element._widgets_by_name.column_headers

	if not header_widget then
		return
	end

	if ui.settings then
		fit_value_columns(element, collector, ui_renderer, ui.settings)
	end

	if header_widget.style.own then
		header_widget.content.own = crop_header_text(ui_renderer, remember_own_header_name(header_widget), header_widget.style.own)
	end

	local teammates = collector.teammate_entries()

	for i = 1, MAX_TEAMMATE_COLUMNS do
		local style_id = teammate_style_id(i)
		local teammate = teammates[i]
		local visible = teammate ~= nil
		local header_text = visible and (teammate.name or "") or ""

		if visible and header_widget.style[style_id] then
			header_text = crop_header_text(ui_renderer, header_text, header_widget.style[style_id])
		end

		header_widget.content[style_id] = header_text

		if header_widget.style[style_id] then
			header_widget.style[style_id].visible = visible
		end
	end
end

apply_live_layout = function (element, settings)
	if not element or not settings then
		return
	end

	local panel_width = settings.panel_width
	local padding = settings.panel_padding
	local content_width = panel_width - 2 * padding
	local header_height = settings.title_height + settings.row_height - settings.header_top_padding
	local own_x = value_column_x(settings, 1)
	local team_x = value_column_x(settings, NUM_VALUE_COLUMNS)
	local time_x = settings.header_icon_size + 10
	local widgets_by_name = element._widgets_by_name

	ui.layout = {
		own_x = own_x,
		team_x = team_x,
		value_width = settings.value_column_width,
		max_teammate_columns = MAX_TEAMMATE_COLUMNS,
	}

	if element._set_scenegraph_size then
		element:_set_scenegraph_size("panel", panel_width, nil)
		element:_set_scenegraph_size("column_headers", content_width, nil)
		element:_set_scenegraph_size("row", content_width, nil)
	end

	if not widgets_by_name then
		return
	end

	local header_widget = widgets_by_name.column_headers

	if header_widget and header_widget.style then
		if header_widget.style.own then
			header_widget.style.own.size[1] = settings.value_column_width
			header_widget.style.own.size[2] = header_height
			header_widget.style.own.offset[1] = own_x
			apply_header_font(header_widget.style.own)
		end

		if header_widget.style.team then
			header_widget.style.team.size[1] = settings.value_column_width
			header_widget.style.team.size[2] = header_height
			header_widget.style.team.offset[1] = team_x
			apply_header_font(header_widget.style.team)
		end

		if header_widget.style.time_label then
			header_widget.style.time_label.size[1] = settings.label_column_width - time_x
		end

		if header_widget.style.time then
			header_widget.style.time.size[1] = settings.label_column_width - time_x
		end

		for i = 1, MAX_TEAMMATE_COLUMNS do
			local style_id = teammate_style_id(i)
			local header_style = header_widget.style[style_id]

			if header_style then
				header_style.size[1] = settings.value_column_width
				header_style.size[2] = header_height
				header_style.offset[1] = value_column_x(settings, i + 1)
				apply_header_font(header_style)
			end
		end

		for _, header_style in pairs(header_widget.style) do
			if header_style and header_style.vertical_alignment == "bottom" and header_style.size then
				header_style.size[1] = content_width
			end
		end
	end

	for row_index = 1, #SessionStatsDisplay do
		local widget = widgets_by_name["session_stat_row_" .. row_index]

		if widget and widget.style then
			if widget.style.label then
				widget.style.label.size[1] = settings.label_column_width
			end

			if widget.style.own then
				widget.style.own.size[1] = settings.value_column_width
				widget.style.own.offset[1] = own_x
			end

			if widget.style.team then
				widget.style.team.size[1] = settings.value_column_width
				widget.style.team.offset[1] = team_x
			end

			if widget.style.shade then
				widget.style.shade.size[1] = panel_width
				widget.style.shade.offset[1] = -padding
			end

			if widget.style.hotspot then
				widget.style.hotspot.size[1] = panel_width
				widget.style.hotspot.offset[1] = -padding
			end

			for column_index = 1, MAX_TEAMMATE_COLUMNS do
				local style_id = teammate_style_id(column_index)
				local row_style = widget.style[style_id]

				if row_style then
					row_style.size[1] = settings.value_column_width
					row_style.offset[1] = value_column_x(settings, column_index + 1)
				end
			end
		end
	end

	local num_padding_rows = settings.num_padding_rows or 2

	for padding_index = 1, num_padding_rows do
		local widget = widgets_by_name["session_stat_padding_" .. padding_index]

		if widget and widget.style then
			if widget.style.shade then
				widget.style.shade.size[1] = panel_width
				widget.style.shade.offset[1] = -padding
			end

			if widget.style.text then
				widget.style.text.size[1] = panel_width
				widget.style.text.offset[1] = -padding
			end
		end
	end
end

local function fit_label_column(element, ui_renderer, settings)
	if not element or not settings then
		return
	end

	local widgets_by_name = element._widgets_by_name

	if not widgets_by_name then
		return
	end

	local max_label_width = VANILLA_LABEL_COLUMN_WIDTH

	if ui_renderer then
		for row_index = 1, #SessionStatsDisplay do
			local widget = widgets_by_name["session_stat_row_" .. row_index]
			local label = widget and widget.content and widget.content.label
			local style = widget and widget.style and widget.style.label

			if label and label ~= "" and style then
				local measure_size = {
					2000,
					style.size and style.size[2] or settings.row_height,
				}
				local text_width = Text.text_width(ui_renderer, label, style, measure_size, true)

				if text_width and text_width > max_label_width then
					max_label_width = text_width
				end
			end
		end
	end

	settings.label_column_width = math.max(VANILLA_LABEL_COLUMN_WIDTH, math.ceil(max_label_width + LABEL_COLUMN_PADDING))
	refresh_panel_width(settings)
	apply_live_layout(element, settings)
end

function ui.fill_rows(element, collector, unavailable_text, ui_renderer)
	local teammates = collector.teammate_entries()
	local widgets_by_name = element._widgets_by_name

	if not widgets_by_name then
		return
	end

	if ui.settings then
		fit_label_column(element, ui_renderer, ui.settings)
	end

	for row_index = 1, #SessionStatsDisplay do
		local widget = widgets_by_name["session_stat_row_" .. row_index]
		local row = SessionStatsDisplay[row_index]

		if widget and row then
			for column_index = 1, MAX_TEAMMATE_COLUMNS do
				local style_id = teammate_style_id(column_index)
				local teammate = teammates[column_index]
				local visible = teammate ~= nil
				local text = ""

				if visible then
					local value = teammate.stats and teammate.stats[row.private]
					local formatted = format_stat_value(row, value)

					text = formatted or unavailable_text
				end

				widget.content[style_id] = text

				if widget.style[style_id] then
					widget.style[style_id].visible = visible
				end
			end
		end
	end
end

return ui
