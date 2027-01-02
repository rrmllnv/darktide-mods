local mod = get_mod("HolyLight")

local Pickups = require("scripts/settings/pickup/pickups")
local ProjectileLocomotionSettings = require("scripts/settings/projectile_locomotion/projectile_locomotion_settings")

local HolyLightCore = {}

local HOLY_LIGHT_VFX = "content/fx/particles/player_buffs/buff_preacher_holy_light"
local ROOT_NODE_INDEX = 1
local HEALTH_STATION_NODE_NAME = "ui_interaction_marker"
local ORPHANED_POLICY = "destroy"

local SYNC_INTERVAL = 0.3
local DISTANCE_HIDE_MARGIN = 2
local LOCAL_PLAYER_ID = 1

local GAMEPLAY_RUN_STATE_NAME = "GameplayStateRun"
local EXPEDITION_GAME_MODE_NAME = "expedition"
local MISSION_SERVER_HOST_TYPE = "mission_server"

local MODE_SETTING_BY_GAME_MODE_NAME = {
	shooting_range = "show_in_psykhanium",
	training_grounds = "show_in_psykhanium",
	survival = "show_in_mortis_trials",
	expedition = "show_in_expeditions",
}

-- A deployed medical crate has no pickup_type and is recognized by its interaction type.
local MEDICAL_CRATE_INTERACTION_TYPE = "deployable_marker"
local MEDICAL_CRATE_PICKUP_TYPE = "medical_crate_deployable"

local LUGGABLE_GROUP_NAME = "luggable"
local CARRIED_STATE = ProjectileLocomotionSettings.states.carried

local SUPPLY_INTERACTION_TYPES = {
	ammunition = true,
	grenade = true,
}

local UNNEEDED_SUPPLY_BLOCK_TEXTS = {
	loc_action_interaction_inactive_ammo_full = true,
	loc_action_interaction_inactive_no_ammo = true,
	loc_action_interaction_inactive_grenades_full = true,
	loc_action_interaction_inactive_no_grenades = true,
}

local pickups_by_name = Pickups.by_name

local settings_cache = nil
local category_by_pickup_type = nil
local health_station_category = nil

-- Maps every inspected unit to its record, or to false when the unit is not supported.
local tracked_units = {}
-- Luggable records with an active effect, checked every frame.
local active_luggable_units = {}
-- Whether a supply pickup type is unneeded, filled once per update.
local unneeded_by_pickup_type = {}

local sync_timer = 0
local sync_requested = true
local has_active_effects = false
local applied_effect_height = nil

local mode_resolved = false
local mode_setting_id = nil
local expedition_game_mode = nil

local function is_gameplay_running()
	return Managers.ui:get_current_sub_state_name() == GAMEPLAY_RUN_STATE_NAME
end

local function resolve_mission_setting_id()
	if Managers.multiplayer_session:host_type() ~= MISSION_SERVER_HOST_TYPE then
		return nil
	end

	local mechanism = Managers.mechanism:current_mechanism()
	local mechanism_data = mechanism and mechanism:mechanism_data()

	if not mechanism_data then
		return nil
	end

	if mechanism_data.havoc_data then
		return "show_in_havoc_missions"
	end

	return "show_in_missions"
end

local function resolve_game_mode()
	local game_mode_manager = Managers.state.game_mode
	local game_mode_name = game_mode_manager:game_mode_name()

	mode_setting_id = MODE_SETTING_BY_GAME_MODE_NAME[game_mode_name] or resolve_mission_setting_id()

	if game_mode_name == EXPEDITION_GAME_MODE_NAME then
		expedition_game_mode = game_mode_manager:game_mode()
	end

	mode_resolved = true
end

local function effects_allowed_in_current_zone()
	if not mode_setting_id then
		return true
	end

	if not settings_cache[mode_setting_id] then
		return false
	end

	if expedition_game_mode and expedition_game_mode:in_safe_zone() then
		return settings_cache.show_in_expedition_safe_zone
	end

	return true
end

local function mod_enabled()
	return mod:is_enabled() and effects_allowed_in_current_zone()
end

-- Converts an upright pose at a world position into the local space of the given node.
local function world_up_attachment_pose(unit, node_index, effect_position)
	local inverted_node_pose = Matrix4x4.inverse(Unit.world_pose(unit, node_index))
	local effect_pose = Matrix4x4.from_quaternion_position(Quaternion.identity(), effect_position)

	return Matrix4x4.multiply(effect_pose, inverted_node_pose)
end

local function stop_effect(unit, tracked_unit)
	local effect_id = tracked_unit.effect_id

	if not effect_id then
		return
	end

	World.stop_spawning_particles(tracked_unit.world, effect_id)

	tracked_unit.effect_id = nil

	if tracked_unit.locomotion_extension then
		active_luggable_units[unit] = nil
	end
