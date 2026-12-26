-- Cleaning up the warbank: what does not belong there, which character's bank a material belongs in, sorting items into
-- the tabs set up for them, and the game's own tidy. Nothing is ever sold or deleted.
local oma = myToons
local warbank = oma.warbank

-- Forever has no warbank.
if not oma.client.hasWarbank then
    return
end

-- Consumables with no more than this many left are listed.
local FEW = 2
-- Anything in one of these TradeSkillMaster profiles is stock to sell, and is left alone.
local FLIP_PROFILES = { "Flipping", "Flipping Guide" }

local CLUTTER, REAGENTS, TABS, TIDY = "Warbank clutter", "Warbank reagents", "Warbank tabs", "Warbank tidy"
local ACCOUNT, CHARACTER = Enum.BankType.Account, Enum.BankType.Character
local FLAGS = Enum.BagSlotFlags
local POOR, UNCOMMON, EPIC, LEGENDARY, HEIRLOOM = 0, 2, 4, 5, 7
-- The game's item classes.
local CONSUMABLE, WEAPON, GEM, ARMOR, REAGENT, TRADE_GOODS, ENHANCEMENT = 0, 2, 3, 4, 5, 7, 8
local QUEST, KEY, BATTLE_PET, TOKEN = 12, 13, 17, 18
local NEVER_CLUTTER = { [QUEST] = true, [KEY] = true, [BATTLE_PET] = true, [TOKEN] = true }
local USED_UP = { [CONSUMABLE] = "consumable", [GEM] = "gem", [ENHANCEMENT] = "enhancement" }
local TIDY_SECONDS, TIDY_POLLS = 1, 60

-- Why the banks cannot be used now, or nil when they can.
function warbank.closedReason(banks)
    for _, bankType in ipairs(banks) do
        if not (C_Bank.CanViewBank(bankType) and C_Bank.CanUseBank(bankType)) then
            return bankType == ACCOUNT and "the warbank is not open" or "this character's bank is not open"
        end
    end
end

local function readItem(bag, slot)
    local info = C_Container.GetContainerItemInfo(bag, slot)
    if not info then
        return nil
    end
    local name, _, quality, _, minLevel, _, _, maxStack, equipLoc, icon, sellPrice, classID, subclassID, _, expansion, _, isReagent =
        C_Item.GetItemInfo(info.hyperlink)
    if not name then
        name, _, quality, _, minLevel, _, _, maxStack, equipLoc, icon, sellPrice, classID, subclassID, _, expansion, _, isReagent =
            C_Item.GetItemInfo(info.itemID)
    end
    local item = {
        bag = bag,
        slot = slot,
        itemID = info.itemID,
        link = info.hyperlink,
        count = info.stackCount,
        isLocked = info.isLocked,
        name = name or info.itemName,
    }
    if not name then
        -- The game does not have it yet; the page is drawn again once it does.
        C_Item.RequestLoadItemDataByID(info.itemID)
        item.isLoading = true
        return item
    end
    item.quality, item.minLevel, item.maxStack = info.quality or quality, minLevel, maxStack
    item.equipLoc, item.icon, item.sellPrice = equipLoc, icon, sellPrice
    item.classID, item.subclassID, item.expansion, item.isReagent = classID, subclassID, expansion, isReagent
    return item
end

-- Everything in a bank, in order. Asks the game for the tabs, because their numbers change between versions.
local function readBank(bankType)
    local items = {}
    for _, bag in ipairs(C_Bank.FetchPurchasedBankTabIDs(bankType)) do
        for slot = 1, C_Container.GetContainerNumSlots(bag) do
            local item = readItem(bag, slot)
            if item then
                table.insert(items, item)
            end
        end
    end
    return items
end

local flips

-- Read which items are for flipping from TradeSkillMaster's saved data, when that addon is there.
function warbank.flipsLoad()
    flips = {}
    for _, profile in ipairs(FLIP_PROFILES) do
        local items = TradeSkillMasterDB and TradeSkillMasterDB["p@" .. profile .. "@userData@items"]
        for itemString in pairs(type(items) == "table" and items or {}) do
            -- A variant has its details after the item's number; any variant counts.
            local itemID = tostring(itemString):match("^i:(%d+)")
            if itemID then
                flips[tonumber(itemID)] = true
            end
        end
    end
end

local function isFlip(item)
    if not flips then
        warbank.flipsLoad()
    end
    return flips[item.itemID] or false
end

