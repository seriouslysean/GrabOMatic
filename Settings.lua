local addonName, ns = ...
local L = ns.L

-- Both sliders stop at 90%: any higher and the food one would sell the best plain food a level 58 to 60 character can eat.
local PERCENTS = {}
for percent = 50, 90, 10 do PERCENTS[#PERCENTS + 1] = { value = percent, label = PERCENTAGE_STRING:format(percent) } end

-- One table drives the chat help and the Commands rows; the kit adds the "open the options" entry and help.
ns.commands = {}

function ns.InitSettings()
	local toolkit = ns.toolkit
	local module = toolkit:RegisterModule(addonName)
	toolkit:BuildOptions(module, ns.options, {
		-- The whole-module switch leads with no heading; the labels below are the merchant window's and the guild's own.
		{ place = "lead", rows = {
			{ kind = "checkbox", key = "enabled", label = L["Enable Grab-o-Matic"], default = true,
				tooltip = L["Automatically sell your junk and repair your gear when you visit a vendor. Also mark the best quest reward to sell."],
				onChange = ns.MarkRewards },
			{ kind = "checkbox", key = "sellJunk", under = "enabled", label = SELL_ALL_JUNK_ITEMS, default = true,
				tooltip = L["Automatically sell your junk when you visit a vendor. You will not be able to buy it back. To keep a junk item, put it in a bag with \"Sell Junk\" checked under \"Ignore this bag\"."] },
			{ kind = "checkbox", key = "sellSoulbound", under = "enabled", label = L["Sell Old Soulbound Gear"], default = false,
				tooltip = L["Automatically sell soulbound gear you can never equip or that has a low item level. Gear in an equipment set is kept, and enchanters keep gear they can disenchant."] },
			{ kind = "choice", key = "lowGearPercent", under = "sellSoulbound", label = L["Low Gear Level"], values = PERCENTS, default = ns.LOW_PERCENT,
				tooltip = L["Sell soulbound gear below this percent of the item level you have equipped. Gear you can never equip is sold at any item level."] },
			{ kind = "checkbox", key = "sellFood", under = "enabled", label = L["Sell Old Food & Drink"], default = false,
				tooltip = L["Automatically sell food and drink with a low item level. Food that makes you well fed is kept."] },
			{ kind = "choice", key = "lowFoodPercent", under = "sellFood", label = L["Low Food & Drink Level"], values = PERCENTS, default = ns.LOW_PERCENT,
				tooltip = L["Sell food and drink below this percent of your level."] },
			{ kind = "checkbox", key = "repair", under = "enabled", label = REPAIR_ALL_ITEMS, default = true,
				tooltip = L["Automatically repair all your gear when you visit a vendor who can repair."] },
			{ kind = "checkbox", key = "guildRepair", under = "repair", label = GUILDCONTROL_OPTION15, default = false,
				tooltip = L["Use guild funds for repairs before your own gold."] },
			{ kind = "checkbox", key = "rewardCoin", under = "enabled", label = L["Mark Highest Sell Price"], default = true,
				tooltip = L["Display a coin on the quest reward with the highest sell price when you can choose between rewards."],
				onChange = ns.MarkRewards },
			{ kind = "checkbox", key = "chatAlerts", under = "enabled", label = L["Show Chat Alerts"], default = true,
				tooltip = L["Display a message in chat when your junk is sold, your gear is repaired or you can't afford repairs."] },
		} },
	})
	toolkit:RegisterCommands(module, ns.commands)
	toolkit:FinishModule(module)
end
