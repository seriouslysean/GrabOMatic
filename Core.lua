local addonName, ns = ...
-- The toolkit's work file (Libs/JigBoltgripToolkit/Work.lua) has set ns.toolkit by now; the locale is looked up once.
ns.L = LibStub("AceLocale-3.0"):GetLocale(addonName)

-- The module's record, from file load on: every file names the module to the kit with ns.module. The class
-- is the one whose color the name takes in chat.
ns.module = ns.toolkit:NewModule(addonName, "WARRIOR", "grabomatic")

-- What a report of a wrong sale or repair needs (toolkit docs/rules.md, "Builds for players").
function ns.module.state()
	local db = ns.charDB
	return "enabled", db.enabled, "sell_junk", db.sellJunk, "repair", db.repair, "guild_repair", db.guildRepair,
		"chat_alerts", db.chatAlerts
end

-- Saved data is read here only, once the game has loaded it. The kit runs the migrations, one function per schema
-- step, in order. InitSettings runs next, before anything reads an option. The game saves a checkbox's default as its row is
-- made, and a choice's only once changed (toolkit docs/options.md, "Kit gaps"). `defaults` is for fields with no row.
EventUtil.ContinueOnAddOnLoaded(addonName, function()
	-- Options are per character: each character keeps its own way of selling and repairing.
	ns.db, ns.charDB = ns.toolkit:LoadSaved(ns.module, addonName .. "DB", { schema = 1, migrations = {}, defaults = {},
		character = addonName .. "CharDB", characterDefaults = {} })
	ns.InitSettings()
	ns.toolkit:StartLog(ns.module, ns.db, {})
end)
