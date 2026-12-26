local oma = myToons

local priorityWeight = {
    critical = 4,
    high = 3,
    medium = 2,
    low = 1,
}

local function createUniqueTaskId(prefix)
    local randomPart = math.random(1000, 9999)
    return string.format("%s_%d_%d", prefix, time(), randomPart)
end

function oma:ensureTemplateTasks()
    local charKey = self:getCurrentCharacterKey()
    if not charKey or not self.client.hasStarterTasks then
        return
    end

    for _, template in ipairs(self.taskTemplates or {}) do
        local exists = false

        for _, task in pairs(self.db.tasks) do
            if task.templateKey == template.key and task.character == charKey then
                exists = true
                break
            end
        end

        if not exists then
            local id = string.format("%s_%s", template.key, charKey)

            self.db.tasks[id] = {
                id = id,
                name = template.name,
                category = template.category,
                character = charKey,
                resetType = template.resetType,
                priority = template.priority,
                completed = false,
                completedAt = nil,
                templateKey = template.key,
                locationHint = template.locationHint,
                pickupHint = template.pickupHint,
                createdAt = time(),
            }

            self:log(
                "INFO",
                string.format(
                    "event=task.create id=%s char=%s reset=%s priority=%s source=template",
                    id,
                    charKey,
                    template.resetType or "unknown",
                    template.priority or "unknown"
                )
            )
        end
    end
end

function oma:createTask(name, resetType)
    name = name:match("^%s*(.-)%s*$")
    if name == "" then
        return false, "Type a name for the task first."
    end

    local charKey = self:getCurrentCharacterKey()
    if not charKey then
        self:log("ERROR", "event=task.create.failed reason=missing_character source=slash_create")
        return false, "Your character could not be identified."
    end

    local prefix = resetType == "weekly" and "custom_weekly" or "custom_daily"
    local id = createUniqueTaskId(prefix)

    self.db.tasks[id] = {
        id = id,
        name = name,
        category = "custom",
        character = charKey,
        resetType = resetType,
        priority = resetType == "weekly" and "high" or "medium",
        completed = false,
        completedAt = nil,
        createdAt = time(),
    }

    self:log(
        "INFO",
        string.format(
            "event=task.create id=%s char=%s reset=%s priority=%s source=slash_create",
            id,
            charKey,
            resetType,
            self.db.tasks[id].priority
        )
    )
end

-- Takes a task away for good. Returns it, so the caller can offer to put it back.
function oma:removeTask(taskId)
    local task = self.db.tasks[taskId]
    if not task then
        return false, "That task no longer exists."
    end
    self.db.tasks[taskId] = nil
    self:log("INFO", string.format("event=task.remove id=%s task=%q char=%s", taskId, task.name, task.character or "unknown"))
    return task
end

function oma:restoreTask(task)
    self.db.tasks[task.id] = task
    self:log("INFO", string.format("event=task.restore id=%s task=%q char=%s", task.id, task.name, task.character or "unknown"))
end

-- Only the character being played can do its tasks.
function oma:canTickTask(task)
    return task.character == self:getCurrentCharacterKey()
end

function oma:markTaskComplete(taskId)
    local task = self.db.tasks[taskId]
    if not task then
        self:log(
            "WARN",
            string.format("event=task.lookup.failed id=%s source=mark_complete", taskId)
        )
        return false, "That task no longer exists."
    end
    if not self:canTickTask(task) then
        return false, "Log in to that character to change its tasks."
    end

    local previousCompleted = task.completed and "true" or "false"
    task.completed = true
    task.completedAt = time()

    self:log(
        "INFO",
        string.format(
            "event=task.complete id=%s char=%s source=slash_done previous_completed=%s",
            task.id,
            task.character or "unknown",
            previousCompleted
        )
    )
end