local function isOld(item)
    return item.expansion < GetServerExpansionLevel()
end

local function expansionName(item)
    return _G["EXPANSION_NAME" .. item.expansion] or "an older expansion"
end

local function materialUse(item)
    return item.classID == TRADE_GOODS and warbank.materialUse(item.subclassID) or nil
end

-- The only character that can use a material, or nil. It belongs in that character's bank.
local function itemOwner(item)
    local use = materialUse(item)
    return use and use.owner
end

local function itemLevel(item)
    return C_Item.GetDetailedItemLevelInfo(item.link) or 0
end

-- Who should disenchant a piece of gear, or nil when it cannot be done.
local function itemEnchanter(item)
    local isGear = (item.classID == WEAPON or item.classID == ARMOR) and item.equipLoc ~= ""
    local isPlain = item.equipLoc == "INVTYPE_TABARD" or item.equipLoc == "INVTYPE_BODY"
    if not isGear or isPlain or item.quality < UNCOMMON or item.quality > EPIC or C_Item.IsCosmeticItem(item.link) then
        return nil
    end
    return warbank.enchanter()
end

-- The other character that has to come and take an item out, or nil when this one can.
local function itemWaitsFor(item)
    local character = itemOwner(item) or itemEnchanter(item)
    return character ~= oma:getCurrentCharacterKey() and character or nil
end

local function gearReason(item)
    if C_Item.IsCosmeticItem(item.link) then
        return nil
    end
    if isOld(item) then
        local isNew = not C_TransmogCollection.PlayerHasTransmogByItemInfo(item.link)
        return "gear from " .. expansionName(item) .. (isNew and "; look not collected" or "")
    end
    -- Other gear for lower levels is for alts still to come.
    if item.minLevel >= GetMaxLevelForPlayerExpansion() then
        return "no upgrade for anyone who can wear it"
    end
end

local function materialReason(item)
    local use = materialUse(item)
    if use then
        if use.shared then
            return nil
        elseif use.owner then
            return use.owner == oma:getCurrentCharacterKey() and "for your own bank: only you use it"
                or "for " .. use.owner .. "'s bank"
        end
        return "no character has " .. use.professions
    end
    return isOld(item) and "material from " .. expansionName(item) or nil
end

-- Why an item looks out of place, or nil when it does not. total is how many of it there are, and isExtra says a
-- better or equal copy is there too.
local function clutterReason(item, total, isExtra)
    if item.isLoading or item.equipLoc == "INVTYPE_TABARD" or NEVER_CLUTTER[item.classID] then
        return nil
    elseif item.quality == POOR then
        return "grey, only worth selling"
    elseif item.quality == HEIRLOOM then
        -- One in the collection can be made again at any time.
        return C_Heirloom.PlayerHasHeirloom(item.itemID) and "heirloom, in your collection" or nil
    elseif item.quality >= LEGENDARY then
        return nil
    end
    local isGear = (item.classID == WEAPON or item.classID == ARMOR) and item.equipLoc ~= ""
    -- Each copy can go to a different character, so they are all worth keeping while there are enough takers.
    local takers = isGear and warbank.gearTakers(item, itemLevel(item)) or 0
    if isExtra then
        return takers < total and "duplicate: you have " .. total or nil
    elseif isGear then
        return takers == 0 and gearReason(item) or nil
    elseif item.classID == TRADE_GOODS or item.classID == REAGENT or item.isReagent then
        return materialReason(item)
    elseif USED_UP[item.classID] then
        if isOld(item) then
            return USED_UP[item.classID] .. " from " .. expansionName(item)
        -- One gem or enhancement is all a piece of gear needs, so a few of those are not leftovers.
        elseif item.classID == CONSUMABLE and item.maxStack >= 20 and total <= FEW then
            return "only " .. total .. " left"
        end
    end
end

-- How many there are of each item, and which copy of those that do not stack is the one to keep.
local function countItems(items)
    local totals, best = {}, {}
    for _, item in ipairs(items) do
        totals[item.itemID] = (totals[item.itemID] or 0) + item.count
        if not item.isLoading and item.maxStack == 1 then
            local kept = best[item.itemID]
            if not kept or itemLevel(item) > itemLevel(kept) then
                best[item.itemID] = item
            end
        end
    end
    return totals, best
end

-- Stacks of the same item are one line; things that do not stack have a line each.
local function lineKey(item)
    if item.maxStack == 1 then
        return item.itemID .. "@" .. warbank.slotKey(item.bag, item.slot)
    end
    return tostring(item.itemID)