end

local function stop_all_effects()
	if not has_active_effects then
		return
	end

	for unit, tracked_unit in pairs(tracked_units) do
		if tracked_unit then
			stop_effect(unit, tracked_unit)
		end
	end

	has_active_effects = false
end

local function spawn_effect(unit, tracked_unit, effect_height)
	local world = tracked_unit.world
	local node_index = tracked_unit.node_index
	local translation_offset = Vector3(0, 0, effect_height)
	local effect_position = Unit.world_position(unit, node_index) + translation_offset
	local effect_id = World.create_particles(world, HOLY_LIGHT_VFX, effect_position, Quaternion.identity())

	if not effect_id then
		return
	end

	local attachment_pose

	if tracked_unit.use_world_up then
		attachment_pose = world_up_attachment_pose(unit, node_index, effect_position)
	else
		attachment_pose = Matrix4x4.from_translation(translation_offset)
	end

	World.link_particles(world, effect_id, unit, node_index, attachment_pose, ORPHANED_POLICY)

	tracked_unit.effect_id = effect_id
	has_active_effects = true

	if tracked_unit.locomotion_extension then
		active_luggable_units[unit] = tracked_unit
	end
end

local function create_pickup_record(unit, pickup_type)
	local category = category_by_pickup_type[pickup_type]
	local pickup_data = pickups_by_name[pickup_type]

	if not category or not pickup_data then
		return false
	end

	local locomotion_extension = nil

	if pickup_data.group == LUGGABLE_GROUP_NAME then
		locomotion_extension = ScriptUnit.has_extension(unit, "locomotion_system")
	end

	local interaction_type = pickup_data.interaction_type

	return {
		pickup_type = pickup_type,
		setting_id = category.setting_id,
		world = Unit.world(unit),
		node_index = ROOT_NODE_INDEX,
		use_world_up = pickup_data.spawn_rotation ~= nil,
		locomotion_extension = locomotion_extension,
		supply_interaction_type = SUPPLY_INTERACTION_TYPES[interaction_type] and interaction_type or nil,
		effect_id = nil,
	}
end

local function create_health_station_record(unit, health_station_extension)
	local node_index = Unit.has_node(unit, HEALTH_STATION_NODE_NAME) and Unit.node(unit, HEALTH_STATION_NODE_NAME) or ROOT_NODE_INDEX

	return {
		setting_id = health_station_category.setting_id,
		world = Unit.world(unit),
		node_index = node_index,
		use_world_up = true,
		health_station_extension = health_station_extension,
		effect_id = nil,
	}
end

local function create_tracked_unit(unit, extension)
	if Unit.has_data(unit, "pickup_type") then
		return create_pickup_record(unit, Unit.get_data(unit, "pickup_type"))
	end

	if extension:interaction_type() == MEDICAL_CRATE_INTERACTION_TYPE then
		return create_pickup_record(unit, MEDICAL_CRATE_PICKUP_TYPE)
	end

	local health_station_extension = ScriptUnit.has_extension(unit, "health_station_system")

	if health_station_extension then
		return create_health_station_record(unit, health_station_extension)
	end

	return false
end

local function track_new_units(unit_to_extension_map)
	for unit, extension in pairs(unit_to_extension_map) do
		if tracked_units[unit] == nil and ALIVE[unit] then
			tracked_units[unit] = create_tracked_unit(unit, extension)
		end
	end
end

local function get_camera_position(player)
	local camera_manager = Managers.state.camera
	local viewport_name = player and player.viewport_name

	return viewport_name and camera_manager:has_camera(viewport_name) and camera_manager:camera_position(viewport_name)
end

local function get_interactor(player, extension_manager)
	local player_unit = player and player.player_unit

	if not player_unit or not ALIVE[player_unit] then
		return nil, nil
	end

	local interactor_extension = ScriptUnit.has_extension(player_unit, "interactor_system")

	if not interactor_extension then
		return nil, nil
	end

	-- The ammo check for deployed crates reads the player's side without validating it.
	if not extension_manager:system("side_system").side_by_unit[player_unit] then
		return nil, nil
	end

	return player_unit, interactor_extension
end

local function is_carried(tracked_unit)
	local locomotion_extension = tracked_unit.locomotion_extension

	return locomotion_extension ~= nil and locomotion_extension:current_state() == CARRIED_STATE
end

local function is_within_distance(unit, tracked_unit, camera_position, show_distance_sq, hide_distance_sq)
	local distance_sq = Vector3.distance_squared(Unit.world_position(unit, ROOT_NODE_INDEX), camera_position)

	if tracked_unit.effect_id then
		return distance_sq <= hide_distance_sq
	end

	return distance_sq <= show_distance_sq
