local mod = get_mod("EndOfRoundStatsImproved")

local collector = mod:io_dofile("EndOfRoundStatsImproved/scripts/mods/EndOfRoundStatsImproved/EndOfRoundStatsImproved_collector")
local ui = mod:io_dofile("EndOfRoundStatsImproved/scripts/mods/EndOfRoundStatsImproved/EndOfRoundStatsImproved_ui")

local SessionStatsSettings = require("scripts/ui/view_elements/view_element_session_stats/view_element_session_stats_settings")

local function mod_enabled()
	return mod:is_enabled() and mod:get("enable_mod") ~= false
end

local installed_require_hooks = {}

local function install_require_hooks_once(key, installer)
	if installed_require_hooks[key] then
		return
	end

	installed_require_hooks[key] = true
	installer()
end

mod.on_game_state_changed = function (status, state_name)
	if not mod_enabled() then
		return
	end

	if state_name == "StateGameplay" and status == "enter" then
		collector.reset()
	elseif state_name == "StateGameplay" and status == "exit" then
		collector.snapshot_finishing_humans()
		collector.stop_collecting()
	end
end

mod.update = function (dt)
	if not mod_enabled() then
		return
	end

	collector.update(dt)
end

mod:hook_require("scripts/ui/view_elements/view_element_session_stats/view_element_session_stats_settings", function (settings)
	install_require_hooks_once("view_element_session_stats_settings", function ()
		ui.apply_settings(settings)
	end)
end)

mod:hook_require("scripts/ui/view_elements/view_element_session_stats/view_element_session_stats_definitions", function (definitions)
	install_require_hooks_once("view_element_session_stats_definitions", function ()
		local settings = require("scripts/ui/view_elements/view_element_session_stats/view_element_session_stats_settings")

		ui.apply_settings(settings)
		ui.apply_definitions(definitions, settings)
	end)
end)

mod:hook_require("scripts/ui/view_elements/view_element_session_stats/view_element_session_stats", function ()
	install_require_hooks_once("view_element_session_stats", function ()
		mod:hook_safe(CLASS.ViewElementSessionStats, "init", function (self, parent, draw_layer, start_scale, context)
			if not mod_enabled() then
				return
			end

			ui.fill_headers(self, collector, context and context.ui_renderer)
		end)

		mod:hook_safe(CLASS.ViewElementSessionStats, "_populate_rows", function (self, ui_renderer)
			if not mod_enabled() then
				return
			end

			local unavailable_text = Localize(SessionStatsSettings.unavailable_loc_key)

			ui.fill_rows(self, collector, unavailable_text, ui_renderer)
			ui.fill_headers(self, collector, ui_renderer)
		end)

		mod:hook(CLASS.ViewElementSessionStats, "_align_own_column", function (func, self, ui_renderer, num_rows)
			if mod_enabled() then
				return
			end

			return func(self, ui_renderer, num_rows)
		end)
	end)
end)

mod:hook_require("scripts/managers/attack_report/attack_report_manager", function ()
	install_require_hooks_once("attack_report_manager", function ()
		mod:hook_safe(CLASS.AttackReportManager, "add_attack_result", function (self, damage_profile, attacked_unit, attacking_unit, attack_direction, hit_world_position, hit_weakspot, damage, attack_result, attack_type, damage_efficiency, is_critical_strike)
			if not mod_enabled() then
				return
			end

			local game_session = Managers.state and Managers.state.game_session

			if game_session and game_session:is_server() then
				collector.on_attack_result(attacked_unit, attacking_unit, hit_weakspot, damage, attack_result)
			end
		end)

		mod:hook_safe(CLASS.AttackReportManager, "rpc_add_attack_result", function (self, channel_id, damage_profile_id, attacked_unit_id, attacked_unit_is_level_unit, attacking_unit_id, attack_direction, hit_world_position, hit_weakspot, damage, attack_result_id, attack_type_id, damage_efficiency_id, is_critical_strike)
			if not mod_enabled() then
				return
			end

			local unit_spawner = Managers.state and Managers.state.unit_spawner
			local attacked_unit = attacked_unit_id and unit_spawner and unit_spawner:unit(attacked_unit_id, attacked_unit_is_level_unit) or nil
			local attacking_unit = attacking_unit_id and unit_spawner and unit_spawner:unit(attacking_unit_id) or nil
			local attack_result = NetworkLookup.attack_results[attack_result_id]

			collector.on_attack_result(attacked_unit, attacking_unit, hit_weakspot, damage, attack_result, attacked_unit_id, attacking_unit_id, attacked_unit_is_level_unit)
		end)
	end)
end)

