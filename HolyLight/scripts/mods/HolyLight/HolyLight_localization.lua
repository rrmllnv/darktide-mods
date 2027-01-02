local mod = get_mod("HolyLight")

local Pickups = require("scripts/settings/pickup/pickups")

local HolyLightCategories = mod:io_dofile("HolyLight/scripts/mods/HolyLight/HolyLight_categories")

mod._holy_light_categories = HolyLightCategories

local EVENT_NAMES_SEPARATOR = " / "

local localization = {
	mod_name = {
		en = "Holy Light",
		ru = "Holy Light",
		de = "Holy Light",
		fr = "Holy Light",
		["zh-cn"] = "Holy Light",
	},
	mod_description = {
		en = "Adds glow above items in missions, expeditions, and events.",
		ru = "Добавляет свечение над предметами в миссиях, экспедициях и событиях.",
		de = "Fügt Gegenständen in Missionen, Expeditionen und Events ein Leuchten hinzu.",
		fr = "Ajoute une lueur au-dessus des objets dans les missions, les expéditions et les événements.",
		["zh-cn"] = "在任务、探险和事件中为物品添加发光效果。",
	},
	general_group = {
		en = "DISPLAY",
		ru = "ОТОБРАЖЕНИЕ",
		de = "ANZEIGE",
		fr = "AFFICHAGE",
		["zh-cn"] = "显示设置",
	},
	modes_group = {
		en = "Modes",
		ru = "Режимы",
		de = "Modi",
		fr = "Modes",
		["zh-cn"] = "模式",
	},
	targets_group = {
		en = "ITEM CATEGORIES",
		ru = "КАТЕГОРИИ ПРЕДМЕТОВ",
		de = "GEGENSTANDSKATEGORIEN",
		fr = "CATÉGORIES D'OBJETS",
		["zh-cn"] = "物品类别",
	},
	expedition_group = {
		en = "EXPEDITION ITEMS",
		ru = "ПРЕДМЕТЫ ЭКСПЕДИЦИИ",
		de = "EXPEDITIONS-GEGENSTÄNDE",
		fr = "OBJETS D'EXPÉDITION",
		["zh-cn"] = "探险物品",
	},
	events_group = {
		en = "EVENTS",
		ru = "СОБЫТИЯ",
		de = "EVENTS",
		fr = "ÉVÉNEMENTS",
		["zh-cn"] = "事件",
	},
	toggle_glow_keybind = {
		en = "Glow toggle hotkey",
		ru = "Горячая клавиша свечения",
		de = "Tastenkombination für Leuchten",
		fr = "Raccourci de la lueur",
		["zh-cn"] = "发光效果开关快捷键",
	},
	toggle_glow_keybind_description = {
		en = "Toggles the glow on and off during gameplay.",
		ru = "Включает и выключает свечение во время игры.",
		de = "Schaltet das Leuchten während des Spiels ein und aus.",
		fr = "Active et désactive la lueur en cours de partie.",
		["zh-cn"] = "在游戏中开启或关闭发光效果。",
	},
	glow_enabled_message = {
		en = "Glow enabled",
		ru = "Свечение включено",
		de = "Leuchten aktiviert",
		fr = "Lueur activée",
		["zh-cn"] = "发光效果已开启",
	},
	glow_disabled_message = {
		en = "Glow disabled",
		ru = "Свечение выключено",
		de = "Leuchten deaktiviert",
		fr = "Lueur désactivée",
		["zh-cn"] = "发光效果已关闭",
	},
	effect_height = {
		en = "Height offset",
		ru = "Смещение по высоте",
		de = "Höhenversatz",
		fr = "Décalage en hauteur",
		["zh-cn"] = "高度偏移",
	},
	effect_height_description = {
		en = "Height of the glow above the item.",
		ru = "Высота свечения над предметом.",
		de = "Höhe des Leuchtens über dem Gegenstand.",
		fr = "Hauteur de la lueur au-dessus de l'objet.",
		["zh-cn"] = "发光效果在物品上方的高度。",
	},
	limit_effect_distance = {
		en = "Limit glow distance",
		ru = "Ограничить расстояние свечения",
		de = "Abstand des Leuchtens begrenzen",
		fr = "Limiter la distance de la lueur",
		["zh-cn"] = "限制发光距离",
	},
	limit_effect_distance_description = {
		en = "Hide the glow on items beyond the set distance.",
		ru = "Скрывать свечение на предметах дальше заданного расстояния.",
		de = "Blendet das Leuchten auf Gegenständen jenseits des festgelegten Abstands aus.",
		fr = "Masque la lueur sur les objets situés au-delà de la distance définie.",
		["zh-cn"] = "隐藏超出设定距离的物品的发光效果。",
	},
	max_effect_distance = {
		en = "Maximum distance",
		ru = "Максимальное расстояние",
		de = "Maximaler Abstand",
		fr = "Distance maximale",
		["zh-cn"] = "最大距离",
	},
	max_effect_distance_description = {
		en = "Distance within which the glow is visible.",
		ru = "Расстояние, на котором видно свечение.",
		de = "Abstand, innerhalb dessen das Leuchten sichtbar ist.",
		fr = "Distance à laquelle la lueur est visible.",
		["zh-cn"] = "发光效果的可见距离。",
	},
	unit_meters = {
		en = "m",
		ru = "м",
		de = "m",
		fr = "m",
		["zh-cn"] = "米",
	},
	hide_unneeded_supplies = {
		en = "Hide unneeded ammo and grenades",
		ru = "Скрывать ненужные боеприпасы и гранаты",
		de = "Unnötige Munition und Granaten ausblenden",
		fr = "Masquer les munitions et grenades inutiles",
		["zh-cn"] = "隐藏不需要的弹药和手雷",
	},
	hide_unneeded_supplies_description = {
		en = "Hide the glow on ammo and grenades when they are full or your character cannot use them.",
		ru = "Скрывать свечение на боеприпасах и гранатах, когда их запас полон или персонаж не может их использовать.",
		de = "Blendet das Leuchten auf Munition und Granaten aus, wenn der Vorrat voll ist oder dein Charakter sie nicht verwenden kann.",
		fr = "Masque la lueur sur les munitions et les grenades lorsque leur réserve est pleine ou que votre personnage ne peut pas les utiliser.",
		["zh-cn"] = "当弹药或手雷已满，或角色无法使用时，隐藏其发光效果。",
	},
	show_in_missions = {
		en = "Show in missions",
		ru = "Показывать в миссиях",
		de = "In Missionen anzeigen",
		fr = "Afficher en mission",
		["zh-cn"] = "在任务中显示",
	},
	show_in_havoc_missions = {
		en = "Show in Havoc missions",
		ru = "Показывать в миссиях «Верная смерть»",
		de = "In Verwüstungsmissionen anzeigen",
		fr = "Afficher en mission de Dévastation",
		["zh-cn"] = "在浩劫任务中显示",
	},
	show_in_expeditions = {
		en = "Show in Expeditions",
		ru = "Показывать в Экспедициях",
		de = "In Expeditionen anzeigen",
		fr = "Afficher en Expédition",
		["zh-cn"] = "在探险中显示",
	},
	show_in_expedition_safe_zone = {
		en = "In Deadsider Sanctuary",
		ru = "В убежище дэтсайдеров",
		de = "In der Todesfall-Zuflucht",
		fr = "Dans le Sanctuaire de Chute mortelle",
		["zh-cn"] = "在死区客避难所中",
	},
	show_in_mortis_trials = {
		en = "Show in Mortis Trials",
		ru = "Показывать в Испытаниях Мортис",
		de = "In Mortis-Prüfungen anzeigen",
		fr = "Afficher dans les Épreuves Mortis",
		["zh-cn"] = "在死灵试炼中显示",
	},
	show_in_psykhanium = {
		en = "Show in Psykhanium",
		ru = "Показывать в Псайканиуме",
		de = "Im Psykhanium anzeigen",
		fr = "Afficher dans le Psykhanium",
		["zh-cn"] = "在灵能室显示",
	},
	show_in_psykhanium_description = {
		en = "Applies to The Meat Grinder, Basic Training, and Additional Training.",
		ru = "Действует в «Мясорубке», базовом и продвинутом обучении.",
		de = "Gilt für den Fleischwolf, die Grundausbildung und die weiterführende Ausbildung.",
		fr = "S'applique à la Boucherie, à l'entraînement de base et à l'entraînement avancé.",
		["zh-cn"] = "适用于绞肉机、基础训练和高级训练。",
	},
	enable_stimms = {
		en = "Glow on stimms",
		ru = "Свечение на стимуляторах",
		de = "Leuchten auf Aufputschmitteln",
		fr = "Lueur sur les stimulants",
		["zh-cn"] = "兴奋剂发光",
	},
	enable_ammo_pickups = {
		en = "Glow on ammo pickups",
		ru = "Свечение на боеприпасах",
		de = "Leuchten auf Munition",
		fr = "Lueur sur les munitions",
		["zh-cn"] = "弹药发光",
	},
	enable_grenade_pickups = {
		en = "Glow on grenade pickups",
		ru = "Свечение на гранатах",
		de = "Leuchten auf Granaten",
		fr = "Lueur sur les grenades",
		["zh-cn"] = "手雷发光",
	},
	enable_ammo_crates = {
		en = "Glow on ammo crates",
		ru = "Свечение на контейнерах с боеприпасами",
		de = "Leuchten auf Munitionskisten",
		fr = "Lueur sur les caisses de munitions",
		["zh-cn"] = "弹药箱发光",
	},
	enable_medical_crates = {
		en = "Glow on medical crates",
		ru = "Свечение на контейнерах с медикаментами",
		de = "Leuchten auf Medizinkisten",
		fr = "Lueur sur les caisses de soins",
		["zh-cn"] = "医疗箱发光",
	},
	enable_health_stations = {
		en = "Glow on Medicae Stations",
		ru = "Свечение на медстанциях",
		de = "Leuchten auf Medicae-Stationen",
		fr = "Lueur sur les stations médicales",
		["zh-cn"] = "医疗站发光",
	},
	enable_health_stations_description = {
		en = "Highlight only Medicae Stations that have uses left.",
		ru = "Подсвечивать только медстанции, в которых остались заряды.",
		de = "Hebt nur Medicae-Stationen hervor, die noch Verwendungen übrig haben.",
		fr = "Met en évidence uniquement les stations médicales qui ont encore des utilisations.",
		["zh-cn"] = "仅高亮仍有剩余使用次数的医疗站。",
	},
	enable_plasteel_pickups = {
		en = "Glow on plasteel",
		ru = "Свечение на пластали",
		de = "Leuchten auf Plaststahl",
		fr = "Lueur sur le plastacier",
		["zh-cn"] = "塑钢发光",
	},
	enable_diamantine_pickups = {
		en = "Glow on diamantine",
		ru = "Свечение на диамантине",
		de = "Leuchten auf Diamantin",
		fr = "Lueur sur la diamantine",
		["zh-cn"] = "金刚砂发光",
	},
	enable_grimoires = {
		en = "Glow on grimoires",
		ru = "Свечение на гримуарах",
		de = "Leuchten auf Grimoiren",
		fr = "Lueur sur les grimoires",
		["zh-cn"] = "魔法书发光",
	},
	enable_scriptures = {
		en = "Glow on scriptures",
		ru = "Свечение на писаниях",
		de = "Leuchten auf Schriften",
		fr = "Lueur sur les textes sacrés",
		["zh-cn"] = "经文发光",
	},
	enable_expedition_salvage = {
		en = "Glow on salvage",
		ru = "Свечение на ломе",
		de = "Leuchten auf Bergungsmaterial",
		fr = "Lueur sur le recyclage",
		["zh-cn"] = "回收物发光",
	},
	enable_expedition_tech_remnants = {
		en = "Glow on tech remnants",
		ru = "Свечение на техноостанках",
		de = "Leuchten auf Tech-Überresten",
		fr = "Lueur sur les techno-vestiges",
		["zh-cn"] = "科技遗物发光",
	},
	enable_expedition_reliquaries = {
		en = "Glow on Data Reliquaries",
		ru = "Свечение на реликвариях данных",
		de = "Leuchten auf Datenreliquien",
		fr = "Lueur sur les reliquaires de données",
		["zh-cn"] = "数据圣骨匣发光",
	},
	enable_expedition_strikes = {
		en = "Glow on support call-in items",
		ru = "Свечение на предметах вызова поддержки",
		de = "Leuchten auf Gegenständen für Unterstützung",
		fr = "Lueur sur les objets d'appel de soutien",
		["zh-cn"] = "召唤支援道具发光",
	},
	enable_expedition_modified_grenades = {
		en = "Glow on Modified Grenades",
		ru = "Свечение на усиленных гранатах",
		de = "Leuchten auf modifizierten Granaten",
		fr = "Lueur sur les grenades modifiées",
		["zh-cn"] = "改装手雷发光",
	},
	enable_expedition_mines = {
		en = "Glow on mines and snares",
		ru = "Свечение на минах и ловушках",
		de = "Leuchten auf Minen und Fallen",
		fr = "Lueur sur les mines et les pièges",
		["zh-cn"] = "地雷和陷阱发光",
	},
	enable_expedition_void_shell = {
		en = "Glow on Void Shells",
		ru = "Свечение на пустотных панцирях",
		de = "Leuchten auf Leerenhüllen",
		fr = "Lueur sur les coques du Vide",
		["zh-cn"] = "虚空盾发光",
	},
	enable_expedition_luggables = {
		en = "Glow on Promethium Barrels",
		ru = "Свечение на бочках с прометием",
		de = "Leuchten auf Promethium-Fässern",
		fr = "Lueur sur les barils de Prométhium",
		["zh-cn"] = "钷桶发光",
	},
	enable_event_skulls = {
		en = "Glow on Tainted Skulls",
		ru = "Свечение на оскверненных черепах",
		de = "Leuchten auf verdorbenen Schädeln",
		fr = "Lueur sur les crânes corrompus",
		["zh-cn"] = "腐化颅骨发光",
	},
	enable_event_stolen_rations = {
		en = "Glow on Rations Stashes",
		ru = "Свечение на схронах с пайками",
		de = "Leuchten auf Rationsverstecken",
		fr = "Lueur sur les caches de rations",
		["zh-cn"] = "口粮包发光",
	},
	enable_event_saints = {
		en = "Glow on holy relics",
		ru = "Свечение на священных реликвиях",
		de = "Leuchten auf heiligen Relikten",
		fr = "Lueur sur les reliques sacrées",
		["zh-cn"] = "圣物发光",
	},
	enable_event_leftover = {
		en = "Glow on Heretical Artefacts",
		ru = "Свечение на артефактах еретиков",
		de = "Leuchten auf ketzerischen Artefakten",
		fr = "Lueur sur les artefacts hérétiques",
		["zh-cn"] = "异端遗物发光",
	},
	enable_event_communication_hack = {
		en = "Glow on Corrupted Communications Devices",
		ru = "Свечение на оскверненных средствах связи",
		de = "Leuchten auf verdorbenen Kommunikationsgeräten",
		fr = "Lueur sur les appareils de communication corrompus",
		["zh-cn"] = "腐化通讯装置发光",
	},
}

