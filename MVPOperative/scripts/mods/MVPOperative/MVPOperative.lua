local mod = get_mod("MVPOperative")

mod:io_dofile("MVPOperative/scripts/mods/MVPOperative/MVPOperative_constants")
mod:io_dofile("MVPOperative/scripts/mods/MVPOperative/MVPOperative_breeds")
mod:io_dofile("MVPOperative/scripts/mods/MVPOperative/MVPOperative_players")
mod:io_dofile("MVPOperative/scripts/mods/MVPOperative/MVPOperative_collector")
mod:io_dofile("MVPOperative/scripts/mods/MVPOperative/MVPOperative_calculator")
mod:io_dofile("MVPOperative/scripts/mods/MVPOperative/MVPOperative_title_icons")
mod:io_dofile("MVPOperative/scripts/mods/MVPOperative/MVPOperative_end_view")

mod:hook_require("scripts/ui/views/end_view/end_view_styles", function(view_styles)
	mod.install_end_view_styles(view_styles)
end)

mod:hook_require("scripts/ui/views/end_view/end_view_definitions", function(definitions)
	mod.install_end_view_definitions(definitions)
end)

mod:hook_require("scripts/ui/views/end_view/end_view", function()
	mod:hook_safe(CLASS.EndView, "on_enter", function(self)
		mod.ensure_title_frame_package()

		if self._definitions then
			mod.install_end_view_definitions(self._definitions)
		end

		mod.reset_end_view_label_cache()
	end)

	mod:hook(CLASS.EndView, "_create_player_widget", function(func, self, player_info, slot, more_than_one_party)
		if self._definitions then
			mod.install_end_view_definitions(self._definitions)
		end

		local widget = func(self, player_info, slot, more_than_one_party)
		mod.apply_end_view_player_labels(self, widget, player_info)
		return widget
	end)

	mod:hook_safe(CLASS.EndView, "_setup_spawn_slots", function(self, players)
		mod.refresh_end_view_labels(self, true)
	end)

	mod:hook_safe(CLASS.EndView, "_update_player_slots", function(self, dt, t, input_service)
		mod.refresh_end_view_labels(self, false)
	end)
end)

mod:add_require_path("MVPOperative/scripts/mods/MVPOperative/hud_element_mvp_operative")
mod:register_hud_element({
	class_name = "HudElementMvpOperative",
	filename = "MVPOperative/scripts/mods/MVPOperative/hud_element_mvp_operative",
	use_hud_scale = true,
	visibility_groups = {
		"alive",
	},
})

mod:add_require_path("MVPOperative/scripts/mods/MVPOperative/hud_element_mvp_title_preview")
mod:register_hud_element({
	class_name = "HudElementMvpTitlePreview",
	filename = "MVPOperative/scripts/mods/MVPOperative/hud_element_mvp_title_preview",
	use_hud_scale = false,
	visibility_groups = {
		"alive",
		"tactical_overlay",
	},
})

mod:hook_require("scripts/managers/ui/ui_hud", function()
	mod:hook(CLASS.UIHud, "draw", function(func, self, dt, t, input_service)
		if mod.place_title_preview_under_tactical_overlay then
			mod.place_title_preview_under_tactical_overlay(self)
		end

		return func(self, dt, t, input_service)
	end)
end)

mod.is_in_hub = function()
	if not Managers.state or not Managers.state.game_mode then
		return false
	end

	local game_mode_name = Managers.state.game_mode:game_mode_name()
	return game_mode_name == "hub" or game_mode_name == "prologue_hub"
end

mod.is_in_mission = function()
	if not mod:is_enabled() then
		return false
	end

	if mod.is_in_hub() then
		return false
	end

	if not Managers.state or not Managers.state.game_mode then
		return false
	end

	return true
end

mod.reset_mission = function()
	mod.reset_store()
	mod.store.mission_active = true
end