end

-- What looks out of place in the warbank, by reason and name. Also returns how many items are still loading, and how
-- many different ones were left out because they are for flipping.
function warbank.clutter()
    local items = readBank(ACCOUNT)
    local totals, best = countItems(items)
    local lines, byKey, loading = {}, {}, 0
    local leftOut, leftOutCount = {}, 0
    for _, item in ipairs(items) do
        if item.isLoading then
            loading = loading + 1
        end
        local isExtra = best[item.itemID] ~= nil and best[item.itemID] ~= item
        local reason = clutterReason(item, totals[item.itemID], isExtra)
        if reason and isFlip(item) then
            if not leftOut[item.itemID] then
                leftOut[item.itemID] = true
                leftOutCount = leftOutCount + 1
            end
        elseif reason then
            local key = lineKey(item)
            local line = byKey[key]
            if not line then
                line = { key = key, name = item.name, link = item.link, icon = item.icon, reason = reason }
                line.quality, line.count, line.value = item.quality, 0, 0
                line.waitsFor = itemWaitsFor(item)
                local enchanter = itemEnchanter(item)
                if enchanter then
                    local who = line.waitsFor and oma.db.characters[enchanter].name or "you"
                    line.isToDisenchant = true
                    -- Why it can go is still worth knowing: disenchanting loses a look that is not collected.
                    line.reason, line.note = "for " .. who .. " to disenchant", reason
                end
                byKey[key] = line
                table.insert(lines, line)
            end
            line.count = line.count + item.count
            line.value = line.value + (item.sellPrice * item.count)
        end
    end
    table.sort(lines, function(a, b)
        if a.reason ~= b.reason then
            return a.reason < b.reason
        elseif a.name ~= b.name then
            return a.name < b.name
        end
        return a.key < b.key
    end)
    return lines, loading, leftOutCount
end

local function moveMake(item, toBag, toSlot, swapped)
    return {
        fromBag = item.bag,
        fromSlot = item.slot,
        toBag = toBag,
        toSlot = toSlot,
        itemID = item.itemID,
        count = item.count,
        name = item.name,
        swappedID = swapped and swapped.itemID,
    }
end

local function freeBagSlot(isReagent)
    -- The reagent bag is number 5, after the ordinary ones.
    for bag = isReagent and 5 or 4, 0, -1 do
        local free, family = C_Container.GetContainerNumFreeSlots(bag)
        if free > 0 and (family == 0 or bag == 5) then
            return bag, C_Container.GetContainerFreeSlots(bag)[1]
        end
    end
end

-- What a tab was set up to hold. Tabs left out of the game's sorting are left alone here too.
local function readTabs(bankType)
    local tabs = {}
    for index, data in ipairs(C_Bank.FetchPurchasedBankTabData(bankType)) do
        local flags = data.depositFlags
        local function has(flag)
            return bit.band(flags, flag) ~= 0
        end
        if not has(FLAGS.DisableAutoSort) then
            local tab = { bag = data.ID, has = has }
            -- Names can be missing or the same, so the number is always given.
            local isNamed = data.name and data.name ~= ""
            tab.label = isNamed and data.name .. " (tab " .. index .. ")" or "tab " .. index
            tab.hasClass = has(FLAGS.ClassEquipment)
                or has(FLAGS.ClassConsumables)
                or has(FLAGS.ClassProfessionGoods)
                or has(FLAGS.ClassReagents)
                or has(FLAGS.ClassJunk)
                or has(FLAGS.ClassQuestItems)
            tab.hasExpansion = has(FLAGS.ExpansionCurrent) or has(FLAGS.ExpansionLegacy)
            table.insert(tabs, tab)
        end
    end
    return tabs
end

local function tabTakes(tab, item)
    local has, classID = tab.has, item.classID
    if tab.hasExpansion and not has(isOld(item) and FLAGS.ExpansionLegacy or FLAGS.ExpansionCurrent) then
        return false
    end
    return not tab.hasClass
        or (has(FLAGS.ClassJunk) and item.quality == POOR)
        or (has(FLAGS.ClassEquipment) and (classID == WEAPON or classID == ARMOR))
        or (has(FLAGS.ClassConsumables) and classID == CONSUMABLE)
        or (has(FLAGS.ClassProfessionGoods) and classID == TRADE_GOODS)
        or (has(FLAGS.ClassReagents) and item.isReagent)
        or (has(FLAGS.ClassQuestItems) and classID == QUEST)
        or false
