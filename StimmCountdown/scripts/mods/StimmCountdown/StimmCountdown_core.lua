local mod = get_mod("StimmCountdown")

local StimmCountdownCore = {}

local DEFAULT_ABILITY_TYPE = "pocketable_ability"
local SYRINGE_KEYWORD = "syringe"
local HEAL_BUFF_TEMPLATE = "syringe_heal_corruption_buff"
local MIN_DISPLAYED_TENTHS = 1
local MIN_DISPLAYED_SECONDS = 1
local MAX_CACHED_FORMATTED_VALUES = 4000

local REQUIRED_ABILITY_METHODS = {
	"equipped_abilities",
	"ability_is_equipped",
	"ability_enabled",
	"can_use_ability",
	"missing_ability_resource_until_next_charge",
	"max_ability_resource",
	"is_ability_resource_regen_paused",
	"should_update_ability_regen",
	"get_ability_resource_cost_per_second",
	"get_ability_resource_cost_per_charge",
	"remaining_ability_charges",
	"max_ability_charges",
	"uses_ability_charges",
}

local pocketable_profiles = {
	{
		id = "broker_syringe",
		archetype_name = "broker",
		ability_type = "pocketable_ability",
		ability_group = "broker_syringe",
		active_buff_template = "syringe_broker_buff",
	},
}

local buff_entries = {
	{ template = "syringe_broker_buff" },
	{ template = "syringe_speed_boost_buff" },
	{ template = "syringe_power_boost_buff" },
	{ template = "syringe_ability_boost_buff" },
	{ template = HEAL_BUFF_TEMPLATE },
}

local buff_entries_by_template = {}

for i = 1, #buff_entries do
	local entry = buff_entries[i]

	buff_entries_by_template[entry.template] = entry
end

local regen_stat_names_by_ability_type = {}

local function get_regen_stat_names(ability_type)
	local stat_names = regen_stat_names_by_ability_type[ability_type]

	if not stat_names then
		stat_names = {
			flat_regen = ability_type .. "_resource_flat_regen",
			regen_modifier = ability_type .. "_resource_regen_modifier",
			regen_multiplier = ability_type .. "_resource_regen_multiplier",
		}
		regen_stat_names_by_ability_type[ability_type] = stat_names
	end

	return stat_names
end

for i = 1, #pocketable_profiles do
	get_regen_stat_names(pocketable_profiles[i].ability_type or DEFAULT_ABILITY_TYPE)
end

local validated_ability_extensions = setmetatable({}, { __mode = "k" })
local reported_missing_methods = {}

local decimal_text_cache = {}
local whole_text_cache = {}
local cached_text_count = 0

local function is_finite_number(value)
	return type(value) == "number" and value == value and value ~= math.huge and value ~= -math.huge
end

local function is_valid_cooldown_seconds(seconds)
	return is_finite_number(seconds) and seconds > 0
end

local function store_formatted_text(cache, key, text)
	if cached_text_count >= MAX_CACHED_FORMATTED_VALUES then
		table.clear(decimal_text_cache)
		table.clear(whole_text_cache)

		cached_text_count = 0
	end

	cache[key] = text
	cached_text_count = cached_text_count + 1

	return text
end

function StimmCountdownCore.format_seconds(seconds, show_decimals)
	if not is_finite_number(seconds) then
		return ""
	end

	if show_decimals then
		local tenths = math.max(MIN_DISPLAYED_TENTHS, math.round(seconds * 10))

		return decimal_text_cache[tenths] or store_formatted_text(decimal_text_cache, tenths, string.format("%.1f", tenths / 10))
	end

	local whole_seconds = math.max(MIN_DISPLAYED_SECONDS, math.ceil(seconds))

	return whole_text_cache[whole_seconds] or store_formatted_text(whole_text_cache, whole_seconds, string.format("%.0f", whole_seconds))
end

