local addonName, ns = ...
local L = ns.L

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
