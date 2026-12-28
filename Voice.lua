local _, ns = ...
local L = ns.L
local NOISE, FAULT = L["whines and clinks"], L["pinches the air and clinks"]

-- Every line the gauntlet says; read docs/voice.md before adding one. Each visit's outcome has a whole sentence, so
-- another language can order it freely. Coin arguments in the order they appear.
-- The library puts "Boltgrip's Grab-o-Matic" before the noise and the period after it.
ns.voice = {
	sold = { noise = NOISE, report = L["Sold your junk for %s!"] },
	-- Arguments: the items, then their coin.
	goods = { noise = NOISE, report = L["Sold %s for %s!"] },
	repaired = { noise = NOISE, report = L["Repaired your gear for %s!"] },
	repairedGuild = { noise = NOISE, report = L["Repaired your gear for %s from guild funds!"] },
	-- Arguments: the whole repair, then the guild's part.
	repairedSplit = { noise = NOISE, report = L["Repaired your gear for %s, %s of it from guild funds!"] },
	short = { noise = FAULT, report = L["Not enough coin for the %s repair!"] },
	soldRepaired = { noise = NOISE, report = L["Sold your junk for %s! Repaired your gear for %s!"] },
	soldRepairedGuild = { noise = NOISE, report = L["Sold your junk for %s! Repaired your gear for %s from guild funds!"] },
	soldRepairedSplit = { noise = NOISE, report = L["Sold your junk for %s! Repaired your gear for %s, %s of it from guild funds!"] },
	soldShort = { noise = FAULT, report = L["Sold your junk for %s! Not enough coin for the %s repair!"] },
}