function StimmCountdownCore.validate_ability_extension(ability_extension)
	if not ability_extension then
		return false
	end

	local is_valid = validated_ability_extensions[ability_extension]

	if is_valid ~= nil then
		return is_valid
	end

	is_valid = true

	for i = 1, #REQUIRED_ABILITY_METHODS do
		local method_name = REQUIRED_ABILITY_METHODS[i]

		if type(ability_extension[method_name]) ~= "function" then
			is_valid = false

			if not reported_missing_methods[method_name] then
				reported_missing_methods[method_name] = true

				mod:warning("Ability extension method '%s' is missing, stimm cooldown tracking is disabled.", method_name)
			end

			break
		end
	end

	validated_ability_extensions[ability_extension] = is_valid

	return is_valid
end

function StimmCountdownCore.create_context()
	return {
		player = nil,
		player_unit = nil,
		ability_extension = nil,
		buff_extension = nil,
	}
end

function StimmCountdownCore.fill_context(context, player, player_unit, ability_extension, buff_extension)
	context.player = player
	context.player_unit = player_unit
	context.ability_extension = ability_extension
	context.buff_extension = buff_extension

	return context
end

function StimmCountdownCore.clear_context(context)
	return StimmCountdownCore.fill_context(context, nil, nil, nil, nil)
end

function StimmCountdownCore.reset_result(result)
	result.visible = false
	result.text = ""
	result.phase = "none"
	result.state = "none"
	result.has_matched_pocketable = false
	result.has_active_buff = false
	result.has_cooldown = false
	result.is_ready = false
	result.profile_id = nil
	result.buff_template = nil
	result.remaining_time = 0
	result.total_time = 0
	result.progress = 0
	result.buff_remaining_time = 0
	result.buff_total_time = 0
	result.cooldown_remaining_time = 0
	result.cooldown_total_time = 0
	result.charges = 0
	result.max_charges = 0

	return result
end

function StimmCountdownCore.create_result()
	return StimmCountdownCore.reset_result({})
end

function StimmCountdownCore.create_internal_result()
	local result = StimmCountdownCore.create_result()

	result.next_charge_remaining_time = 0

	return result
end

local function get_ability_regen_per_second(ability_extension, buff_extension, ability, ability_type)
	local max_ability_resource = ability_extension:max_ability_resource(ability_type) or 0
	local base_resource_regen_per_second = 0
	local is_ability_resource_regen_paused = ability_extension:is_ability_resource_regen_paused(ability_type)

	if not is_ability_resource_regen_paused then
		local base_flat_regen_per_second = ability.resource_regen_per_second or 0
		local base_percent_regen_per_second = max_ability_resource * (ability.resource_regen_percent_per_second or 0)

		base_resource_regen_per_second = base_flat_regen_per_second + base_percent_regen_per_second
	end

	local stat_buffs = buff_extension and buff_extension:stat_buffs()
	local ability_resource_flat_regen_stat_buff = 0
	local ability_resource_regen_modifier_stat_buff = 1
	local ability_resource_regen_multiplier_stat_buff = 1

	if stat_buffs then
		local stat_names = get_regen_stat_names(ability_type)

		ability_resource_flat_regen_stat_buff = stat_buffs[stat_names.flat_regen] or 0
		ability_resource_regen_modifier_stat_buff = stat_buffs[stat_names.regen_modifier] or 1
		ability_resource_regen_multiplier_stat_buff = stat_buffs[stat_names.regen_multiplier] or 1
	end

	local resource_regen_per_second = (base_resource_regen_per_second + ability_resource_flat_regen_stat_buff) * ability_resource_regen_modifier_stat_buff * ability_resource_regen_multiplier_stat_buff
	local resource_cost_per_second = ability_extension:get_ability_resource_cost_per_second(ability_type) or 0

	return resource_regen_per_second - resource_cost_per_second
end

