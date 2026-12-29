local mod = get_mod("MVPOperative")

local PlayerUnitStatus = mod:original_require("scripts/utilities/attack/player_unit_status")
local InteractionSettings = mod:original_require("scripts/settings/interaction/interaction_settings")
local interaction_results = InteractionSettings.results

local function new_player_record(account_id, name)
	return {
		account_id = account_id,
		name = name or account_id,
		total_damage = 0,
		hud_damage = 0,
		boss_damage = 0,
		kills_disabler = 0,
		kills_special = 0,
		kills_elite = 0,
		kills_horde = 0,
		total_kills = 0,
		revives = 0,
		rescues = 0,
		downs_survived = 0,
		deaths = 0,
		pending_knock = false,
		death_counted = false,
		last_state_name = nil,
	}
end

local function new_enemy_record(unit, category)
	return {
		unit = unit,
		category = category,
		damage_by_player = {},
		damage_bots = 0,
		damage_environment = 0,
		damage_other = 0,
		d_players = 0,
		d_total = 0,
		team_touched = false,
		killed = false,
		killer_account_id = nil,
		killer_is_bot = false,
		killer_is_real_player = false,
	}
end

mod.reset_store = function()
	mod.store = {
		players = {},
		enemies = {},
		enemy_hp = {},
		killed_horde = {},
		killed_units = {},
		kill_counts = {
			disabler = 0,
			special = 0,
			elite = 0,
		},
		help_stamp = {},
		interaction_cache = {},
		player_by_go_id = {},
		breed_by_go_id = {},
		mission_active = false,
		collection_started = false,
	}
end

mod.ensure_player = function(player)
	if not mod.is_real_player(player) then
		return nil
	end

	local account_id = mod.player_account_id(player)
	local record = mod.store.players[account_id]
	if not record then
		record = new_player_record(account_id, mod.player_display_name(player))
		mod.store.players[account_id] = record
	else
		record.name = mod.player_display_name(player)
	end

	return record
end

mod.ensure_player_by_id = function(account_id, name)
	if not account_id then
		return nil
	end

	local record = mod.store.players[account_id]
	if not record then
		record = new_player_record(account_id, name or account_id)
		mod.store.players[account_id] = record
	elseif name and name ~= "" then
		record.name = name
	end

	return record
end

local function mark_collection_started()
	if mod.store.collection_started then
		return
	end

	mod.store.collection_started = true
end

local function health_extension(unit)
	if not unit then
		return nil
	end

	return ScriptUnit.has_extension(unit, "health_system")
end

local function current_health(unit)
	local extension = health_extension(unit)
	if extension and extension.current_health then
		return extension:current_health()
	end

	return nil
end

local function max_health(unit)
	local extension = health_extension(unit)
	if extension and extension.max_health then
		return extension:max_health()
	end

	return nil
end

mod.effective_damage_for_hit = function(unit, damage, attack_result)
	damage = tonumber(damage) or 0
	if damage <= 0 then
		return 0
	end

	local cached_hp = mod.store.enemy_hp[unit]
	local now_hp = current_health(unit)
	local remaining_health = cached_hp

	if remaining_health == nil then
		if attack_result == "died" then
			remaining_health = damage
			local unit_max_health = max_health(unit)
			if unit_max_health and unit_max_health > 0 then
				remaining_health = math.min(damage, unit_max_health)
			end
		elseif now_hp ~= nil then
			remaining_health = now_hp + damage
		else
			remaining_health = damage
		end
	end

	local effective_damage = math.max(0, math.min(damage, remaining_health))

	if attack_result == "died" then
		mod.store.enemy_hp[unit] = nil
	elseif now_hp ~= nil then
		mod.store.enemy_hp[unit] = now_hp
	else
		mod.store.enemy_hp[unit] = math.max(0, remaining_health - effective_damage)
	end

	return effective_damage
end

mod.unit_from_go_id = function(game_object_id, is_level_unit)
	local unit_spawner = Managers.state and Managers.state.unit_spawner
	if not game_object_id or not unit_spawner or not unit_spawner.unit then
		return nil
	end

	return unit_spawner:unit(game_object_id, is_level_unit)
end