function oma:markTaskIncomplete(taskId)
    local task = self.db.tasks[taskId]
    if not task then
        self:log(
            "WARN",
            string.format("event=task.lookup.failed id=%s source=mark_incomplete", taskId)
        )
        return false, "That task no longer exists."
    end
    if not self:canTickTask(task) then
        return false, "Log in to that character to change its tasks."
    end

    local previousCompleted = task.completed and "true" or "false"
    task.completed = false
    task.completedAt = nil

    self:log(
        "INFO",
        string.format(
            "event=task.reopen id=%s char=%s source=slash_undo previous_completed=%s",
            task.id,
            task.character or "unknown",
            previousCompleted
        )
    )
end

function oma:getTasksForCurrentCharacter()
    return self:getTasksForCharacter(self:getCurrentCharacterKey())
end

function oma:getTasksForCharacter(charKey)
    local result = {}

    if not charKey then
        return result
    end

    for _, task in pairs(self.db.tasks) do
        if task.character == charKey then
            table.insert(result, task)
        end
    end

    table.sort(result, function(a, b)
        if a.completed ~= b.completed then
            return not a.completed
        end

        if a.resetType ~= b.resetType then
            return a.resetType == "weekly"
        end

        local pa = priorityWeight[a.priority or "low"] or 1
        local pb = priorityWeight[b.priority or "low"] or 1

        if pa ~= pb then
            return pa > pb
        end

        return (a.name or "") < (b.name or "")
    end)

    return result
end

function oma:getVisibleTasksForCurrentCharacter(limit, includeCompleted)
    local tasks = self:getTasksForCurrentCharacter()
    local visibleTasks = {}

    for _, task in ipairs(tasks) do
        if includeCompleted or not task.completed then
            table.insert(visibleTasks, task)

            if limit and #visibleTasks >= limit then
                break
            end
        end
    end

    return visibleTasks
end

function oma:markTaskByVisibleIndex(indexText, shouldComplete)
    if indexText == "" then
        self:log(
            "WARN",
            string.format(
                "event=task.command.invalid selection=empty source=%s",
                shouldComplete and "slash_done" or "slash_undo"
            )
        )
        return false, "Say which task, for example /alts done 2."
    end

    local index = tonumber(indexText)
    if not index then
        self:log(
            "WARN",
            string.format(
                "event=task.lookup.failed selection=%s source=%s reason=invalid_number",
                indexText,
                shouldComplete and "slash_done" or "slash_undo"
            )
        )
        return false, "Use the number shown beside the task."
    end

    local visibleTasks = self:getVisibleTasksForCurrentCharacter(nil, true)
    local task = visibleTasks[index]

    if not task then
        self:log(
            "WARN",
            string.format(
                "event=task.lookup.failed selection=%d available=%d source=%s",
                index,
                #visibleTasks,
                shouldComplete and "slash_done" or "slash_undo"
            )
        )
        return false, "There is no task with that number."
    end

    if shouldComplete then
        return self:markTaskComplete(task.id)
    end
    return self:markTaskIncomplete(task.id)
end

function oma:resetTasks(scope)
    local currentCharKey = self:getCurrentCharacterKey()
    local resetCount = 0

    if scope == "all" then
        for _, task in pairs(self.db.tasks or {}) do
            task.completed = false
            task.completedAt = nil
            resetCount = resetCount + 1
        end

        self:log(
            "INFO",
            string.format("event=tasks.reset scope=all reset_count=%d source=slash_reset", resetCount)
        )
        return
    end

    if not currentCharKey then
        self:log("ERROR", "event=tasks.reset.failed scope=current reason=missing_character source=slash_reset")
        return
    end

    for _, task in pairs(self.db.tasks or {}) do
        if task.character == currentCharKey then
            task.completed = false
            task.completedAt = nil
            resetCount = resetCount + 1
        end
    end

    self:log(
        "INFO",
        string.format(
            "event=tasks.reset scope=character char=%s reset_count=%d source=slash_reset",
            currentCharKey,
            resetCount
        )
    )
end
