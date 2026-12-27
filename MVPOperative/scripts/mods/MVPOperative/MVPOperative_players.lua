local mod = get_mod("MVPOperative")

local PlayerUnitStatus = mod:original_require("scripts/utilities/attack/player_unit_status")

mod.player_account_id = function(player)
	if not player then
		return nil
	end

	if player.account_id then
		local account_id = player:account_id()
		if account_id then
			return account_id
		end
	end

	return nil
end

mod.is_real_player = function(player)
	if not player or not player.is_human_controlled then
		return false
	end

	if not player:is_human_controlled() then
		return false
	end

	return mod.player_account_id(player) ~= nil
end

mod.is_bot_player = function(player)
	if not player or not player.is_human_controlled then
		return false
	end

	return not player:is_human_controlled()
end

mod.player_display_name = function(player)
	if not player then
		return ""
	end

	if player.character_name then
		local character_name = player:character_name()
		if character_name and character_name ~= "" then
			return character_name
		end
	end

	if player.name then
		local name = player:name()
		if name and name ~= "" then
			return name
		end
	end

	return mod.player_account_id(player) or ""
end

mod.player_from_unit = function(unit)
	if not unit or not Managers.player then
		return nil
	end

	if Managers.state and Managers.state.player_unit_spawn then
		local owner = Managers.state.player_unit_spawn:owner(unit)
		if owner then
			return owner
		end
	end

	if Managers.player.player_by_unit then
		return Managers.player:player_by_unit(unit)
	end

	return nil
end

mod.player_archetype_font_icon = function(player)
	if not player or not player.profile then
		return nil, nil
	end

	local profile = player:profile()
	local archetype = profile and profile.archetype
	if not archetype then
		return nil, nil
	end

	local archetype_name = archetype.name
	local font_icons = mod._archetype_font_icons
	if not font_icons then
		local ui_settings = mod:original_require("scripts/settings/ui/ui_settings")
		font_icons = ui_settings and ui_settings.archetype_font_icon
		mod._archetype_font_icons = font_icons
	end

	local font_icon = archetype_name and font_icons and font_icons[archetype_name]
	if type(font_icon) ~= "string" or font_icon == "" then
		return archetype_name, nil
	end

	return archetype_name, font_icon
end

mod.player_by_account_id = function(account_id)
	if not account_id or not Managers.player then
		return nil
	end

	local players = Managers.player:players()
	if not players then
		return nil
	end

	for _, player in pairs(players) do
		if mod.is_real_player(player) and mod.player_account_id(player) == account_id then
			return player
		end
	end

	return nil
end

mod.player_character_state = function(player)
	if not player or not player.player_unit then
		return nil
	end

	local unit = player.player_unit
	local unit_data_extension = ScriptUnit.has_extension(unit, "unit_data_system")
	if not unit_data_extension or not unit_data_extension.read_component then
		return nil
	end

	return unit_data_extension:read_component("character_state")
end

mod.is_player_present = function(player)
	if not mod.is_real_player(player) then
		return false
	end

	if not player.player_unit then
		return false
	end

	if player.unit_is_alive and not player:unit_is_alive() then
		return false
	end

	return true
end

mod.is_player_alive_for_hud = function(player)
	if not mod.is_player_present(player) then
		return false
	end

	local character_state = mod.player_character_state(player)
	if not character_state then
		return false
	end

	if PlayerUnitStatus.is_dead(character_state) then
		return false
	end

	if PlayerUnitStatus.is_hogtied(character_state) then
		return false
	end

	return true
end

mod.is_player_alive_for_mvp = function(player)
	return mod.is_player_alive_for_hud(player)
end

mod.human_players = function()
	local result = {}

	if not Managers.player then
		return result
	end

	local players = Managers.player:players()
	if not players then
		return result
	end

	for _, player in pairs(players) do
		if mod.is_real_player(player) then
			result[#result + 1] = player
		end
	end

	return result
end