-- Returns remaining seconds until the next charge and seconds needed to restore one full charge.
local function calculate_charge_regen_time(ability_extension, buff_extension, ability, ability_type)
	if ability.only_uses_charges then
		return nil, nil
	end

	if not ability_extension:should_update_ability_regen(ability_type) then
		return nil, nil
	end

	local missing_ability_resource = ability_extension:missing_ability_resource_until_next_charge(ability_type) or 0

	if missing_ability_resource <= 0 then
		return nil, nil
	end

	local resource_amount_to_regen_per_second = get_ability_regen_per_second(ability_extension, buff_extension, ability, ability_type)

	if resource_amount_to_regen_per_second <= 0 then
		return nil, nil
	end

	local remaining_time = missing_ability_resource / resource_amount_to_regen_per_second

	if not is_valid_cooldown_seconds(remaining_time) then
		return nil, nil
	end

	local resource_cost_per_charge = ability_extension:get_ability_resource_cost_per_charge(ability_type) or 0
	local total_time = resource_cost_per_charge / resource_amount_to_regen_per_second

	if not is_valid_cooldown_seconds(total_time) then
		total_time = 0
	end

	return remaining_time, total_time
end

function StimmCountdownCore.remaining_ability_cooldown(ability_extension, ability_type, buff_extension)
	if type(ability_type) ~= "string" or not StimmCountdownCore.validate_ability_extension(ability_extension) then
		return nil, nil
	end

	local ability = ability_extension:ability_is_equipped(ability_type)

	if not ability or ability.only_uses_charges then
		return nil, nil
	end

	if ability_extension:uses_ability_charges(ability_type) then
		local remaining_ability_charges = ability_extension:remaining_ability_charges(ability_type) or 0

		if remaining_ability_charges >= 1 then
			return nil, nil
		end
	end

	return calculate_charge_regen_time(ability_extension, buff_extension, ability, ability_type)
end

function StimmCountdownCore.find_profile(context)
	local player = context.player
	local ability_extension = context.ability_extension

	if not player or not StimmCountdownCore.validate_ability_extension(ability_extension) then
		return nil
	end

	local equipped_abilities = ability_extension:equipped_abilities()

	if not equipped_abilities then
		return nil
	end

	for i = 1, #pocketable_profiles do
		local profile = pocketable_profiles[i]
		local ability = equipped_abilities[profile.ability_type or DEFAULT_ABILITY_TYPE]

		if ability and ability.ability_group == profile.ability_group and player:archetype_name() == profile.archetype_name then
			return profile
		end
	end

	return nil
end

local function should_scan_buffs(buff_extension, ability_extension, ability_type)
	if buff_extension:has_keyword(SYRINGE_KEYWORD) then
		return true
	end

	-- Keywords may lag one fixed tick behind a newly added buff.
	return ability_type ~= nil and ability_extension:is_ability_resource_regen_paused(ability_type) or false
end

local function get_buff_times(buff)
	local duration = buff:duration()

	if not is_finite_number(duration) or duration <= 0 then
		return nil, nil
	end

	local remaining_time = duration * (buff:duration_progress() or 1)

	return math.max(remaining_time, 0), duration
end

-- On clients an expired buff stays in the list until the server confirms its removal.
local function get_other_buff_times(buff)
	if buff:finished() then
		return nil, nil
	end

	return get_buff_times(buff)
end

local function get_excluded_template(settings)
	if settings and settings.show_heal_stimm == false then
		return HEAL_BUFF_TEMPLATE
	end

	return nil
end

