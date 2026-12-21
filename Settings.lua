local addonName, ns = ...
local L = ns.L

-- One table drives the chat help and the Commands rows; the kit adds the "open the options" entry and help.
ns.commands = {}

function ns.InitSettings()
	local toolkit = ns.toolkit
	local module = toolkit:RegisterModule(addonName)
	toolkit:BuildOptions(module, ns.charDB, {
		{ heading = GENERAL, place = "features", rows = {
			-- The tooltip says what Off stops, never the label again (toolkit docs/options.md, "Tooltips").
			{ kind = "checkbox", key = "enabled", label = L["Enable Grab-o-Matic"], default = true,
				tooltip = L["Turns Grab-o-Matic on or off."] },
			{ kind = "checkbox", key = "sellGreys", under = "enabled", label = L["Sell Gray Items"], default = true,
				tooltip = L["Sells every gray item in your bags when a vendor opens."] },
			{ kind = "checkbox", key = "sellUnusable", under = "enabled", label = L["Sell Unusable Soulbound Gear"], default = false,
				tooltip = L["Sells soulbound gear this character can never equip, up to 12 a visit."] },
			{ kind = "checkbox", key = "repair", under = "enabled", label = L["Repair All"], default = true,
				tooltip = L["Repairs all your gear when a vendor that repairs opens."] },
			{ kind = "checkbox", key = "guildRepair", under = "repair", label = L["Use Guild Funds"], default = false,
				tooltip = L["Pays for repairs from guild funds first, then from your gold."] },
		} },
	})
	toolkit:RegisterCommands(module, ns.commands)
	toolkit:FinishModule(module)
end
