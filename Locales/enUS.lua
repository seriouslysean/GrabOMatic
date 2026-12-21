local addonName = ...
local L = LibStub("AceLocale-3.0"):NewLocale(addonName, "enUS", true)
L["Enable Grab-o-Matic"] = true
L["Turns Grab-o-Matic on or off."] = true
L["Sell Gray Items"] = true
L["Sells every gray item in your bags when a vendor opens."] = true
L["Repair All"] = true
L["Repairs all your gear when a vendor that repairs opens."] = true
L["Use Guild Funds"] = true
L["Pays for repairs from guild funds while your guild allows it, then from your own gold."] = true

-- The voiced lines (Voice.lua): noise, then the report. Drafts until approved (docs/voice.md).
L["whines and clinks"] = true
L["pinches air and clinks"] = true
L["Junk tossed for %s! Armor mended for %s!"] = true
L["Junk tossed for %s! Armor mended for %s of guild coin!"] = true
L["Junk tossed for %s!"] = true
L["Armor mended for %s!"] = true
L["Armor mended for %s of guild coin!"] = true
L["Unable to find enough coin! Mending requires %s!"] = true
