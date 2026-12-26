local oma = myToons

-- Which action slots each bar's buttons use. The extra bars are not numbered in slot order.
local slotGroups = {
    { token = "ACTIONBUTTON", slotStart = 1 },
    { token = "MULTIACTIONBAR1BUTTON", slotStart = 61 },
    { token = "MULTIACTIONBAR2BUTTON", slotStart = 49 },
    { token = "MULTIACTIONBAR3BUTTON", slotStart = 25 },
    { token = "MULTIACTIONBAR4BUTTON", slotStart = 37 },
    { token = "MULTIACTIONBAR5BUTTON", slotStart = 145 },
    { token = "MULTIACTIONBAR6BUTTON", slotStart = 157 },
    { token = "MULTIACTIONBAR7BUTTON", slotStart = 169 },
}
local BUTTONS = 12

-- Names for actions the game does not name itself.
local ACTION_LABELS = {
    companion = "Mount",
    summonmount = "Mount",
    summonpet = "Pet",
    flyout = "Spell menu",
    macro = "Macro",
    item = "Item",
}

local function captureActionSlots(client)
    local actionSlots, buttonToKeys = {}, {}
    for _, group in ipairs(slotGroups) do
        for index = 1, BUTTONS do
            local slot = group.slotStart + index - 1
            local button = group.token .. index
            local actionType, actionID, actionSubType = GetActionInfo(slot)
            if actionType then
                actionSlots[slot] = {
                    actionType = actionType,
                    actionID = actionID,
                    actionSubType = actionSubType,
                    spellID = actionType == "spell" and actionID or nil,
                    spellName = actionType == "spell" and client.spellName(actionID) or GetActionText(slot),
                    icon = client.actionIcon(slot),
                }
            end

            local keys = { GetBindingKey(button) }
            if keys[1] then
                buttonToKeys[button] = keys
            end
        end
    end
    return actionSlots, buttonToKeys
end

local function buildSnapshotHash(snapshot)
    local parts = { tostring(snapshot.class), tostring(snapshot.specID) }
    if (snapshot.talentSet or 1) > 1 then
        table.insert(parts, "set" .. snapshot.talentSet)
    end
    for _, group in ipairs(slotGroups) do
        for index = 1, BUTTONS do
            local action = snapshot.actionSlots[group.slotStart + index - 1]
            local keys = snapshot.buttonToKeys[group.token .. index]
            if action or keys then
                -- A macro's id changes with the spell it is about to cast, so macros are told apart by name.
                local id = action and (action.actionType == "macro" and action.spellName or action.actionID)
                table.insert(parts, group.token .. index .. ":" .. tostring(id) .. ":" .. table.concat(keys or {}, ","))
            end
        end
    end
    return table.concat(parts, "|")
end

function oma:getCurrentTalentLoadoutID()
    -- Returns nil when the class talents API is unavailable for this client/version.
    if C_ClassTalents and C_ClassTalents.GetActiveConfigID then
        return C_ClassTalents.GetActiveConfigID()
    end

    return nil
end

-- Drops the oldest snapshots over the limit, but never the last one of a character's spec.
local function trimSnapshots(client, snapshots, limit)
    local isLast, seen = {}, {}
    for index = #snapshots, 1, -1 do
        local snapshot = snapshots[index]
        local owner = tostring(snapshot.character) .. "|" .. client.specKey(snapshot)
        isLast[snapshot] = not seen[owner]
        seen[owner] = true
    end

    local index = 1
    while #snapshots > limit and index <= #snapshots do
        if isLast[snapshots[index]] then
            index = index + 1
        else
            table.remove(snapshots, index)
        end
    end
end

-- Saves what is on each action button and the keys bound to it, when that has changed since last time.
function oma:captureKeybindingSnapshot()
    local characterKey = self:getCurrentCharacterKey()
    -- The game can hide what is on the bars during combat.
    if not characterKey or InCombatLockdown() then
        return
    end

    local specID, specName = self:getCurrentSpecInfo()
    local actionSlots, buttonToKeys = captureActionSlots(self.client)
    local snapshot = {
        ts = time(),
        character = characterKey,
        class = select(2, UnitClass("player")),
        specID = specID,
        specName = specName,
        talentLoadoutID = self:getCurrentTalentLoadoutID(),
        talentSet = self.client.talentSet(),
        talentTree = self.client.mainTalentTree(),
        actionSlots = actionSlots,
        buttonToKeys = buttonToKeys,
    }
    snapshot.hash = buildSnapshotHash(snapshot)

    local latest = self:getLatestKeybindSnapshot(characterKey)
    if latest and latest.hash == snapshot.hash then
        -- Talents can change without the bars changing, and are not always loaded at login.
        latest.talentSet = snapshot.talentSet
        latest.talentTree = snapshot.talentTree or latest.talentTree
        return
    end

    local keybinds = self.db.keybinds
    table.insert(keybinds.snapshots, snapshot)
    trimSnapshots(self.client, keybinds.snapshots, keybinds.maxSnapshots or self.keybindDefaultMaxSnapshots)

    self:log("INFO", string.format("event=keybind.scan char=%s spec=%s", characterKey, specName or "unknown"))
end

function oma:getLatestKeybindSnapshot(characterKey)
    local snapshots = self.db.keybinds.snapshots
    for index = #snapshots, 1, -1 do
        if snapshots[index].character == characterKey then
            return snapshots[index]
        end
    end
    return nil
end

-- The latest snapshot of each spec a character has been seen in, newest first.
function oma:getSpecSnapshots(characterKey)
    local snapshots, seen, result = self.db.keybinds.snapshots, {}, {}
    for index = #snapshots, 1, -1 do
        local snapshot = snapshots[index]
        if snapshot.character == characterKey and snapshot.actionSlots and snapshot.buttonToKeys then
            local specKey = self.client.specKey(snapshot)
            if not seen[specKey] then
                seen[specKey] = true
                table.insert(result, snapshot)
            end
        end
    end
    return result
end

local function describeAction(self, action)
    local client = self.client
    -- A macro that casts a spell reports that spell's id.
    local isSpell = action.actionType == "spell" or action.actionSubType == "spell"
    local name, icon = action.spellName, action.icon
    if action.actionType == "item" then
        name = client.itemInfo(action.actionID) or name
        icon = icon or client.itemIcon(action.actionID)
    elseif isSpell then
        icon = icon or client.spellIcon(action.actionID)
    end
    local isAbility = name ~= nil and (action.actionType == "spell" or action.actionType == "macro")
    name = name or ACTION_LABELS[action.actionType] or "Action"
    local castName = isSpell and action.actionType == "macro" and client.spellName(action.actionID) or nil
    return {
        name = name,
        icon = icon or client.unknownIcon,
        isMacro = action.actionType == "macro",
        isAbility = isAbility,
        -- Items, mounts and pets are all utility unless told otherwise.
        spellType = self:getSpellType(name, castName) or (not isAbility and "utility" or nil),
    }
end

-- What a snapshot has on each key, as key -> { name, icon, isMacro, isAbility, spellType }. Buttons are matched to
-- their slots here and not taken from the snapshot, because early ones were saved with the extra bars' slots mixed up.
function oma:getSnapshotKeys(snapshot)
    local result = {}
    for _, group in ipairs(slotGroups) do
        for index = 1, BUTTONS do
            local action = snapshot.actionSlots[group.slotStart + index - 1]
            if action and action.actionType then
                for _, key in ipairs(snapshot.buttonToKeys[group.token .. index] or {}) do
                    result[key] = describeAction(self, action)
                end
            end
        end
    end
    return result
end
