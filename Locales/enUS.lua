local addonName = ...
local L = LibStub("AceLocale-3.0"):NewLocale(addonName, "enUS", true)
L["Enable Grab-o-Matic"] = true
L["Turns Grab-o-Matic on or off."] = true
L["Sell Gray Items"] = true
L["Sells every gray item in your bags when a vendor opens."] = true
L["Sell Unusable Soulbound Gear"] = true
L["Sells soulbound gear this character can never equip, up to 12 a visit."] = true
L["Repair All"] = true
L["Repairs all your gear when a vendor that repairs opens."] = true
L["Use Guild Funds"] = true
L["Pays for repairs from guild funds first, then from your gold."] = true

-- The voiced lines (Voice.lua): noise, then the report. Drafts until approved (docs/voice.md).
L["whines and clinks"] = true
L["pinches air and clinks"] = true
L["Sells your junk for %s! Repairs your gear for %s!"] = true
L["Sells your junk for %s! Repairs your gear for %s of guild coin!"] = true
L["Sells your junk for %s!"] = true
L["Repairs your gear for %s!"] = true
L["Repairs your gear for %s of guild coin!"] = true
L["Not enough coin, unable to pay!"] = true
