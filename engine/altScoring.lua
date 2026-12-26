local oma = myToons

local function getAgeInDays(timestamp)
    if not timestamp then
        return 999
    end

    local ageSeconds = time() - timestamp
    return math.floor(ageSeconds / 86400)
end

local function describeTasksLeft(count, period)
    return string.format("%d %s task%s left", count, period, count == 1 and "" or "s")
end

local function countTasksForCharacter(tasks, characterKey)
    local counts = {
        weeklyTodo = 0,
        dailyTodo = 0,
        craftingTodo = 0,
        totalTodo = 0,
    }

    for _, task in pairs(tasks or {}) do
        if task.character == characterKey and not task.completed then
            counts.totalTodo = counts.totalTodo + 1

            if task.resetType == "weekly" then
                counts.weeklyTodo = counts.weeklyTodo + 1
            elseif task.resetType == "daily" then
                counts.dailyTodo = counts.dailyTodo + 1
            end

            if task.category == "crafting" then
                counts.craftingTodo = counts.craftingTodo + 1
            end
        end
    end

    return counts
end

-- What to say about a levelling character: how close the next level is, then its rest.
local function describeLevelling(self, characterKey, character, progress, reasons)
    if (character.level or 0) >= self.client.maxLevel() then
        return
    end
    if not progress then
        table.insert(reasons, "log in once to compare its experience")
        return
    end
    table.insert(reasons, string.format("%d%% to level %d", progress * 100, character.level + 1))
    local rested = self:describeRested(character, characterKey == self:getCurrentCharacterKey())
    if rested then
        table.insert(reasons, rested)
    end
end

function oma:scoreCharacter(characterKey)
    local character = self.db.characters and self.db.characters[characterKey]
    if not character then
        return nil
    end

    local taskCounts = countTasksForCharacter(self.db.tasks, characterKey)
    local scanAgeDays = getAgeInDays(character.lastScan)

    local score = 0
    local reasons = {}
    local progress = self.client.ratesLevelling and self:getLevelProgress(character) or nil
    if self.client.ratesLevelling then
        describeLevelling(self, characterKey, character, progress, reasons)
    end

    if taskCounts.weeklyTodo > 0 then
        score = score + (taskCounts.weeklyTodo * 30)
        table.insert(reasons, describeTasksLeft(taskCounts.weeklyTodo, "weekly"))
    end

    if taskCounts.dailyTodo > 0 then
        score = score + (taskCounts.dailyTodo * 10)
        table.insert(reasons, describeTasksLeft(taskCounts.dailyTodo, "daily"))
    end

    if taskCounts.craftingTodo > 0 then
        score = score + (taskCounts.craftingTodo * 8)
        table.insert(reasons, "crafting cooldowns available")
    end

    if not self.client.ratesLevelling then
        if scanAgeDays == 0 then
            score = score + 5
        elseif scanAgeDays > 7 then
            score = score - 10
            table.insert(reasons, "scan data is stale")
        end
    end

    if self.client.ratesItemLevel and character.equippedItemLevel and tonumber(character.equippedItemLevel) then
        local ilvl = tonumber(character.equippedItemLevel)
        if ilvl < 237 then
            table.insert(reasons, "high upgrade potential")
        elseif ilvl < 250 then
            table.insert(reasons, "moderate upgrade potential")
        elseif ilvl < 263 then
            table.insert(reasons, "some upgrade potential")
        else
            score = score - 3
            table.insert(reasons, "low upgrade potential")
        end

        if ilvl < 700 then
            score = score + 5
            table.insert(reasons, "gear upgrades likely for this character")
        end
    end

    if #reasons == 0 then
        table.insert(reasons, "done for now")
    end

    return {
        key = characterKey,
        name = character.name or characterKey,
        class = character.class or "UNKNOWN",
        specName = character.specName or "unknown",
        server = self.format.server(character),
        level = character.level or 0,
        equippedItemLevel = character.equippedItemLevel or character.averageItemLevel or "?",
        score = score,
        -- Only where levelling decides the order: how far into its level, and how rested, the character is.
        progress = progress,
        isUnknown = self.client.ratesLevelling and not progress and (character.level or 0) < self.client.maxLevel(),
        rested = progress and self:getRested(character, characterKey == self:getCurrentCharacterKey()) or 0,
        taskCounts = taskCounts,
        scanAgeDays = scanAgeDays,
        reasons = reasons,
    }
end

-- Characters who are levelling come first, the one closest to its next level at the top and rest deciding a tie.
-- Everyone else, which on retail is every character, goes by score. Those whose experience is not known are last.
function oma:getAltScores()
    local results = {}

    for characterKey, _ in pairs(self.db.characters or {}) do
        local scored = self:scoreCharacter(characterKey)
        if scored then
            table.insert(results, scored)
        end
    end

    table.sort(results, function(a, b)
        if (a.progress ~= nil) ~= (b.progress ~= nil) then
            return a.progress ~= nil
        elseif a.isUnknown ~= b.isUnknown then
            return not a.isUnknown
        elseif a.progress ~= b.progress then
            return a.progress > b.progress
        elseif a.rested ~= b.rested then
            return a.rested > b.rested
        elseif a.score ~= b.score then
            return a.score > b.score
        end

        return (a.key or "") < (b.key or "")
    end)

    -- How much of its bar each character fills: its level so far, or its score next to the best one.
    local bestScore = 0
    for _, entry in ipairs(results) do
        if not entry.progress and not entry.isUnknown then
            bestScore = math.max(bestScore, entry.score)
        end
    end
    for _, entry in ipairs(results) do
        local isScored = not entry.isUnknown and entry.score > 0
        entry.share = entry.progress or (isScored and entry.score / bestScore) or 0
    end

    return results
end
