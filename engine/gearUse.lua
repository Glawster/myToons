-- Which of your characters would be better off wearing a piece of gear, from what each one wore when last scanned.
local oma = myToons
local warbank = oma.warbank

-- A character this many levels short of being able to wear something will get there soon enough to keep it.
local LEVELS_SHORT = 10

local WEAPON, ARMOR = 2, 4

local function set(...)
    local result = {}
    for _, value in ipairs({ ... }) do
        result[value] = true
    end
    return result
end

-- The game's weapon subclasses: 0 and 1 axes, 2 bows, 3 guns, 4 and 5 maces, 6 polearms, 7 and 8 swords, 9 warglaives,
-- 10 staves, 13 fist weapons, 15 daggers, 18 crossbows, 19 wands. Of each pair the second is two-handed.
local WEAPONS = {
    DEATHKNIGHT = set(0, 1, 4, 5, 6, 7, 8),
    DEMONHUNTER = set(0, 7, 9, 13, 15),
    DRUID = set(4, 5, 6, 10, 13, 15),
    EVOKER = set(0, 1, 4, 5, 7, 8, 10, 13, 15),
    HUNTER = set(0, 1, 2, 3, 6, 7, 8, 10, 13, 15, 18),
    MAGE = set(7, 10, 15, 19),
    MONK = set(0, 4, 6, 7, 10, 13),
    PALADIN = set(0, 1, 4, 5, 6, 7, 8),
    PRIEST = set(4, 10, 15, 19),
    ROGUE = set(0, 4, 7, 13, 15),
    SHAMAN = set(0, 1, 4, 5, 10, 13, 15),
    WARLOCK = set(7, 10, 15, 19),
    WARRIOR = set(0, 1, 4, 5, 6, 7, 8, 10, 13, 15),
}
-- And its armour subclasses.
local CLOTH, LEATHER, MAIL, PLATE, SHIELD = 1, 2, 3, 4, 6
local ARMOR_KIND = {
    DEATHKNIGHT = PLATE,
    DEMONHUNTER = LEATHER,
    DRUID = LEATHER,
    EVOKER = MAIL,
    HUNTER = MAIL,
    MAGE = CLOTH,
    MONK = LEATHER,
    PALADIN = PLATE,
    PRIEST = CLOTH,
    ROGUE = LEATHER,
    SHAMAN = MAIL,
    WARLOCK = CLOTH,
    WARRIOR = PLATE,
}
local SHIELDS = set("PALADIN", "SHAMAN", "WARRIOR")

-- Where each kind of gear is worn, by the names character scans use.
local SLOTS = {
    INVTYPE_HEAD = { "HEAD" },
    INVTYPE_NECK = { "NECK" },
    INVTYPE_SHOULDER = { "SHOULDER" },
    INVTYPE_CHEST = { "CHEST" },
    INVTYPE_ROBE = { "CHEST" },
    INVTYPE_WAIST = { "WAIST" },
    INVTYPE_LEGS = { "LEGS" },
    INVTYPE_FEET = { "FEET" },
    INVTYPE_WRIST = { "WRIST" },
    INVTYPE_HAND = { "HANDS" },
    INVTYPE_FINGER = { "FINGER1", "FINGER2" },
    INVTYPE_TRINKET = { "TRINKET1", "TRINKET2" },
    INVTYPE_CLOAK = { "BACK" },
    INVTYPE_WEAPON = { "MAINHAND", "OFFHAND" },
    INVTYPE_2HWEAPON = { "MAINHAND" },
    INVTYPE_WEAPONMAINHAND = { "MAINHAND" },
    INVTYPE_RANGED = { "MAINHAND" },
    INVTYPE_RANGEDRIGHT = { "MAINHAND" },
    INVTYPE_WEAPONOFFHAND = { "OFFHAND" },
    INVTYPE_SHIELD = { "OFFHAND" },
    INVTYPE_HOLDABLE = { "OFFHAND" },
}

local function canWear(class, item)
    if not class or not WEAPONS[class] then
        return false
    elseif item.classID == WEAPON then
        return WEAPONS[class][item.subclassID] or false
    elseif item.classID ~= ARMOR then
        return false
    elseif item.subclassID == SHIELD then
        return SHIELDS[class] or false
    end
    -- Cloaks count as cloth, but everyone wears them. Rings, necks and trinkets have no kind.
    local isForAll = item.equipLoc == "INVTYPE_CLOAK" or item.subclassID < CLOTH or item.subclassID > PLATE
    return isForAll or item.subclassID == ARMOR_KIND[class]
end

-- The item level of the weakest thing worn where an item would go. An empty or unscanned slot counts as the character's
-- average, because a two-hander leaves the other hand empty. Nil when nothing is known.
local function wornLevel(character, equipment, equipLoc)
    local lowest
    for _, slot in ipairs(SLOTS[equipLoc] or {}) do
        local worn = equipment and equipment[slot]
        local level = worn and (worn.itemLink and C_Item.GetDetailedItemLevelInfo(worn.itemLink) or worn.itemLevel)
        if level and (not lowest or level < lowest) then
            lowest = level
        end
    end
    return lowest or character.equippedItemLevel
end

-- How many characters could wear an item, now or soon, and would be better off with it. level is its item level.
function warbank.gearTakers(item, level)
    local current, takers = oma:getCurrentCharacterKey(), 0
    for key, character in pairs(oma.db.characters) do
        local characterLevel = character.level or 0
        if canWear(character.class, item) and characterLevel >= item.minLevel - LEVELS_SHORT then
            local equipment = key == current and oma:scanCurrentEquipment() or character.equipment
            local worn = wornLevel(character, equipment, item.equipLoc)
            -- Not knowing what someone wears is no reason to give up something they could use.
            if not worn or level > worn then
                takers = takers + 1
            end
        end
    end
    return takers
end
