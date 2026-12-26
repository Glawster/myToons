local oma = myToons

-- Retail and WoW Forever run the same addon but offer different functions and different things to do. Every
-- such difference lives here, so the rest of the addon never asks which game it is in.
local client = {}
oma.client = client

local interface = select(4, GetBuildInfo()) or 0
client.isForever = interface >= 16000 and interface < 20000

-- Delves, Prey, weekly crafting and these item levels are retail's; Forever starts with your own tasks only.
client.hasStarterTasks = not client.isForever
client.ratesItemLevel = not client.isForever
client.hasSpecializations = not client.isForever
client.hasWarbank = not client.isForever

-- On Forever everyone is levelling, so experience says more about who to play than retail's weekly chores.
client.ratesLevelling = client.isForever

-- Forever hides some values in places ("secret values"): they must not be compared, joined or saved.
local function readable(value)
    if value ~= nil and issecretvalue and issecretvalue(value) then
        return nil
    end
    return value
end
client.readable = readable

-- The player's name and realm cannot change while logged in, so the first good answer is kept. Forever has
-- surnames instead of realms, so there the name is "First Last" and the realm is empty.
function client.playerIdentity()
    if client.isForever and not client.name and UnitNameUnmodified then
        local first, surname = UnitNameUnmodified("player")
        first, surname = readable(first), readable(surname)
        if first and surname and surname ~= "" then
            client.firstName = first
            client.name = first .. " " .. surname
        end
    end
    if not client.name then
        client.name = readable(UnitName("player"))
    end
    if not client.realm then
        client.realm = readable(GetNormalizedRealmName()) or readable(GetRealmName())
    end
    return client.name, client.realm
end

client.serverLabel = client.isForever and "Ruleset" or "Realm"

-- Where this character plays: its realm on retail, its ruleset on Forever. Nil when the game will not say, so that a
-- missing answer is never taken for PvE.
function client.server()
    if not client.isForever then
        return readable(GetRealmName())
    end

    local rules = Enum and Enum.GameRule
    local isActive = C_GameRules and C_GameRules.IsGameRuleActive
    if not isActive or not rules or not rules.PvPRuleset then
        return nil
    end
    if rules.HardcoreRuleset and readable(isActive(rules.HardcoreRuleset)) then
        return "Hardcore"
    end
    local pvp = readable(isActive(rules.PvPRuleset))
    if type(pvp) ~= "boolean" then
        return nil
    end
    if rules.RPRuleset and readable(isActive(rules.RPRuleset)) then
        return pvp and "RP-PvP" or "RP"
    end
    return pvp and "PvP" or "PvE"
end

-- Returns nil until a specialization is chosen; Forever answers id 0 for an empty one.
function client.specialization()
    local api = C_SpecializationInfo or {}
    local getIndex = GetSpecialization or api.GetSpecialization
    local getInfo = GetSpecializationInfo or api.GetSpecializationInfo
    local index = getIndex and readable(getIndex())
    if not index or not getInfo then
        return nil, nil
    end

    local specID, specName = getInfo(index)
    specID, specName = readable(specID), readable(specName)
    if not specID or specID == 0 then
        return nil, nil
    end
    -- Forever has no specializations: it answers with the class itself, which is not worth repeating.
    if specName == "" or specName == UnitClass("player") then
        specName = nil
    end
    return specID, specName
end

-- The global was moved into C_Item, and Forever no longer has it.
function client.itemInfo(item)
    local getItemInfo = (C_Item and C_Item.GetItemInfo) or GetItemInfo
    if getItemInfo then
        return getItemInfo(item)
    end
end

-- A question mark, for actions whose picture is not known.
client.unknownIcon = 134400

function client.actionIcon(slot)
    return GetActionTexture and readable(GetActionTexture(slot)) or nil
end

function client.spellName(spellID)
    if C_Spell and C_Spell.GetSpellName then
        return readable(C_Spell.GetSpellName(spellID))
    end
    return GetSpellInfo and readable((GetSpellInfo(spellID))) or nil
end

function client.spellIcon(spellID)
    return C_Spell and C_Spell.GetSpellTexture and readable((C_Spell.GetSpellTexture(spellID))) or nil
end

function client.itemIcon(itemID)
    return C_Item and C_Item.GetItemIconByID and readable(C_Item.GetItemIconByID(itemID)) or nil
end

-- What the game itself does with a key, such as "Move Forward". Nil for a free key or one of the action buttons.
function client.bindingLabel(key)
    local action = GetBindingAction and readable(GetBindingAction(key))
    if not action or action == "" or action:find("^ACTIONBUTTON") or action:find("^MULTIACTIONBAR") then
        return nil
    end
    return _G["BINDING_NAME_" .. action] or action
end

-- Forever's own average is far too low (about 1 for a character in level 7 gear), so there it is worked out from
-- what is worn. Empty slots are left out: a levelling character has no rings or trinkets to count against it.
function client.averageItemLevel(equipment)
    if client.isForever then
        local total, count = 0, 0
        for _, item in pairs(equipment or {}) do
            -- Item details load a little after login. An average of only some items would be misleading.
            local itemLevel = readable(item.itemLevel)
            if not itemLevel then
                return nil, nil
            end
            total, count = total + itemLevel, count + 1
        end
        local average = count > 0 and total / count or nil
        return average, average
    end
    if not GetAverageItemLevel then
        return nil, nil
    end
    local average, equipped = GetAverageItemLevel()
    return readable(average), readable(equipped)
end

-- Experience into this level, the amount it needs, rested experience, and whether the character is resting.
function client.experience()
    local current, needed = readable(UnitXP("player")), readable(UnitXPMax("player"))
    -- While logging out the game answers 0 for everything.
    if not current or not needed or needed <= 0 then
        return nil
    end
    return current, needed, readable(GetXPExhaustion()) or 0, readable(IsResting()) == true
end

function client.maxLevel()
    return GetMaxPlayerLevel and GetMaxPlayerLevel() or 60
end

function client.professions()
    if GetProfessions then
        return GetProfessions()
    end
end

-- Class icons are atlas art on retail; older art is the fallback where the atlas is missing.
function client.setClassIcon(texture, class)
    local atlas = "classicon-" .. class:lower()
    if C_Texture and C_Texture.GetAtlasInfo and C_Texture.GetAtlasInfo(atlas) then
        texture:SetAtlas(atlas)
    else
        texture:SetTexture("Interface\\Icons\\ClassIcon_" .. class:sub(1, 1) .. class:sub(2):lower())
    end
end