mod:hook_require("scripts/managers/attack_report/attack_report_manager", function()
	mod:hook_safe(CLASS.AttackReportManager, "add_attack_result", function(self, damage_profile, attacked_unit, attacking_unit, attack_direction, hit_world_position, hit_weakspot, damage, attack_result, attack_type, damage_efficiency, is_critical_strike)
		if not mod:is_enabled() or not mod.is_in_mission() then
			return
		end

		local game_session = Managers.state and Managers.state.game_session
		if game_session and game_session:is_server() then
			mod.record_attack_result(attacked_unit, attacking_unit, damage, attack_result)
		end
	end)

	mod:hook_safe(CLASS.AttackReportManager, "rpc_add_attack_result", function(self, channel_id, damage_profile_id, attacked_unit_id, attacked_unit_is_level_unit, attacking_unit_id, attack_direction, hit_world_position, hit_weakspot, damage, attack_result_id, attack_type_id, damage_efficiency_id, is_critical_strike)
		if not mod:is_enabled() or not mod.is_in_mission() then
			return
		end

		local unit_spawner = Managers.state and Managers.state.unit_spawner
		local attacked_unit = attacked_unit_id and unit_spawner and unit_spawner:unit(attacked_unit_id, attacked_unit_is_level_unit) or nil
		local attacking_unit = attacking_unit_id and unit_spawner and unit_spawner:unit(attacking_unit_id) or nil
		local network_lookup = mod:original_require("scripts/network_lookup/network_lookup")
		local attack_result = network_lookup and network_lookup.attack_results and network_lookup.attack_results[attack_result_id]

		mod.record_attack_result(attacked_unit, attacking_unit, damage, attack_result, attacked_unit_id, attacking_unit_id, attacked_unit_is_level_unit)
	end)
end)

mod:hook_safe(CLASS.PlayerInteracteeExtension, "started", function(self, interactor_unit)
	if not mod:is_enabled() or not mod.is_in_mission() then
		return
	end

	mod.cache_interaction_start(self, interactor_unit)
end)

mod:hook_safe(CLASS.PlayerInteracteeExtension, "stopped", function(self, result, interactor_unit)
	if not mod:is_enabled() or not mod.is_in_mission() then
		return
	end

	mod.record_interaction_stopped(self, result, interactor_unit)
end)

mod:hook_safe(CLASS.PlayerManager, "_show_team_assist_notification", function(self, assisting_peer_id, assisting_local_player_id, assisted_peer_id, assisted_local_player_id, assist_type)
	if not mod:is_enabled() or not mod.is_in_mission() then
		return
	end

	mod.record_syringe_assist(assisting_peer_id, assisting_local_player_id, assisted_peer_id, assisted_local_player_id, assist_type)
end)

mod:hook_safe(CLASS.PlayerUnitHealthExtension, "fixed_update", function(self, unit, dt, t)
	if not mod:is_enabled() or not mod.is_in_mission() then
		return
	end

	local player = mod.player_from_unit(unit)
	mod.update_player_life_state(player)
end)

mod:hook_safe(CLASS.PlayerHuskHealthExtension, "fixed_update", function(self, unit, dt, t)
	if not mod:is_enabled() or not mod.is_in_mission() then
		return
	end

	local player = mod.player_from_unit(unit)
	mod.update_player_life_state(player)
end)

function mod.on_game_state_changed(status, state_name)
	if status ~= "enter" then
		return
	end

	if mod.is_in_hub() then
		mod.reset_store()
		return
	end

	if state_name == "GameplayStateRun" or state_name == "StateGameplay" then
		mod.reset_mission()
	end
end

mod._hud_display_visible = false
mod._hud_display_key_held = false

mod.hud_display_key = function(pressed)
	local ui_manager = Managers.ui

	if ui_manager and ui_manager:chat_using_input() then
		return
	end

	local mode = mod:get("hud_display_key_mode")
	local was_held = mod._hud_display_key_held == true
	local key_down_edge = pressed == true and not was_held

	if mode == "hold" then
		mod._hud_display_visible = pressed == true
	elseif key_down_edge then
		mod._hud_display_visible = not mod._hud_display_visible
	end

	mod._hud_display_key_held = pressed == true
end

mod.hud_should_show = function()
	if not mod:is_enabled() or not mod.is_in_mission() then
		return false
	end

	if mod:get("hud_display_mode") ~= "on_key" then
		return mod.hud_has_visible_columns()
	end

	return mod._hud_display_visible == true and mod.hud_has_visible_columns()
end

mod.hud_has_visible_columns = function()
	return mod:get("hud_show_column_player") ~= false
		or mod:get("hud_show_column_mvp") ~= false
		or mod:get("hud_show_column_kills") ~= false
		or mod:get("hud_show_column_damage") ~= false
end

function mod.on_setting_changed(setting_id)
	if setting_id == "hud_display_mode" or setting_id == "hud_display_key_mode" or setting_id == "hud_display_key" then
		mod._hud_display_visible = false
		mod._hud_display_key_held = false
	end

	if setting_id == "end_view_show_title_background" and Managers.ui then
		local end_view = Managers.ui:view_instance("end_view")
		if end_view then
			mod.refresh_end_view_labels(end_view, true)
		end
	end

	if mod.last_results then
		mod.recalculate()
	end
end

function mod.update(dt)
	if not mod:is_enabled() or not mod.is_in_mission() then
		return
	end

	if not mod.store.mission_active then
		mod.store.mission_active = true
	end

	mod.remember_all_player_unit_ids()
	mod.update_all_player_life_states()
end
