local Breed = require("scripts/utilities/breed")
local BreedActions = require("scripts/settings/breed/breed_actions")
local AttackSettings = require("scripts/settings/damage/attack_settings")
local InteractionSettings = require("scripts/settings/interaction/interaction_settings")

local attack_results = AttackSettings.attack_results
local interaction_results = InteractionSettings.results

local STAT_KEYS = {
	"session_kills",
	"session_damage_dealt",
	"session_boss_damage_dealt",
	"session_special_kills",
	"session_elite_kills",
	"session_enemies_staggered",
	"session_attacks_blocked",
	"session_attacks_dodged",
	"session_blitzes_used",
	"session_abilities_used",
	"session_weakspot_kills",
	"session_saves",
	"session_revives",
	"session_time_coherency",
}

local SAVE_INTERACTION_TYPES = {
	pull_up = true,
	remove_net = true,
	rescue = true,
}

local collector = {
	players = {},
	player_order = {},
	last_attacker_by_unit = {},
	interaction_type_by_unit = {},
	stagger_indices_by_breed = {},
	stagger_anim_names_by_breed = {},
	previous_state_by_key = {},
	previous_ability_by_key = {},
	collecting = false,
}

local function is_alive_unit(unit)
	return unit ~= nil and ALIVE[unit]
end

local function player_key(player)
	if not player then
		return nil
	end

	local account_id = player.account_id and player:account_id()

	if account_id and account_id ~= "" and account_id ~= Managers.player.NO_ACCOUNT_ID then
		return account_id
	end

	if player.unique_id then
		return player:unique_id()
	end

	return player.name and player:name() or nil
end

local function empty_stats()
	local stats = {}

	for i = 1, #STAT_KEYS do
		stats[STAT_KEYS[i]] = 0
	end

	return stats
end

