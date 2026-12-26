local UIWidget = require("scripts/managers/ui/ui_widget")
local SessionStatsDisplay = require("scripts/settings/stats/session_stats_display")

local MAX_TEAMMATE_COLUMNS = 3
local NUM_VALUE_COLUMNS = 2 + MAX_TEAMMATE_COLUMNS

local ui = {
	layout = nil,
}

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

function ui.apply_settings(settings)
	settings.label_column_width = 300
	settings.column_spacing = 16
	settings.value_column_width = 148
	settings.panel_padding = 16
	settings.panel_width = 2 * settings.panel_padding + settings.label_column_width + NUM_VALUE_COLUMNS * (settings.column_spacing + settings.value_column_width)
	settings.num_value_columns = NUM_VALUE_COLUMNS
	settings.max_teammate_columns = MAX_TEAMMATE_COLUMNS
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
	end

	if column_headers.style.team then
		column_headers.style.team.size[1] = settings.value_column_width
		column_headers.style.team.size[2] = header_height
		column_headers.style.team.offset[1] = team_x
		column_headers.style.team.text_horizontal_alignment = "right"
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

function ui.fill_headers(element, collector)
	local header_widget = element._widgets_by_name and element._widgets_by_name.column_headers

	if not header_widget then
		return
	end

	local teammates = collector.teammate_entries()

	for i = 1, MAX_TEAMMATE_COLUMNS do
		local style_id = teammate_style_id(i)
		local teammate = teammates[i]
		local visible = teammate ~= nil

		header_widget.content[style_id] = visible and (teammate.name or "") or ""

		if header_widget.style[style_id] then
			header_widget.style[style_id].visible = visible
		end
	end
end

function ui.fill_rows(element, collector, unavailable_text)
	local teammates = collector.teammate_entries()
	local widgets_by_name = element._widgets_by_name

	if not widgets_by_name then
		return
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
