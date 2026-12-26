local oma = myToons
local theme = oma.theme
local widgets = oma.widgets
local colors = theme.colors

-- One task with a tick box, used by every page that lists tasks.
local taskRow = {}
oma.taskRow = taskRow

local function setDone(task, done)
    if done then
        return oma:markTaskComplete(task.id)
    end
    return oma:markTaskIncomplete(task.id)
end

local function toggleTask(task)
    local done = not task.completed
    oma:runWindowAction((done and "Done: " or "Reopened: ") .. task.name, function()
        return setDone(task, done)
    end, function()
        oma:runWindowAction((done and "Reopened: " or "Done: ") .. task.name, function()
            return setDone(task, not done)
        end)
    end)
end

local function removeTask(task)
    oma:runWindowAction("Removed: " .. task.name, function()
        return oma:removeTask(task.id)
    end, function()
        oma:runWindowAction("Put back: " .. task.name, function()
            oma:restoreTask(task)
        end)
    end)
end

local function showTooltip(row)
    local task = row.task
    local where, how = oma:getTaskHints(task)
    local lines = { oma.format.sentence(task.priority or "low") .. " priority" }
    if where then
        table.insert(lines, "Where: " .. where)
    end
    if how then
        table.insert(lines, "How: " .. how)
    end
    if not oma:canTickTask(task) then
        table.insert(lines, "Log in to this character to tick it off.")
    end
    widgets.tooltip(row, task.name, lines)
end

-- options.canRemove adds a Remove button for your own tasks while the mouse is over the row.
function taskRow.create(parent, width, height, options)
    options = options or {}
    local row = CreateFrame("Frame", nil, parent)
    row:SetSize(width, height)
    row:EnableMouse(true)
    row.highlight = widgets.fill(row, colors.raised)
    row.highlight:SetAllPoints(row)
    row.highlight:Hide()

    row.priority = widgets.fill(row, colors.faint, "ARTWORK")
    row.priority:SetPoint("LEFT", row, "LEFT", 0, 0)
    row.priority:SetSize(3, height - 14)

    row.check = widgets.checkBox(row, function()
        if oma:canTickTask(row.task) then
            toggleTask(row.task)
        end
    end)
    row.check:SetPoint("LEFT", row, "LEFT", theme.pad, 0)

    local middle = height / 2
    row.name = widgets.text(row, "body", colors.text, width - 126)
    row.name:SetPoint("TOPLEFT", row, "TOPLEFT", 48, -(middle - 17))
    row.where = widgets.text(row, "small", colors.muted, width - 126)
    row.where:SetPoint("TOPLEFT", row, "TOPLEFT", 48, -(middle + 3))
    row.side = widgets.text(row, "small", colors.muted, 54, "RIGHT")
    row.side:SetPoint("RIGHT", row, "RIGHT", -theme.pad, 0)

    local targets = { row, row.check }
    if options.canRemove then
        row.remove = widgets.button(row, "Remove", 64, function()
            removeTask(row.task)
        end)
        row.remove:SetPoint("RIGHT", row, "RIGHT", -theme.space, 0)
        row.remove:Hide()
        table.insert(targets, row.remove)
    end

    -- Moving onto a control leaves the row, so they all share the row's hover behaviour.
    function row.setHover(hovering)
        row.hovering = hovering
        if not hovering then
            widgets.hideTooltip()
        end
        row.highlight:SetShown(hovering)
        if row.remove then
            local removable = hovering and row.task.templateKey == nil
            row.remove:SetShown(removable)
            row.side:SetShown(not removable)
        end
    end
    for _, target in ipairs(targets) do
        target:SetScript("OnEnter", function()
            row.setHover(true)
            showTooltip(row)
        end)
        target:SetScript("OnLeave", function()
            row.setHover(false)
        end)
    end

    -- The list can move on while the mouse stays put, for example after Remove.
    row:SetScript("OnHide", function()
        if row.hovering then
            row.setHover(false)
        end
    end)
    return row
end

-- side is the small text on the right, such as "Weekly" or the task's number.
function taskRow.fill(row, task, side)
    if row.hovering and row.task ~= task then
        row.task = task
        row.setHover(false)
    end
    row.task = task
    row.name:SetText(task.name)
    row.name:SetTextColor(unpack(task.completed and colors.faint or colors.text))
    row.where:SetText(oma:getTaskHints(task) or "Your own task")
    row.side:SetText(side)
    row.check:setChecked(task.completed)
    row.check:setEnabled(oma:canTickTask(task))
    local color = theme.priority[task.priority] or theme.priority.low
    row.priority:SetColorTexture(unpack(task.completed and colors.border or color))
end
