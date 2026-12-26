local oma = myToons

oma.keyRows = {
    { "F1", "F2", "F3", "F4", "F5", "F6", "F7", "F8", "F9", "F10", "F11", "F12" },
    { "`", "1", "2", "3", "4", "5", "6", "7", "8", "9", "0", "-", "=" },
    { "Q", "W", "E", "R", "T", "Y", "U", "I", "O", "P" },
    { "A", "S", "D", "F", "G", "H", "J", "K", "L" },
    { "Z", "X", "C", "V", "B", "N", "M" },
}

-- The preferred layout from documentation/keybinding-consensus.md. Its reserved keys are left out: they hold no
-- abilities, so marking them says nothing.
oma.keyRoles = {
    { key = "assist", label = "Assist", keys = { "1" } },
    { key = "sustain", label = "Sustain", keys = { "2" } },
    { key = "rotation", label = "Rotation", keys = { "3", "4", "5", "6", "F1", "F2" } },
    { key = "offensive", label = "Offensive", keys = { "Q", "E", "R", "T", "Y", "U" } },
    { key = "interrupt", label = "Interrupt", keys = { "`" } },
    { key = "secondInterrupt", label = "Second interrupt", keys = { "F3" } },
    { key = "defensive", label = "Defensive", keys = { "F5", "F6", "F7" } },
    { key = "movement", label = "Movement", keys = { "F8" } },
}

local roleByKey = {}
for _, role in ipairs(oma.keyRoles) do
    for _, key in ipairs(role.keys) do
        roleByKey[key] = role
    end
end

function oma:getKeyRole(key)
    return roleByKey[key]
end

-- The specs of one character, in the same order each time.
local function describeSpecs(self, snapshots, class)
    local specs = {}
    for _, snapshot in ipairs(snapshots) do
        local name, icon = self.client.describeSpec(snapshot, class)
        table.insert(specs, {
            key = self.client.specKey(snapshot),
            name = name,
            icon = icon,
            savedAt = snapshot.ts or 0,
            snapshot = snapshot,
        })
    end
    table.sort(specs, function(a, b)
        return a.key < b.key
    end)
    return specs
end

-- Every character with saved keys: the one being played first, then the most recently saved. Each is in the spec it
-- was last seen in, except that chosenKey can be given another of its specs.
function oma:getKeyLayouts(chosenKey, chosenSpec)
    local currentKey = self:getCurrentCharacterKey()
    local layouts = {}
    for key, character in pairs(self.db.characters) do
        local snapshots = self:getSpecSnapshots(key)
        local snapshot = snapshots[1]
        if snapshot then
            local specs = describeSpecs(self, snapshots, character.class)
            local savedAt = snapshot.ts or 0
            for _, spec in ipairs(specs) do
                if key == chosenKey and spec.key == chosenSpec then
                    snapshot = spec.snapshot
                end
            end
            table.insert(layouts, {
                key = key,
                name = character.name or key,
                class = character.class,
                savedAt = savedAt,
                isCurrent = key == currentKey,
                specs = specs,
                specKey = self.client.specKey(snapshot),
                keys = self:getSnapshotKeys(snapshot),
                -- The earliest snapshots, which list slotToButton, never saved the first extra bar.
                isComplete = snapshot.slotToButton == nil or snapshot.slotLayout ~= nil,
            })
        end
    end
    table.sort(layouts, function(a, b)
        if a.isCurrent ~= b.isCurrent then
            return a.isCurrent
        elseif a.savedAt ~= b.savedAt then
            return a.savedAt > b.savedAt
        end
        return a.key < b.key
    end)
    return layouts
end

