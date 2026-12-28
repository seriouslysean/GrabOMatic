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

-- One visit. world: money, cost, junk = { price, ... } (0 never sells), guild = what guild funds will pay ("refuse" for a
-- guild that pays nothing and repairs nothing), lag = the game's delay on every answer, closeAt, reopenAt, quiet,
-- handSale = the coin of something the player sells by hand after 1 second.
local function Visit(world)
	now, queue = 0, {}
	client.ClearFrames()
	client.errors = {}
	local open, cost, junk = true, world.cost or 0, #(world.junk or {})
	local repairs, lag, sounds = {}, world.lag or 0, 0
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
	ns.options = { enabled = true, sellJunk = true, repair = true, guildRepair = world.guild ~= nil, chatAlerts = world.quiet ~= true }
	local said = {}
	ns.toolkit.Say = function(_, _, line, ...)
		local text = line.report:format(...)
		-- The chat window broke the row between a number and its coin, so every amount must be one unbroken piece.
		assert.is_nil(text:gsub("|W%d+c|w", ""):find("%dc"))
		said[#said + 1] = text:gsub("|W(%d+c)|w", "%1")
	end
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
	assert.same({}, client.errors)
	return table.concat(said, " | "), table.concat(repairs, ","), world.money, sounds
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
