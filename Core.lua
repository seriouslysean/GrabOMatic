local addonName, ns = ...
-- The toolkit's work file (Libs/JigBoltgripToolkit/Work.lua) has set ns.toolkit by now; the locale is looked up once.
ns.L = LibStub("AceLocale-3.0"):GetLocale(addonName)

-- The module's record, from file load on: every file names the module to the kit with ns.module. The class
-- is the one whose color the name takes in chat.
ns.module = ns.toolkit:NewModule(addonName, "WARRIOR", "grabomatic")

-- What a report of a wrong sale, repair or coin needs (toolkit docs/rules.md, "Builds for players").
function ns.module.state()
	local db = ns.options
	return "enabled", db.enabled, "sell_junk", db.sellJunk, "sell_soulbound", db.sellSoulbound,
		"low_gear_percent", db.lowGearPercent or ns.LOW_PERCENT, "sell_food", db.sellFood,
		"low_food_percent", db.lowFoodPercent or ns.LOW_PERCENT, "repair", db.repair, "guild_repair", db.guildRepair,
		"reward_coin", db.rewardCoin, "chat_alerts", db.chatAlerts
end

-- Saved data is read here only, once the game has loaded it. The kit runs the migrations, one function per schema
-- step, in order. InitSettings runs next, before anything reads an option. The game saves a checkbox's default as its row is
-- made, and a choice's only once changed (toolkit docs/options.md, "Kit gaps"). `defaults` is for fields with no row.
EventUtil.ContinueOnAddOnLoaded(addonName, function()
	ns.db = ns.toolkit:LoadSaved(ns.module, addonName .. "DB", { schema = 1, migrations = {}, defaults = {},
		character = addonName .. "CharDB" })
	-- Every option is read here: the account's set, or this character's own once it has one.
	ns.options = ns.toolkit:CharacterSettings(ns.module, ns.db)
	ns.InitSettings()
	ns.toolkit:StartLog(ns.module, ns.db, {})
end)
