-- Which of your characters can use a crafting material, from the professions saved when each one was scanned.
local oma = myToons
local warbank = oma.warbank

-- The professions that use each kind of trade goods, by the game's subclass and skill line numbers. Kinds that any
-- profession may use, such as elemental, are left out: nothing certain can be said about them.
local ALCHEMY, BLACKSMITHING, COOKING, ENCHANTING, ENGINEERING = 171, 164, 185, 333, 202
local INSCRIPTION, JEWELCRAFTING, LEATHERWORKING, TAILORING = 773, 755, 165, 197
local USED_BY = {
    [1] = { ENGINEERING }, -- parts
    [4] = { JEWELCRAFTING },
    [5] = { TAILORING }, -- cloth
    [6] = { LEATHERWORKING }, -- leather
    [7] = { BLACKSMITHING, ENGINEERING, JEWELCRAFTING }, -- metal and stone
    [8] = { COOKING },
    [9] = { ALCHEMY, INSCRIPTION }, -- herbs
    [12] = { ENCHANTING },
    [16] = { INSCRIPTION },
}
local NAMES = {
    [ALCHEMY] = "Alchemy",
    [BLACKSMITHING] = "Blacksmithing",
    [COOKING] = "Cooking",
    [ENCHANTING] = "Enchanting",
    [ENGINEERING] = "Engineering",
    [INSCRIPTION] = "Inscription",
    [JEWELCRAFTING] = "Jewelcrafting",
    [LEATHERWORKING] = "Leatherworking",
    [TAILORING] = "Tailoring",
}

-- Every known character's professions, as { [character] = { [skillLine] = skill level } }.
local function knownProfessions()
    local known = {}
    local current = oma:getCurrentCharacterKey()
    for key, character in pairs(oma.db.characters) do
        -- This character may have learned or dropped one since it was last scanned.
        local professions = key == current and oma:getCurrentProfessions(true) or character.professions
        if professions then
            known[key] = {}
            for _, slot in ipairs({ "primary1", "primary2" }) do
                local skillLine = professions[slot] and professions[slot].skillLine
                if skillLine then
                    known[key][skillLine] = professions[slot].skillLevel or 0
                end
            end
        end
    end
    return known
end

-- Every character with Enchanting, the most skilled first.
function warbank.enchanters()
    local skills, keys = {}, {}
    for key, lines in pairs(knownProfessions()) do
        if lines[ENCHANTING] then
            skills[key] = lines[ENCHANTING]
            table.insert(keys, key)
        end
    end
    table.sort(keys, function(a, b)
        if skills[a] ~= skills[b] then
            return skills[a] > skills[b]
        end
        return a < b
    end)
    return keys
end

-- The character who gets the gear to disenchant: the one chosen on the Settings page, or else the most skilled. Nil when
-- nobody has Enchanting. Also returns whether it was chosen.
function warbank.enchanter()
    local keys = warbank.enchanters()
    for _, key in ipairs(keys) do
        if key == oma.db.settings.enchanter then
            return key, true
        end
    end
    return keys[1], false
end

-- Choose the next enchanter in turn, going back to the most skilled after the last. Returns who it is now.
function warbank.nextEnchanter()
    local keys = warbank.enchanters()
    local current, isChosen = warbank.enchanter()
    local nextIndex = 1
    for index, key in ipairs(keys) do
        if isChosen and key == current then
            nextIndex = index + 1
        end
    end
    oma.db.settings.enchanter = keys[nextIndex]
    return warbank.enchanter()
end

function warbank.professionsKnown()
    local count = 0
    for _ in pairs(knownProfessions()) do
        count = count + 1
    end
    return count
end

-- Who can use a kind of trade goods: shared (more than one character), owner (the only one) or neither, with the
-- professions in words. Nil when the kind does not say which professions use it.
function warbank.materialUse(subclassID)
    local professions = USED_BY[subclassID]
    if not professions then
        return nil
    end
    local words, users = {}, {}
    local known = knownProfessions()
    for _, skillLine in ipairs(professions) do
        table.insert(words, NAMES[skillLine])
        for character, lines in pairs(known) do
            if lines[skillLine] then
                users[character] = true
            end
        end
    end
    local use = { professions = table.concat(words, " or ") }
    local owner = next(users)
    -- Every character can learn Cooking, so its ingredients are always shared.
    use.shared = professions[1] == COOKING or (owner ~= nil and next(users, owner) ~= nil)
    use.owner = not use.shared and owner or nil
    return use
end
