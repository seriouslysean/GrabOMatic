local _, ns = ...
local L = ns.L
local NOISE = L["clicks and clenches"]

-- Every line the gauntlet says; read docs/voice.md before adding one.
-- The library puts "Boltgrip's Grab-o-Matic" before the noise and the period after it.
ns.voice = {
	-- A vendor visit that sold greys and repaired. Arguments: what the greys brought, what the repair cost.
	soldRepaired = { noise = NOISE, report = L["Junk tossed for %s! Armor mended for %s!"] },
	soldRepairedGuild = { noise = NOISE, report = L["Junk tossed for %s! Armor mended for %s of guild coin!"] },
	-- Argument: what the greys brought.
	sold = { noise = NOISE, report = L["Junk tossed for %s!"] },
	-- Argument: what the repair cost.
	repaired = { noise = NOISE, report = L["Armor mended for %s!"] },
	repairedGuild = { noise = NOISE, report = L["Armor mended for %s of guild coin!"] },
	-- The repair cost more than the purse held after the sale. Argument: the cost.
	short = { noise = L["clicks and stalls"], report = L["Mending needs %s! Purse too light!"] },
}
