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

local DODGE_SUCCESS_SOUND_EVENTS = {
	["wwise/events/player/play_player_dodge_melee_success"] = true,
	["wwise/events/player/play_player_dodge_melee_success_specials"] = true,
	["wwise/events/player/play_player_dodge_ranged_success"] = true,
}

local collector = {
	players = {},
	player_order = {},
	local_player_key = nil,
	last_attacker_by_unit = {},
	last_attacker_by_go_id = {},
	last_hit_time_by_go_id = {},
	last_weakspot_by_unit = {},
	last_weakspot_by_go_id = {},
	counted_kill_units = {},
	counted_kill_go_ids = {},
	pending_kills = {},
	uncounted_deaths = {},
	deaths_by_go_id = {},
	breed_by_go_id = {},
	pending_stagger_by_go_id = {},
	staggered_until_by_go_id = {},
	last_stagger_credit_hit_time_by_go_id = {},
	last_dodge_time_by_key = {},
	interaction_type_by_unit = {},
	stagger_anim_names_by_breed = {},
	stagger_indices_by_breed = {},
	learned_anim_index_by_breed = {},
	learned_stagger_indices_ready = {},
	previous_ability_by_key = {},
	finishing_humans = {},
	finishing_human_set = {},
	collecting = false,
}

local original_animation_event = Unit.animation_event

local function unit_exists(unit)
	return unit ~= nil and ScriptUnit.has_extension(unit, "unit_data_system") ~= nil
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

local function remember_local_player_key()
	local local_player = Managers.player and Managers.player:local_player(1)

	if local_player then
		collector.local_player_key = player_key(local_player)
	end
end

local function is_human_player(player)
	return player ~= nil and player.is_human_controlled and player:is_human_controlled()
end

local function replace_key_in_list(list, old_key, new_key)
	local seen = {}
	local write_index = 1

	for i = 1, #list do
		local key = list[i] == old_key and new_key or list[i]

		if key and not seen[key] then
			list[write_index] = key
			seen[key] = true
			write_index = write_index + 1
		end
	end

	for i = write_index, #list do
		list[i] = nil
	end
end

local function migrate_player_key(old_key, new_key)
	if not old_key or not new_key or old_key == new_key then
		return
	end

	local old_entry = collector.players[old_key]

	if not old_entry then
		return
	end

	local new_entry = collector.players[new_key]

	if new_entry then
		for i = 1, #STAT_KEYS do
			local stat_name = STAT_KEYS[i]

			new_entry.stats[stat_name] = (new_entry.stats[stat_name] or 0) + (old_entry.stats[stat_name] or 0)
		end
	else
		old_entry.key = new_key
		collector.players[new_key] = old_entry
	end

	collector.players[old_key] = nil
	replace_key_in_list(collector.player_order, old_key, new_key)
	replace_key_in_list(collector.finishing_humans, old_key, new_key)

	if collector.finishing_human_set[old_key] then
		collector.finishing_human_set[old_key] = nil
		collector.finishing_human_set[new_key] = true
	end

	if collector.local_player_key == old_key then
		collector.local_player_key = new_key
	end

	if collector.previous_ability_by_key[old_key] then
		collector.previous_ability_by_key[new_key] = collector.previous_ability_by_key[old_key]
		collector.previous_ability_by_key[old_key] = nil
	end

	for unit, attacker_key in pairs(collector.last_attacker_by_unit) do
		if attacker_key == old_key then
			collector.last_attacker_by_unit[unit] = new_key
		end
	end

	for go_id, attacker_key in pairs(collector.last_attacker_by_go_id) do
		if attacker_key == old_key then
			collector.last_attacker_by_go_id[go_id] = new_key
		end
	end

	for i = 1, #collector.pending_kills do
		local pending = collector.pending_kills[i]

		if pending.player_key == old_key then
			pending.player_key = new_key
		end
	end
end

