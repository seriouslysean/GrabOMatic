-- Offline specs: the addon's real files on the kit's stand-in client, against a small vendor that answers late, as the
-- game does. Each case names the bug it guards.
-- busted's own names are kept before this file switches to the client's real globals.
local describe, it, assert = describe, it, assert
setfenv(1, getfenv(0))
local client = dofile("Libs/JigBoltgripToolkit/tests/stubs.lua")

local ADDON = "GrabOMatic"

local now, queue
local function After(delay, fn) queue[#queue + 1] = { at = now + delay, fn = fn } end

-- Runs the clock forward; the kit hands a due timer to its own frame's next OnUpdate.
local function Run(seconds)
	local stop = now + seconds
	while true do
		local first
		for index, timer in ipairs(queue) do
			if not first or timer.at < queue[first].at then first = index end
		end
		if not first or queue[first].at > stop then break end
		local timer = table.remove(queue, first)
		now = timer.at
		timer.fn()
		for _, frame in ipairs(client.frames) do
			local update = frame.scripts.OnUpdate
			if update then update(frame, 0) end
		end
	end
	now = stop
end

local function Load()
	local ns = {}
	client.unset[ADDON .. "DB"], client.unset[ADDON .. "CharDB"] = true, true
	for line in io.lines(ADDON .. ".toc") do
		if line ~= "" and not line:find("^#") then assert(loadfile((line:gsub("\\", "/"))))(ADDON, ns) end
	end
	client.unset[ADDON .. "DB"], client.unset[ADDON .. "CharDB"] = nil, nil
	return ns
end

-- A made-up bag, for a level 40 druid wearing item level 40 everywhere. Each item: name, class and subclass, then only what its
-- case is about. never = the tooltip says this character can't equip the type. says = a line of its tooltip. stat = the game's name for the stat in it. trade = the group
-- can still trade it. enchanted = that line is an enchantment. eaten = what its use text adds to plain food's. refused = the vendor won't take it.
local EQUIP_SLOT, TRADE_TIME = 21, 36
local function StandInBag(world, isOpen)
	local bag, used = world.bag or {}, {}
	rawset(_G, "NUM_TOTAL_EQUIPPED_BAG_SLOTS", 0)
	rawset(_G, "UnitLevel", function() return world.level or 40 end)
	rawset(_G, "UnitClassBase", function() return world.class or "DRUID" end)
	rawset(_G, "GetInventoryItemLink", function() return "worn:1" end)
	rawset(_G, "Enum", setmetatable({
		ItemClass = { Consumable = 0, Weapon = 2, Armor = 4 },
		ItemConsumableSubclass = { Fooddrink = 5 },
		ItemQuality = { Poor = 0, Common = 1, Uncommon = 2 },
		BagIndex = { Backpack = 0 },
		BagSlotFlags = { ExcludeJunkSell = 64 },
		PlayerInteractionType = { Merchant = 5 },
		TooltipDataLineType = { EquipSlot = EQUIP_SLOT, TradeTimeRemaining = TRADE_TIME, ItemSpellTriggerOnUse = 44,
			ItemSpellTriggerOnEquip = 45, ItemSpellTriggerOnProc = 46, ItemEnchantmentPermanent = 15 },
	}, { __index = _G.Enum }))
	-- A bag item's spell is its slot here. Its numbers differ from the first plain food's, as they do in the game.
	rawset(_G, "C_Spell", { RequestLoadSpellData = function() end, GetSpellDescription = function(id)
		if id == 433 then return "Restores 72 health over 18 sec. Must remain seated while eating." end
		return bag[id] and "Restores 1,054 health over 27 sec. Must remain seated while eating." .. (bag[id].eaten or "") or ""
	end })
	rawset(_G, "C_SpellBook", { IsSpellKnown = function() return false end })
	rawset(_G, "C_PlayerInteractionManager", { IsInteractingWithNpcOfType = isOpen })
	rawset(_G, "C_TooltipInfo", { GetBagItem = function(_, slot)
		return { lines = { { type = EQUIP_SLOT, isValidItemType = not bag[slot].never }, { type = bag[slot].trade and TRADE_TIME or 0 },
			{ type = bag[slot].enchanted and 15 or 0, leftText = bag[slot].says } } }
	end })
	rawset(_G, "C_QuestLog", {
		GetNumQuestLogEntries = function() return world.quest and not world.folded and 1 or 0, world.quest and 1 or 0 end,
		GetInfo = function() return { questID = 1 } end,
		GetQuestObjectives = function() return { { type = "item", finished = world.done or false, text = world.quest } } end,
	})
	rawset(_G, "C_Item", {
		GetItemSpell = function(id) return "Food", id end,
		GetItemStats = function(link)
			local item = bag[tonumber(link:match("item:(%d+)"))]
			return item.stat and { [item.stat] = 4, ITEM_MOD_INTELLECT_SHORT = 3 } or nil
		end,
		GetItemInfoInstant = function() return 1, "", "", "", 1, 2, world.pole and 20 or 5 end,
		GetItemInfo = function(link)
			local kind, slot = link:match("(%a+):(%d+)")
			if kind == "worn" then return "worn", link, 1, 40 end
			local item = bag[tonumber(slot)]
			return item.name, link, 1, item.level, 0, nil, nil, nil, item.slot or "", nil, 10, item.class[1], item.class[2], nil, nil, nil,
				item.reagent or false
		end,
	})
	rawset(_G, "C_Container", {
		GetContainerNumSlots = function() return #bag end,
		GetContainerItemInfo = function(_, slot)
			local item = bag[slot]
			return not item.gone and { itemID = slot, stackCount = item.count or 1, isBound = item.slot ~= nil, hyperlink = "item:" .. slot, quality = 1 } or nil
		end,
		GetContainerItemID = function(_, slot) return not bag[slot].gone and slot or nil end,
		GetContainerItemQuestInfo = function() return { isQuestItem = false } end,
		GetContainerItemPurchaseInfo = function() end,
		GetContainerItemEquipmentSetInfo = function() return false end,
		GetBackpackSellJunkDisabled = function() return world.ignored or false end,
		UseContainerItem = function(_, slot)
			local item = bag[slot]
			if not isOpen() then used[#used + 1] = item.name return end
			if item.refused then return end
			After(item.after or 0.1, function()
				item.gone, world.money = true, world.money + 10 * (item.count or 1)
				client.Fire("PLAYER_MONEY")
			end)
		end,
	})
	return function()
		local left = {}
		for _, item in ipairs(bag) do if not item.gone then left[#left + 1] = item.name end end
		return table.concat(left, ","), table.concat(used, ",")
	end
end

-- One visit. world: money, cost, junk = { price, ... } (0 never sells), guild = what guild funds will pay ("refuse" for a
-- guild that pays nothing and repairs nothing), lag = the game's delay on every answer, closeAt, reopenAt, quiet,
-- handSale = the coin of something the player sells by hand after 1 second. again = what changes before each later visit in
-- the same session: money, cost.
local function Visit(world)
	now, queue = 0, {}
	client.ClearFrames()
	client.errors = {}
	local open, cost, junk = true, world.cost or 0, #(world.junk or {})
	local repairs, lag, sounds = {}, world.lag or 0, 0
	local Bag = StandInBag(world, function() return open end)
	rawset(_G, "SOUNDKIT", { ITEM_REPAIR = 7994 })
	rawset(_G, "PlaySound", function(kit) if kit == 7994 then sounds = sounds + 1 end end)
	rawset(_G, "GetTime", function() return now end)
	rawset(_G, "C_Timer", { After = After })
	rawset(_G, "GetMoney", function() return world.money end)
	rawset(_G, "GetMoneyString", function(amount) return amount .. "c" end)
	rawset(_G, "CanMerchantRepair", function() return open end)
	rawset(_G, "GetRepairAllCost", function() return open and cost or 0, open and cost > 0 end)
	rawset(_G, "CanGuildBankRepair", function() return world.guild ~= nil end)
	-- What a vendor visit reads before the guild bank has been opened.
	rawset(_G, "GetGuildBankWithdrawMoney", function() return 100000 end)
	rawset(_G, "GetGuildBankMoney", function() return 0 end)
	rawset(_G, "RepairAllItems", function(guild)
		After(0.1 + lag, function()
			if cost == 0 or (guild and world.guild == "refuse") then return end
			local own = cost - (guild and math.min(cost, world.guild) or 0)
			if own > world.money then return end
			repairs[#repairs + 1] = guild and "guild" or "purse"
			world.money, cost = world.money - own, 0
			client.Fire("UPDATE_INVENTORY_DURABILITY")
			if own > 0 then client.Fire("PLAYER_MONEY") end
		end)
	end)
	-- The test copy's record reads what is worn at every visit. These cases are about what sells, so nothing is.
	rawset(_G, "INVSLOT_FIRST_EQUIPPED", 1)
	rawset(_G, "INVSLOT_LAST_EQUIPPED", 0)
	rawset(_G, "C_MerchantFrame", {
		IsSellAllJunkEnabled = function() return true end,
		GetNumJunkItems = function() return junk end,
		SellAllJunkItems = function()
			-- The count drops ahead of the coin.
			for index, price in ipairs(world.junk) do
				if price > 0 then
					After(0.1 * index + lag, function() if open then junk = junk - 1 end end)
					After(0.1 * index + 0.15 + lag, function()
						world.money = world.money + price
						client.Fire("PLAYER_MONEY")
					end)
				end
			end
		end,
	})
	local ns = Load()
	ns.options = { enabled = true, sellJunk = true, repair = true, guildRepair = world.guild ~= nil, chatAlerts = world.quiet ~= true,
		sellSoulbound = world.bag ~= nil, sellFood = world.bag ~= nil and not world.foodOff,
		lowGearPercent = world.lowGear, lowFoodPercent = world.lowFood }
	local said = {}
	ns.toolkit.Say = function(_, _, line, ...)
		local text = line.report:format(...)
		-- The chat window broke the row between a number and its coin, so every amount must be one unbroken piece.
		assert.is_nil(text:gsub("|W%d+c|w", ""):find("%dc"))
		said[#said + 1] = text:gsub("|W(%d+c)|w", "%1")
	end
	ns.toolkit.Print = function(_, text) said[#said + 1] = text:gsub("|W(%d+c)|w", "%1") end
	client.Fire("MERCHANT_SHOW")
	if world.handSale then
		After(1, function()
			world.money = world.money + world.handSale
			client.Fire("PLAYER_MONEY")
		end)
	end
	if world.closeAt then
		Run(world.closeAt)
		open = false
		client.Fire("MERCHANT_CLOSED")
		if world.reopenAt then
			Run(world.reopenAt - world.closeAt)
			open = true
			client.Fire("MERCHANT_SHOW")
		end
	end
	Run(10)
	for _, change in ipairs(world.again or {}) do
		open = false
		client.Fire("MERCHANT_CLOSED")
		open, world.money, cost = true, change.money or world.money, change.cost or cost
		client.Fire("MERCHANT_SHOW")
		Run(10)
	end
	assert.same({}, client.errors)
	return table.concat(said, " | "), table.concat(repairs, ","), world.money, sounds, Bag()
end

describe("a vendor visit", function()
	for _, case in ipairs({
		-- One gray with no price held the repair for the whole visit, and nothing was said.
		{ "repairs past junk that never sells", { money = 500, cost = 200, junk = { 0 } }, "Repaired your gear for 200c!", "purse", 300 },
		{ "repairs from the sale past junk that never sells", { money = 0, cost = 200, junk = { 250, 0 } },
			"Sold your junk for 250c! Repaired your gear for 200c!", "purse", 50 },
		-- The coin of anything sold by hand was called junk's.
		{ "says nothing of a hand sale while junk never sells", { money = 0, junk = { 0 }, handSale = 20 }, "", "", 20 },
		{ "says nothing of a hand sale when the window then closes", { money = 0, junk = { 0 }, handSale = 20, closeAt = 1.2 }, "", "", 20 },
		{ "counts only the junk after a hand sale and a close", { money = 500, cost = 200, junk = { 100 }, lag = 1.2, handSale = 20, closeAt = 1.25 },
			"Sold your junk for 100c! Repaired your gear for 200c!", "purse", 420 },
		-- The junk count reached 0 before the coin, so a repair the sale could pay was refused.
		{ "waits for the junk's coin", { money = 0, cost = 200, junk = { 100, 100, 100 } },
			"Sold your junk for 300c! Repaired your gear for 200c!", "purse", 100 },
		{ "counts the whole sale when the purse pays at once", { money = 500, cost = 200, junk = { 100, 100 } },
			"Sold your junk for 200c! Repaired your gear for 200c!", "purse", 500 },
		-- The guild bank's money reads 0 at a vendor, so the player paid.
		{ "lets the guild pay", { money = 500, cost = 200, guild = 1000 }, "Repaired your gear for 200c from guild funds!", "guild", 500 },
		{ "names the guild's part", { money = 500, cost = 200, guild = 150, junk = { 10 } },
			"Sold your junk for 10c! Repaired your gear for 200c, 150c of it from guild funds!", "guild", 460 },
		-- The line said the guild had repaired when the game had refused.
		{ "pays from the purse when the guild refuses", { money = 500, cost = 200, guild = "refuse" },
			"Repaired your gear for 200c!", "purse", 300 },
		{ "says so when nobody can pay", { money = 100, cost = 200, guild = "refuse" }, "Not enough coin for the 200c repair!", "", 100 },
		-- Every vendor said it again while the player was still short.
		{ "says once that the coin is short, then waits until it is enough",
			{ money = 109, cost = 173, again = { {}, { money = 150, cost = 180 }, { money = 200 } } },
			"Not enough coin for the 173c repair! | Repaired your gear for 180c!", "purse", 20 },
		{ "says it again for a later shortage", { money = 100, cost = 200, again = { { money = 300 }, { cost = 150 } } },
			"Not enough coin for the 200c repair! | Repaired your gear for 200c! | Not enough coin for the 150c repair!", "purse", 100 },
		{ "counts what sold before an early close", { money = 0, cost = 200, junk = { 100, 100 }, closeAt = 0.3 },
			"Sold your junk for 200c!", "", 200 },
		-- The count may stop with the window, and the sale still due was never named.
		{ "counts a sale answered after the close", { money = 0, junk = { 100 }, lag = 0.1, closeAt = 0.15 }, "Sold your junk for 100c!", "", 100 },
		-- A window closed before the game answered ended the visit, and the coin was never named.
		{ "counts a repair answered after the close", { money = 500, cost = 200, lag = 0.5, closeAt = 0.1 },
			"Repaired your gear for 200c!", "purse", 300 },
		-- A vendor opened again too soon dropped the sale still due and called the purse too small.
		{ "waits for the last visit when the vendor reopens", { money = 0, cost = 100, junk = { 100 }, lag = 0.1, closeAt = 0.25, reopenAt = 0.3 },
			"Sold your junk for 100c! | Repaired your gear for 100c!", "purse", 0 },
		-- The line had no switch.
		{ "stays silent with Show Chat Alerts off", { money = 500, cost = 200, quiet = true }, "", "purse", 300 },
	}) do
		it(case[1], function()
			local said, repairs, money, sounds = Visit(case[2])
			assert.same({ case[3], case[4], case[5] }, { said, repairs, money })
			-- A repair the game refused must not sound like one.
			assert.equal(repairs == "" and 0 or 1, sounds)
		end)
	end
end)

describe("old gear and food", function()
	local function Food(name, count) return { name = name, class = { 0, 5 }, level = 15, count = count } end
	local function Gear(name, level, says, stat)
		return { name = name, class = { 4, 1 }, slot = "INVTYPE_WAIST", level = level, says = says, stat = stat }
	end
	for _, case in ipairs({
		-- The wardrobe's answer said a druid can use an axe, so it never sold.
		{ "sells an axe a druid can never equip", { bag = { { name = "axe", class = { 2, 1 }, slot = "INVTYPE_2HWEAPON", never = true, level = 60 } } }, "" },
		-- A hunter's mail was "can't equip" until 40.
		{ "keeps mail a hunter will learn", { class = "HUNTER", level = 38,
			bag = { { name = "mail", class = { 4, 3 }, slot = "INVTYPE_CHEST", never = true, level = 45 } } }, "mail" },
		-- A Winter Hat has no stats, so it was no better than the hat worn.
		{ "keeps holiday clothes and tools", { bag = { Gear("hat", 1), { name = "pole", class = { 2, 20 }, slot = "INVTYPE_2HWEAPON", level = 10 } } }, "hat,pole" },
		-- The game gives an "Equip:" line no type, so gear with an effect sold as if it had none.
		{ "keeps gear with an effect", { bag = { Gear("belt", 20), Gear("girdle", 20, "Equip: Increased Fishing +5.", "ITEM_MOD_FISHING_SHORT") } }, "girdle" },
		-- Spell power is written as an "Equip:" line too, so old caster gear never sold.
		{ "sells gear whose only effect is a stat", { bag = { Gear("belt", 20, "Equip: Increases damage and healing done by magical spells and effects by up to 4.",
			"ITEM_MOD_SPELL_POWER_SHORT") } }, "" },
		{ "keeps gear with an effect the game gives no stat for", { bag = { Gear("belt", 20, "Equip: Increased Fishing +5.") } }, "belt" },
		{ "sells old gear with a magic resistance like any other", { bag = { Gear("frostbelt", 20, "+10 Frost Resistance", "RESISTANCE4_NAME") } }, "" },
		-- Gloves can hold an enchantment for mining or fishing.
		{ "keeps gear with an enchantment", { bag = { Gear("belt", 20), { name = "gloves", class = { 4, 1 }, slot = "INVTYPE_HAND", level = 20,
			says = "Fishing +2", enchanted = true } } }, "gloves" },
		-- A fishing hat worn with the pole is no measure for the helm in the bags.
		{ "keeps low gear while a fishing pole is in hand", { pole = true, bag = { Gear("helm", 20) } }, "helm" },
		-- A raw squid restores health too, and a cook would have lost it.
		{ "keeps a cooking ingredient", { bag = { Food("bread"), { name = "squid", class = { 0, 5 }, level = 15, reagent = true } } }, "squid" },
		-- A Gingerbread Cookie's spell is named Food, as plain food's is, so the cookie sold.
		{ "keeps food with a buff", { bag = { Food("bread"), { name = "cookie", class = { 0, 5 }, level = 10,
			eaten = " If you spend at least 10 seconds eating you will become well fed." } } }, "cookie" },
		{ "keeps food a quest asks for", { quest = "0/5 bread", bag = { Food("bread") } }, "bread" },
		-- The text reads "0/1  " until the game has loaded the item's name.
		{ "keeps food while a quest's item has no name yet", { quest = "0/1  ", bag = { Food("bread") } }, "bread" },
		-- The game leaves the quests under a collapsed header out of its list.
		{ "keeps food while a collapsed header hides a quest", { quest = "0/5 bread", folded = true, bag = { Food("bread") } }, "bread" },
		-- With all five held the quest counts as done until it is turned in, and the food for it sold.
		{ "keeps food held for a quest to turn in", { quest = "5/5 bread", done = true, bag = { Food("bread", 5) } }, "bread" },
		-- The game asks first when the item could still be traded to the group.
		{ "keeps gear that can still be traded", { bag = { { name = "axe", class = { 2, 1 }, slot = "INVTYPE_2HWEAPON", never = true, level = 60, trade = true } } }, "axe" },
		-- A working build judges for its log what an option that is off would sell.
		{ "sells nothing for an option that is off", { foodOff = true, bag = { Food("bread"), Gear("belt", 20) } }, "bread" },
		-- One slider moved both, so keeping more gear kept more old food too.
		{ "goes by each option's own slider", { lowGear = 50, lowFood = 90,
			bag = { { name = "bread", class = { 0, 5 }, level = 30 }, Gear("belt", 30) } }, "belt" },
		{ "keeps everything in a bag the player set to be ignored", { ignored = true, bag = { Food("bread") } }, "bread" },
	}) do
		it(case[1], function()
			case[2].money = 0
			assert.equal(case[3], (select(5, Visit(case[2]))))
		end)
	end

	-- A sale the vendor refused held the repair for the whole visit.
	it("repairs past a sale the vendor refuses", function()
		local bread = Food("bread")
		bread.refused = true
		assert.equal("Repaired your gear for 200c!", (Visit({ money = 500, cost = 200, bag = { bread } })))
	end)

	-- The repair ran on the first coin, and the rest sold with no line.
	it("waits for every sale before the repair", function()
		local bread, cheese = Food("bread"), Food("cheese")
		cheese.after = 1.2
		assert.equal("Repaired your gear for 20c! | Also sold item:1, item:2 for 20c.", (Visit({ money = 0, cost = 20, bag = { bread, cheese } })))
	end)

	-- Its coin was called junk's, and nothing said what to buy back.
	it("names what it sold apart from the junk", function()
		assert.equal("Sold your junk for 100c! | Also sold item:1x2 for 20c.", (Visit({ money = 0, junk = { 100 }, bag = { Food("bread", 2) } })))
	end)

	-- With no junk the repair waited for the bags to be read, and a window closed before that left the gear broken.
	it("repairs at once when the purse can pay", function()
		assert.equal("Repaired your gear for 200c!", (Visit({ money = 500, cost = 200, closeAt = 0.3, bag = { Food("bread") } })))
	end)

	-- Away from a vendor the same call eats the food or wears the gear.
	it("uses nothing when the window closes during the junk sale", function()
		local left, used = select(5, Visit({ money = 0, junk = { 100 }, closeAt = 0.3, bag = { Food("bread") } }))
		assert.same({ "bread", "" }, { left, used })
	end)
end)

describe("the vendor window", function()
	-- Deck, on a controller: left on Buyback and closed, it put the cursor on the backpack's icon with every bag change.
	it("hears the bags only while it is open", function()
		client.ClearFrames()
		local window = CreateFrame("Frame")
		function window:RegisterUnitEvent(event, unit) self.events[event] = unit end
		function window:IsEventRegistered(event) return self.events[event] ~= nil end
		-- Blizzard's own two, which fill the window and close the bags, must still run.
		local own = {}
		window:SetScript("OnShow", function() own[#own + 1] = "show" end)
		window:SetScript("OnHide", function() own[#own + 1] = "hide" end)
		window:RegisterEvent("BAG_UPDATE")
		window:RegisterUnitEvent("UNIT_INVENTORY_CHANGED", "player")
		rawset(_G, "MerchantFrame", window)
		rawset(_G, "LibStub", nil) -- the toolkit's core hooks the window once a session
		local ns = Load()
		ns.options = { enabled = true }
		window.scripts.OnShow(window)
		window.scripts.OnHide(window)
		assert.same({}, window.events)
		-- Turned off meanwhile, the next vendor's window must still hear them.
		ns.options.enabled = false
		window.scripts.OnShow(window)
		assert.same({ BAG_UPDATE = true, UNIT_INVENTORY_CHANGED = "player" }, window.events)
		assert.same({ "show", "hide", "show" }, own)
	end)
end)
