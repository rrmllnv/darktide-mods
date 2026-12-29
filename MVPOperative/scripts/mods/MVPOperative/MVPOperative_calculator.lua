local mod = get_mod("MVPOperative")

local function setting_number(setting_id, default_value)
	local value = mod:get(setting_id)
	if value == nil then
		return default_value
	end

	return tonumber(value) or default_value
end

mod.current_settings = function()
	return {
		weight_total_damage = setting_number("weight_total_damage", mod.DEFAULT_WEIGHT_TOTAL_DAMAGE),
		weight_boss_damage = setting_number("weight_boss_damage", mod.DEFAULT_WEIGHT_BOSS_DAMAGE),
		weight_disablers = setting_number("weight_disablers", mod.DEFAULT_WEIGHT_DISABLERS),
		weight_specials = setting_number("weight_specials", mod.DEFAULT_WEIGHT_SPECIALS),
		weight_elites = setting_number("weight_elites", mod.DEFAULT_WEIGHT_ELITES),
		weight_support = setting_number("weight_support", mod.DEFAULT_WEIGHT_SUPPORT),
		kill_credit_weight = setting_number("kill_credit_weight", mod.DEFAULT_KILL_CREDIT_WEIGHT) / 100,
		down_penalty = setting_number("down_penalty", mod.DEFAULT_DOWN_PENALTY),
		death_penalty = setting_number("death_penalty", mod.DEFAULT_DEATH_PENALTY),
		mvp_score_display = mod:get("mvp_score_display") or mod.DEFAULT_MVP_SCORE_DISPLAY,
	}
end

mod.scores_equal = function(score_a, score_b)
	return math.abs((score_a or 0) - (score_b or 0)) < mod.SCORE_EPSILON
end

local function category_points(player_value, denominator, min_denominator, weight)
	if not weight or weight <= 0 then
		return 0
	end

	if not denominator or denominator <= 0 then
		return 0
	end

	local used_denominator = denominator
	if min_denominator and min_denominator > used_denominator then
		used_denominator = min_denominator
	end

	if used_denominator <= 0 then
		return 0
	end

	return (player_value / used_denominator) * 100 * weight
end

local function kill_contribution(player_damage, d_total, kill_credit_weight, is_killer)
	if d_total <= 0 then
		return 0
	end

	local damage_share = player_damage / d_total
	local indicator = is_killer and 1 or 0

	return damage_share * (1 - kill_credit_weight) + indicator * kill_credit_weight
end

local function credited_boss_damage(player_damage, d_total, kill_credit_weight, is_killer)
	local indicator = is_killer and 1 or 0

	return player_damage * (1 - kill_credit_weight) + indicator * kill_credit_weight * d_total
end