local function ensure_player_entry(player)
	if not is_human_player(player) then
		return nil
	end

	local unique_id = player.unique_id and player:unique_id() or nil
	local key = player_key(player)

	if not key then
		return nil
	end

	if unique_id and unique_id ~= key then
		migrate_player_key(unique_id, key)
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
	elseif player.name then
		entry.name = player:name() or entry.name
	end

	remember_local_player_key()

	entry.is_local = collector.local_player_key ~= nil and collector.local_player_key == key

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

local function add_stat_by_key(player_key_value, stat_name, amount)
	if not collector.collecting or not player_key_value or not stat_name then
		return
	end

	local entry = collector.players[player_key_value]

	if not entry then
		return
	end

	entry.stats[stat_name] = (entry.stats[stat_name] or 0) + (amount or 1)
end

local function player_from_unit(unit)
	if unit == nil then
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
	if unit == nil then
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

	local function walk(node)
		if type(node) == "string" then
			names[node] = true
		elseif type(node) == "table" then
			for _, child in pairs(node) do
				walk(child)
			end
		end
	end

	if actions_data then
		for _, action_data in pairs(actions_data) do
			if type(action_data) == "table" then
				walk(action_data.stagger_anims)
				walk(action_data.running_stagger_anim_left)
				walk(action_data.running_stagger_anim_right)
			end
		end
	end

	collector.stagger_anim_names_by_breed[breed_name] = names

	return names
end

local function learned_indices_for_breed(breed_name)
	local learned = collector.learned_anim_index_by_breed[breed_name]

	if not learned then
		learned = {}
		collector.learned_anim_index_by_breed[breed_name] = learned
	end

	return learned
end

local function remember_anim_index(unit, event_name, event_index)
	if not unit_exists(unit) or not event_name or type(event_index) ~= "number" then
		return
	end

	local breed = unit_breed(unit)

	if not breed or not Breed.is_minion(breed) then
		return
	end

	learned_indices_for_breed(breed.name)[event_name] = event_index
	collector.stagger_indices_by_breed[breed.name] = nil
end

local function stagger_indices_for_breed(breed_name)
	local cached = collector.stagger_indices_by_breed[breed_name]

	if cached then
		return cached
	end

	local indices = {}
	local names = collect_stagger_anim_names(breed_name)
	local learned = collector.learned_anim_index_by_breed[breed_name]

	if learned then
		for anim_name, _ in pairs(names) do
			local event_index = learned[anim_name]

			if type(event_index) == "number" then
				indices[event_index] = true
			end
		end
	end

	collector.stagger_indices_by_breed[breed_name] = indices

	return indices
end

local function restore_animation_state(unit, ...)
	local value_count = select("#", ...)

	if value_count == 0 then
		return
	end

	local first_value = ...

	if type(first_value) == "table" then
		Unit.animation_set_state(unit, unpack(first_value))
	else
		Unit.animation_set_state(unit, ...)
	end
end

local function learn_stagger_indices_for_unit(unit, breed)
	if not unit or not breed or collector.learned_stagger_indices_ready[breed.name] then
		return
	end

	if not Unit.has_animation_state_machine or not Unit.has_animation_state_machine(unit) then
		return
	end

	local names = collect_stagger_anim_names(breed.name)
	local learned = learned_indices_for_breed(breed.name)

	for anim_name, _ in pairs(names) do
		if Unit.has_animation_event(unit, anim_name) then
			local state_first, state_second = Unit.animation_get_state(unit)
			local event_index = original_animation_event(unit, anim_name)

			restore_animation_state(unit, state_first, state_second)

			if type(event_index) == "number" then
				learned[anim_name] = event_index
			end
		end
	end

	collector.stagger_indices_by_breed[breed.name] = nil
	collector.learned_stagger_indices_ready[breed.name] = true
end