-- Single pass over active buffs. Collects the profile buff and the longest lasting other stimm buff.
local function scan_buffs(context, profile_template, include_other_buffs, excluded_template)
	local buffs = context.buff_extension:buffs()
	local profile_remaining, profile_total
	local other_template, other_remaining, other_total
	local player_archetype

	if not buffs then
		return nil, nil, nil, nil, nil
	end

	for i = 1, #buffs do
		local buff = buffs[i]
		local template_name = buff and buff:template_name()
		local entry = template_name and buff_entries_by_template[template_name]

		if entry then
			if template_name == profile_template then
				local remaining_time, total_time = get_buff_times(buff)

				if remaining_time and (not profile_remaining or remaining_time > profile_remaining) then
					profile_remaining = remaining_time
					profile_total = total_time
				end
			elseif include_other_buffs and template_name ~= excluded_template then
				local archetype_matches = true

				if entry.archetype_name then
					player_archetype = player_archetype or context.player:archetype_name()
					archetype_matches = entry.archetype_name == player_archetype
				end

				if archetype_matches then
					local remaining_time, total_time = get_other_buff_times(buff)

					if remaining_time and (not other_remaining or remaining_time > other_remaining) then
						other_template = template_name
						other_remaining = remaining_time
						other_total = total_time
					end
				end
			end
		end
	end

	return profile_remaining, profile_total, other_template, other_remaining, other_total
end

local function set_active_buff(result, template_name, remaining_time, total_time)
	result.has_active_buff = true
	result.buff_template = template_name
	result.buff_remaining_time = remaining_time
	result.buff_total_time = total_time
end

local function show_timer(result, phase, remaining_time, total_time, show_decimals)
	result.visible = true
	result.phase = phase
	result.text = StimmCountdownCore.format_seconds(remaining_time, show_decimals)
	result.remaining_time = remaining_time
	result.total_time = total_time
	result.progress = total_time > 0 and math.clamp01(remaining_time / total_time) or 0
end

local function fill_profile_state(result, context, profile, has_profile_buff, profile_buff_remaining, profile_buff_total, include_next_charge)
	local ability_extension = context.ability_extension
	local buff_extension = context.buff_extension
	local ability_type = profile.ability_type or DEFAULT_ABILITY_TYPE
	local ability = ability_extension:ability_is_equipped(ability_type)
	local is_enabled = not not ability_extension:ability_enabled(ability_type)
	local can_use = is_enabled and not not ability_extension:can_use_ability(ability_type)
	local has_cooldown = is_enabled and not can_use
	local charges = ability_extension:remaining_ability_charges(ability_type) or 0
	local max_charges = ability_extension:max_ability_charges(ability_type) or 0

	result.has_matched_pocketable = true
	result.profile_id = profile.id
	result.has_cooldown = has_cooldown
	result.charges = charges
	result.max_charges = max_charges

	if has_profile_buff then
		set_active_buff(result, profile.active_buff_template, profile_buff_remaining, profile_buff_total)

		result.state = "active"
	elseif not is_enabled then
		result.state = "unavailable"
	elseif can_use then
		result.state = "ready"
	else
		result.state = "cooldown"
	end

	result.is_ready = result.state == "ready"

	if has_cooldown then
		local remaining_time, total_time = StimmCountdownCore.remaining_ability_cooldown(ability_extension, ability_type, buff_extension)

		if remaining_time then
			result.cooldown_remaining_time = remaining_time
			result.cooldown_total_time = total_time
		end
	end

	if include_next_charge and is_enabled and charges >= 1 and charges < max_charges then
		result.next_charge_remaining_time = calculate_charge_regen_time(ability_extension, buff_extension, ability, ability_type) or 0
	end
end

local function select_timer(result, settings)
	local show_decimals = not settings or settings.show_decimals ~= false
	local show_active = not settings or settings.show_active ~= false
	local show_cooldown = not settings or settings.show_cooldown ~= false

	if show_active and result.has_active_buff then
		show_timer(result, "active", result.buff_remaining_time, result.buff_total_time, show_decimals)
	elseif show_cooldown and result.has_cooldown and result.cooldown_remaining_time > 0 then
		show_timer(result, "cooldown", result.cooldown_remaining_time, result.cooldown_total_time, show_decimals)
	end

	return result
end

