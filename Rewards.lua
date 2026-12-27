-- A coin on the quest reward that sells for the most, when there is a choice. It marks and never picks.
local _, ns = ...
local toolkit = ns.toolkit

-- Blizzard's coins for an auctioneer, which Recipe Vacuum shows for a vendor. The single coin Blizzard puts on an item in a
-- bag means junk, and a reward is not junk.
local COINS = "Auctioneer"
-- Drawn as Transmogocle's mark is on the other top corner, so the two look alike and leave each other room on both sizes
-- of reward icon.
local SIZE, OVERHANG = 14, 2
-- Four black copies one unit off each diagonal make the outline.
local OUTLINE = { { -1, -1 }, { 1, -1 }, { -1, 1 }, { 1, 1 } }

-- Each reward button's textures, kept here and never as a field on Blizzard's button.
local coins = setmetatable({}, { __mode = "k" })
local frame

local function NewCoin(button)
	local icon = button:CreateTexture(nil, "OVERLAY", nil, 7)
	icon:SetAtlas(COINS)
	icon:SetSize(SIZE, SIZE)
	-- A reward button is its icon and its name plate side by side.
	icon:SetPoint("TOPLEFT", button.Icon, "TOPLEFT", -OVERHANG, OVERHANG)
	local textures = { icon }
	for _, shift in ipairs(OUTLINE) do
		local shadow = button:CreateTexture(nil, "OVERLAY", nil, 6)
		shadow:SetAtlas(COINS)
		shadow:SetVertexColor(0, 0, 0)
		shadow:SetPoint("TOPLEFT", icon, "TOPLEFT", shift[1], shift[2])
		shadow:SetPoint("BOTTOMRIGHT", icon, "BOTTOMRIGHT", shift[1], shift[2])
		textures[#textures + 1] = shadow
	end
	return textures
end

local function SetCoin(button, shown)
	if not coins[button] then
		if not shown then return end
		coins[button] = NewCoin(button)
	end
	for _, texture in ipairs(coins[button]) do texture:SetShown(shown) end
end

-- What a vendor pays for the whole stack, 0 for a currency or an item no vendor buys. Nil while the game loads the item,
-- with the item's ID.
-- Choices are drawn first, so a button's place in the list is its choice's (Mainline/QuestInfo.lua, QuestInfo_ShowRewards).
local function Worth(button, choice)
	if button.objectType ~= "item" then return 0 end
	local count, itemID, _
	if QuestInfoFrame.questLog then
		_, _, count, _, _, itemID = GetQuestLogChoiceInfo(choice)
	else
		_, _, count, _, _, itemID = GetQuestItemInfo("choice", choice)
	end
	local price = itemID and select(11, C_Item.GetItemInfo(itemID))
	return price and price * count, itemID
end

-- The most any choice is worth, when another is worth less, and what each is worth. While a price is still to come there is
-- no most, so the coin never moves from one reward to another, and the last value is the item to wait for.
local function Best(buttons)
	local worth, most, least = {}, 0, math.huge
	for index, button in ipairs(buttons) do
		if button:IsShown() and button.type == "choice" then
			local value, itemID = Worth(button, index)
			if not value then return nil, worth, itemID end
			worth[index] = value
			most, least = math.max(most, value), math.min(least, value)
		end
	end
	return most > least and most or nil, worth
end

-- Writes a line in a working build only when it differs from the last, as Blizzard redraws a window again and again. A quest
-- with no choice gets one too: `offered` is the game's own count, so a choice this file missed shows as fewer `choices`.
local lastLine
local function LogRewards(worth, best, waiting)
	local list, questLog = table.concat(worth, ","), QuestInfoFrame.questLog == true
	local questID = questLog and C_QuestLog.GetSelectedQuest() or GetQuestID()
	local offered = questLog and GetNumQuestLogChoices(questID, true) or GetNumQuestChoices()
	local line = table.concat({ tostring(questID), offered, list, tostring(best), tostring(waiting), tostring(questLog) }, " ")
	if line == lastLine then return end
	lastLine = line
	ns.module.log.working("reward coin", "quest", questID, "offered", offered, "choices", #worth, "worth", list, "best", best,
		"marked", best ~= nil, "waiting", waiting, "quest_log", questLog)
end

local waitingFor -- the item whose price is still to come

local function MarkRewards()
	local rewardsFrame = QuestInfoFrame.rewardsFrame
	if not rewardsFrame:IsVisible() then return end
	local buttons = rewardsFrame.RewardButtons
	local best, worth
	waitingFor = nil
	if ns.options.enabled and ns.options.rewardCoin then
		best, worth, waitingFor = Best(buttons)
		if ns.module.log.WORKING then LogRewards(worth, best, waitingFor) end
	end
	for index, button in ipairs(buttons) do
		SetCoin(button, best ~= nil and worth[index] == best)
	end
	-- An item's data can arrive with no redraw of Blizzard's.
	if waitingFor then frame:RegisterEvent("GET_ITEM_INFO_RECEIVED") end
end
MarkRewards = toolkit:Timed(ns.module, "reward coin", MarkRewards)
ns.MarkRewards = MarkRewards

frame = toolkit:EventFrame(ns.module, {
	-- The game answers each item once. One that failed to load is not read again, as reading asks for it once more.
	GET_ITEM_INFO_RECEIVED = function(itemID, success)
		if waitingFor and itemID ~= waitingFor then return end
		frame:UnregisterEvent("GET_ITEM_INFO_RECEIVED")
		if success and waitingFor then MarkRewards() end
	end,
}, { later = { GET_ITEM_INFO_RECEIVED = true } })

-- Every quest panel draws its rewards through these two (Mainline/QuestFrame.lua and QuestMapFrame.lua). The quest log
-- draws them before it shows them.
hooksecurefunc("QuestInfo_Display", MarkRewards)
hooksecurefunc("QuestInfo_ShowRewards", MarkRewards)
QuestInfoRewardsFrame:HookScript("OnShow", MarkRewards)
MapQuestInfoRewardsFrame:HookScript("OnShow", MarkRewards)
