local oma = myToons

local NEXT_TASKS = 3

-- "3 hours ago" style age for a saved timestamp, or nil when there is none.
function oma:describeAge(timestamp)
    if not timestamp or timestamp <= 0 then
        return nil
    end

    local minutes = math.floor((time() - timestamp) / 60)
    if minutes < 1 then
        return "just now"
    end

    local amount, unit = minutes, "minute"
    if minutes >= 1440 then
        amount, unit = math.floor(minutes / 1440), "day"
    elseif minutes >= 60 then
        amount, unit = math.floor(minutes / 60), "hour"
    end
    return string.format("%d %s%s ago", amount, unit, amount == 1 and "" or "s")
end

-- Where and how to do a task. Tasks saved before hints existed take them from their template.
function oma:getTaskHints(task)
    for _, template in ipairs(self.taskTemplates or {}) do
        if template.key == task.templateKey then
            return task.locationHint or template.locationHint, task.pickupHint or template.pickupHint
        end
    end
    return task.locationHint, task.pickupHint
end

-- Everything the Home page shows, with no reference to how it is drawn.
function oma:getHomeSummary()
    local key = self:getCurrentCharacterKey()
    local summary = {
        character = key and self.db.characters[key] or nil,
        weekly = { done = 0, total = 0 },
        daily = { done = 0, total = 0 },
        nextTasks = self:getVisibleTasksForCurrentCharacter(NEXT_TASKS, false),
        openCount = 0,
        taskCount = 0,
    }

    for _, task in ipairs(self:getTasksForCurrentCharacter()) do
        summary.taskCount = summary.taskCount + 1
        if not task.completed then
            summary.openCount = summary.openCount + 1
        end
        local period = summary[task.resetType == "weekly" and "weekly" or "daily"]
        period.total = period.total + 1
        period.done = period.done + (task.completed and 1 or 0)
    end

    -- Same ranking as /alts best, so the two can never disagree.
    local scores = self:getAltScores()
    for _, entry in ipairs(scores) do
        if entry.taskCounts.totalTodo > 0 or entry.progress then
            summary.hasSuggestion = true
            break
        end
    end
    summary.anyTasks = next(self.db.tasks) ~= nil
    summary.best = scores[1]
    summary.bestIsCurrent = summary.best ~= nil and summary.best.key == key

    return summary
end