local function unit_go_id(unit)
	local unit_spawner = Managers.state and Managers.state.unit_spawner

	if not unit or not unit_spawner then
		return nil
	end

	return unit_spawner:game_object_id(unit)
end

local function unit_from_go_id(go_id, is_level_unit)
	local unit_spawner = Managers.state and Managers.state.unit_spawner

	if not go_id or not unit_spawner then
		return nil
	end

	return unit_spawner:unit(go_id, is_level_unit)
end

local function remember_breed(unit, go_id, breed)
	breed = breed or unit_breed(unit)
	go_id = go_id or unit_go_id(unit)

	if go_id and breed then
		collector.breed_by_go_id[go_id] = breed
	end

	return breed, go_id
end

local function breed_from_unit_or_go_id(unit, go_id)
	local breed = unit_breed(unit)

	if breed then
		remember_breed(unit, go_id, breed)

		return breed
	end

	if go_id then
		local death = collector.deaths_by_go_id[go_id]

		if death and death.breed then
			return death.breed
		end

		return collector.breed_by_go_id[go_id]
	end

	return nil
end

local function max_stagger_duration(breed)
	local durations = breed and breed.stagger_durations
	local max_duration = 0

	if type(durations) == "table" then
		for _, duration in pairs(durations) do
			if type(duration) == "number" and duration > max_duration then
				max_duration = duration
			end
		end
	end

	if max_duration <= 0 then
		return 2
	end

	return max_duration
end

local function kill_already_counted(attacked_unit, go_id)
	if attacked_unit and collector.counted_kill_units[attacked_unit] then
		return true
	end

	go_id = go_id or unit_go_id(attacked_unit)

	return go_id ~= nil and collector.counted_kill_go_ids[go_id] == true
end

local function mark_kill_counted(attacked_unit, go_id)
	if attacked_unit then
		collector.counted_kill_units[attacked_unit] = true
	end

	go_id = go_id or unit_go_id(attacked_unit)

	if go_id then
		collector.counted_kill_go_ids[go_id] = true
	end
end

local function apply_kill_stats_by_key(attacker_key, breed, hit_weakspot)
	if not attacker_key or not breed then
		return
	end

	add_stat_by_key(attacker_key, "session_kills", 1)

	if breed.tags and breed.tags.special then
		add_stat_by_key(attacker_key, "session_special_kills", 1)
	end

	if breed.tags and breed.tags.elite then
		add_stat_by_key(attacker_key, "session_elite_kills", 1)
	end

	if hit_weakspot then
		add_stat_by_key(attacker_key, "session_weakspot_kills", 1)
	end
end

local function is_boss_breed(breed)
	return breed ~= nil and breed.is_boss == true
end

local function record_kill(attacking_player, attacked_unit, breed, hit_weakspot, go_id)
	if not attacking_player or not breed then
		return false
	end

	if kill_already_counted(attacked_unit, go_id) then
		return false
	end

	mark_kill_counted(attacked_unit, go_id)
	apply_kill_stats_by_key(player_key(attacking_player), breed, hit_weakspot)

	return true
end

local function record_kill_by_key(attacker_key, attacked_unit, breed, hit_weakspot, go_id)
	if not attacker_key or not breed then
		return false
	end

	if kill_already_counted(attacked_unit, go_id) then
		return false
	end

	mark_kill_counted(attacked_unit, go_id)
	apply_kill_stats_by_key(attacker_key, breed, hit_weakspot)

	return true
end

local function take_pending_kill(preferred_player_key)
	if preferred_player_key then
		for i = 1, #collector.pending_kills do
			local pending = collector.pending_kills[i]

			if pending and pending.player_key == preferred_player_key then
				table.remove(collector.pending_kills, i)

				return pending
			end
		end
	end

	if #collector.pending_kills > 0 then
		return table.remove(collector.pending_kills, 1)
	end

	return nil
end

