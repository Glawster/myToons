local oma = myToons

-- Every specialization a class has, to show which ones still need a keybind scan.
oma.classSpecs = {
    DEATHKNIGHT = { "Blood", "Frost", "Unholy" },
    DEMONHUNTER = { "Havoc", "Vengeance" },
    DRUID = { "Balance", "Feral", "Guardian", "Restoration" },
    EVOKER = { "Augmentation", "Devastation", "Preservation" },
    HUNTER = { "Beast Mastery", "Marksmanship", "Survival" },
    MAGE = { "Arcane", "Fire", "Frost" },
    MONK = { "Brewmaster", "Mistweaver", "Windwalker" },
    PALADIN = { "Holy", "Protection", "Retribution" },
    PRIEST = { "Discipline", "Holy", "Shadow" },
    ROGUE = { "Assassination", "Outlaw", "Subtlety" },
    SHAMAN = { "Elemental", "Enhancement", "Restoration" },
    WARLOCK = { "Affliction", "Demonology", "Destruction" },
    WARRIOR = { "Arms", "Fury", "Protection" },
}

local function keybindSnapshots()
    return oma.db.keybinds and oma.db.keybinds.snapshots or {}
end

-- The class's specializations with whether each has a keybind scan. Forever has none, so it gives an empty list.
function oma:getSpecScans(characterKey, class)
    local scanned = {}
    for _, snapshot in ipairs(keybindSnapshots()) do
        if snapshot.character == characterKey and snapshot.specName then
            scanned[snapshot.specName] = true
        end
    end

    local specs = {}
    if self.client.hasSpecializations then
        for _, name in ipairs(self.classSpecs[class] or {}) do
            table.insert(specs, { name = name, scanned = scanned[name] == true })
        end
    end
    return specs
end

local sortValues = {
    name = function(row)
        return row.name:lower()
    end,
    server = function(row)
        return row.server
    end,
    level = function(row)
        return row.level
    end,
    itemLevel = function(row)
        return row.itemLevel
    end,
    openTasks = function(row)
        return row.openTasks
    end,
    lastScan = function(row)
        return row.lastScan
    end,
}

-- One row for each tracked character, sorted by the given column and then by name.
function oma:getCharacterRows(sortKey, descending)
    local currentKey = self:getCurrentCharacterKey()
    local openTasks = {}
    for _, task in pairs(self.db.tasks) do
        if task.character and not task.completed then
            openTasks[task.character] = (openTasks[task.character] or 0) + 1
        end
    end

    local rows = {}
    for key, character in pairs(self.db.characters) do
        table.insert(rows, {
            key = key,
            character = character,
            isCurrent = key == currentKey,
            name = character.name or key,
            class = character.class,
            server = self.format.server(character) or "-",
            level = character.level or 0,
            itemLevel = tonumber(character.equippedItemLevel or character.averageItemLevel) or 0,
            openTasks = openTasks[key] or 0,
            lastScan = character.lastScan or 0,
        })
    end

    local value = sortValues[sortKey] or sortValues.name
    table.sort(rows, function(a, b)
        local left, right = value(a), value(b)
        if left ~= right then
            if descending then
                return left > right
            end
            return left < right
        end
        return a.key < b.key
    end)
    return rows
end