end

-- The tabs an item should be in: those set up for it, or else those not set up for anything. Empty when there is no
-- better place than where it is.
local function wantedTabs(item, tabs)
    local setUp, open = {}, {}
    for _, tab in ipairs(tabs) do
        if not (tab.hasClass or tab.hasExpansion) then
            open[tab.bag] = true
        elseif tabTakes(tab, item) then
            setUp[tab.bag] = true
        end
    end
    return next(setUp) and setUp or open
end

local function freeSlotIn(wanted, tabs)
    for _, tab in ipairs(tabs) do
        if wanted[tab.bag] then
            local free = C_Container.GetContainerFreeSlots(tab.bag)
            if free and free[1] then
                return tab.bag, free[1]
            end
        end
    end
end

-- Take the lines whose keys are in ticked out of the warbank: a material only this character can use to its own bank,
-- and the rest to the bags. One only another character can use is left where it is.
function warbank.moveOut(ticked)
    local me = oma:getCurrentCharacterKey()
    warbank.moverStart(CLUTTER, "moved out", { ACCOUNT }, function(job)
        for _, item in ipairs(readBank(ACCOUNT)) do
            local isTicked = not item.isLoading and ticked[lineKey(item)] and not itemWaitsFor(item)
            if isTicked and not job.skip[warbank.slotKey(item.bag, item.slot)] then
                local bag, slot, problem
                if itemOwner(item) == me then
                    problem = warbank.closedReason({ CHARACTER })
                    if not problem then
                        local tabs = readTabs(CHARACTER)
                        bag, slot = freeSlotIn(wantedTabs(item, tabs), tabs)
                        problem = "this character's bank is full"
                    end
                else
                    bag, slot = freeBagSlot(item.isReagent)
                    problem = "your bags are full"
                end
                if bag then
                    return moveMake(item, bag, slot)
                end
                job.leftOver = problem or job.leftOver
            end
        end
    end)
end

-- Which tabs need more room, and for how much: "3 stacks did not fit in Herbs (tab 2)". Nil when everything fits.
local function describeFull(items, tabs)
    if #items == 0 then
        return nil
    end
    local labels = {}
    for _, tab in ipairs(tabs) do
        for _, item in ipairs(items) do
            if item.wanted[tab.bag] then
                table.insert(labels, tab.label)
                break
            end
        end
    end
    return #items .. (#items == 1 and " stack" or " stacks") .. " did not fit in " .. table.concat(labels, " or ")
end

function warbank.sortTabs()
    if warbank.closedReason({ ACCOUNT }) == nil then
        local isSetUp = false
        for _, tab in ipairs(readTabs(ACCOUNT)) do
            isSetUp = isSetUp or tab.hasClass or tab.hasExpansion
        end
        if not isSetUp then
            warbank.report(TABS, "skipped", "no tab is set up yet. Right-click one and choose what it holds")
            return
        end
    end
    warbank.moverStart(TABS, "moved to their tab", { ACCOUNT }, function(job)
        local tabs = readTabs(ACCOUNT)
        local isSorted, misplaced = {}, {}
        for _, tab in ipairs(tabs) do
            isSorted[tab.bag] = true
        end
        for _, item in ipairs(readBank(ACCOUNT)) do
            if not item.isLoading and isSorted[item.bag] and not job.skip[warbank.slotKey(item.bag, item.slot)] then
                item.wanted = wantedTabs(item, tabs)
                if next(item.wanted) and not item.wanted[item.bag] then
                    table.insert(misplaced, item)
                end
            end
        end
        local noRoom = {}
        for _, item in ipairs(misplaced) do
            local bag, slot = freeSlotIn(item.wanted, tabs)
            if bag then
                return moveMake(item, bag, slot)
            end
            -- That tab is full: change places with something that should not be there, best of all something that
            -- belongs where this one is.
            local swap
            for _, other in ipairs(misplaced) do
                if item.wanted[other.bag] and other.itemID ~= item.itemID and not other.isLocked then
                    if other.wanted[item.bag] then
                        swap = other
                        break
                    end
                    swap = swap or other
                end
            end
            if swap then
                return moveMake(item, swap.bag, swap.slot, swap)
            end
            table.insert(noRoom, item)
        end
        job.leftOver = describeFull(noRoom, tabs)
    end)
end

