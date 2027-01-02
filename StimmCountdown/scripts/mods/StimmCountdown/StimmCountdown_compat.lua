local StimmCountdownCompat = {}

local REFRESH_INTERVAL = 1
local BROKER_STIMM_TEMPLATE = "syringe_broker_pocketable"
local BROKER_STIMM_ITEM = "content/items/pocketable/syringe_broker_pocketable"

local stimms_pickup_icon_mod = nil
local markers_aio_mod = nil
local division_hud_mod = nil

local stimms_pickup_icon_recolors = false
local markers_aio_recolors = false
local division_hud_replaces_timer = false
local next_refresh_time = 0

local function is_setting_active(other_mod, setting_id)
	return other_mod ~= nil and other_mod:is_enabled() and other_mod:get(setting_id) == true
end

function StimmCountdownCompat.refresh()
	stimms_pickup_icon_recolors = is_setting_active(stimms_pickup_icon_mod, "show_self_weapon_color")
	markers_aio_recolors = is_setting_active(markers_aio_mod, "broker_stimm_enable")
	division_hud_replaces_timer = is_setting_active(division_hud_mod, "integration_stimm_countdown") and division_hud_mod:get("hide_vanilla_weapon_pivot") == true
	next_refresh_time = Managers.time:time("main") + REFRESH_INTERVAL
end

function StimmCountdownCompat.init()
	stimms_pickup_icon_mod = get_mod("StimmsPickupIcon")
	markers_aio_mod = get_mod("markers_aio")
	division_hud_mod = get_mod("DivisionHUD")

	StimmCountdownCompat.refresh()
end

local function refresh_if_needed()
	if (stimms_pickup_icon_mod or markers_aio_mod or division_hud_mod) and Managers.time:time("main") >= next_refresh_time then
		StimmCountdownCompat.refresh()
	end
end

function StimmCountdownCompat.is_slot_recolored_by_other_mod(element)
	refresh_if_needed()

	if markers_aio_recolors and element._weapon_name == BROKER_STIMM_ITEM then
		return true
	end

	if stimms_pickup_icon_recolors then
		local item = element._data and element._data.item

		return item ~= nil and item.weapon_template == BROKER_STIMM_TEMPLATE
	end

	return false
end

function StimmCountdownCompat.should_hide_pickup_timer()
	refresh_if_needed()

	return division_hud_replaces_timer
end

return StimmCountdownCompat