mod.remember_breed_by_go_id = function(unit, game_object_id, breed)
	breed = breed or mod.breed_from_unit(unit)
	if not game_object_id and unit then
		local unit_spawner = Managers.state and Managers.state.unit_spawner
		if unit_spawner and unit_spawner.game_object_id then
			game_object_id = unit_spawner:game_object_id(unit)
		end
	end

	if game_object_id and breed then
		if not mod.store.breed_by_go_id then
			mod.store.breed_by_go_id = {}
		end

		mod.store.breed_by_go_id[game_object_id] = breed
	end

	return breed, game_object_id
end

mod.breed_from_unit_or_go_id = function(unit, game_object_id)
	local breed = mod.breed_from_unit(unit)
	if breed then
		mod.remember_breed_by_go_id(unit, game_object_id, breed)
		return breed
	end

	if game_object_id and mod.store.breed_by_go_id then
		return mod.store.breed_by_go_id[game_object_id]
	end

	return nil
end

mod.resolve_damage_source = function(attacking_unit, attacking_unit_id)
	local player = mod.player_from_unit(attacking_unit)
	if not player and attacking_unit_id then
		player = mod.player_from_go_id(attacking_unit_id)
	end

	if mod.is_player_available(player) then
		if mod.is_real_player(player) then
			return "player", mod.player_account_id(player), player
		end

		if mod.is_bot_player(player) then
			return "bot", player.name and player:name() or "bot", player
		end
	end

	local breed = mod.breed_from_unit(attacking_unit)
	if breed and mod.is_minion_breed(breed) then
		return "other", nil, nil
	end

	if attacking_unit then
		return "environment", nil, nil
	end

	return "other", nil, nil
end

local function ensure_enemy(unit, category)
	local enemy = mod.store.enemies[unit]
	if not enemy then
		enemy = new_enemy_record(unit, category)
		mod.store.enemies[unit] = enemy
	elseif category and enemy.category ~= category then
		enemy.category = category
	end

	return enemy
end

local function add_source_damage(enemy, source_kind, source_id, effective_damage)
	if effective_damage <= 0 then
		return
	end

	if source_kind == "player" and source_id then
		enemy.damage_by_player[source_id] = (enemy.damage_by_player[source_id] or 0) + effective_damage
		enemy.d_players = enemy.d_players + effective_damage
		enemy.team_touched = true
	elseif source_kind == "bot" then
		enemy.damage_bots = enemy.damage_bots + effective_damage
		enemy.team_touched = true
	elseif source_kind == "environment" then
		enemy.damage_environment = enemy.damage_environment + effective_damage
	else
		enemy.damage_other = enemy.damage_other + effective_damage
	end

	enemy.d_total = enemy.d_players + enemy.damage_bots + enemy.damage_environment + enemy.damage_other
end

mod.record_hud_damage = function(attacking_unit, damage, attacking_unit_id)
	damage = tonumber(damage) or 0
	if damage <= 0 then
		return
	end

	local source_kind, _, source_player = mod.resolve_damage_source(attacking_unit, attacking_unit_id)
	if source_kind ~= "player" or not source_player then
		return
	end

	local player_record = mod.ensure_player(source_player)
	if not player_record then
		return
	end

	player_record.hud_damage = (player_record.hud_damage or 0) + damage
	mark_collection_started()
end

