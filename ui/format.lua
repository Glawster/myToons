local oma = myToons
local theme = oma.theme

-- How character details are worded, so every page says them the same way.
local format = {}
oma.format = format

function format.sentence(text)
    return (text:gsub("^%l", string.upper))
end

function format.character(level, specName, class)
    local parts = {}
    if level and level > 0 then
        table.insert(parts, "Level " .. level)
    end
    -- Forever reports the class itself as the specialization.
    if specName and specName ~= "unknown" and specName ~= theme.className(class) then
        table.insert(parts, specName)
    end
    table.insert(parts, theme.className(class))
    return table.concat(parts, " ")
end

-- Retail characters not seen since servers were saved have only the realm's short form, such as "AeriePeak".
function format.server(character)
    if character.server then
        return character.server
    end
    local realm = character.realm or ""
    return realm ~= "" and realm:gsub("(%l)(%u)", "%1 %2") or nil
end

function format.itemLevel(itemLevel)
    itemLevel = tonumber(itemLevel)
    return itemLevel and itemLevel > 0 and string.format("%d", itemLevel) or "-"
end

function format.professions(professions, separator)
    local names = {}
    for _, slot in ipairs({ "primary1", "primary2" }) do
        local profession = professions and professions[slot]
        if profession and profession.name then
            table.insert(names, string.format("%s %d", profession.name, profession.skillLevel or 0))
        end
    end
    return #names > 0 and table.concat(names, separator or "  |  ") or "No professions"
end
