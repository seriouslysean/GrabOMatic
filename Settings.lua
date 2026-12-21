local addonName, ns = ...
local L = ns.L

-- One table drives the chat help and the Commands rows; the kit adds the "open the options" entry and help.
ns.commands = {}

function ns.InitSettings()
	local toolkit = ns.toolkit
	local module = toolkit:RegisterModule(addonName)
	toolkit:BuildOptions(module, ns.charDB, {
		-- The whole-module switch leads with no heading; the labels below are the merchant window's and the guild's own.
		{ place = "lead", rows = {
			{ kind = "checkbox", key = "enabled", label = L["Enable Grab-o-Matic"], default = true,
				tooltip = L["Sells your junk and repairs your gear when you open a vendor."] },
			{ kind = "checkbox", key = "sellJunk", under = "enabled", label = SELL_ALL_JUNK_ITEMS, default = true,
				tooltip = L["Sells your junk when a vendor opens. Sold junk can't be bought back."] },
			{ kind = "checkbox", key = "repair", under = "enabled", label = REPAIR_ALL_ITEMS, default = true,
				tooltip = L["Repairs all your gear when a vendor that repairs opens."] },
			{ kind = "checkbox", key = "guildRepair", under = "repair", label = GUILDCONTROL_OPTION15, default = false,
				tooltip = L["Pays for repairs from guild funds first, then from your gold."] },
			{ kind = "checkbox", key = "chatAlerts", label = L["Show Chat Alerts"], default = true,
				tooltip = L["Shows a message in chat when your junk is sold or your gear is repaired."] },
		} },
	})
	toolkit:RegisterCommands(module, ns.commands)
	toolkit:FinishModule(module)
end