local function ensure_player_entry(player)
	local key = player_key(player)

	if not key then
		return nil
	end

	local entry = collector.players[key]

	if not entry then
		entry = {
			key = key,
			name = player.name and player:name() or "",
			account_id = player.account_id and player:account_id() or nil,
			unique_id = player.unique_id and player:unique_id() or nil,
			is_local = false,
			stats = empty_stats(),
		}
		collector.players[key] = entry
		collector.player_order[#collector.player_order + 1] = key
	else
		if player.name then
			entry.name = player:name() or entry.name
		end
	end

	local local_player = Managers.player and Managers.player:local_player(1)

	entry.is_local = local_player ~= nil and player_key(local_player) == key

	return entry
end

local function add_stat(player, stat_name, amount)
	if not collector.collecting or not player or not stat_name then
		return
	end

	local entry = ensure_player_entry(player)

	if not entry then
		return
	end

	entry.stats[stat_name] = (entry.stats[stat_name] or 0) + (amount or 1)
end

local function player_from_unit(unit)
	if not is_alive_unit(unit) then
		return nil
	end

	local player_unit_spawn = Managers.state and Managers.state.player_unit_spawn

	if player_unit_spawn then
		local owner = player_unit_spawn:owner(unit)

		if owner then
			return owner
		end
	end

	if Managers.player then
		return Managers.player:player_by_unit(unit)
	end

	return nil
end

local function unit_breed(unit)
	if not is_alive_unit(unit) then
		return nil
	end

	local unit_data_extension = ScriptUnit.has_extension(unit, "unit_data_system")

	return unit_data_extension and unit_data_extension:breed() or nil
end

local function collect_stagger_anim_names(breed_name)
	local cached = collector.stagger_anim_names_by_breed[breed_name]

	if cached then
		return cached
	end

	local names = {}
	local actions_data = BreedActions[breed_name]
	local stagger_action = actions_data and actions_data.stagger
	local stagger_anims = stagger_action and stagger_action.stagger_anims

	local function walk(node)
		if type(node) == "string" then
			names[node] = true
		elseif type(node) == "table" then
			for _, child in pairs(node) do
				walk(child)
			end
		end
	end

	walk(stagger_anims)
	collector.stagger_anim_names_by_breed[breed_name] = names

	return names
end

local function stagger_indices_for_unit(unit, breed_name)
	local cached = collector.stagger_indices_by_breed[breed_name]

	if cached then
		return cached
	end

	local indices = {}
	local names = collect_stagger_anim_names(breed_name)

	for anim_name, _ in pairs(names) do
		if Unit.has_animation_event(unit, anim_name) then
			local event_index = Unit.animation_event(unit, anim_name)

			if event_index then
				indices[event_index] = true
			end
		end
	end

	collector.stagger_indices_by_breed[breed_name] = indices

	return indices
end

local function handle_stagger_anim(unit, event_index)
	if not collector.collecting or not is_alive_unit(unit) or event_index == nil then
		return
	end

	local breed = unit_breed(unit)

	if not breed or not Breed.is_minion(breed) then
		return
	end

	local indices = stagger_indices_for_unit(unit, breed.name)

	if not indices[event_index] then
		return
	end

	local attacker_key = collector.last_attacker_by_unit[unit]
	local attacker_entry = attacker_key and collector.players[attacker_key]

	if attacker_entry then
		attacker_entry.stats.session_enemies_staggered = (attacker_entry.stats.session_enemies_staggered or 0) + 1
	end
end

function collector.reset()
	table.clear(collector.players)
	table.clear(collector.player_order)
	table.clear(collector.last_attacker_by_unit)
	table.clear(collector.interaction_type_by_unit)
	table.clear(collector.stagger_indices_by_breed)
	table.clear(collector.previous_state_by_key)
	table.clear(collector.previous_ability_by_key)
	collector.collecting = true
	collector.refresh_roster()
end

function collector.stop_collecting()
	collector.collecting = false
end

function collector.refresh_roster()
	if not Managers.player then
		return
	end

	local players = Managers.player:players()

	if not players then
		return
	end

	for _, player in pairs(players) do
		ensure_player_entry(player)
	end
end

function collector.on_attack_result(attacked_unit, attacking_unit, hit_weakspot, damage, attack_result)
	if not collector.collecting then
		return
	end

	local attacking_player = player_from_unit(attacking_unit)

	if not attacking_player then
		return
	end

	ensure_player_entry(attacking_player)

	local breed = unit_breed(attacked_unit)
	local damage_amount = damage or 0

	if damage_amount > 0 then
		add_stat(attacking_player, "session_damage_dealt", damage_amount)

		if breed and breed.is_boss then
			add_stat(attacking_player, "session_boss_damage_dealt", damage_amount)
		end
	end

	if breed and Breed.is_minion(breed) then
		collector.last_attacker_by_unit[attacked_unit] = player_key(attacking_player)
	end

	if attack_result == attack_results.died and breed and Breed.is_minion(breed) then
		add_stat(attacking_player, "session_kills", 1)

		if breed.tags and breed.tags.special then
			add_stat(attacking_player, "session_special_kills", 1)
		end

		if breed.tags and breed.tags.elite then
			add_stat(attacking_player, "session_elite_kills", 1)
		end

		if hit_weakspot then
			add_stat(attacking_player, "session_weakspot_kills", 1)
		end
	end
end

function collector.on_player_blocked(player_unit)
	if not collector.collecting then
		return
	end

	local player = player_from_unit(player_unit)

	if player then
		add_stat(player, "session_attacks_blocked", 1)
	end
end

function collector.on_interaction_started(interactee_unit, interactor_unit)
	if not collector.collecting or not interactee_unit then
		return
	end

	local interactee_extension = ScriptUnit.has_extension(interactee_unit, "interactee_system")
	local interaction_type = interactee_extension and interactee_extension.interaction_type and interactee_extension:interaction_type() or nil

	collector.interaction_type_by_unit[interactee_unit] = interaction_type
end

function collector.on_interaction_stopped(interactee_unit, interactor_unit, result)
	if not collector.collecting then
		return
	end

	local interaction_type = collector.interaction_type_by_unit[interactee_unit]

	collector.interaction_type_by_unit[interactee_unit] = nil

	if result ~= interaction_results.success then
		return
	end

	local interactor_player = player_from_unit(interactor_unit)

	if not interactor_player then
		return
	end

	if interaction_type == "revive" then
		add_stat(interactor_player, "session_revives", 1)
	elseif SAVE_INTERACTION_TYPES[interaction_type] then
		add_stat(interactor_player, "session_saves", 1)
	end
end

function collector.on_minion_anim_event(unit, event_index)
	handle_stagger_anim(unit, event_index)
end

local function read_unit_component(unit, component_name)
	local unit_data_extension = ScriptUnit.has_extension(unit, "unit_data_system")

	if not unit_data_extension or not unit_data_extension.has_component or not unit_data_extension:has_component(component_name) then
		return nil
	end

	return unit_data_extension:read_component(component_name)
end

local function update_player_runtime_stats(player, dt)
	local unit = player.player_unit

	if not is_alive_unit(unit) then
		return
	end

	local entry = ensure_player_entry(player)

	if not entry then
		return
	end

	local key = entry.key
	local character_state = read_unit_component(unit, "character_state")
	local state_name = character_state and character_state.state_name
	local previous_state = collector.previous_state_by_key[key]

	if state_name == "dodging" and previous_state ~= "dodging" then
		add_stat(player, "session_attacks_dodged", 1)
	end

	collector.previous_state_by_key[key] = state_name

	local grenade_ability = read_unit_component(unit, "grenade_ability")
	local combat_ability = read_unit_component(unit, "combat_ability")
	local combat_ability_action = read_unit_component(unit, "combat_ability_action")
	local previous_ability = collector.previous_ability_by_key[key]

	if not previous_ability then
		previous_ability = {}
		collector.previous_ability_by_key[key] = previous_ability
	end

	if grenade_ability then
		local charges = grenade_ability.num_charges
		local resource = grenade_ability.resource
		local used_by_charge = previous_ability.grenade_charges ~= nil and charges ~= nil and charges < previous_ability.grenade_charges
		local used_by_resource = previous_ability.grenade_resource ~= nil and resource ~= nil and resource < previous_ability.grenade_resource

		if used_by_charge then
			add_stat(player, "session_blitzes_used", previous_ability.grenade_charges - charges)
		elseif used_by_resource then
			add_stat(player, "session_blitzes_used", 1)
		end

		previous_ability.grenade_charges = charges
		previous_ability.grenade_resource = resource
	end

	if combat_ability then
		local charges = combat_ability.num_charges
		local resource = combat_ability.resource
		local action_name = combat_ability_action and combat_ability_action.current_action_name
		local used_by_charge = previous_ability.combat_charges ~= nil and charges ~= nil and charges < previous_ability.combat_charges
		local used_by_resource = previous_ability.combat_resource ~= nil and resource ~= nil and resource < previous_ability.combat_resource
		local used_by_action = action_name ~= nil and action_name ~= "none" and previous_ability.combat_action ~= action_name

		if used_by_charge then
			add_stat(player, "session_abilities_used", previous_ability.combat_charges - charges)
		elseif used_by_resource then
			add_stat(player, "session_abilities_used", 1)
		elseif used_by_action then
			add_stat(player, "session_abilities_used", 1)
		end

		previous_ability.combat_charges = charges
		previous_ability.combat_resource = resource
		previous_ability.combat_action = action_name
	end

	local coherency_extension = ScriptUnit.has_extension(unit, "coherency_system")

	if coherency_extension and coherency_extension.num_units_in_coherency and coherency_extension:num_units_in_coherency() > 1 then
		add_stat(player, "session_time_coherency", dt)
	end
end

function collector.update(dt)
	if not collector.collecting or not Managers.state or not Managers.player then
		return
	end

	collector.refresh_roster()

	local players = Managers.player:players()

	if not players then
		return
	end

	for _, player in pairs(players) do
		update_player_runtime_stats(player, dt)
	end
end

function collector.teammate_entries()
	local teammates = {}
	local local_player = Managers.player and Managers.player:local_player(1)
	local local_key = local_player and player_key(local_player)

	for i = 1, #collector.player_order do
		local key = collector.player_order[i]
		local entry = collector.players[key]

		if entry and key ~= local_key then
			teammates[#teammates + 1] = entry
		end
	end

	return teammates
end

function collector.stat_keys()
	return STAT_KEYS
end

return collector
