local client = myToons.client

-- Forever has no specializations. It has three talent trees and, from level 40, a second set of talents, so there a
-- "spec" is one of the two sets, named after the tree holding most of its points.
local ICONS = "Interface\\Icons\\"

-- Trees from left to right.
local TREES = {
    WARRIOR = {
        { name = "Arms", icon = "Ability_Rogue_Eviscerate" },
        { name = "Fury", icon = "Ability_Warrior_InnerRage" },
        { name = "Protection", icon = "Ability_Warrior_DefensiveStance" },
    },
    PALADIN = {
        { name = "Holy", icon = "Spell_Holy_HolyBolt" },
        { name = "Protection", icon = "Spell_Holy_DevotionAura" },
        { name = "Retribution", icon = "Spell_Holy_AuraOfLight" },
    },
    HUNTER = {
        { name = "Beast Mastery", icon = "Ability_Hunter_BeastTaming" },
        { name = "Marksmanship", icon = "Ability_Marksmanship" },
        { name = "Survival", icon = "Ability_Hunter_SwiftStrike" },
    },
    ROGUE = {
        { name = "Assassination", icon = "Ability_Rogue_Eviscerate" },
        { name = "Combat", icon = "Ability_BackStab" },
        { name = "Subtlety", icon = "Ability_Stealth" },
    },
    PRIEST = {
        { name = "Discipline", icon = "Spell_Holy_WordFortitude" },
        { name = "Holy", icon = "Spell_Holy_HolyBolt" },
        { name = "Shadow", icon = "Spell_Shadow_ShadowWordPain" },
    },
    SHAMAN = {
        { name = "Elemental", icon = "Spell_Nature_Lightning" },
        { name = "Enhancement", icon = "Spell_Nature_LightningShield" },
        { name = "Restoration", icon = "Spell_Nature_MagicImmunity" },
    },
    MAGE = {
        { name = "Arcane", icon = "Spell_Holy_MagicalSentry" },
        { name = "Fire", icon = "Spell_Fire_FireBolt02" },
        { name = "Frost", icon = "Spell_Frost_FrostBolt02" },
    },
    WARLOCK = {
        { name = "Affliction", icon = "Spell_Shadow_DeathCoil" },
        { name = "Demonology", icon = "Spell_Shadow_Metamorphosis" },
        { name = "Destruction", icon = "Spell_Shadow_RainOfFire" },
    },
    DRUID = {
        { name = "Balance", icon = "Spell_Nature_StarFall" },
        { name = "Feral", icon = "Ability_Racial_BearForm" },
        { name = "Restoration", icon = "Spell_Nature_HealingTouch" },
    },
}

-- The game gives one large tree. Its three parts sit side by side with a wide gap between them, and a few unused
-- talents lie far below or off on their own.
local PART_GAP = 1500
local TREE_HEIGHT = 4200
local SMALLEST_PART = 3

client.specEvent = client.isForever and "ACTIVE_TALENT_GROUP_CHANGED" or "PLAYER_SPECIALIZATION_CHANGED"

-- Which set of talents is in use: 1 or 2 on Forever, nil on retail.
function client.talentSet()
    if not client.isForever then
        return nil
    end
    local api = C_SpecializationInfo or {}
    local getCount = GetNumSpecGroups or api.GetNumSpecGroups
    local getActive = api.GetActiveSpecGroup or GetActiveSpecGroup
    local count = getCount and client.readable(getCount()) or 1
    return count > 1 and getActive and client.readable(getActive()) or 1
end

local function readTalents()
    local configID = C_ClassTalents and C_ClassTalents.GetActiveConfigID and C_ClassTalents.GetActiveConfigID()
    local config = configID and C_Traits and C_Traits.GetConfigInfo(configID)
    local treeID = config and config.treeIDs and config.treeIDs[1]
    local talents, top = {}, math.huge
    for _, nodeID in ipairs(treeID and C_Traits.GetTreeNodes(treeID) or {}) do
        local node = C_Traits.GetNodeInfo(configID, nodeID)
        local x, y = node and client.readable(node.posX), node and client.readable(node.posY)
        if x and y and node.isVisible ~= false then
            table.insert(talents, { x = x, y = y, points = client.readable(node.currentRank) or 0 })
            top = math.min(top, y)
        end
    end
    return talents, top
end

-- The tree with the most points on Forever, counted from the left. Nil without points, or when the talents are not
-- laid out as expected.
function client.mainTalentTree()
    if not client.isForever then
        return nil
    end
    local talents, top = readTalents()
    table.sort(talents, function(a, b)
        return a.x < b.x
    end)

    local parts, lastX = {}, nil
    for _, talent in ipairs(talents) do
        if talent.y <= top + TREE_HEIGHT then
            if not lastX or talent.x - lastX > PART_GAP then
                table.insert(parts, { size = 0, points = 0 })
            end
            local part = parts[#parts]
            part.size, part.points = part.size + 1, part.points + talent.points
            lastX = talent.x
        end
    end

    local index, best, bestPoints = 0, nil, 0
    for _, part in ipairs(parts) do
        if part.size >= SMALLEST_PART then
            index = index + 1
            if part.points > bestPoints then
                best, bestPoints = index, part.points
            end
        end
    end
    return index == 3 and best or nil
end

-- What identifies the spec a snapshot was saved in, among those of the same character.
function client.specKey(snapshot)
    if client.isForever then
        return snapshot.talentSet or 1
    end
    return snapshot.specID or 0
end

-- The name and picture of that spec, each nil when not known.
function client.describeSpec(snapshot, class)
    if client.isForever then
        local tree = TREES[class] and TREES[class][snapshot.talentTree]
        if tree then
            return tree.name, ICONS .. tree.icon
        end
        return nil, nil
    end

    local getInfo = GetSpecializationInfoByID or (C_SpecializationInfo or {}).GetSpecializationInfoByID
    local icon = getInfo and snapshot.specID and select(4, getInfo(snapshot.specID)) or nil
    return snapshot.specName ~= "" and snapshot.specName or nil, icon
end
