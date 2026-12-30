# Design

## The job

- Sell junk and what the player has outgrown, repair their gear, and show which quest reward a vendor pays the most for.
- Leave out what the player already knows or owns. Recipe Vacuum answers that for recipes and Transmogocle for looks.

## Vendor visit

- On `MERCHANT_SHOW`, sell the junk, then old gear and food when those options are on, repair, then say one line, and a plain second one when old items sold too.
- Repair at once when the purse already covers it. Wait for the junk's coin only when the repair needs it, or when guild funds are asked, so the purse shows who paid.
- Junk sells through `C_MerchantFrame.SellAllJunkItems`, Blizzard's Sell All Junk, with no cap. It skips a bag with Sell Junk checked under "Ignore this bag" in its menu (Deck, 2026-12-24 and 2026-12-27, build 71619; `ContainerFrame.lua`, `BagSlotFlags.ExcludeJunkSell`).
- The game answers a sale and a repair late, one event at a time. Look every 0.4 seconds; a step is over when a whole look saw no `PLAYER_MONEY` or `UPDATE_INVENTORY_DURABILITY`. A step with no answer at all gets five looks, so junk that never sells can't hold the repair.
- Listen for those two events only while an answer is due.
- The sale's value is the purse's gain since the window opened, with a repair paid meanwhile added back. It counts every bag and needs no item data loaded. It is 0 until the junk count drops, so something sold by hand while junk with no price is in the bags is not called junk. A closed window may stop that count, so the purse alone decides from then on, counted from the close when the junk had not dropped yet.
- Repair uses `RepairAllItems`, as Blizzard's Repair All button does (`Blizzard_UIPanels_Game/Mainline/MerchantFrame.xml`). It counts as done when `UPDATE_INVENTORY_DURABILITY` finds nothing left to repair, the event Blizzard's repair buttons wait for.
- Play the repair buttons' sound, `SOUNDKIT.ITEM_REPAIR`, when the repair is confirmed. Blizzard plays it on the click, before the answer.
- With Guild Bank Repair on, call `RepairAllItems(true)` whenever `CanGuildBankRepair()`, as Blizzard's guild button does. Never decide from `GetGuildBankMoney()`: it reads 0 until the guild bank has been opened (warcraft.wiki.gg). The guild's share is the part of the cost the purse did not lose.
- When the guild leaves a repair undone, pay from the purse. When the purse can't, repair nothing and say so once. Later vendors stay quiet about it until the coin covers the repair, which then runs and is named. A login or reload starts over.
- A window closed early starts nothing more. The line counts the answers already on their way. A vendor opened again meanwhile waits for them.
- Sell All Junk tested on the Deck, 2026-12-21, build 71542: one junk item sold and a 2s 44c repair paid from addon code, no block. On build 71619, 2026-12-23, 15 junk items sold in one visit and their coin came as one `PLAYER_MONEY`.

## Old gear and food

Two options, each off until turned on, because no question is asked first. Each has its own slider, Low Gear Level and Low Food & Drink Level, grayed out while its option is off.

- Sell at most 12 items a visit, the size of the vendor's buyback, so each can be bought back. The next 12 sell at the next visit.
- Sell after the junk's coin is in, so each sale has its own amount. A repair the purse can pay for runs at once, and one it can't waits for both sales' coin. A sale the vendor refuses holds that repair for about 2 seconds.
- Read the bags 0.4 seconds after the window opens, so the work isn't in the frame that opens it.
- Sell with `C_Container.UseContainerItem`, as a right click does. It works from addon code (Deck, 2026-12-25, build 71619). Away from a vendor it would wear or eat the item, so check that the vendor is still open before each.
- Never sell quest items and quest starters, equipment set pieces, items with a refund or trade timer, items with no price, or anything in a bag with "Sell Junk" checked under "Ignore this bag".
- Keep an item the game has not loaded yet. The next visit reads it again.

**Soulbound gear** sells for one of two reasons. A character who knows Disenchant keeps uncommon and better gear.

- **Never equips.** The tooltip's equip line says the type is not valid (`isValidItemType`, as Blizzard's Trading Post reads it, `Blizzard_PerksProgram/Blizzard_PerksProgramElements.lua`), and the class can never learn the type.
  - The game answers for now only: a hunter learns mail at 40. So `LEARNS` lists what each class can ever learn, from the client's SkillLineAbility and SpellEquippedItems tables, build 71619.
  - Ruled out: `PlayerCanCollectSource`. It said yes to a two-handed axe for a druid (item 274929, Deck, 2026-12-21).
  - Selling it still teaches its look (Transmogocle `docs/design.md`).
