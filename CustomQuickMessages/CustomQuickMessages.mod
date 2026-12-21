return {
	run = function()
		fassert(rawget(_G, "new_mod"), "`CustomQuickMessages` encountered an error loading the Darktide Mod Framework.")

		new_mod("CustomQuickMessages", {
			mod_script = "CustomQuickMessages/scripts/mods/CustomQuickMessages/CustomQuickMessages",
			mod_data = "CustomQuickMessages/scripts/mods/CustomQuickMessages/CustomQuickMessages_data",
			mod_localization = "CustomQuickMessages/scripts/mods/CustomQuickMessages/CustomQuickMessages_localization",
		})
	end,
	packages = {},
}
