local mod = get_mod("StimmCountdown")

local StimmCountdownApi = {}

local API_VERSION = 2

local core = nil
local settings_cache = nil
local context = nil
local empty_result = nil
local cached_results = {}
local cached_time = nil

function StimmCountdownApi.clear_cache()
	table.clear(cached_results)

	cached_time = nil

	if core then
		core.clear_context(context)
	end
end

-- Returns the timer state for the local player's unit, or nil while the mod is disabled.
-- The returned table is cached for the current frame and shared between callers.
-- Callers must not modify it. Copy the values if they are needed on later frames.
--
-- Fields:
--   visible                  - whether a timer is shown
--   text                     - formatted timer text, "" when hidden
--   phase                    - "active", "cooldown" or "none" for the shown timer
--   state                    - "active", "cooldown", "ready", "unavailable" or "none", independent of display settings
--   has_matched_pocketable   - whether the unit has a supported stimm ability
--   has_active_buff          - whether a stimm effect is active, independent of the show_active setting;
--                              the ability effect takes priority over other stimm effects,
--                              the healing stimm is included only when show_heal_stimm is enabled
--   has_cooldown             - whether the ability is enabled but cannot be used
--   is_ready                 - whether the ability can be used and no effect of it is active
--   profile_id               - id of the matched ability profile or nil
--   buff_template            - template name of the active effect or nil
--   remaining_time           - seconds left on the shown timer, 0 when hidden
--   total_time               - full duration of the shown timer, 0 when hidden
--   progress                 - remaining_time / total_time in the 0..1 range
--   buff_remaining_time      - seconds left on the active effect
--   buff_total_time          - full duration of the active effect
--   cooldown_remaining_time  - seconds left on the cooldown, 0 when unknown
--   cooldown_total_time      - full cooldown duration, 0 when unknown
--   charges                  - available ability charges
--   max_charges              - maximum ability charges
local function get_display_for_unit(player_unit)
	if not mod:is_enabled() then
		return nil
	end

	if not player_unit then
		return empty_result
	end

	local now = Managers.time:time("main")

	if cached_time ~= now then
		table.clear(cached_results)

		cached_time = now
	end

	local cached_result = cached_results[player_unit]

	if cached_result then
		return cached_result
	end

	local player = Managers.player and Managers.player:local_player_safe(1)

	if not player or not player:unit_is_alive() or player.player_unit ~= player_unit then
		cached_results[player_unit] = empty_result

		return empty_result
	end

	core.fill_context(
		context,
		player,
		player_unit,
		ScriptUnit.has_extension(player_unit, "ability_system"),
		ScriptUnit.has_extension(player_unit, "buff_system")
	)

	local result = core.compute_timer_display_for_consuming_mods(context, settings_cache)

	core.clear_context(context)

	cached_results[player_unit] = result

	return result
end

function StimmCountdownApi.init(core_module, settings)
	core = core_module
	settings_cache = settings.cache
	context = core.create_context()
	empty_result = core.create_result()

	return {
		version = API_VERSION,
		pocketable_profiles = core.copy_profiles(),
		buff_entries = core.copy_buff_entries(),
		get_display_for_unit = get_display_for_unit,
	}
end

return StimmCountdownApi