- **Low.** Its item level is under Low Gear Level's percent of the piece worn in its slot. With two slots, compare with the lower of the two, and keep it while one is empty.
  - A magic resistance is a stat like any other, so old gear with one sells. Pieces saved for a raid are near the level worn while gearing up for it, and an equipment set keeps them after that.
  - Left out: item sets, trinkets, fishing poles and other tools, and anything with an enchantment or an effect on use, on equip or on hit, because item level doesn't say what those are worth. Item level 1 is left out too: it is clothes, such as a Winter Hat.
  - With a fishing pole in hand nothing is low, because a pole and a fishing hat are no measure for a weapon and a helm.
  - Forever writes some plain stats, such as spell power and attack power, as an "Equip:" line. Those lines have no type and are known by `ITEM_SPELL_TRIGGER_ONEQUIP`, while an effect's line has `ItemSpellTriggerOnEquip` (Deck, 2026-12-25 to 2026-12-28, build 71619). A piece whose every such line is a stat in `EQUIP_STATS` can sell. Fishing and other skills are stats too, but not in that list, so they are kept.
  - Known gap: `C_Item.GetItemStats` has not been seen in game on Forever. If it gives nothing, or other names, the piece is kept.

Three bound weapons work as a crafter's tool from the bag, and nothing the game tells an addon says so: `TOOLS` lists them, from the client's ItemSparse table, build 71619. They are always kept.

**Food and drink** sell when their item level is under Low Food & Drink Level's percent of the character's level.

- Only plain food and drink. All 134 share one use text for food and one for drink, but for the numbers, and food that makes the player well fed adds words to it (client data, build 71619). So compare the text with the first plain food's, and no language needs its own check.
  - Ruled out: the use spell's name. Gingerbread Cookie makes the player well fed, and its spell is named Food like a plain one's.
- Keep what the game marks as a crafting reagent, though it can be eaten raw. It doesn't mark what a vendor sells, such as Ice Cold Milk for Egg Nog, so that sells.
- Keep food a quest in the log names, until the quest is turned in. A quest under a collapsed header is left out of the game's list, so while one is hidden all food is kept.
- Conjured food and water have no price, so no vendor takes them.

**Both sliders** go from 50 to 90% and start at 90%.

- Plain food's item level is 5, 15, 25, 35, 45 and 55, for level 1, 5, 15, 25, 35 and 45. At 95% it would sell the best a level 58 to 60 character can eat. At 90% it never does.
- Checked against what one player sold by hand over 221 vendor visits on four characters (Deck, 2026-12-25 to 2026-12-28). At 90% it picks 20 pieces of gear, all 20 sold by hand and none worn again. It picks 14 kinds of food and drink: 9 were sold by hand, and 5 left the bags in a way the log doesn't show.
- At 80% it picks 15 pieces of gear and 11 kinds of food, at 50% 8 and 8.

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

- Keep Blizzard's vendor window from redrawing while it is closed, with the toolkit's `QuietVendor` ([rules.md](https://github.com/seriouslysean/JigBoltgripToolkit/blob/main/docs/rules.md) and [game.md](https://github.com/seriouslysean/JigBoltgripToolkit/blob/main/docs/game.md), "Bags"). Seen on the Deck, 2026-12-26, build 71619: closed on Buyback, it put the cursor on the backpack's icon after each of three disenchants.
- Ask for it only with Enable Grab-o-Matic on. A change made while the window is closed counts from the next vendor on.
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
- Food goes by level alone, so it can sell the last the character carries. At 90% it would have sold 13 Refreshing Spring Water that a level 6 character used up.
- Something bought back sells again at the next visit. A bag with "Sell Junk" checked under "Ignore this bag" keeps it, and so does an equipment set.
- A lower set carried for another role sells unless it is saved as an equipment set.
- A newly learned heirloom still redraws the closed vendor window (`HEIRLOOMS_UPDATED`, `MerchantFrame.lua`, `MerchantFrame_OnEvent`), and left on Buyback that moves the cursor. Build 71619 has no table of heirlooms to learn (`Heirloom`, wago.tools). A client that has one makes it real, and the fix is to stop that event too.

## Open in game

- Whether `RepairAllItems(true)` from addon code repairs with guild funds, and what a refusal looks like.
- Whether `|W` keeps an amount and its coin on one row in the chat window.
- Whether one gray with no value stops Sell All Junk on Forever (Stanzilla/WoWUIBugs#488). The repair runs either way.
- Whether 12 sales in one frame all go through.
- Whether both sliders gray out with their option and work with a controller.
- Whether the coin shows beside Transmogocle's mark at a quest giver and in the quest log, with a mouse and with a controller.
