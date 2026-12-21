local addonName, ns = ...
-- The toolkit's work file (Libs/JigBoltgripToolkit/Work.lua) has set ns.toolkit by now; the locale is looked up once.
ns.L = LibStub("AceLocale-3.0"):GetLocale(addonName)

-- The module's record, from file load on: every file names the module to the kit with ns.module. The class
-- is the one whose color the name takes in chat.
ns.module = ns.toolkit:NewModule(addonName, "WARRIOR", "grabomatic")

-- Saved data is read here only, once the game has loaded it. The kit runs the migrations, one function per schema
-- step, in order. InitSettings runs next, before anything reads an option. The game saves a checkbox's default as its row is
-- made, and a choice's only once changed (toolkit docs/options.md, "Kit gaps"). `defaults` is for fields with no row.
EventUtil.ContinueOnAddOnLoaded(addonName, function()
	-- Options are per character: one character sells what another keeps (an enchanter keeps gear to disenchant).
	ns.db, ns.charDB = ns.toolkit:LoadSaved(ns.module, addonName .. "DB", { schema = 1, migrations = {}, defaults = {},
		character = addonName .. "CharDB", characterDefaults = {} })
	ns.InitSettings()
	-- Working builds only: the module's Troubleshooting.lua defines it inside its debug markers (toolkit docs/rules.md, "Working build").
	if ns.StartWorkingLog then ns.StartWorkingLog() end
end)
