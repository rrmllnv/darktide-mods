return {
	run = function()
		fassert(rawget(_G, "new_mod"), "`MVPOperative` encountered an error loading the Darktide Mod Framework.")

		new_mod("MVPOperative", {
			mod_script = "MVPOperative/scripts/mods/MVPOperative/MVPOperative",
			mod_data = "MVPOperative/scripts/mods/MVPOperative/MVPOperative_data",
			mod_localization = "MVPOperative/scripts/mods/MVPOperative/MVPOperative_localization",
		})
	end,
	packages = {},
}
