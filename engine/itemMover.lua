-- Moves items between the bank and the bags, one at a time. Each move is read back from the game before the next one
-- starts, and can be put back afterwards.
local oma = myToons
local warbank = {}
oma.warbank = warbank

local POLL_SECONDS = 0.2
local WAIT_SECONDS = 1
-- How often to look for an item at its new place before giving up on it.
local MAX_POLLS = 25
-- The game refusing this many moves in a row means something is wrong, so stop.
local MAX_FAILED = 3

local job
local lastWaiting

-- Report how something went, in the log and the window's status line. undo adds an Undo button.
function warbank.report(what, result, detail, undo)
    local waiting = result == "waiting" and what .. detail or nil
    -- Waiting is checked every second, but is worth saying once.
    if waiting and waiting == lastWaiting then
        return
    end
    lastWaiting = waiting
    local text = what .. ": " .. detail
    oma:log(
        result == "failed" and "ERROR" or "INFO",
        string.format(
            'event=warbank.%s char=%s text="%s"',
            result,
            oma:getCurrentCharacterKey() or "unknown",
            (text:gsub('"', "'"))
        )
    )
    oma:setStatus(text, result == "failed", undo)
end

function warbank.isMoving()
    return job ~= nil
end

function warbank.slotKey(bag, slot)
    return bag .. ":" .. slot
end

local function plural(count)
    return count .. (count == 1 and " stack" or " stacks")
end

-- reason says why it stopped early, or is nil when there was nothing left to move.
local function finish(reason)
    local ended = job
    job = nil
    local moved = #ended.moved
    reason = reason or ended.problem or ended.leftOver
    local result, detail = "done", plural(moved) .. " " .. ended.verb
    if reason then
        result, detail = "failed", moved > 0 and detail .. ", but " .. reason or reason
    elseif moved == 0 then
        result, detail = "set", "nothing to move"
    end
    local undo = moved > 0 and not ended.isUndo and function()
        warbank.moverUndo(ended)
    end
    warbank.report(ended.what, result, detail, undo or nil)
    warbank.changed()
end

local step

local function later(seconds, run)
    local current = job
    C_Timer.After(seconds, function()
        if job == current then
            run()
        end
    end)
end

local function moveFailed(move)
    job.skip[warbank.slotKey(move.fromBag, move.fromSlot)] = true
    job.failed = job.failed + 1
    job.problem = "the game did not move " .. move.name
    if job.failed >= MAX_FAILED then
        finish()
    else
        step()
    end
end

local function check(move, polls)
    local there = C_Container.GetContainerItemInfo(move.toBag, move.toSlot)
    local left = C_Container.GetContainerItemInfo(move.fromBag, move.fromSlot)
    local arrived = there and there.itemID == move.itemID and there.stackCount == move.count and not there.isLocked
    if arrived and not (left and left.isLocked) then
        job.failed = 0
        table.insert(job.moved, move)
        oma:setStatus(job.what .. ": " .. plural(#job.moved) .. " so far")
        step()
    elseif polls >= MAX_POLLS then
        moveFailed(move)
    else
        later(POLL_SECONDS, function()
            check(move, polls + 1)
        end)
    end
end

function step()
    local closed = warbank.closedReason(job.banks)
    if closed then
        finish(closed)
        return
    end
    local wait = InCombatLockdown() and "in combat" or GetCursorInfo() and "you are holding something"
    if wait then
        warbank.report(job.what, "waiting", wait)
        later(WAIT_SECONDS, step)
        return
    end
    -- Room can appear as things move, so what does not fit is worked out afresh each time.
    job.leftOver = nil
    local move = job.next(job)
    if not move then
        finish()
        return
    end
    -- The plan is made from what is there now, but look once more: this is the player's own property.
    local item = C_Container.GetContainerItemInfo(move.fromBag, move.fromSlot)
    if not item or item.itemID ~= move.itemID or item.isLocked then
        moveFailed(move)
        return
    end
    C_Container.PickupContainerItem(move.fromBag, move.fromSlot)
    C_Container.PickupContainerItem(move.toBag, move.toSlot)
    -- Still held means it was refused; this puts it back.
    if GetCursorInfo() then
        ClearCursor()
    end
    later(POLL_SECONDS, function()
        check(move, 1)
    end)
end

-- what names the job in the log and verb what happens to a stack ("moved to your bags"). banks lists the bank types it
-- needs open. next(job) returns the next move, or nil when done; it must leave out the slots in job.skip, and may set
-- job.leftOver to say why something is staying where it is. Returns false when something is still being moved.
function warbank.moverStart(what, verb, banks, next, isUndo)
    if job then
        oma:setStatus("Still moving; wait for that to finish")
        return false
    end
    job = { what = what, verb = verb, banks = banks, next = next, isUndo = isUndo, moved = {}, skip = {}, failed = 0 }
    step()
    return true
end

-- Put everything a job moved back where it was, last move first, so that swaps come out right.
function warbank.moverUndo(ended)
    local index = #ended.moved + 1
    warbank.moverStart(ended.what, "put back", ended.banks, function(current)
        while index > 1 do
            index = index - 1
            local move = ended.moved[index]
            local item = C_Container.GetContainerItemInfo(move.toBag, move.toSlot)
            local there = C_Container.GetContainerItemInfo(move.fromBag, move.fromSlot)
            -- What the item was swapped with has to be there still; anything else would be moved by surprise.
            if item and item.itemID == move.itemID and (there and there.itemID) == move.swappedID then
                return {
                    fromBag = move.toBag,
                    fromSlot = move.toSlot,
                    toBag = move.fromBag,
                    toSlot = move.fromSlot,
                    itemID = move.itemID,
                    count = item.stackCount,
                    name = move.name,
                }
            end
            current.problem = "some had been moved since"
        end
    end, true)
end