end

local function is_unneeded_supply(unit, tracked_unit, player_unit, interactor_extension)
	local pickup_type = tracked_unit.pickup_type
	local is_unneeded = unneeded_by_pickup_type[pickup_type]

	if is_unneeded == nil then
		local interaction = interactor_extension:interaction(tracked_unit.supply_interaction_type)
		local block_text = interaction:hud_block_text(player_unit, unit)

		is_unneeded = UNNEEDED_SUPPLY_BLOCK_TEXTS[block_text] == true
		unneeded_by_pickup_type[pickup_type] = is_unneeded
	end

	return is_unneeded
end

local function should_show_effect(unit, tracked_unit, camera_position, show_distance_sq, hide_distance_sq, player_unit, interactor_extension)
	if not settings_cache[tracked_unit.setting_id] then
		return false
	end

	local health_station_extension = tracked_unit.health_station_extension

	if health_station_extension and health_station_extension:charge_amount() <= 0 then
		return false
	end

	if is_carried(tracked_unit) then
		return false
	end

	if camera_position and not is_within_distance(unit, tracked_unit, camera_position, show_distance_sq, hide_distance_sq) then
		return false
	end

	if interactor_extension and tracked_unit.supply_interaction_type and is_unneeded_supply(unit, tracked_unit, player_unit, interactor_extension) then
		return false
	end

	return true
end

local function sync_effects()
	if not mode_resolved then
		resolve_game_mode()
	end

	if not mod_enabled() then
		stop_all_effects()

		return
	end

	local extension_manager = Managers.state.extension
	local interactee_system = extension_manager:system("interactee_system")
	local unit_to_extension_map = interactee_system:unit_to_extension_map()

	track_new_units(unit_to_extension_map)

	local effect_height = settings_cache.effect_height
	local height_changed = applied_effect_height ~= effect_height

	applied_effect_height = effect_height

	local limit_distance = settings_cache.limit_effect_distance
	local hide_unneeded_supplies = settings_cache.hide_unneeded_supplies
	local player = (limit_distance or hide_unneeded_supplies) and Managers.player:local_player_safe(LOCAL_PLAYER_ID) or nil

	local camera_position, show_distance_sq, hide_distance_sq = nil, nil, nil

	if limit_distance then
		camera_position = get_camera_position(player)

		local show_distance = settings_cache.max_effect_distance
		local hide_distance = show_distance + DISTANCE_HIDE_MARGIN

		show_distance_sq = show_distance * show_distance
		hide_distance_sq = hide_distance * hide_distance
	end

	local player_unit, interactor_extension = nil, nil

	if hide_unneeded_supplies then
		player_unit, interactor_extension = get_interactor(player, extension_manager)

		table.clear(unneeded_by_pickup_type)
	end

	for unit, tracked_unit in pairs(tracked_units) do
		if not unit_to_extension_map[unit] or not ALIVE[unit] then
			if tracked_unit then
				stop_effect(unit, tracked_unit)
			end

			tracked_units[unit] = nil
		elseif tracked_unit then
			if should_show_effect(unit, tracked_unit, camera_position, show_distance_sq, hide_distance_sq, player_unit, interactor_extension) then
				if height_changed then
					stop_effect(unit, tracked_unit)
				end

				if not tracked_unit.effect_id then
					spawn_effect(unit, tracked_unit, effect_height)
				end
			else
				stop_effect(unit, tracked_unit)
			end
		end
	end
end

local function stop_carried_effects()
	for unit, tracked_unit in pairs(active_luggable_units) do
		if ALIVE[unit] and is_carried(tracked_unit) then
			stop_effect(unit, tracked_unit)
		end
	end
end

function HolyLightCore.init(settings, categories)
	settings_cache = settings.cache
	category_by_pickup_type = categories.category_by_pickup_type
	health_station_category = categories.health_station_category
end

function HolyLightCore.update(dt)
	if not is_gameplay_running() then
		return
	end

	sync_timer = sync_timer - dt

	if sync_requested or sync_timer <= 0 then
		sync_requested = false
		sync_timer = SYNC_INTERVAL

		sync_effects()
	else
		stop_carried_effects()
	end
end

function HolyLightCore.request_sync()
	sync_requested = true
end

function HolyLightCore.clear_mission_state()
	stop_all_effects()

	table.clear(tracked_units)
	table.clear(active_luggable_units)
	table.clear(unneeded_by_pickup_type)

	sync_timer = 0
	sync_requested = true
	applied_effect_height = nil

	mode_resolved = false
	mode_setting_id = nil
	expedition_game_mode = nil
end

HolyLightCore.is_gameplay_running = is_gameplay_running
HolyLightCore.stop_all_effects = stop_all_effects

return HolyLightCore