local function localize_single_line(key)
	local text = Localize(key)

	text = string.gsub(text, "^%s+", "")
	text = string.gsub(text, "%s+$", "")
	text = string.gsub(text, "%s*[\r\n]+%s*", " ")

	return text
end

local function build_event_names_line(event_name_keys)
	local event_names = {}

	for i = 1, #event_name_keys do
		local event_name = localize_single_line(event_name_keys[i])

		if event_name ~= "" then
			event_names[#event_names + 1] = event_name
		end
	end

	return table.concat(event_names, EVENT_NAMES_SEPARATOR)
end

-- Builds a list of in-game item names in the language of the game.
local function build_category_description(category)
	local lines = {}
	local added_names = {}
	local hidden_pickup_types = HolyLightCategories.pickup_types_hidden_in_tooltip

	if category.event_name_keys then
		local event_names_line = build_event_names_line(category.event_name_keys)

		if event_names_line ~= "" then
			lines[#lines + 1] = event_names_line
		end
	end

	local pickup_types = category.pickup_types

	for i = 1, #pickup_types do
		local pickup_type = pickup_types[i]
		local pickup_data = Pickups.by_name[pickup_type]

		if pickup_data and pickup_data.description and not hidden_pickup_types[pickup_type] then
			local item_name = localize_single_line(pickup_data.description)

			if item_name ~= "" and not added_names[item_name] then
				added_names[item_name] = true
				lines[#lines + 1] = item_name
			end
		end
	end

	return table.concat(lines, "\n")
end

local categories = HolyLightCategories.list

for i = 1, #categories do
	local category = categories[i]
	local description_key = category.setting_id .. "_description"

	if not localization[description_key] then
		local description = build_category_description(category)

		if description ~= "" then
			localization[description_key] = {
				en = description,
			}
		end
	end
end

return localization