local function take_uncounted_death()
	while #collector.uncounted_deaths > 0 do
		local death = table.remove(collector.uncounted_deaths, 1)

		if death and death.breed and not kill_already_counted(death.unit, death.go_id) then
			return death
		end
	end

	return nil
end

local function remember_hit(attacked_unit, attacking_player, hit_weakspot)
	local attacker_key = player_key(attacking_player)
	local go_id = unit_go_id(attacked_unit)
	local t = Managers.time and Managers.time:time("main") or 0

	if attacked_unit then
		collector.last_attacker_by_unit[attacked_unit] = attacker_key
		collector.last_weakspot_by_unit[attacked_unit] = hit_weakspot and true or false
	end

	if go_id then
		collector.last_attacker_by_go_id[go_id] = attacker_key
		collector.last_weakspot_by_go_id[go_id] = hit_weakspot and true or false
		collector.last_hit_time_by_go_id[go_id] = t

		if collector.pending_stagger_by_go_id[go_id] then
			collector.pending_stagger_by_go_id[go_id] = nil
			collector.last_stagger_credit_hit_time_by_go_id[go_id] = t
			add_stat(attacking_player, "session_enemies_staggered", 1)
		end
	end

	return attacker_key, go_id
end

local function credit_stagger_for_current_hit(attacking_player, go_id)
	if not attacking_player or not go_id then
		return
	end

	local t = Managers.time and Managers.time:time("main") or 0
	local last_hit_time = collector.last_hit_time_by_go_id[go_id]
	local last_credit_time = collector.last_stagger_credit_hit_time_by_go_id[go_id]

	if last_hit_time and last_credit_time == last_hit_time then
		return
	end

	collector.last_stagger_credit_hit_time_by_go_id[go_id] = last_hit_time or t
	add_stat(attacking_player, "session_enemies_staggered", 1)
end

local function mark_unit_staggered(unit, breed, go_id)
	go_id = go_id or unit_go_id(unit)

	if not go_id then
		return
	end

	local t = Managers.time and Managers.time:time("main") or 0

	collector.staggered_until_by_go_id[go_id] = t + max_stagger_duration(breed)
end

local function unit_is_in_stagger_window(go_id)
	if not go_id then
		return false
	end

	local staggered_until = collector.staggered_until_by_go_id[go_id]
	local t = Managers.time and Managers.time:time("main") or 0

	return staggered_until ~= nil and t <= staggered_until
end

local function credit_stagger(unit)
	local breed = unit_breed(unit)

	if not breed or not Breed.is_minion(breed) then
		return
	end

	local go_id = unit_go_id(unit)
	local attacker_key = collector.last_attacker_by_unit[unit] or (go_id and collector.last_attacker_by_go_id[go_id])
	local last_hit_time = go_id and collector.last_hit_time_by_go_id[go_id]
	local t = Managers.time and Managers.time:time("main") or 0
	local recent_hit = last_hit_time ~= nil and (t - last_hit_time) <= 0.5

	mark_unit_staggered(unit, breed, go_id)

	if attacker_key and recent_hit then
		local last_credit_time = go_id and collector.last_stagger_credit_hit_time_by_go_id[go_id]

		if last_credit_time ~= last_hit_time then
			if go_id then
				collector.last_stagger_credit_hit_time_by_go_id[go_id] = last_hit_time
			end

			add_stat_by_key(attacker_key, "session_enemies_staggered", 1)
		end
	elseif go_id then
		collector.pending_stagger_by_go_id[go_id] = true
	end
end

local function handle_stagger_anim_name(unit, event_name)
	if not collector.collecting or not unit_exists(unit) or not event_name then
		return
	end

	local breed = unit_breed(unit)

	if not breed or not Breed.is_minion(breed) then
		return
	end

	local names = collect_stagger_anim_names(breed.name)

	if not names[event_name] then
		return
	end

	credit_stagger(unit)
end