mod.record_attack_result = function(attacked_unit, attacking_unit, damage, attack_result, attacked_unit_id, attacking_unit_id, attacked_unit_is_level_unit)
	if not attacked_unit and attacked_unit_id then
		attacked_unit = mod.unit_from_go_id(attacked_unit_id, attacked_unit_is_level_unit)
	end

	if not attacking_unit and attacking_unit_id then
		attacking_unit = mod.unit_from_go_id(attacking_unit_id)
	end

	mod.record_hud_damage(attacking_unit, damage, attacking_unit_id)

	if attack_result ~= "damaged" and attack_result ~= "died" then
		return
	end

	local breed = mod.breed_from_unit_or_go_id(attacked_unit, attacked_unit_id)
	if not mod.is_minion_breed(breed) then
		return
	end

	mark_collection_started()

	local category = mod.classify_breed(breed)
	local effective_damage = 0
	if attacked_unit then
		effective_damage = mod.effective_damage_for_hit(attacked_unit, damage, attack_result)
	else
		effective_damage = tonumber(damage) or 0
	end
	local source_kind, source_id, source_player = mod.resolve_damage_source(attacking_unit, attacking_unit_id)

	if source_kind == "player" and source_player then
		local player_record = mod.ensure_player(source_player)
		if player_record and effective_damage > 0 then
			player_record.total_damage = player_record.total_damage + effective_damage
			if category == "boss" then
				player_record.boss_damage = player_record.boss_damage + effective_damage
			end
		end
	end

	if attack_result == "died" then
		mod.record_total_kill(attacked_unit, source_kind, source_id, source_player, attacked_unit_id)
	end

	if attack_result == "died" and mod.is_horde_breed(breed) then
		mod.record_horde_kill(attacked_unit, source_kind, source_id, source_player, attacked_unit_id)
	end

	if category == "lesser" then
		return
	end

	if not attacked_unit then
		return
	end

	local enemy = ensure_enemy(attacked_unit, category)
	add_source_damage(enemy, source_kind, source_id, effective_damage)

	if attack_result ~= "died" or enemy.killed then
		return
	end

	enemy.killed = true

	if source_kind == "player" and source_id then
		enemy.killer_account_id = source_id
		enemy.killer_is_real_player = true
		enemy.team_touched = true
	elseif source_kind == "bot" then
		enemy.killer_is_bot = true
		enemy.team_touched = true
	end

	if not enemy.team_touched then
		return
	end

	if category == "disabler" or category == "special" or category == "elite" then
		mod.store.kill_counts[category] = (mod.store.kill_counts[category] or 0) + 1
	end

	if enemy.killer_is_real_player and enemy.killer_account_id then
		local killer_record = mod.ensure_player_by_id(enemy.killer_account_id)
		if category == "disabler" then
			killer_record.kills_disabler = killer_record.kills_disabler + 1
		elseif category == "special" then
			killer_record.kills_special = killer_record.kills_special + 1
		elseif category == "elite" then
			killer_record.kills_elite = killer_record.kills_elite + 1
		end
	end
end

mod.record_total_kill = function(attacked_unit, source_kind, source_id, source_player, attacked_unit_id)
	local kill_key = attacked_unit or attacked_unit_id
	if not kill_key then
		return
	end

	if not mod.store.killed_units then
		mod.store.killed_units = {}
	end

	if mod.store.killed_units[kill_key] then
		return
	end

	mod.store.killed_units[kill_key] = true
	if attacked_unit then
		mod.store.killed_units[attacked_unit] = true
	end
	if attacked_unit_id then
		mod.store.killed_units[attacked_unit_id] = true
	end

	if source_kind ~= "player" or not source_id then
		return
	end

	local killer_record = nil
	if source_player then
		killer_record = mod.ensure_player(source_player)
	else
		killer_record = mod.ensure_player_by_id(source_id)
	end

	if not killer_record then
		return
	end

	killer_record.total_kills = (killer_record.total_kills or 0) + 1
end

mod.record_horde_kill = function(attacked_unit, source_kind, source_id, source_player, attacked_unit_id)
	local kill_key = attacked_unit or attacked_unit_id
	if not kill_key then
		return
	end

	if not mod.store.killed_horde then
		mod.store.killed_horde = {}
	end

	if mod.store.killed_horde[kill_key] then
		return
	end

	mod.store.killed_horde[kill_key] = true
	if attacked_unit then
		mod.store.killed_horde[attacked_unit] = true
	end
	if attacked_unit_id then
		mod.store.killed_horde[attacked_unit_id] = true
	end

	if source_kind ~= "player" or not source_id then
		return
	end

	local killer_record = nil
	if source_player then
		killer_record = mod.ensure_player(source_player)
	else
		killer_record = mod.ensure_player_by_id(source_id)
	end

	if not killer_record then
		return
	end

	killer_record.kills_horde = (killer_record.kills_horde or 0) + 1
end

local function help_key(stat, helper_id, victim_key)
	return tostring(stat) .. ":" .. tostring(helper_id) .. ":" .. tostring(victim_key)
end

local function already_counted_help(stat, helper_id, victim_key)
	local key = help_key(stat, helper_id, victim_key)
	local now = 0
	if Managers.time and Managers.time.time then
		now = Managers.time:time("main") or 0
	end

	local last = mod.store.help_stamp[key]
	if last and (now - last) < 1 then
		return true
	end

	mod.store.help_stamp[key] = now
	return false
