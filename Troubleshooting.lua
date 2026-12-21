-- The log (toolkit docs/rules.md, "Working build"). A tester build, which every beta and release is, keeps only the
-- toolkit's lines and what testerKeep lists.
local _, ns = ...

--@debug@

-- What a report of a wrong sale or repair needs (toolkit docs/rules.md, "Tester build").
function ns.module.state()
	local db = ns.charDB
	return "enabled", db.enabled, "sell_junk", db.sellJunk, "repair", db.repair, "guild_repair", db.guildRepair
end
ns.module.testerKeep = { sell = true, ["sale progress"] = true, settle = true, repair = true, ["closed mid sale"] = true }

-- question sell: does SellAllJunkItems from addon code at MERCHANT_SHOW sell without a block?
-- question sale progress: which comes last for the final sale, its money or its bag update?
-- question settle: does junk reach 0, or does an item the vendor won't take keep it above 0 and hold the repair?
-- question repair: does RepairAllItems from addon code repair, and what do the guild reads give at a merchant?
-- question closed mid sale: how often does a window close before the sale finishes?

function ns.StartWorkingLog()
	ns.toolkit:StartLog(ns.module, ns.db)
end

--@end-debug@
