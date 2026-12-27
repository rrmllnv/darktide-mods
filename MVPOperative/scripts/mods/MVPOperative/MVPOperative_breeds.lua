local mod = get_mod("MVPOperative")

local Breed = mod:original_require("scripts/utilities/breed")

mod.breed_from_unit = function(unit)
	if not unit then
		return nil
	end

	return Breed.unit_breed_or_nil(unit)
end

mod.is_minion_breed = function(breed)
	return Breed.is_minion(breed)
end

mod.is_horde_breed = function(breed)
	if not breed or not Breed.is_minion(breed) then
		return false
	end

	local tags = breed.tags
	return tags and tags.horde == true
end

mod.classify_breed = function(breed)
	if not breed or not Breed.is_minion(breed) then
		return nil
	end

	if breed.is_boss then
		return "boss"
	end

	local tags = breed.tags
	if tags and tags.disabler then
		return "disabler"
	end

	if tags and tags.special then
		return "special"
	end

	if tags and tags.elite then
		return "elite"
	end

	return "lesser"
end
