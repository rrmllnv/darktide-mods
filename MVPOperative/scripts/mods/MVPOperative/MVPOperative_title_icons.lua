local mod = get_mod("MVPOperative")

local UISettings = mod:original_require("scripts/settings/ui/ui_settings")

mod.TITLE_DISPLAY_MODE_TEXT_ONLY = "text_only"
mod.TITLE_DISPLAY_MODE_ICON_AND_TEXT = "icon_and_text"
mod.TITLE_DISPLAY_MODE_ICONS_ONLY = "icons_only"
mod.DEFAULT_TITLE_DISPLAY_MODE = mod.TITLE_DISPLAY_MODE_ICON_AND_TEXT

mod.TITLE_ICON_NONE = "none"

mod.TITLE_ICON_SETTING_BY_TITLE = {
	title_executioner = "title_icon_executioner",
	title_monster_slayer = "title_icon_monster_slayer",
	title_elite_hunter = "title_icon_elite_hunter",
	title_specialist_hunter = "title_icon_specialist_hunter",
	title_guardian = "title_icon_guardian",
	title_savior = "title_icon_savior",
	title_liberator = "title_icon_liberator",
	title_exterminator = "title_icon_exterminator",
}

mod.TITLE_ICON_DEFAULTS = {
	title_icon_mvp = "penance",
	title_icon_executioner = "damage",
	title_icon_monster_slayer = "boss_skull",
	title_icon_elite_hunter = "havoc",
	title_icon_specialist_hunter = "mastery",
	title_icon_guardian = "experience",
	title_icon_savior = "companion",
	title_icon_liberator = "favorite_inventory",
	title_icon_exterminator = "plasma_overheat",
}

mod.TITLE_ICON_CATALOG = {
	{
		id = "none",
		glyph = "",
		localization_id = "title_icon_none",
	},
	{
		id = "complete",
		glyph = "",
		localization_id = "title_icon_complete",
	},
	{
		id = "lock",
		glyph = "",
		localization_id = "title_icon_lock",
	},
	{
		id = "party",
		glyph = "",
		localization_id = "title_icon_party",
	},
	{
		id = "player",
		glyph = "",
		localization_id = "title_icon_player",
	},
	{
		id = "level",
		glyph = "",
		localization_id = "title_icon_level",
	},
	{
		id = "boss_skull",
		glyph = "",
		localization_id = "title_icon_boss_skull",
	},
	{
		id = "rating",
		glyph = "",
		localization_id = "title_icon_rating",
	},
	{
		id = "damage",
		glyph = "",
		localization_id = "title_icon_damage",
	},
	{
		id = "impact",
		glyph = "",
		localization_id = "title_icon_impact",
	},
	{
		id = "difficulty_emblem",
		glyph = "",
		localization_id = "title_icon_difficulty_emblem",
	},
	{
		id = "difficulty_pip",
		glyph = "",
		localization_id = "title_icon_difficulty_pip",
	},
	{
		id = "power_overheat",
		glyph = "",
		localization_id = "title_icon_power_overheat",
	},
	{
		id = "plasma_overheat",
		glyph = "",
		localization_id = "title_icon_plasma_overheat",
	},
	{
		id = "warp_charge",
		glyph = "",
		localization_id = "title_icon_warp_charge",
	},
	{
		id = "mechanicus",
		glyph = "",
		localization_id = "title_icon_mechanicus",
	},
	{
		id = "penance",
		glyph = "",
		localization_id = "title_icon_penance",
	},
	{
		id = "mastery",
		glyph = "",
		localization_id = "title_icon_mastery",
	},
	{
		id = "mastery_points",
		glyph = "",
		localization_id = "title_icon_mastery_points",
	},
	{
		id = "havoc",
		glyph = "",
		localization_id = "title_icon_havoc",
	},
	{
		id = "favorite_star",
		glyph = "",
		localization_id = "title_icon_favorite_star",
	},
	{
		id = "favorite_inventory",
		glyph = "",
		localization_id = "title_icon_favorite_inventory",
	},
	{
		id = "companion",
		glyph = "",
		localization_id = "title_icon_companion",
	},
	{
		id = "inventory_marks",
		glyph = "",
		localization_id = "title_icon_inventory_marks",
	},
	{
		id = "inspect",
		glyph = "",
		localization_id = "title_icon_inspect",
	},
	{
		id = "cosmetics",
		glyph = "",
		localization_id = "title_icon_cosmetics",
	},
	{
		id = "credits",
		glyph = "",
		localization_id = "title_icon_credits",
	},
	{
		id = "marks",
		glyph = "",
		localization_id = "title_icon_marks",
	},
	{
		id = "plasteel",
		glyph = "",
		localization_id = "title_icon_plasteel",
	},
	{
		id = "diamantine",
		glyph = "",
		localization_id = "title_icon_diamantine",
	},
	{
		id = "aquilas",
		glyph = "",
		localization_id = "title_icon_aquilas",
	},
	{
		id = "salvage",
		glyph = "",
		localization_id = "title_icon_salvage",
	},
	{
		id = "tech_remnant",
		glyph = "",
		localization_id = "title_icon_tech_remnant",
	},
	{
		id = "experience",
		glyph = "",
		localization_id = "title_icon_experience",
	},
}