-- Materials more than one character can use go in the warbank, and those only this character can use in its own bank.
function warbank.reagents()
    local me = oma:getCurrentCharacterKey()
    warbank.moverStart(REAGENTS, "moved", { ACCOUNT, CHARACTER }, function(job)
        local function nextMove(from, to, wants, problem)
            local tabs = readTabs(to)
            for _, item in ipairs(readBank(from)) do
                local use = not item.isLoading and not isFlip(item) and materialUse(item)
                if use and wants(item, use) and not job.skip[warbank.slotKey(item.bag, item.slot)] then
                    local bag, slot = freeSlotIn(wantedTabs(item, tabs), tabs)
                    if bag then
                        return moveMake(item, bag, slot)
                    end
                    job.leftOver = problem
                end
            end
        end
        return nextMove(ACCOUNT, CHARACTER, function(_, use)
            return use.owner == me
        end, "this character's bank has no room for some") or nextMove(CHARACTER, ACCOUNT, function(item, use)
            local place = ItemLocation:CreateFromBagAndSlot(item.bag, item.slot)
            return use.shared and C_Bank.IsItemAllowedInBankType(ACCOUNT, place)
        end, "the warbank has no room for some")
    end)
end

-- What is where, as text, to see whether the game has changed anything. Also returns how many slots are used.
local function describeBank()
    local parts, used = {}, 0
    for _, bag in ipairs(C_Bank.FetchPurchasedBankTabIDs(ACCOUNT)) do
        for slot = 1, C_Container.GetContainerNumSlots(bag) do
            local info = C_Container.GetContainerItemInfo(bag, slot)
            used = used + (info and 1 or 0)
            table.insert(parts, info and info.itemID .. "x" .. info.stackCount or "-")
        end
    end
    return table.concat(parts, " "), used
end

local tidying = false

local function tidyFinish(result, detail)
    tidying = false
    warbank.report(TIDY, result, detail)
    warbank.changed()
end

-- The game's own clean up, which merges stacks. It cannot be undone, so the window asks first.
function warbank.tidy()
    local closed = warbank.closedReason({ ACCOUNT })
    if closed then
        warbank.report(TIDY, "failed", closed)
        return
    elseif tidying or warbank.isMoving() then
        oma:setStatus("Still moving; wait for that to finish")
        return
    elseif InCombatLockdown() then
        warbank.report(TIDY, "waiting", "in combat")
        C_Timer.After(TIDY_SECONDS, warbank.tidy)
        return
    end
    tidying = true
    local before, usedBefore = describeBank()
    local last, polls, quiet = before, 0, 0
    C_Container.SortBank(ACCOUNT)
    oma:setStatus("The game is tidying the warbank")
    local function look()
        if warbank.closedReason({ ACCOUNT }) then
            tidyFinish("failed", "the warbank was closed before it finished")
            return
        end
        local now, used = describeBank()
        polls, quiet = polls + 1, now == last and quiet + 1 or 0
        last = now
        -- Three looks without a change: it has finished, or had nothing to do.
        if quiet >= 3 then
            if now == before then
                tidyFinish("set", "nothing to tidy")
            else
                tidyFinish("done", "slots freed: " .. (usedBefore - used))
            end
        elseif polls >= TIDY_POLLS then
            tidyFinish("failed", "the game was still moving things after a minute")
        else
            C_Timer.After(TIDY_SECONDS, look)
        end
    end
    C_Timer.After(TIDY_SECONDS, look)
end

function warbank.isTidying()
    return tidying
end

local isDrawing = false

-- The game reports bank changes in bursts, so the page is drawn once for each.
function warbank.changed()
    local window = oma.window
    if isDrawing or not (window and window:IsShown() and window.currentPage == "warbank") then
        return
    end
    isDrawing = true
    C_Timer.After(0.1, function()
        isDrawing = false
        if window.currentPage == "warbank" then
            oma:refreshWindow()
        end
    end)
end

local events = CreateFrame("Frame")
events:RegisterEvent("BANKFRAME_OPENED")
events:RegisterEvent("BANKFRAME_CLOSED")
events:RegisterEvent("PLAYER_INTERACTION_MANAGER_FRAME_SHOW")
events:RegisterEvent("PLAYER_INTERACTION_MANAGER_FRAME_HIDE")
events:RegisterEvent("BAG_UPDATE_DELAYED")
events:RegisterEvent("BANK_TABS_CHANGED")
events:RegisterEvent("GET_ITEM_INFO_RECEIVED")
events:SetScript("OnEvent", function()
    warbank.changed()
end)
