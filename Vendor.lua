local _, ns = ...
local toolkit = ns.toolkit

-- One vendor visit: the junk is sold, then what the player has outgrown (Goods.lua), everything is repaired, then the gauntlet
-- speaks once. The game answers a sale and a repair with purse and durability events, any number in any order, so a step is
-- over when a whole look sees none.
local LOOK_SECONDS = 0.4
-- How many quiet looks a step gets when the game has not answered it at all: a slow answer, or none to come, as for
-- junk with no price.
local PATIENT_LOOKS = 5

local visit, frame
-- Whether the player was told their coin falls short. It is said once, not at every vendor, until a repair is paid or due no more.
local toldShort = false

-- |W keeps an amount and its coin on one row of the chat window, as Blizzard's bag does (ContainerFrame.lua).
local function Money(amount)
	return "|W" .. GetMoneyString(amount, true) .. "|w"
end

-- What the repair costs now, 0 when it is off, done or not offered here.
local function RepairCost()
	if not (ns.options.repair and CanMerchantRepair()) then return 0 end
	local cost, canRepair = GetRepairAllCost()
	return canRepair and cost or 0
end

-- What a repair confirmed during this sale took from the purse.
local function RepairPaid(sale)
	return visit.mended and not sale.mendedBefore and visit.cost or 0
end

-- Whether nothing of the sale has left the bags yet.
local function Untouched(sale)
	if sale.goods then return #ns.SoldGoods(sale.goods) == 0 end
	return C_MerchantFrame.GetNumJunkItems() >= sale.junk
end

-- A sale's coin, counted from the purse: the price of every item the vendor really took, from any bag.
-- A repair paid during the sale is added back. Until something has left the bags the purse's gain is something else, sold by
-- hand. A closed window may stop the junk count, so the purse alone decides from then on.
local function Coin(sale)
	if not sale then return 0 end
	if sale.coin then return sale.coin end
	if not visit.closed and Untouched(sale) then return 0 end
	return math.max(0, GetMoney() - sale.startMoney + RepairPaid(sale))
end

