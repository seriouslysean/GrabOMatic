# Design

## Vendor visit

- On `MERCHANT_SHOW`, sell the junk, repair, then say one line.
- Repair at once when the purse already covers it. Wait for the junk's coin only when the repair needs it, or when guild funds are asked, so the purse shows who paid.
- Junk sells through `C_MerchantFrame.SellAllJunkItems`, Blizzard's Sell All Junk, with no cap. It skips a bag with Sell Junk checked under "Ignore this bag" in its menu (Deck, 2026-12-24 and 2026-12-27, build 71619; `ContainerFrame.lua`, `BagSlotFlags.ExcludeJunkSell`).
- The game answers a sale and a repair late, one event at a time. Look every 0.4 seconds; a step is over when a whole look saw no `PLAYER_MONEY` or `UPDATE_INVENTORY_DURABILITY`. A step with no answer at all gets five looks, so junk that never sells can't hold the repair.
- Listen for those two events only while an answer is due.
- The sale's value is the purse's gain since the window opened, with a repair paid meanwhile added back. It counts every bag and needs no item data loaded. It is 0 until the junk count drops, so something sold by hand while junk with no price is in the bags is not called junk. A closed window may stop that count, so the purse alone decides from then on, counted from the close when the junk had not dropped yet.
- Repair uses `RepairAllItems`, as Blizzard's Repair All button does (`Blizzard_UIPanels_Game/Mainline/MerchantFrame.xml`). It counts as done when `UPDATE_INVENTORY_DURABILITY` finds nothing left to repair, the event Blizzard's repair buttons wait for.
- Play the repair buttons' sound, `SOUNDKIT.ITEM_REPAIR`, when the repair is confirmed. Blizzard plays it on the click, before the answer.
- With Guild Bank Repair on, call `RepairAllItems(true)` whenever `CanGuildBankRepair()`, as Blizzard's guild button does. Never decide from `GetGuildBankMoney()`: it reads 0 until the guild bank has been opened (warcraft.wiki.gg). The guild's share is the part of the cost the purse did not lose.
- When the guild leaves a repair undone, pay from the purse. When the purse can't, repair nothing and say so.
- A window closed early starts nothing more. The line counts the answers already on their way. A vendor opened again meanwhile waits for them.
- Sell All Junk tested on the Deck, 2026-12-21, build 71542: one junk item sold and a 2s 44c repair paid from addon code, no block. On build 71619, 2026-12-23, 15 junk items sold in one visit and their coin came as one `PLAYER_MONEY`.

## Quest reward coin

- With two or more rewards to choose from, put a coin on the one a vendor pays the most for. It marks and never picks.
- Use Blizzard's coins for an auctioneer, the `Auctioneer` atlas, which Recipe Vacuum shows for a vendor. Blizzard's single coin on an item in a bag, `bags-junkcoin`, means junk (`Blizzard_UIPanels_Game/Mainline/ContainerFrame.xml`, `JunkIcon`).
- Draw it as Transmogocle draws its mark on the other top corner, at 14 px, 2 px over the corner, with a black outline. The quest log's icons are 30 px and a quest giver's 39 px (`Blizzard_ItemButton/Mainline/ItemButtonTemplate.xml`), so both marks fit on each.
- Count the whole stack. It changes the answer in 3 of 460 quests with a choice.
- When two or more pay the most, mark each. It happens in 5 of 460.
- When every choice pays the same, or none has a price, mark none. It happens in 101 of 460.
- A currency counts as 0, because no vendor buys it.
- Mark nothing until the game has every price, so the coin never moves from one reward to another.
- The counts are from cmangos/classic-db z2815, for quests whose rewards are all in Forever's item table (build 71619), priced from that table. Quests that are new in Forever are not in it.

## Closed vendor window

- Stop Blizzard's vendor window hearing `BAG_UPDATE` and `UNIT_INVENTORY_CHANGED` as it hides, and start both again as it shows.
- It hears them from load on and redraws while closed. Left on Buyback, each redraw calls `SmartNavigation:SelectTopLeftButton()`, which moves the controller's cursor in whatever window has it (`Blizzard_UIPanels_Game/Mainline/MerchantFrame.lua`, `MerchantFrame_UpdateBuybackInfo`). Seen on the Deck, 2026-12-26, build 71619: the cursor went to the backpack's icon after each of three disenchants.
- Blizzard stops `CURRENCY_DISPLAY_UPDATE` on the same window as a vendor closes (`MerchantFrame_MerchantClosed`).
- Use the window's own `OnShow` and `OnHide`, not the vendor events, so no bag change falls between. Its `OnShow` draws it before our hook runs, so nothing missed while closed is lost.
- Start `UNIT_INVENTORY_CHANGED` again for the player only, as Blizzard does.
- Stop nothing with Enable Grab-o-Matic off. A change of it made while the window is closed counts from the next vendor on, and the window hears both events there either way.
- Change no field of the window, so the tab it was left on stays as it is.
- No taint on the window's tab or items after its events were stopped and started, closed on either tab (Deck, 2026-12-26 and 2026-12-27, build 71619).

## Departs from Blizzard

- Sell All Junk with no question.
  - Blizzard's way: the button asks first, warning that sold junk can't be bought back (`SELL_ALL_JUNK_ITEMS_POPUP`, `Blizzard_UIPanels_Game/Mainline/MerchantFrame.lua`).
  - Ours: junk sells as the window opens. The tooltip carries the warning. Of 347 gray items with auction listings on one realm, 15 (4%) listed for 1g or more above their vendor price (auction house listings saved 2026-12-20).
  - Approved 2026-12-20.
  - Return when players lose junk they meant to keep.

## Known gaps

- Something bought or sold by hand before the line is said changes its amounts, the guild's share included. The purse is all the game gives to count from.
- A repair the game answers after more than about 2 seconds is made with no line and no sound. Waiting longer would hold back the line for every refused repair and unsellable gray.
- A click on Blizzard's Repair All before the game has answered ours plays the sound twice.
- An older version sells the junk of a player who turned that off in a newer one.
  - The toolkit sets a newer version's save aside and runs on the defaults, and selling is on by default.
  - No version can cause it yet. The first change of the save's number makes it real, for a player who then goes back a version.
  - The fix then: sell nothing while `ns.module.savedHeld`.
- A newly learned heirloom still redraws the closed vendor window (`HEIRLOOMS_UPDATED`, `MerchantFrame.lua`, `MerchantFrame_OnEvent`), and left on Buyback that moves the cursor. Build 71619 has no table of heirlooms to learn (`Heirloom`, wago.tools). A client that has one makes it real, and the fix is to stop that event too.

## Open in game

- Whether `RepairAllItems(true)` from addon code repairs with guild funds, and what a refusal looks like.
- Whether `|W` keeps an amount and its coin on one row in the chat window.
- Whether one gray with no value stops Sell All Junk on Forever (Stanzilla/WoWUIBugs#488). The repair runs either way.
- Whether the coin shows beside Transmogocle's mark at a quest giver and in the quest log, with a mouse and with a controller.