end

mod.record_help = function(helper_player, victim_key, help_type)
	if not mod.is_real_player(helper_player) then
		return
	end

	if help_type ~= "revive" and help_type ~= "rescue" then
		return
	end

	local helper_record = mod.ensure_player(helper_player)
	if not helper_record then
		return
	end

	if already_counted_help(help_type, helper_record.account_id, victim_key or helper_record.account_id) then
		return
	end

	mark_collection_started()

	if help_type == "revive" then
		helper_record.revives = helper_record.revives + 1
	else
		helper_record.rescues = helper_record.rescues + 1
	end
end

mod.cache_interaction_start = function(interactee_extension, interactor_unit)
	if not interactee_extension then
		return
	end

	local interaction_type = "none"
	if interactee_extension.interaction_type then
		interaction_type = interactee_extension:interaction_type() or "none"
	end

	mod.store.interaction_cache[interactee_extension] = {
		interaction_type = interaction_type,
		interactor_unit = interactor_unit or interactee_extension._interactor_unit,
		victim_unit = interactee_extension._unit,
	}
end

mod.record_interaction_stopped = function(interactee_extension, result, interactor_unit)
	if result ~= interaction_results.success then
		mod.store.interaction_cache[interactee_extension] = nil
		return
	end

	local cached = mod.store.interaction_cache[interactee_extension]
	mod.store.interaction_cache[interactee_extension] = nil

	local interaction_type = cached and cached.interaction_type or nil
	if (not interaction_type or interaction_type == "none") and interactee_extension.interaction_type then
		interaction_type = interactee_extension:interaction_type()
	end

	if interaction_type ~= "revive" and interaction_type ~= "rescue" then
		return
	end

	local helper_unit = interactor_unit or (cached and cached.interactor_unit) or interactee_extension._interactor_unit
	local helper_player = mod.player_from_unit(helper_unit)
	local victim_unit = (cached and cached.victim_unit) or interactee_extension._unit
	mod.record_help(helper_player, victim_unit, interaction_type)
end

mod.record_syringe_assist = function(assisting_peer_id, assisting_local_player_id, assisted_peer_id, assisted_local_player_id, assist_type)
	if assist_type ~= "syringe_dauntless" then
		return
	end

	if not Managers.player then
		return
	end

	local assisting = Managers.player:player(assisting_peer_id, assisting_local_player_id)
	local assisted = Managers.player:player(assisted_peer_id, assisted_local_player_id)
	if not mod.is_player_available(assisting) or not mod.is_player_available(assisted) then
		return
	end

	local character_state = mod.player_character_state(assisted)
	local help_type = nil
	if character_state and PlayerUnitStatus.is_knocked_down(character_state) then
		help_type = "revive"
	elseif character_state and PlayerUnitStatus.is_hogtied(character_state) then
		help_type = "rescue"
	end

	if help_type then
		mod.record_help(assisting, assisted.player_unit or assisted, help_type)
	end
end

mod.update_player_life_state = function(player)
	if not mod.is_real_player(player) then
		return
	end

	local record = mod.ensure_player(player)
	local character_state = mod.player_character_state(player)
	if not record or not character_state then
		return
	end

	local state_name = character_state.state_name
	if record.last_state_name == state_name then
		return
	end

	local previous_state = record.last_state_name
	record.last_state_name = state_name

	if state_name == "knocked_down" then
		record.pending_knock = true
		mark_collection_started()
		return
	end

	if previous_state == "knocked_down" and state_name ~= "dead" and state_name ~= "hogtied" then
		if record.pending_knock then
			record.downs_survived = record.downs_survived + 1
			record.pending_knock = false
		end
	end

	if (state_name == "dead" or state_name == "hogtied") and not record.death_counted then
		record.deaths = record.deaths + 1
		record.death_counted = true
		record.pending_knock = false
		mark_collection_started()
	end

	if state_name ~= "dead" and state_name ~= "hogtied" then
		record.death_counted = false
	end
end

mod.update_all_player_life_states = function()
	local players = mod.human_players()
	for i = 1, #players do
		mod.update_player_life_state(players[i])
	end
end

mod.reset_store()