local function is_valid_context(context)
	return context ~= nil and context.player ~= nil and context.player_unit ~= nil and context.buff_extension ~= nil
end

function StimmCountdownCore.compute_pocketable_stimm_timer_state(context, settings, result)
	result = result and StimmCountdownCore.reset_result(result) or StimmCountdownCore.create_internal_result()
	result.next_charge_remaining_time = 0

	if not is_valid_context(context) then
		return result
	end

	local profile = StimmCountdownCore.find_profile(context)

	if not profile then
		return result
	end

	local ability_type = profile.ability_type or DEFAULT_ABILITY_TYPE
	local profile_remaining, profile_total

	if should_scan_buffs(context.buff_extension, context.ability_extension, ability_type) then
		profile_remaining, profile_total = scan_buffs(context, profile.active_buff_template, false, nil)
	end

	fill_profile_state(result, context, profile, profile_remaining ~= nil, profile_remaining, profile_total, true)

	return select_timer(result, settings)
end

function StimmCountdownCore.compute_timer_display_for_consuming_mods(context, settings, result)
	result = result and StimmCountdownCore.reset_result(result) or StimmCountdownCore.create_result()

	if not is_valid_context(context) or not context.ability_extension then
		return result
	end

	local profile = StimmCountdownCore.find_profile(context)
	local ability_type = profile and (profile.ability_type or DEFAULT_ABILITY_TYPE) or nil
	local profile_template = profile and profile.active_buff_template or nil
	local profile_remaining, profile_total, other_template, other_remaining, other_total

	if should_scan_buffs(context.buff_extension, context.ability_extension, ability_type) then
		profile_remaining, profile_total, other_template, other_remaining, other_total = scan_buffs(context, profile_template, true, get_excluded_template(settings))
	end

	if profile then
		fill_profile_state(result, context, profile, profile_remaining ~= nil, profile_remaining, profile_total, false)
	elseif other_template then
		result.state = "active"
	end

	if other_template and not result.has_active_buff then
		set_active_buff(result, other_template, other_remaining, other_total)
	end

	return select_timer(result, settings)
end

-- Fills `output` with active stimm buffs that are not shown by the ability profile slot.
-- Entries of `output` are reused between calls. Returns the number of filled entries.
function StimmCountdownCore.collect_pickup_buffs(context, output, max_count, settings)
	if not is_valid_context(context) then
		return 0
	end

	local buff_extension = context.buff_extension

	if not should_scan_buffs(buff_extension, nil, nil) then
		return 0
	end

	local buffs = buff_extension:buffs()

	if not buffs then
		return 0
	end

	local profile = StimmCountdownCore.find_profile(context)
	local profile_template = profile and profile.active_buff_template or nil
	local excluded_template = get_excluded_template(settings)
	local count = 0

	for i = 1, #buffs do
		local buff = buffs[i]
		local template_name = buff and buff:template_name()

		if template_name and buff_entries_by_template[template_name] and template_name ~= profile_template and template_name ~= excluded_template then
			local remaining_time, total_time = get_other_buff_times(buff)

			if remaining_time then
				local collected = nil

				for j = 1, count do
					if output[j].template == template_name then
						collected = output[j]

						break
					end
				end

				if collected then
					if remaining_time > collected.remaining_time then
						collected.remaining_time = remaining_time
						collected.total_time = total_time
					end
				elseif count < max_count then
					count = count + 1
					collected = output[count]

					if not collected then
						collected = {}
						output[count] = collected
					end

					collected.template = template_name
					collected.remaining_time = remaining_time
					collected.total_time = total_time
				end
			end
		end
	end

	return count
end

function StimmCountdownCore.copy_profiles()
	return table.clone(pocketable_profiles)
end

function StimmCountdownCore.copy_buff_entries()
	return table.clone(buff_entries)
end

StimmCountdownCore.default_ability_type = DEFAULT_ABILITY_TYPE

return StimmCountdownCore