local function handle_stagger_anim_index(unit, event_index)
	if not collector.collecting or not unit_exists(unit) or type(event_index) ~= "number" then
		return
	end

	local breed = unit_breed(unit)

	if not breed or not Breed.is_minion(breed) then
		return
	end

	learn_stagger_indices_for_unit(unit, breed)

	local indices = stagger_indices_for_breed(breed.name)

	if not indices[event_index] then
		return
	end

	credit_stagger(unit)
end

function collector.install_animation_event_tracker()
	if collector._animation_event_tracker_installed then
		return
	end

	collector._animation_event_tracker_installed = true

	Unit.animation_event = function (unit, event_name, ...)
		local event_index = original_animation_event(unit, event_name, ...)

		remember_anim_index(unit, event_name, event_index)

		return event_index
	end
end

function collector.reset()
	table.clear(collector.players)
	table.clear(collector.player_order)
	table.clear(collector.last_attacker_by_unit)
	table.clear(collector.last_attacker_by_go_id)
	table.clear(collector.last_hit_time_by_go_id)
	table.clear(collector.last_weakspot_by_unit)
	table.clear(collector.last_weakspot_by_go_id)
	table.clear(collector.counted_kill_units)
	table.clear(collector.counted_kill_go_ids)
	table.clear(collector.pending_kills)
	table.clear(collector.uncounted_deaths)
	table.clear(collector.deaths_by_go_id)
	table.clear(collector.breed_by_go_id)
	table.clear(collector.pending_stagger_by_go_id)
	table.clear(collector.staggered_until_by_go_id)
	table.clear(collector.last_stagger_credit_hit_time_by_go_id)
	table.clear(collector.last_dodge_time_by_key)
	table.clear(collector.interaction_type_by_unit)
	table.clear(collector.stagger_indices_by_breed)
	table.clear(collector.learned_anim_index_by_breed)
	table.clear(collector.learned_stagger_indices_ready)
	table.clear(collector.previous_ability_by_key)
	table.clear(collector.finishing_humans)
	table.clear(collector.finishing_human_set)
	collector.local_player_key = nil
	collector.collecting = true
	collector.install_animation_event_tracker()
	collector.refresh_roster()
end

function collector.stop_collecting()
	collector.snapshot_finishing_humans()
	collector.collecting = false
end

function collector.refresh_roster()
	if not Managers.player then
		return
	end

	remember_local_player_key()

	local human_players = Managers.player:human_players()

	if not human_players then
		return
	end

	for _, player in pairs(human_players) do
		ensure_player_entry(player)
	end

	if collector.collecting then
		collector.snapshot_finishing_humans()
	end
end