mod:hook_require("scripts/extension_systems/character_state_machine/character_states/utilities/dodge", function (Dodge)
	install_require_hooks_once("dodge", function ()
		mod:hook_safe(Dodge, "sucessful_dodge", function (dodging_unit, attacking_unit, attack_type, dodge_type, attacking_breed)
			if not mod_enabled() then
				return
			end

			collector.on_successful_dodge(dodging_unit, attack_type)
		end)
	end)
end)

mod:hook_require("scripts/extension_systems/fx/player_unit_fx_extension", function ()
	install_require_hooks_once("player_unit_fx_extension", function ()
		mod:hook_safe(CLASS.PlayerUnitFxExtension, "trigger_exclusive_wwise_event", function (self, event_name)
			if not mod_enabled() then
				return
			end

			local unit_data_extension = self._unit_data_extension

			if unit_data_extension and unit_data_extension.is_resimulating then
				return
			end

			collector.on_successful_dodge_sound(self._unit, event_name)
		end)
	end)
end)

mod:hook_require("scripts/extension_systems/interaction/interactee_system", function ()
	install_require_hooks_once("interactee_system", function ()
		mod:hook_safe(CLASS.PlayerInteracteeExtension, "started", function (self, interactor_unit)
			if not mod_enabled() then
				return
			end

			collector.on_interaction_started(self._unit, interactor_unit)
		end)

		mod:hook_safe(CLASS.PlayerInteracteeExtension, "stopped", function (self, result, interactor_unit)
			if not mod_enabled() then
				return
			end

			collector.on_interaction_stopped(self._unit, interactor_unit, result)
		end)
	end)
end)

mod:hook_require("scripts/extension_systems/animation/animation_system", function ()
	install_require_hooks_once("animation_system", function ()
		mod:hook_safe(CLASS.AnimationSystem, "rpc_minion_anim_event", function (self, channel_id, unit_id, event_index)
			if not mod_enabled() then
				return
			end

			local unit = Managers.state and Managers.state.unit_spawner and Managers.state.unit_spawner:unit(unit_id)

			collector.on_minion_anim_event_index(unit, event_index)
		end)

		mod:hook_safe(CLASS.AnimationSystem, "rpc_minion_anim_event_variable_float", function (self, channel_id, unit_id, event_index, variable_index, variable_value, variable_name)
			if not mod_enabled() then
				return
			end

			local unit = Managers.state and Managers.state.unit_spawner and Managers.state.unit_spawner:unit(unit_id)

			collector.on_minion_anim_event_index(unit, event_index)
		end)

		mod:hook_safe(CLASS.MinionAnimationExtension, "anim_event", function (self, event_name, optional_except_channel_id)
			if not mod_enabled() then
				return
			end

			collector.on_minion_anim_event_name(self._unit, event_name)
		end)

		mod:hook_safe(CLASS.MinionAnimationExtension, "anim_event_with_variable_float", function (self, event_name, variable_name, variable_value)
			if not mod_enabled() then
				return
			end

			collector.on_minion_anim_event_name(self._unit, event_name)
		end)
	end)
end)

mod:hook_require("scripts/managers/minion/minion_death_manager", function ()
	install_require_hooks_once("minion_death_manager", function ()
		mod:hook_safe(CLASS.MinionDeathManager, "set_dead", function (self, unit, attack_direction, hit_zone_name, damage_profile_name, do_ragdoll_push, herding_template_name, hit_actor_index_or_nil)
			if not mod_enabled() then
				return
			end

			collector.on_minion_dead(unit)
		end)
	end)
end)

mod:hook_require("scripts/foundation/managers/unit_spawner/unit_spawner_manager", function ()
	install_require_hooks_once("unit_spawner_manager", function ()
		mod:hook(CLASS.UnitSpawnerManager, "destroy_game_object_unit", function (func, self, game_object_id, owner_id)
			local unit = self._network_units and self._network_units[game_object_id]

			func(self, game_object_id, owner_id)

			if not mod_enabled() then
				return
			end

			collector.on_unit_destroyed(unit, game_object_id)
		end)

		mod:hook(CLASS.UnitSpawnerManager, "mark_for_deletion", function (func, self, unit)
			local go_id = unit and self.game_object_id and self:game_object_id(unit) or nil

			func(self, unit)

			if not mod_enabled() then
				return
			end

			collector.on_unit_destroyed(unit, go_id)
		end)
	end)
end)

mod:hook_require("scripts/ui/views/end_view/end_view", function ()
	install_require_hooks_once("end_view", function ()
		mod:hook_safe(CLASS.EndView, "on_enter", function (self)
			if not mod_enabled() then
				return
			end

			collector.snapshot_finishing_humans()
			collector.stop_collecting()
		end)
	end)
end)

mod.on_all_mods_loaded = function ()
	if not mod_enabled() then
		return
	end

	if Managers.state and Managers.state.game_session then
		collector.reset()
	end
end
