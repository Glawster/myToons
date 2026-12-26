local oma = myToons

local EQUIPMENT_DELAY = 4
local EQUIPMENT_ATTEMPTS = 5

local equipmentSlots = {
    { key = "HEAD", slotId = INVSLOT_HEAD },
    { key = "NECK", slotId = INVSLOT_NECK },
    { key = "SHOULDER", slotId = INVSLOT_SHOULDER },
    { key = "CHEST", slotId = INVSLOT_CHEST },
    { key = "WAIST", slotId = INVSLOT_WAIST },
    { key = "LEGS", slotId = INVSLOT_LEGS },
    { key = "FEET", slotId = INVSLOT_FEET },
    { key = "WRIST", slotId = INVSLOT_WRIST },
    { key = "HANDS", slotId = INVSLOT_HAND },
    { key = "FINGER1", slotId = INVSLOT_FINGER1 },
    { key = "FINGER2", slotId = INVSLOT_FINGER2 },
    { key = "TRINKET1", slotId = INVSLOT_TRINKET1 },
    { key = "TRINKET2", slotId = INVSLOT_TRINKET2 },
    { key = "BACK", slotId = INVSLOT_BACK },
    { key = "MAINHAND", slotId = INVSLOT_MAINHAND },
    { key = "OFFHAND", slotId = INVSLOT_OFFHAND },
}

-- Wands, bows and relics have a slot of their own on Forever.
if oma.client.isForever then
    table.insert(equipmentSlots, { key = "RANGED", slotId = INVSLOT_RANGED or 18 })
end

function oma:getCurrentSpecInfo()
    return self.client.specialization()
end

function oma:getCurrentProfessions(primaryOnly)
    local professions = {
        primary1 = nil,
        primary2 = nil,
        archaeology = nil,
        fishing = nil,
        cooking = nil,
        all = {},
    }

    local profession1, profession2, archaeology, fishing, cooking = self.client.professions()
    local indices = {
        primary1 = profession1,
        primary2 = profession2,
        archaeology = archaeology,
        fishing = fishing,
        cooking = cooking,
    }

    if primaryOnly then
        indices.archaeology = nil
        indices.fishing = nil
        indices.cooking = nil
    end

    for key, index in pairs(indices) do
        if index then
            local name, icon, skillLevel, maxSkillLevel, numAbilities, spellOffset, skillLine, skillModifier, specializationIndex, specializationOffset, skillLineName = GetProfessionInfo(index)

            local entry = {
                index = index,
                name = name,
                icon = icon,
                skillLevel = skillLevel,
                maxSkillLevel = maxSkillLevel,
                numAbilities = numAbilities,
                spellOffset = spellOffset,
                skillLine = skillLine,
                skillModifier = skillModifier,
                specializationIndex = specializationIndex,
                specializationOffset = specializationOffset,
                skillLineName = skillLineName,
            }

            professions[key] = entry
            table.insert(professions.all, entry)
        end
    end

    return professions
end

function oma:scanCurrentEquipment()
    local equipment = {}

    for _, entry in ipairs(equipmentSlots) do
        local itemLink = GetInventoryItemLink("player", entry.slotId)
        local itemID = GetInventoryItemID("player", entry.slotId)

        if itemLink or itemID then
            local itemName, _, _, itemLevel, _, itemType, itemSubType, _, itemEquipLoc = self.client.itemInfo(itemLink or itemID)

            equipment[entry.key] = {
                itemID = itemID,
                itemLink = itemLink,
                itemName = itemName,
                itemLevel = itemLevel,
                itemType = itemType,
                itemSubType = itemSubType,
                itemEquipLoc = itemEquipLoc,
                slotId = entry.slotId,
            }
        end
    end

    return equipment
end

-- Saves what is worn. Item levels stay as they were when the game has not loaded every item yet, which returns false.
local function recordEquipment(self, character)
    character.equipment = self:scanCurrentEquipment()
    local average, equipped = self.client.averageItemLevel(character.equipment)
    if not equipped or equipped <= 0 then
        return false
    end
    character.averageItemLevel, character.equippedItemLevel = average, equipped
    return true
end

-- Item details arrive some seconds after login, so the gear is read again until they are all there.
function oma:rescanEquipmentLater(attempt)
    attempt = attempt or 1
    C_Timer.After(EQUIPMENT_DELAY, function()
        local character = self.db.characters[self:getCurrentCharacterKey() or ""]
        if not character then
            return
        end
        if recordEquipment(self, character) then
            self:refreshWindow()
        elseif attempt < EQUIPMENT_ATTEMPTS then
            self:rescanEquipmentLater(attempt + 1)
        end
    end)
end

function oma:scanCurrentCharacter()
    local characterKey = self:getCurrentCharacterKey()

    if not characterKey then
        self:log("ERROR", "event=scan.failed reason=missing_character source=scanCurrentCharacter")
        return false, "Your character could not be identified."
    end

    local character = self.db.characters[characterKey] or {}
    local specID, specName = self:getCurrentSpecInfo()

    character.name, character.realm = self.client.playerIdentity()
    character.class = select(2, UnitClass("player"))
    character.level = UnitLevel("player") or 0
    character.specID = specID
    character.specName = specName
    recordEquipment(self, character)
    character.professions = self:getCurrentProfessions(true)
    character.lastLogin = time()
    character.lastScan = time()

    self.db.characters[characterKey] = character
    self:captureKeybindingSnapshot()

    local p1 = character.professions and character.professions.primary1 or nil
    local p2 = character.professions and character.professions.primary2 or nil
    local professionCount = 0
    if p1 then
        professionCount = professionCount + 1
    end
    if p2 then
        professionCount = professionCount + 1
    end
    local taskCount = #self:getTasksForCurrentCharacter()

    self:log(
        "INFO",
        string.format(
            "event=scan.complete char=%s ilvl=%s tasks=%d professions=%d source=scanCurrentCharacter",
            characterKey,
            tostring(character.equippedItemLevel or "unknown"),
            taskCount,
            professionCount
        )
    )
end
