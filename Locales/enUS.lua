local addonName = ...
local L = LibStub("AceLocale-3.0"):NewLocale(addonName, "enUS", true)
L["Enable Grab-o-Matic"] = true
L["Sells your junk and repairs your gear when you open a vendor."] = true
L["Sells your junk when a vendor opens. Sold junk can't be bought back."] = true
L["Repairs all your gear when a vendor that repairs opens."] = true
L["Pays for repairs from guild funds first, then from your gold."] = true

-- The voiced lines (Voice.lua): noise, then the report.
L["whines and clinks"] = true
L["pinches air and clinks"] = true
L["Sells your junk for %s! Repairs your gear for %s!"] = true
L["Sells your junk for %s! Repairs your gear for %s of guild coin!"] = true
L["Sells your junk for %s!"] = true
L["Repairs your gear for %s!"] = true
L["Repairs your gear for %s of guild coin!"] = true
L["Not enough coin, unable to pay!"] = true
