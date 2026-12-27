local addonName = ...
local L = LibStub("AceLocale-3.0"):NewLocale(addonName, "enUS", true)
L["Enable Grab-o-Matic"] = true
L["Automatically sell your junk and repair your gear when you visit a vendor. Also mark the best quest reward to sell."] = true
L["Automatically sell your junk when you visit a vendor. You will not be able to buy it back. To keep a junk item, put it in a bag with \"Sell Junk\" checked under \"Ignore this bag\"."] = true
L["Automatically repair all your gear when you visit a vendor who can repair."] = true
L["Use guild funds for repairs before your own gold."] = true
L["Mark Highest Sell Price"] = true
L["Display a coin on the quest reward with the highest sell price when you can choose between rewards."] = true
L["Show Chat Alerts"] = true
L["Display a message in chat when your junk is sold, your gear is repaired or you can't afford repairs."] = true

-- The voiced lines (Voice.lua): noise, then the report.
L["whines and clinks"] = true
L["pinches the air and clinks"] = true
L["Sold your junk for %s!"] = true
L["Repaired your gear for %s!"] = true
L["Repaired your gear for %s from guild funds!"] = true
L["Repaired your gear for %s, %s of it from guild funds!"] = true
L["Not enough coin for the %s repair!"] = true
L["Sold your junk for %s! Repaired your gear for %s!"] = true
L["Sold your junk for %s! Repaired your gear for %s from guild funds!"] = true
L["Sold your junk for %s! Repaired your gear for %s, %s of it from guild funds!"] = true
L["Sold your junk for %s! Not enough coin for the %s repair!"] = true
