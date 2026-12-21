local _, ns = ...
local L = ns.L
local NOISE = L["whines and clinks"]

-- Every line the gauntlet says; read docs/voice.md before adding one.
-- The library puts "Boltgrip's Grab-o-Matic" before the noise and the period after it.
ns.voice = {
	-- A vendor visit that sold greys and repaired. Arguments: what the greys brought, what the repair cost.
	soldRepaired = { noise = NOISE, report = L["Sells your junk for %s! Repairs your gear for %s!"] },
	soldRepairedGuild = { noise = NOISE, report = L["Sells your junk for %s! Repairs your gear for %s of guild coin!"] },
	-- Argument: what the greys brought.
	sold = { noise = NOISE, report = L["Sells your junk for %s!"] },
	-- Argument: what the repair cost.
	repaired = { noise = NOISE, report = L["Repairs your gear for %s!"] },
	repairedGuild = { noise = NOISE, report = L["Repairs your gear for %s of guild coin!"] },
	-- The repair cost more than the coin on hand after the sale.
	short = { noise = L["pinches air and clinks"], report = L["Not enough coin, unable to pay!"] },
}