mod.recalculate = function()
	local settings = mod.current_settings()
	local results = {
		players = {},
		order = {},
		team_player_damage = 0,
		team_support = 0,
		kill_counts = {
			disabler = mod.store.kill_counts.disabler or 0,
			special = mod.store.kill_counts.special or 0,
			elite = mod.store.kill_counts.elite or 0,
		},
		boss_all_source_damage = 0,
		settings = settings,
	}

	for account_id, player_record in pairs(mod.store.players) do
		results.players[account_id] = {
			account_id = account_id,
			name = player_record.name,
			total_damage = player_record.total_damage or 0,
			hud_damage = player_record.hud_damage or 0,
			boss_damage = player_record.boss_damage or 0,
			kills_disabler = player_record.kills_disabler or 0,
			kills_special = player_record.kills_special or 0,
			kills_elite = player_record.kills_elite or 0,
			kills_horde = player_record.kills_horde or 0,
			total_kills = player_record.total_kills or 0,
			revives = player_record.revives or 0,
			rescues = player_record.rescues or 0,
			support = (player_record.revives or 0) + (player_record.rescues or 0),
			downs_survived = player_record.downs_survived or 0,
			deaths = player_record.deaths or 0,
			kill_disabler = 0,
			kill_special = 0,
			kill_elite = 0,
			credited_boss_damage = 0,
			points_damage = 0,
			points_boss = 0,
			points_disabler = 0,
			points_special = 0,
			points_elite = 0,
			points_support = 0,
			penalty = 0,
			final_score = 0,
			damage_share = 0,
		}
		results.team_player_damage = results.team_player_damage + (player_record.total_damage or 0)
		results.team_support = results.team_support + (player_record.revives or 0) + (player_record.rescues or 0)
		results.order[#results.order + 1] = account_id
	end

	for _, enemy in pairs(mod.store.enemies) do
		local category = enemy.category
		local d_total = enemy.d_total or 0
		local kill_credit_weight = settings.kill_credit_weight

		if category == "boss" then
			if enemy.team_touched then
				results.boss_all_source_damage = results.boss_all_source_damage + d_total

				for account_id, player_result in pairs(results.players) do
					local player_damage = enemy.damage_by_player[account_id] or 0
					if enemy.killed then
						local is_killer = enemy.killer_is_real_player and enemy.killer_account_id == account_id
						player_result.credited_boss_damage = player_result.credited_boss_damage + credited_boss_damage(player_damage, d_total, kill_credit_weight, is_killer)
					else
						player_result.credited_boss_damage = player_result.credited_boss_damage + player_damage
					end
				end
			end
		elseif (category == "disabler" or category == "special" or category == "elite") and enemy.killed and enemy.team_touched then
			for account_id, player_result in pairs(results.players) do
				local player_damage = enemy.damage_by_player[account_id] or 0
				local is_killer = enemy.killer_is_real_player and enemy.killer_account_id == account_id
				local contribution = 0

				if d_total > 0 then
					contribution = kill_contribution(player_damage, d_total, kill_credit_weight, is_killer)
				elseif is_killer then
					contribution = 1
				end

				if category == "disabler" then
					player_result.kill_disabler = player_result.kill_disabler + contribution
				elseif category == "special" then
					player_result.kill_special = player_result.kill_special + contribution
				else
					player_result.kill_elite = player_result.kill_elite + contribution
				end
			end
		end
	end

	local boss_min_denominator = results.team_player_damage * mod.BOSS_MIN_DENOM_RATIO

	for _, player_result in pairs(results.players) do
		if results.team_player_damage > 0 then
			player_result.damage_share = player_result.total_damage / results.team_player_damage
		end

		player_result.points_damage = category_points(player_result.total_damage, results.team_player_damage, mod.MIN_DENOM_TOTAL_DAMAGE, settings.weight_total_damage)
		player_result.points_boss = category_points(player_result.credited_boss_damage, results.boss_all_source_damage, boss_min_denominator, settings.weight_boss_damage)
		player_result.points_disabler = category_points(player_result.kill_disabler, results.kill_counts.disabler, mod.MIN_DENOM_DISABLERS, settings.weight_disablers)
		player_result.points_special = category_points(player_result.kill_special, results.kill_counts.special, mod.MIN_DENOM_SPECIALS, settings.weight_specials)
		player_result.points_elite = category_points(player_result.kill_elite, results.kill_counts.elite, mod.MIN_DENOM_ELITES, settings.weight_elites)
		player_result.points_support = category_points(player_result.support, results.team_support, mod.MIN_DENOM_SUPPORT, settings.weight_support)
		player_result.penalty = player_result.downs_survived * settings.down_penalty + player_result.deaths * settings.death_penalty
		player_result.final_score = player_result.points_damage + player_result.points_boss + player_result.points_disabler + player_result.points_special + player_result.points_elite + player_result.points_support - player_result.penalty
	end

	table.sort(results.order, function(account_a, account_b)
		return mod.compare_players(results.players[account_a], results.players[account_b], settings)
	end)

	mod.last_results = results
	return results
end

mod.compare_players = function(player_a, player_b, settings)
	settings = settings or mod.current_settings()

	if not player_a then
		return false
	end

	if not player_b then
		return true
	end

	if not mod.scores_equal(player_a.final_score, player_b.final_score) then
		return player_a.final_score > player_b.final_score
	end

	if settings.weight_total_damage > 0 and not mod.scores_equal(player_a.damage_share, player_b.damage_share) then
		return player_a.damage_share > player_b.damage_share
	end

	if settings.weight_support > 0 and player_a.revives ~= player_b.revives then
		return player_a.revives > player_b.revives
	end

	return false
end

mod.players_tied = function(player_a, player_b, settings)
	settings = settings or mod.current_settings()

	if not player_a or not player_b then
		return false
	end

	if not mod.scores_equal(player_a.final_score, player_b.final_score) then
		return false
	end

	if settings.weight_total_damage > 0 and not mod.scores_equal(player_a.damage_share, player_b.damage_share) then
		return false
	end

	if settings.weight_support > 0 and player_a.revives ~= player_b.revives then
		return false
	end

	return true
end

mod.all_positive_categories_disabled = function(settings)
	settings = settings or mod.current_settings()

	return settings.weight_total_damage <= 0
		and settings.weight_boss_damage <= 0
		and settings.weight_disablers <= 0
		and settings.weight_specials <= 0
		and settings.weight_elites <= 0
		and settings.weight_support <= 0
end

mod.player_finished_alive = function(account_id)
	local record = mod.store.players[account_id]
	if record and (record.last_state_name == "dead" or record.last_state_name == "hogtied") then
		return false
	end

	local player = mod.player_by_account_id(account_id)
	if mod.is_player_available(player) and player.unit_is_alive and player:unit_is_alive() then
		return mod.is_player_alive_for_mvp(player)
	end

	return record ~= nil
end

mod.mission_was_won = function()
	local game_mode = Managers.state and Managers.state.game_mode
	if game_mode and game_mode.has_met_end_conditions then
		local end_conditions_met, outcome = game_mode:has_met_end_conditions()
		return end_conditions_met and outcome == "won"
	end

	if Managers.mechanism and Managers.mechanism.end_result then
		return Managers.mechanism:end_result() == "won"
	end

	return false
end

mod.eligible_mvp_players = function(results)
	results = results or mod.recalculate()
	local eligible = {}
	local real_participants = 0

	for account_id, player_result in pairs(results.players) do
		real_participants = real_participants + 1
		if mod.player_finished_alive(account_id) then
			eligible[#eligible + 1] = player_result
		end
	end

	return eligible, real_participants
end

mod.resolve_mvp = function()
	local results = mod.recalculate()
	local settings = results.settings

	if mod.all_positive_categories_disabled(settings) then
		return {
			awarded = false,
			shared = false,
			winners = {},
			results = results,
		}
	end

	if not mod.mission_was_won() then
		return {
			awarded = false,
			shared = false,
			winners = {},
			results = results,
		}
	end

	local eligible, real_participants = mod.eligible_mvp_players(results)
	if real_participants <= 1 or #eligible == 0 then
		return {
			awarded = false,
			shared = false,
			winners = {},
			results = results,
		}
	end

	table.sort(eligible, function(player_a, player_b)
		return mod.compare_players(player_a, player_b, settings)
	end)

	local winners = { eligible[1] }
	for i = 2, #eligible do
		if mod.players_tied(eligible[1], eligible[i], settings) then
			winners[#winners + 1] = eligible[i]
		else
			break
		end
	end

	return {
		awarded = true,
		shared = #winners > 1,
		winners = winners,
		results = results,
	}
end

mod.hud_rows = function()
	local results = mod.recalculate()
	local settings = results.settings
	local rows = {}

	local players = mod.human_players()
	for i = 1, #players do
		local player = players[i]
		if mod.is_player_in_mission(player) then
			local account_id = mod.player_account_id(player)
			local player_result = results.players[account_id]
			if not player_result then
				mod.ensure_player(player)
				results = mod.recalculate()
				player_result = results.players[account_id]
			end

			if player_result then
				rows[#rows + 1] = {
					account_id = account_id,
					name = mod.player_display_name(player),
					final_score = player_result.final_score,
					total_damage = player_result.total_damage,
					hud_damage = player_result.hud_damage or 0,
					total_kills = player_result.total_kills or 0,
					damage_share = player_result.damage_share,
					revives = player_result.revives,
					display_score = math.max(0, player_result.final_score),
					mvp_text = "",
					kills_text = "",
				}
			end
		end
	end

	table.sort(rows, function(row_a, row_b)
		return mod.compare_players(row_a, row_b, settings)
	end)

	local total_display_score = 0
	for i = 1, #rows do
		total_display_score = total_display_score + rows[i].display_score
	end

	for i = 1, #rows do
		local row = rows[i]
		if settings.mvp_score_display == "points" then
			row.mvp_text = string.format("%.2f", row.final_score)
		elseif total_display_score <= 0 then
			row.mvp_text = "0.00%"
		else
			row.mvp_text = string.format("%.2f%%", row.display_score / total_display_score * 100)
		end

		row.kills_text = mod.format_compact_number(row.total_kills)
		row.damage_text = mod.format_compact_number(math.floor((row.hud_damage or 0) + 0.0))
	end

	return rows, results
end

local COMPACT_NUMBER_UNITS = {
	{
		threshold = 1000000000000,
		divisor = 1000000000000,
		suffix = "T",
		decimals = 2,
	},
	{
		threshold = 1000000000,
		divisor = 1000000000,
		suffix = "B",
		decimals = 2,
	},
	{
		threshold = 1000000,
		divisor = 1000000,
		suffix = "M",
		decimals = 2,
	},
	{
		threshold = 1000,
		divisor = 1000,
		suffix = "K",
		decimals = 1,
	},
}

local function round_half_up(value, decimals)
	local multiplier = 10 ^ decimals
	return math.floor(value * multiplier + 0.5) / multiplier
end

local function strip_trailing_zeros(value, decimals)
	local text = string.format("%." .. tostring(decimals) .. "f", value)
	if decimals > 0 then
		text = string.gsub(text, "0+$", "")
		text = string.gsub(text, "%.$", "")
	end

	return text
end

mod.format_compact_number = function(value)
	local number = tonumber(value) or 0
	if number < 0 then
		number = 0
	end

	number = math.floor(number + 0.0)
	if number < 1000 then
		return tostring(number)
	end

	local unit_index = #COMPACT_NUMBER_UNITS
	for i = 1, #COMPACT_NUMBER_UNITS do
		if number >= COMPACT_NUMBER_UNITS[i].threshold then
			unit_index = i
			break
		end
	end

	while unit_index >= 1 do
		local unit = COMPACT_NUMBER_UNITS[unit_index]
		local rounded = round_half_up(number / unit.divisor, unit.decimals)
		if rounded >= 1000 and unit_index > 1 then
			unit_index = unit_index - 1
		else
			return strip_trailing_zeros(rounded, unit.decimals) .. unit.suffix
		end
	end

	return tostring(number)
end

mod.TITLE_DEFINITIONS = {
	{
		localization_id = "title_executioner",
		field = "total_damage",
		value_kind = "damage",
	},
	{
		localization_id = "title_monster_slayer",
		field = "boss_damage",
		value_kind = "damage",
	},
	{
		localization_id = "title_elite_hunter",
		field = "kills_elite",
		value_kind = "count",
	},
	{
		localization_id = "title_specialist_hunter",
		field = "kills_special",
		value_kind = "count",
	},
	{
		localization_id = "title_guardian",
		field = "kills_disabler",
		value_kind = "count",
	},
	{
		localization_id = "title_savior",
		field = "revives",
		value_kind = "count",
	},
	{
		localization_id = "title_liberator",
		field = "rescues",
		value_kind = "count",
	},
	{
		localization_id = "title_exterminator",
		field = "kills_horde",
		value_kind = "count",
	},
}

local function title_stat_value(account_id, field)
	local player_record = mod.store.players[account_id]
	if not player_record then
		return 0
	end

	return player_record[field] or 0
end

local function title_values_equal(value_a, value_b, value_kind)
	if value_kind == "damage" then
		return mod.scores_equal(value_a, value_b)
	end

	return value_a == value_b
end

local function title_value_is_positive(value, value_kind)
	if value_kind == "damage" then
		return (value or 0) > mod.SCORE_EPSILON
	end

	return (value or 0) > 0
end

mod.resolve_titles = function(present_account_ids)
	local titles_by_account = {}
	local present_ids = present_account_ids or {}

	for i = 1, #present_ids do
		local account_id = present_ids[i]
		if account_id then
			titles_by_account[account_id] = {}
		end
	end

	if #present_ids == 0 then
		return titles_by_account
	end

	for definition_index = 1, #mod.TITLE_DEFINITIONS do
		local definition = mod.TITLE_DEFINITIONS[definition_index]
		local best_value = 0
		local has_best_value = false

		for i = 1, #present_ids do
			local account_id = present_ids[i]
			if account_id then
				local player_value = title_stat_value(account_id, definition.field)
				if not has_best_value or player_value > best_value then
					best_value = player_value
					has_best_value = true
				end
			end
		end

		if has_best_value and title_value_is_positive(best_value, definition.value_kind) then
			for i = 1, #present_ids do
				local account_id = present_ids[i]
				if account_id then
					local player_value = title_stat_value(account_id, definition.field)
					if title_values_equal(player_value, best_value, definition.value_kind) then
						local player_titles = titles_by_account[account_id]
						player_titles[#player_titles + 1] = definition.localization_id
					end
				end
			end
		end
	end

	return titles_by_account
end