local CLASS_ICON_ORDER = {
	"veteran",
	"zealot",
	"psyker",
	"ogryn",
	"adamant",
	"broker",
	"cryptic",
	"dauntless",
}

local function append_class_icons()
	local archetype_font_icon = UISettings and UISettings.archetype_font_icon
	if not archetype_font_icon then
		return
	end

	for i = 1, #CLASS_ICON_ORDER do
		local archetype_name = CLASS_ICON_ORDER[i]
		local glyph = archetype_font_icon[archetype_name]
		if type(glyph) == "string" and glyph ~= "" then
			mod.TITLE_ICON_CATALOG[#mod.TITLE_ICON_CATALOG + 1] = {
				id = "class_" .. archetype_name,
				glyph = glyph,
				localization_id = "title_icon_class_" .. archetype_name,
			}
		end
	end
end

if not mod._title_icon_catalog_ready then
	append_class_icons()
	mod._title_icon_catalog_ready = true
end

mod.title_icon_by_id = function(icon_id)
	if not icon_id then
		return nil
	end

	for i = 1, #mod.TITLE_ICON_CATALOG do
		local icon = mod.TITLE_ICON_CATALOG[i]
		if icon.id == icon_id then
			return icon
		end
	end

	return nil
end

mod.title_icon_dropdown_options = function()
	local options = {}

	for i = 1, #mod.TITLE_ICON_CATALOG do
		local icon = mod.TITLE_ICON_CATALOG[i]
		options[i] = {
			text = icon.localization_id,
			value = icon.id,
		}
	end

	return options
end

mod.title_display_mode = function()
	local mode = mod:get("title_display_mode")
	if mode == mod.TITLE_DISPLAY_MODE_TEXT_ONLY or mode == mod.TITLE_DISPLAY_MODE_ICON_AND_TEXT or mode == mod.TITLE_DISPLAY_MODE_ICONS_ONLY then
		return mode
	end

	return mod.DEFAULT_TITLE_DISPLAY_MODE
end

mod.title_icon_id_for_setting = function(setting_id)
	local icon_id = mod:get(setting_id)
	if type(icon_id) ~= "string" or icon_id == "" then
		icon_id = mod.TITLE_ICON_DEFAULTS[setting_id] or mod.TITLE_ICON_NONE
	end

	if not mod.title_icon_by_id(icon_id) then
		return mod.TITLE_ICON_NONE
	end

	return icon_id
end

mod.title_icon_glyph_for_setting = function(setting_id)
	local icon = mod.title_icon_by_id(mod.title_icon_id_for_setting(setting_id))
	if not icon then
		return ""
	end

	return icon.glyph or ""
end

mod.title_icon_glyph_for_title = function(title_localization_id)
	local setting_id = mod.TITLE_ICON_SETTING_BY_TITLE[title_localization_id]
	if not setting_id then
		return ""
	end

	return mod.title_icon_glyph_for_setting(setting_id)
end