-- Whether the game still owes an answer. Each of the goods is known by its slot; the junk is only a count and a purse.
local function Unanswered(sale)
	return Coin(sale) == 0 or (sale.goods and #ns.SoldGoods(sale.goods) < #sale.goods)
end

local function StartSale(sale)
	sale.startMoney, sale.mendedBefore = GetMoney(), visit.mended
	visit.selling, visit.looks = sale, 0
end

-- What the guild paid: the part of the cost the purse did not lose.
local function GuildShare()
	if not visit.guild then return 0 end
	return math.min(visit.cost, math.max(0, visit.cost - (visit.beforeRepair - GetMoney())))
end

-- The repair's outcome: its line's key and coin arguments, or nil when nothing was repaired or tried.
local function RepairOutcome()
	if visit.short then
		if toldShort then return nil end
		toldShort = true
		return "short", Money(visit.short)
	end
	if not visit.mended then return nil end
	local cost, guild = visit.cost, GuildShare()
	if guild >= cost then return "repairedGuild", Money(cost) end
	if guild > 0 then return "repairedSplit", Money(cost), Money(guild) end
	return "repaired", Money(cost)
end

-- The goods by name and link, so a wrong sale can be bought back, and their coin.
local function GoodsSold()
	local coin = Coin(visit.goodsSale)
	if coin == 0 then return nil end
	local names = {}
	for _, item in ipairs(ns.SoldGoods(visit.goodsSale.goods)) do
		names[#names + 1] = item.count > 1 and item.link .. "x" .. item.count or item.link
	end
	if #names == 0 then return nil end
	return table.concat(names, ", "), Money(coin)
end

local function Speak()
	if not ns.options.chatAlerts then return end
	local voice, sold = ns.voice, Coin(visit.junkSale)
	local key, first, second = RepairOutcome()
	if sold > 0 and key then
		key = "sold" .. key:sub(1, 1):upper() .. key:sub(2)
		toolkit:Say(ns.module, voice[key], Money(sold), first, second)
	elseif sold > 0 then
		toolkit:Say(ns.module, voice.sold, Money(sold))
	elseif key then
		toolkit:Say(ns.module, voice[key], first, second)
	end
	local names, coin = GoodsSold()
	if not names then return end
	if sold > 0 or key then
		toolkit:Print(ns.L["Also sold %s for %s."]:format(names, coin))
	else
		toolkit:Say(ns.module, voice.goods, names, coin)
	end
end

-- For the log: how many items were put up, the price of those that left the bags, and how many stayed.
local function GoodsLeft()
	if not visit.goodsSale then return nil end
	local goods, due = visit.goodsSale.goods, 0
	local sold = ns.SoldGoods(goods)
	for _, item in ipairs(sold) do due = due + item.price * item.count end
	return #goods, due, #goods - #sold
end

local Look, StopLooking, Start

-- The game's answers are only listened for while one is due.
local function Listen()
	frame:RegisterEvent("PLAYER_MONEY")
	frame:RegisterEvent("UPDATE_INVENTORY_DURABILITY")
end

local function Finish()
	frame:UnregisterEvent("PLAYER_MONEY")
	frame:UnregisterEvent("UPDATE_INVENTORY_DURABILITY")
	StopLooking()
	if ns.module.log.BETA then
		local asked, due, left = GoodsLeft()
		ns.module.log.beta("settle", "sold", Coin(visit.junkSale), "goods", Coin(visit.goodsSale), "goods_asked", asked,
			"goods_due", due, "goods_left", left, "money", GetMoney(), "cost", visit.cost, "mended", visit.mended, "short", visit.short,
			"closed", visit.closed, "looks", visit.looks, "junk_left", (C_MerchantFrame.GetNumJunkItems()))
	end
	Speak()
	local reopened = visit.reopened
	if visit.mended then toldShort = false end
	visit = nil
	if reopened then Start() end
end

-- Asks for the repair. It counts as done only when the game says so (UPDATE_INVENTORY_DURABILITY).
local function Repair(cost, guild)
	if ns.module.log.BETA then
		ns.module.log.beta("repair", "guild", guild, "cost", cost, "money", GetMoney(),
			"guild_allowed", GetGuildBankWithdrawMoney(), "guild_bank", (GetGuildBankMoney()))
	end
	visit.asked, visit.guild = true, visit.guild or guild
	visit.cost, visit.beforeRepair = visit.cost or cost, visit.beforeRepair or GetMoney()
	visit.looks = 0
	Listen()
	RepairAllItems(guild)
	Look()
end

-- Guild funds are asked first and the game decides, as with Blizzard's guild repair button: the bank's money reads 0 until
-- the bank has been opened, so it can't tell. What the guild leaves unpaid comes from the purse.
local function NextStep()
	if visit.selling then
		visit.selling.coin, visit.selling = Coin(visit.selling), nil
	end
	-- The goods sell once the junk is in, so each has its own coin.
	if ns.SellsGoods() and not visit.closed and not visit.goodsAsked then
		visit.goodsAsked = true
		local goods = ns.FindGoods()
		if #goods > 0 then
			visit.goodsSale = { goods = goods }
			StartSale(visit.goodsSale)
			Listen()
			ns.SellGoods(goods)
			return Look()
		end
	end
	local cost = not (visit.closed or visit.mended) and RepairCost() or 0
	if cost > 0 then
		if not visit.asked and ns.options.guildRepair and CanGuildBankRepair() then return Repair(cost, true) end
		if GetMoney() < cost then
			visit.short = cost
		elseif not visit.askedPurse then
			visit.askedPurse = true
			return Repair(cost, false)
		end
	end
	Finish()
end

Look, StopLooking = toolkit:Coalesce(ns.module, function()
	if not visit then return end
	if visit.moved then
		visit.moved = false
		return Look()
	end
	visit.looks = visit.looks + 1
	local unanswered = (visit.asked and not visit.mended) or (visit.selling and Unanswered(visit.selling))
	if unanswered and visit.looks < PATIENT_LOOKS then return Look() end
	NextStep()
end, LOOK_SECONDS, "vendor look")

function Start()
	if not ns.options.enabled then return end
	local junk = ns.options.sellJunk and C_MerchantFrame.IsSellAllJunkEnabled() and C_MerchantFrame.GetNumJunkItems() or 0
	visit = { looks = 0 }
	-- Mended elsewhere, so the next shortage is a new one.
	if CanMerchantRepair() and RepairCost() == 0 then toldShort = false end
	if junk == 0 and not ns.SellsGoods() then return NextStep() end
	local money = GetMoney()
	if junk > 0 then
		visit.junkSale = { junk = junk }
		StartSale(visit.junkSale)
		ns.module.log.working("sell", "junk", junk, "money", money)
		Listen()
		C_MerchantFrame.SellAllJunkItems()
	end
	-- The bags are read a look later, not in the frame that opens the window.
	Look()
	-- The repair waits for a sale's coin only when it needs it. Guild funds wait too, so the purse shows who paid.
	local cost = RepairCost()
	if cost > 0 and money >= cost and not (ns.options.guildRepair and CanGuildBankRepair()) then
		visit.askedPurse = true
		Repair(cost, false)
	end
end

local handlers = {}

-- A vendor opened while the last visit's answers are still due starts once they are in, so none is lost or asked twice.
function handlers.MERCHANT_SHOW()
	if visit then
		visit.reopened = true
	else
		Start()
	end
end

function handlers.PLAYER_MONEY()
	if not visit then return end
	visit.moved = true
	if ns.module.log.WORKING and visit.selling then
		local now = GetTime()
		local _, due, left = GoodsLeft()
		ns.module.log.working("sale progress", "money", GetMoney(), "gap_s", now - (visit.lastMoney or now), "goods_due", due,
			"goods_left", (left))
		visit.lastMoney = now
	end
end

-- After the window closes the cost reads 0, so an answer that late counts as the repair.
function handlers.UPDATE_INVENTORY_DURABILITY()
	if not (visit and visit.asked) then return end
	visit.moved = true
	local mended = RepairCost() == 0
	-- Blizzard's repair buttons play this as they are clicked; here nobody clicks, so it waits for the repair.
	if mended and not visit.mended then PlaySound(SOUNDKIT.ITEM_REPAIR) end
	visit.mended = mended
end

-- A window closed early starts nothing more; the answers already on their way are still counted.
function handlers.MERCHANT_CLOSED()
	if not visit then return end
	if visit.selling and not visit.closed then ns.module.log.working("closed mid sale", "money", (GetMoney())) end
	-- What the purse gained before anything left the bags was sold by hand, so the sale is counted from here.
	if visit.selling and not visit.closed and Untouched(visit.selling) then
		visit.selling.startMoney = GetMoney() + RepairPaid(visit.selling)
	end
	visit.closed, visit.reopened = true, nil
end

frame = toolkit:EventFrame(ns.module, handlers, { later = { PLAYER_MONEY = true, UPDATE_INVENTORY_DURABILITY = true } })

-- Left on Buyback, the closed vendor window would move the controller's cursor with every bag change.
toolkit:QuietVendor(ns.module, function() return ns.options.enabled end)