-- Abilities and macros that characters keep on different keys, the most widely shared first. Each has its keys, most
-- used first, with the names of the characters using them.
function oma:getMovedAbilities(layouts)
    local abilities = {}
    for _, layout in ipairs(layouts) do
        for key, action in pairs(layout.keys) do
            if action.isAbility then
                local ability = abilities[action.name]
                    or { name = action.name, icon = action.icon, spellType = action.spellType, keys = {}, users = {} }
                abilities[action.name] = ability
                ability.keys[key] = ability.keys[key] or {}
                table.insert(ability.keys[key], layout.name)
                ability.users[layout.key] = true
            end
        end
    end

    local moved = {}
    for _, ability in pairs(abilities) do
        local users, places = 0, {}
        for _ in pairs(ability.users) do
            users = users + 1
        end
        local sharedByAll = false
        for key, names in pairs(ability.keys) do
            table.insert(places, { key = key, names = names })
            sharedByAll = sharedByAll or #names == users
        end
        -- A second key on one character is fine as long as everyone shares one.
        if users > 1 and not sharedByAll then
            table.sort(places, function(a, b)
                if #a.names ~= #b.names then
                    return #a.names > #b.names
                end
                return a.key < b.key
            end)
            table.insert(moved, {
                name = ability.name,
                icon = ability.icon,
                spellType = ability.spellType,
                users = users,
                places = places,
            })
        end
    end
    table.sort(moved, function(a, b)
        if a.users ~= b.users then
            return a.users > b.users
        end
        return a.name < b.name
    end)
    return moved
end

local keyOrder = {}
for _, row in ipairs(oma.keyRows) do
    for _, key in ipairs(row) do
        table.insert(keyOrder, key)
    end
end

-- Whether an action passes a filter: nil lets everything through, "unsorted" those without a type.
function oma:matchesSpellType(action, filter)
    return filter == nil or (action.spellType or "unsorted") == filter
end

-- Where every character keeps one type of spell. A character without any still has an entry, with no key.
function oma:getSpellTypeUses(layouts, filter)
    local uses = {}
    for _, layout in ipairs(layouts) do
        local found = false
        for _, prefix in ipairs({ "", "SHIFT-", "CTRL-", "ALT-" }) do
            for _, base in ipairs(keyOrder) do
                local action = layout.keys[prefix .. base]
                if action and self:matchesSpellType(action, filter) then
                    table.insert(uses, { layout = layout, action = action, key = prefix .. base })
                    found = true
                end
            end
        end
        if not found then
            table.insert(uses, { layout = layout })
        end
    end
    return uses
end

-- Types of spell with a home in the preferred layout, best key first. A second interrupt key is only for characters
-- with a second interrupt; the others are interchangeable.
local HOMES = {
    { spellType = "interrupt", keys = { "`", "F3" }, inOrder = true },
    { spellType = "defensive", keys = { "F5", "F6", "F7" } },
    { spellType = "movement", keys = { "F8" } },
}

-- Spells outside their part of the layout, each with a home key that is not already used by its own type. Spells
-- beyond the number of home keys are left alone, as are characters whose bars are only partly known.
function oma:getLayoutAdvice(layout)
    local advice = {}
    if not layout.isComplete then
        return advice
    end

    for _, home in ipairs(HOMES) do
        local uses, names, count = {}, {}, 0
        for _, use in ipairs(self:getSpellTypeUses({ layout }, home.spellType)) do
            if use.action and use.action.isAbility then
                table.insert(uses, use)
                if not names[use.action.name] then
                    names[use.action.name] = true
                    count = count + 1
                end
            end
        end

        local settled, free = {}, {}
        for index, key in ipairs(home.keys) do
            if not home.inOrder or index <= count then
                local action = layout.keys[key]
                if action and action.isAbility and action.spellType == home.spellType then
                    settled[action.name] = true
                else
                    table.insert(free, key)
                end
            end
        end

        for _, use in ipairs(uses) do
            if free[1] and not settled[use.action.name] then
                settled[use.action.name] = true
                table.insert(advice, {
                    name = use.action.name,
                    icon = use.action.icon,
                    spellType = home.spellType,
                    key = use.key,
                    suggestedKey = table.remove(free, 1),
                })
            end
        end
    end
    return advice
end
