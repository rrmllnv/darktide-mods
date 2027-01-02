local HolyLightCategories = {}

-- The order of entries defines the order of toggles in the options menu.
local categories = {
	{
		setting_id = "enable_stimms",
		group = "targets_group",
		default_value = true,
		pickup_types = {
			"syringe_ability_boost_pocketable",
			"syringe_corruption_pocketable",
			"syringe_power_boost_pocketable",
			"syringe_speed_boost_pocketable",
		},
	},
	{
		setting_id = "enable_ammo_pickups",
		group = "targets_group",
		default_value = true,
		pickup_types = { "small_clip", "large_clip" },
	},
	{
		setting_id = "enable_grenade_pickups",
		group = "targets_group",
		default_value = true,
		pickup_types = { "small_grenade" },
	},
	{
		setting_id = "enable_ammo_crates",
		group = "targets_group",
		default_value = true,
		pickup_types = { "ammo_cache_pocketable", "ammo_cache_deployable", "large_ammunition_crate" },
	},
	{
		setting_id = "enable_medical_crates",
		group = "targets_group",
		default_value = true,
		pickup_types = { "medical_crate_pocketable", "medical_crate_deployable" },
	},
	{
		setting_id = "enable_health_stations",
		group = "targets_group",
		default_value = false,
		pickup_types = {},
		is_health_station = true,
	},
	{
		setting_id = "enable_plasteel_pickups",
		group = "targets_group",
		default_value = true,
		pickup_types = { "small_metal", "large_metal" },
	},
	{
		setting_id = "enable_diamantine_pickups",
		group = "targets_group",
		default_value = true,
		pickup_types = { "small_platinum", "large_platinum" },
	},
	{
		setting_id = "enable_grimoires",
		group = "targets_group",
		default_value = true,
		pickup_types = { "grimoire" },
	},
	{
		setting_id = "enable_scriptures",
		group = "targets_group",
		default_value = true,
		pickup_types = { "tome" },
	},
	{
		setting_id = "enable_expedition_salvage",
		group = "expedition_group",
		default_value = true,
		pickup_types = { "expedition_currency_small_tier_1", "expedition_currency_small_tier_2" },
	},
	{
		setting_id = "enable_expedition_tech_remnants",
		group = "expedition_group",
		default_value = true,
		pickup_types = {
			"expedition_loot_small_tier_1",
			"expedition_loot_small_tier_2",
			"expedition_loot_small_tier_3",
			"expedition_loot_player_drop",
		},
	},
	{
		setting_id = "enable_expedition_reliquaries",
		group = "expedition_group",
		default_value = true,
		pickup_types = { "expedition_loot_heavy_tier_1", "expedition_loot_heavy_tier_2", "expedition_loot_heavy_tier_3" },
	},
	{
		setting_id = "enable_expedition_strikes",
		group = "expedition_group",
		default_value = true,
		pickup_types = {
			"expedition_grenade_airstrike_pocketable",
			"expedition_grenade_valkyrie_hover_pocketable",
			"expedition_grenade_artillery_strike_pocketable",
		},
	},
	{
		setting_id = "enable_expedition_modified_grenades",
		group = "expedition_group",
		default_value = true,
		pickup_types = { "expedition_grenade_big_pocketable" },
		inherit_from_setting_id = "enable_expedition_strikes",
	},
	{
		setting_id = "enable_expedition_mines",
		group = "expedition_group",
		default_value = true,
		pickup_types = {
			"motion_detection_mine_fire_pocketable",
			"motion_detection_mine_shock_pocketable",
			"motion_detection_mine_explosive_pocketable",
		},
	},
	{
		setting_id = "enable_expedition_void_shell",
		group = "expedition_group",
		default_value = true,
		pickup_types = { "expedition_deployable_force_field_pocketable" },
	},
	{
		setting_id = "enable_expedition_luggables",
		group = "expedition_group",
		default_value = true,
		pickup_types = { "expedition_explosive_luggable_01" },
	},
	{
		setting_id = "enable_event_skulls",
		group = "events_group",
		default_value = true,
		pickup_types = { "skulls_01_pickup" },
		event_name_keys = { "loc_skulls_01_name", "loc_skulls_guns_01_name" },
	},
	{
		setting_id = "enable_event_stolen_rations",
		group = "events_group",
		default_value = true,
		pickup_types = { "stolen_rations_01_pickup_small", "stolen_rations_01_pickup_medium" },
		event_name_keys = { "loc_stolen_rations_01_name" },
	},
	{
		setting_id = "enable_event_saints",
		group = "events_group",
		default_value = true,
		pickup_types = {
			"live_event_saints_01_pickup_small",
			"live_event_saints_01_pickup_medium",
			"live_event_saints_01_pickup_large",
		},
		event_name_keys = { "loc_saints_name" },
	},
	{
		setting_id = "enable_event_leftover",
		group = "events_group",
		default_value = true,
		pickup_types = {
			"live_event_leftover_01_pickup_small",
			"live_event_leftover_01_pickup_medium",
			"live_event_leftover_01_pickup_large",
		},
		event_name_keys = { "loc_leftover_name" },
	},
	{
		setting_id = "enable_event_communication_hack",
		group = "events_group",
		default_value = true,
		pickup_types = { "communications_hack_device" },
		event_name_keys = { "loc_communication_hack_name" },
	},
}

-- The in-game description of these pickups is an action prompt, so it is left out of tooltips.
local pickup_types_hidden_in_tooltip = {
	ammo_cache_deployable = true,
	large_ammunition_crate = true,
	medical_crate_deployable = true,
}

local category_by_pickup_type = {}
local health_station_category = nil

for i = 1, #categories do
	local category = categories[i]
	local pickup_types = category.pickup_types

	for j = 1, #pickup_types do
		category_by_pickup_type[pickup_types[j]] = category
	end

	if category.is_health_station then
		health_station_category = category
	end
end

HolyLightCategories.list = categories
HolyLightCategories.category_by_pickup_type = category_by_pickup_type
HolyLightCategories.health_station_category = health_station_category
HolyLightCategories.pickup_types_hidden_in_tooltip = pickup_types_hidden_in_tooltip

return HolyLightCategories
