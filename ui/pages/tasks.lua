local oma = myToons
local theme = oma.theme
local widgets = oma.widgets
local colors = theme.colors

local PAD = theme.pad
local TOOLBAR_HEIGHT = 26
local ROW_HEIGHT = 46
local LIST_TOP = 74

local function addTask(box, period)
    local name = box:GetText()
    local added = oma:runWindowAction("Added " .. period .. " task: " .. name, function()
        return oma:createTask(name, period)
    end)
    if added then
        box:SetText("")
        box:ClearFocus()
    end
end

-- Shared with the typed command, so both ask first.
function oma:askResetAllTasks()
    self:confirm("Mark every task on every character as not done?", "Reset all", function()
        self:runWindowAction("Tasks reset on every character", function()
            self:resetTasks("all")
        end)
    end)
end

function oma:resetCurrentTasks()
    local completed = {}
    for _, task in ipairs(self:getTasksForCurrentCharacter()) do
        if task.completed then
            completed[task] = task.completedAt or time()
        end
    end
    self:runWindowAction("Tasks reset on this character", function()
        self:resetTasks("")
    end, next(completed) and function()
        self:runWindowAction("Reset undone", function()
            for task, completedAt in pairs(completed) do
                task.completed, task.completedAt = true, completedAt
            end
        end)
    end)
end

local function createToolbar(page)
    page.nameBox = widgets.textBox(page, 286, "New task")
    page.nameBox:SetPoint("TOPLEFT", page, "TOPLEFT", 0, 0)
    local daily = widgets.button(page, "Add daily", 88, function()
        addTask(page.nameBox, "daily")
    end)
    daily:SetPoint("TOPLEFT", page, "TOPLEFT", 294, 0)
    local weekly = widgets.button(page, "Add weekly", 92, function()
        addTask(page.nameBox, "weekly")
    end)
    weekly:SetPoint("TOPLEFT", page, "TOPLEFT", 390, 0)

    local resetAll = widgets.button(page, "Reset all", 84, function()
        oma:askResetAllTasks()
    end)
    resetAll:SetPoint("TOPRIGHT", page, "TOPRIGHT", 0, 0)
    local reset = widgets.button(page, "Reset", 70, function()
        oma:resetCurrentTasks()
    end)
    reset:SetPoint("TOPRIGHT", page, "TOPRIGHT", -92, 0)
end

local function createGroup(page, title, emptyText)
    local width = (oma.pageSize.width - PAD) / 2
    local height = oma.pageSize.height - TOOLBAR_HEIGHT - PAD
    local card = widgets.panel(page)
    card:SetSize(width, height)
    card.progress = widgets.progress(card, title, width - (PAD * 2))
    card.progress:SetPoint("TOPLEFT", card, "TOPLEFT", PAD, -PAD - 6)

    card.list = widgets.list(card, width - 2, height - LIST_TOP, ROW_HEIGHT, function(list)
        return oma.taskRow.create(list, width - 2, ROW_HEIGHT, { canRemove = true })
    end, function(row, item)
        oma.taskRow.fill(row, item.task, "No. " .. item.number)
    end)
    card.list:SetPoint("TOPLEFT", card, "TOPLEFT", 1, -LIST_TOP + 8)

    card.empty = widgets.text(card, "body", colors.muted, width - (PAD * 2), "CENTER", true)
    card.empty:SetPoint("TOP", card, "TOP", 0, -150)
    card.empty:SetText(emptyText)
    return card
end

local function refreshGroup(card, items)
    local done = 0
    for _, item in ipairs(items) do
        done = done + (item.task.completed and 1 or 0)
    end
    card.progress:setProgress(done, #items)
    card.progress:SetShown(#items > 0)
    card.list:setItems(items)
    card.empty:SetShown(#items == 0)
end

oma:registerPage("tasks", {
    create = function(page)
        createToolbar(page)
        page.weekly = createGroup(page, "This week", "No weekly tasks yet.\nType a name above to add one.")
        page.weekly:SetPoint("BOTTOMLEFT", page, "BOTTOMLEFT", 0, 0)
        page.daily = createGroup(page, "Today", "No daily tasks yet.\nType a name above to add one.")
        page.daily:SetPoint("BOTTOMRIGHT", page, "BOTTOMRIGHT", 0, 0)
    end,
    refresh = function(page)
        -- Numbers run across both groups, and are what /alts done and /alts undo expect.
        local weekly, daily = {}, {}
        for number, task in ipairs(oma:getTasksForCurrentCharacter()) do
            table.insert(task.resetType == "weekly" and weekly or daily, { task = task, number = number })
        end
        refreshGroup(page.weekly, weekly)
        refreshGroup(page.daily, daily)
    end,
})