function collector.snapshot_finishing_humans()
	if not Managers.player then
		return
	end

	local human_players = Managers.player:human_players()

	if not human_players or table.is_empty(human_players) then
		return
	end

	remember_local_player_key()

	local present = {}

	for _, player in pairs(human_players) do
		local entry = ensure_player_entry(player)

		if entry then
			present[entry.key] = true
		end
	end

	if table.is_empty(present) then
		return
	end

	table.clear(collector.finishing_humans)
	table.clear(collector.finishing_human_set)

	for i = 1, #collector.player_order do
		local key = collector.player_order[i]

		if present[key] then
			collector.finishing_humans[#collector.finishing_humans + 1] = key
			collector.finishing_human_set[key] = true
		end
	end
end

function collector.on_attack_result(attacked_unit, attacking_unit, hit_weakspot, damage, attack_result, attacked_unit_id, attacking_unit_id, attacked_unit_is_level_unit)
	if not collector.collecting then
		return
	end

	if not attacking_unit and attacking_unit_id then
		attacking_unit = unit_from_go_id(attacking_unit_id)
	end

	if not attacked_unit and attacked_unit_id then
		attacked_unit = unit_from_go_id(attacked_unit_id, attacked_unit_is_level_unit)
	end

	if attack_result == attack_results.blocked then
		local attacked_player = player_from_unit(attacked_unit)

		if not attacked_player and attacked_unit_id then
			attacked_player = player_from_unit(unit_from_go_id(attacked_unit_id, attacked_unit_is_level_unit))
		end

		if attacked_player then
			add_stat(attacked_player, "session_attacks_blocked", 1)
		end
	end

	local attacking_player = player_from_unit(attacking_unit)

	if not attacking_player then
		return
	end

	ensure_player_entry(attacking_player)

	local go_id = attacked_unit_id or unit_go_id(attacked_unit)
	local breed = breed_from_unit_or_go_id(attacked_unit, go_id)

	if attacked_unit and breed and Breed.is_minion(breed) and go_id and collector.counted_kill_go_ids[go_id] and not collector.counted_kill_units[attacked_unit] then
		local unit_data_extension = ScriptUnit.has_extension(attacked_unit, "unit_data_system")
		local owned_by_death_manager = unit_data_extension and unit_data_extension.is_owned_by_death_manager and unit_data_extension:is_owned_by_death_manager()

		if not owned_by_death_manager then
			collector.counted_kill_go_ids[go_id] = nil
		end
	end
	local damage_amount = damage or 0

	if damage_amount > 0 then
		add_stat(attacking_player, "session_damage_dealt", damage_amount)

		if is_boss_breed(breed) then
			add_stat(attacking_player, "session_boss_damage_dealt", damage_amount)
		end
	end

	if breed and Breed.is_minion(breed) then
		if attacked_unit then
			remember_hit(attacked_unit, attacking_player, hit_weakspot)
		elseif go_id then
			local attacker_key = player_key(attacking_player)
			local t = Managers.time and Managers.time:time("main") or 0

			collector.last_attacker_by_go_id[go_id] = attacker_key
			collector.last_weakspot_by_go_id[go_id] = hit_weakspot and true or false
			collector.last_hit_time_by_go_id[go_id] = t

			if collector.pending_stagger_by_go_id[go_id] then
				collector.pending_stagger_by_go_id[go_id] = nil
				add_stat(attacking_player, "session_enemies_staggered", 1)
			end
		end

		if go_id and unit_is_in_stagger_window(go_id) then
			credit_stagger_for_current_hit(attacking_player, go_id)
		end
	end

	if attack_result == attack_results.died then
		if breed then
			record_kill(attacking_player, attacked_unit, breed, hit_weakspot, go_id)
		else
			local pending_key = player_key(attacking_player)
			local death = (go_id and collector.deaths_by_go_id[go_id]) or take_uncounted_death()

			if death then
				record_kill_by_key(pending_key, death.unit, death.breed, hit_weakspot, death.go_id)

				if is_boss_breed(death.breed) and damage_amount > 0 then
					add_stat_by_key(pending_key, "session_boss_damage_dealt", damage_amount)
				end
			else
				collector.pending_kills[#collector.pending_kills + 1] = {
					player_key = pending_key,
					hit_weakspot = hit_weakspot and true or false,
					damage = damage_amount,
					go_id = go_id,
				}
			end
		end
	end
end

function collector.on_minion_dead(unit)
	if not collector.collecting or not unit then
		return
	end

	local breed = unit_breed(unit)

	if not breed or not Breed.is_minion(breed) then
		return
	end

	local go_id = unit_go_id(unit)

	remember_breed(unit, go_id, breed)

	if go_id then
		collector.deaths_by_go_id[go_id] = {
			unit = unit,
			go_id = go_id,
			breed = breed,
			damage = 0,
		}
	end

	if kill_already_counted(unit, go_id) then
		collector.last_attacker_by_unit[unit] = nil
		collector.last_weakspot_by_unit[unit] = nil

		if go_id then
			collector.last_attacker_by_go_id[go_id] = nil
			collector.last_weakspot_by_go_id[go_id] = nil
			collector.last_hit_time_by_go_id[go_id] = nil
			collector.pending_stagger_by_go_id[go_id] = nil
			collector.staggered_until_by_go_id[go_id] = nil
		end

		return
	end

	local preferred_key = collector.last_attacker_by_unit[unit] or (go_id and collector.last_attacker_by_go_id[go_id])
	local pending = nil

	if go_id then
		for i = 1, #collector.pending_kills do
			local candidate = collector.pending_kills[i]

			if candidate and candidate.go_id == go_id then
				pending = table.remove(collector.pending_kills, i)
				break
			end
		end
	end

	if not pending then
		pending = take_pending_kill(preferred_key)
	end

	if pending then
		record_kill_by_key(pending.player_key, unit, breed, pending.hit_weakspot, go_id)

		if is_boss_breed(breed) and (pending.damage or 0) > 0 then
			add_stat_by_key(pending.player_key, "session_boss_damage_dealt", pending.damage)
		end
	else
		collector.uncounted_deaths[#collector.uncounted_deaths + 1] = {
			unit = unit,
			go_id = go_id,
			breed = breed,
			damage = 0,
		}
	end

	collector.last_attacker_by_unit[unit] = nil
	collector.last_weakspot_by_unit[unit] = nil

	if go_id then
		collector.last_attacker_by_go_id[go_id] = nil
		collector.last_weakspot_by_go_id[go_id] = nil
		collector.last_hit_time_by_go_id[go_id] = nil
		collector.pending_stagger_by_go_id[go_id] = nil
	end
end

function collector.on_unit_destroyed(unit, go_id)
	if unit then
		collector.counted_kill_units[unit] = nil
		collector.last_attacker_by_unit[unit] = nil
		collector.last_weakspot_by_unit[unit] = nil
	end

	if go_id then
		collector.last_attacker_by_go_id[go_id] = nil
		collector.last_weakspot_by_go_id[go_id] = nil
		collector.last_hit_time_by_go_id[go_id] = nil
		collector.pending_stagger_by_go_id[go_id] = nil
		collector.staggered_until_by_go_id[go_id] = nil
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

function collector.on_successful_dodge_sound(player_unit, event_name)
	if not collector.collecting or not event_name or not DODGE_SUCCESS_SOUND_EVENTS[event_name] then
		return
	end

	local player = player_from_unit(player_unit)

	if not player then
		return
	end

	local key = player_key(player)
	local t = Managers.time and Managers.time:time("main") or 0
	local last_dodge_time = key and collector.last_dodge_time_by_key[key]

	if last_dodge_time and (t - last_dodge_time) < 0.15 then
		return
	end

	if key then
		collector.last_dodge_time_by_key[key] = t
	end

	add_stat(player, "session_attacks_dodged", 1)
end

function collector.on_successful_dodge(dodging_unit, attack_type)
	if not collector.collecting or not attack_type then
		return
	end

	collector.on_successful_dodge_sound(dodging_unit, "wwise/events/player/play_player_dodge_melee_success")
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

function collector.on_minion_anim_event_name(unit, event_name)
	handle_stagger_anim_name(unit, event_name)
end

function collector.on_minion_anim_event_index(unit, event_index)
	handle_stagger_anim_index(unit, event_index)
end

local function read_unit_component(unit, component_name)
	local unit_data_extension = ScriptUnit.has_extension(unit, "unit_data_system")

	if not unit_data_extension then
		return nil
	end

	if unit_data_extension.has_component and not unit_data_extension:has_component(component_name) then
		return nil
	end

	if not unit_data_extension.read_component then
		return nil
	end

	return unit_data_extension:read_component(component_name)
end

local function ability_was_used(previous_ability, prefix, component)
	if not component then
		return false, 0
	end

	local charges = component.num_charges
	local active = component.active
	local previous_charges = previous_ability[prefix .. "_charges"]
	local previous_active = previous_ability[prefix .. "_active"]
	local used_by_charge = previous_charges ~= nil and charges ~= nil and charges < previous_charges
	local used_by_active = previous_active == false and active == true
	local locked = previous_ability[prefix .. "_locked"]

	if locked then
		local charges_restored = previous_charges ~= nil and charges ~= nil and charges > previous_charges
		local ability_ended = previous_active == true and active == false

		if used_by_charge then
			previous_ability[prefix .. "_locked"] = true

			return true, 1
		end

		if charges_restored or ability_ended then
			previous_ability[prefix .. "_locked"] = false
		end

		return false, 0
	end

	if used_by_charge or used_by_active then
		previous_ability[prefix .. "_locked"] = true

		return true, 1
	end

	return false, 0
end

local function store_ability_state(previous_ability, prefix, component, action_name)
	if component then
		previous_ability[prefix .. "_charges"] = component.num_charges
		previous_ability[prefix .. "_resource"] = component.resource
		previous_ability[prefix .. "_active"] = component.active
	end

	if action_name ~= nil then
		previous_ability[prefix .. "_action"] = action_name
	end
end

local function update_player_runtime_stats(player, dt)
	local unit = player.player_unit

	if not unit_exists(unit) then
		return
	end

	local entry = ensure_player_entry(player)

	if not entry then
		return
	end

	local key = entry.key
	local grenade_ability = read_unit_component(unit, "grenade_ability")
	local combat_ability = read_unit_component(unit, "combat_ability")
	local combat_ability_action = read_unit_component(unit, "combat_ability_action")
	local previous_ability = collector.previous_ability_by_key[key]

	if not previous_ability then
		previous_ability = {}
		collector.previous_ability_by_key[key] = previous_ability
	end

	if grenade_ability then
		local used, amount = ability_was_used(previous_ability, "grenade", grenade_ability)

		if used then
			add_stat(player, "session_blitzes_used", amount)
		end

		store_ability_state(previous_ability, "grenade", grenade_ability)
	end

	if combat_ability then
		local action_name = combat_ability_action and combat_ability_action.current_action_name
		local used, amount = ability_was_used(previous_ability, "combat", combat_ability)

		if used then
			add_stat(player, "session_abilities_used", amount)
		end

		store_ability_state(previous_ability, "combat", combat_ability, action_name)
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

	local human_players = Managers.player:human_players()

	if not human_players then
		return
	end

	for _, player in pairs(human_players) do
		update_player_runtime_stats(player, dt)
	end
end

local function session_report_participant_ids()
	local progression = Managers.progression

	if not progression or not progression.session_report_success or not progression:session_report_success() then
		return nil
	end

	local session_report = progression:session_report()
	local eor = session_report and session_report.eor
	local team = eor and eor.team
	local participants = team and team.participants

	if not participants then
		return nil
	end

	local account_ids = {}

	for i = 1, #participants do
		local participant = participants[i]
		local account_id = participant and participant.accountId

		if account_id then
			account_ids[account_id] = true
		end
	end

	if table.is_empty(account_ids) then
		return nil
	end

	return account_ids
end

function collector.teammate_entries()
	local teammates = {}
	local local_key = collector.local_player_key

	if not local_key then
		remember_local_player_key()
		local_key = collector.local_player_key
	end

	if #collector.finishing_humans == 0 then
		collector.snapshot_finishing_humans()
	end

	local participant_ids = session_report_participant_ids()

	if participant_ids then
		for i = 1, #collector.player_order do
			local key = collector.player_order[i]
			local entry = collector.players[key]
			local account_id = entry and entry.account_id

			if entry and key ~= local_key and account_id and participant_ids[account_id] then
				teammates[#teammates + 1] = entry
			end
		end

		return teammates
	end

	for i = 1, #collector.finishing_humans do
		local key = collector.finishing_humans[i]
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

collector.install_animation_event_tracker()

return collector
