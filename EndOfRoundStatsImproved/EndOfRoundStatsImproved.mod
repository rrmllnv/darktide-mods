return {
	run = function()
		fassert(rawget(_G, "new_mod"), "`EndOfRoundStatsImproved` encountered an error loading the Darktide Mod Framework.")

		new_mod("EndOfRoundStatsImproved", {
			mod_script = "EndOfRoundStatsImproved/scripts/mods/EndOfRoundStatsImproved/EndOfRoundStatsImproved",
			mod_data = "EndOfRoundStatsImproved/scripts/mods/EndOfRoundStatsImproved/EndOfRoundStatsImproved_data",
			mod_localization = "EndOfRoundStatsImproved/scripts/mods/EndOfRoundStatsImproved/EndOfRoundStatsImproved_localization",
		})
	end,
	packages = {},
}
