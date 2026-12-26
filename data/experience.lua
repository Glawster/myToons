local oma = myToons

-- Rest builds up while a character is logged out: a twentieth of a level every eight hours in an inn or city, a
-- quarter of that elsewhere, up to a level and a half.
local REST_SECONDS = 8 * 3600
local REST_GAIN = 0.05
local OUTSIDE_INN = 0.25
local REST_MAX = 1.5

-- Saves where this character's level stands. Skipped when the game gives no answer, so a good one is never lost.
function oma:captureExperience()
    local key = self.db and self:getCurrentCharacterKey()
    local character = key and self.db.characters[key]
    local current, needed, rested, resting = self.client.experience()
    if not character or not current then
        return
    end

    character.level = UnitLevel("player") or character.level
    character.experience = { current = current, needed = needed, rested = rested, resting = resting, at = time() }
end

-- Experience can no longer be read by this point, but rest is counted from now rather than from the last change.
function oma:stampLogout()
    local key = self.db and self:getCurrentCharacterKey()
    local character = key and self.db.characters[key]
    if character and character.experience then
        character.experience.at = time()
    end
end

local function isLevelling(self, character)
    local experience = character.experience
    return experience and experience.needed > 0 and (character.level or 0) < self.client.maxLevel()
end

-- How far through the current level a character is, from 0 to 1. Nil at the top level or before it is known.
function oma:getLevelProgress(character)
    if not isLevelling(self, character) then
        return nil
    end
    return character.experience.current / character.experience.needed
end

-- Rested experience as a share of a level. For a character who is logged out this estimates what has built up since.
function oma:getRested(character, isCurrent)
    if not isLevelling(self, character) then
        return nil
    end

    local experience = character.experience
    local rested = experience.rested / experience.needed
    if not isCurrent then
        local gain = (time() - experience.at) / REST_SECONDS * REST_GAIN
        rested = rested + (experience.resting and gain or gain * OUTSIDE_INN)
    end
    return math.min(rested, REST_MAX)
end

-- "120% of a level rested", with "about" when it is an estimate. Nil when there is too little to mention.
function oma:describeRested(character, isCurrent)
    local rested = self:getRested(character, isCurrent)
    if not rested or rested < 0.01 then
        return nil
    end
    return string.format("%s%d%% of a level rested", isCurrent and "" or "about ", rested * 100)
end
