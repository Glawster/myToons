local oma = myToons
local theme = oma.theme
local widgets = oma.widgets
local format = oma.format
local colors = theme.colors

local PAD = theme.pad
local HERO_HEIGHT = 112
local BEST_WIDTH = 260
local TASK_ROW = 58
local TASK_ROWS = 3
local REASON_ROWS = 5

-- Current character ---------------------------------------------------------------------------

local function createHero(page)
    local card = widgets.panel(page)
    card:SetPoint("TOPLEFT", page, "TOPLEFT", 0, 0)
    card:SetSize(oma.pageSize.width, HERO_HEIGHT)

    card.stripe = widgets.fill(card, colors.accent, "ARTWORK")
    card.stripe:SetPoint("TOPLEFT", card, "TOPLEFT", 0, 0)
    card.stripe:SetSize(4, HERO_HEIGHT)

    card.icon = widgets.classIcon(card, 64)
    card.icon:SetPoint("LEFT", card, "LEFT", 24, 0)

    card.name = widgets.text(card, "title", colors.text, 320)
    card.name:SetPoint("TOPLEFT", card, "TOPLEFT", 104, -20)
    card.detail = widgets.text(card, "body", colors.text, 320)
    card.detail:SetPoint("TOPLEFT", card, "TOPLEFT", 104, -50)
    card.professions = widgets.text(card, "body", colors.muted, 320)
    card.professions:SetPoint("TOPLEFT", card, "TOPLEFT", 104, -74)

    card.itemLevel = widgets.text(card, "title", colors.text, 90, "RIGHT")
    card.itemLevel:SetPoint("TOPRIGHT", card, "TOPRIGHT", -186, -28)
    local caption = widgets.text(card, "small", colors.muted, 90, "RIGHT")
    caption:SetPoint("TOPRIGHT", card, "TOPRIGHT", -186, -58)
    caption:SetText("Item level")

    card.scan = widgets.button(card, "Scan", 114, function()
        oma:scanFromWindow()
    end)
    card.scan:SetPoint("TOPRIGHT", card, "TOPRIGHT", -PAD, -28)
    card.scanned = widgets.text(card, "small", colors.muted, 154, "RIGHT")
    card.scanned:SetPoint("TOPRIGHT", card, "TOPRIGHT", -PAD, -62)
    return card
end

local function refreshHero(card, character)
    if not character then
        card.icon:setClass(nil)
        card.name:SetText("Character not found")
        card.detail:SetText("Scan to start tracking this character.")
        card.professions:SetText("")
        card.itemLevel:SetText("-")
        card.scanned:SetText("Never scanned")
        return
    end

    local classColor = theme.classColor(character.class)
    card.stripe:SetColorTexture(unpack(classColor))
    card.icon:setClass(character.class)
    card.name:SetText(character.name or "Unknown")
    card.name:SetTextColor(unpack(classColor))
    local detail = format.character(character.level, character.specName, character.class)
    local server = format.server(character)
    card.detail:SetText(server and detail .. "  |  " .. server or detail)
    card.professions:SetText(format.professions(character.professions))
    card.itemLevel:SetText(format.itemLevel(character.equippedItemLevel or character.averageItemLevel))
    local age = oma:describeAge(character.lastScan)
    card.scanned:SetText(age and "Scanned " .. age or "Never scanned")
end

-- Next tasks ----------------------------------------------------------------------------------

local function createTasks(page)
    local width = oma.pageSize.width - BEST_WIDTH - PAD
    local card = widgets.panel(page)
    card:SetPoint("TOPLEFT", page, "TOPLEFT", 0, -HERO_HEIGHT - PAD)
    card:SetSize(width, oma.pageSize.height - HERO_HEIGHT - PAD)
    widgets.cardTitle(card, "Next tasks")
    card.open = widgets.text(card, "small", colors.muted, 120, "RIGHT")
    card.open:SetPoint("TOPRIGHT", card, "TOPRIGHT", -PAD, -PAD)

    local barWidth = (width - (PAD * 3)) / 2
    card.weekly = widgets.progress(card, "This week", barWidth)
    card.firstBar = CreateFrame("Frame", nil, card)
    card.firstBar:SetPoint("TOPLEFT", card, "TOPLEFT", PAD, -42)
    card.firstBar:SetSize(1, 1)
    card.secondBar = CreateFrame("Frame", nil, card)
    card.secondBar:SetPoint("TOPLEFT", card, "TOPLEFT", (PAD * 2) + barWidth, -42)
    card.secondBar:SetSize(1, 1)
    card.weekly:SetPoint("TOPLEFT", card.firstBar, "TOPLEFT", 0, 0)
    card.daily = widgets.progress(card, "Today", barWidth)

    card.rows = {}
    for index = 1, TASK_ROWS do
        local row = oma.taskRow.create(card, width - 2, TASK_ROW)
        row:SetPoint("TOPLEFT", card, "TOPLEFT", 1, -80 - ((index - 1) * TASK_ROW))
        card.rows[index] = row
    end

    card.empty = widgets.text(card, "body", colors.muted, width - (PAD * 2), "CENTER", true)
    card.empty:SetPoint("TOP", card, "TOP", 0, -130)
    card.more = widgets.button(card, "", 120, function()
        oma:showPage("tasks")
    end)
    card.more:SetPoint("BOTTOM", card, "BOTTOM", 0, PAD)
    return card
end

local function refreshTasks(card, summary)
    card.open:SetText(summary.openCount == 0 and "" or string.format("%d open", summary.openCount))
    card.weekly:setProgress(summary.weekly.done, summary.weekly.total)
    card.daily:setProgress(summary.daily.done, summary.daily.total)
    card.weekly:SetShown(summary.weekly.total > 0)
    card.daily:SetShown(summary.daily.total > 0)
    -- On its own, today's bar moves into the first place instead of leaving a gap.
    card.daily:ClearAllPoints()
    card.daily:SetPoint("TOPLEFT", summary.weekly.total > 0 and card.secondBar or card.firstBar, "TOPLEFT", 0, 0)

    for index, row in ipairs(card.rows) do
        local task = summary.nextTasks[index]
        row:SetShown(task ~= nil)
        if task then
            oma.taskRow.fill(row, task, task.resetType == "weekly" and "Weekly" or "Daily")
        end
    end

    card.empty:SetShown(summary.openCount == 0)
    card.empty:SetText(
        summary.taskCount == 0 and "No tasks yet for this character." or "Everything is done on this character."
    )
    card.more.label:SetText(summary.taskCount == 0 and "Add a task" or "All tasks")
end

-- Play next -----------------------------------------------------------------------------------

local function createBest(page)
    local card = widgets.panel(page)
    card:SetPoint("TOPRIGHT", page, "TOPRIGHT", 0, -HERO_HEIGHT - PAD)
    card:SetSize(BEST_WIDTH, oma.pageSize.height - HERO_HEIGHT - PAD)
    widgets.cardTitle(card, "Play next")

    card.icon = widgets.classIcon(card, 44)
    card.icon:SetPoint("TOPLEFT", card, "TOPLEFT", PAD, -42)
    card.name = widgets.text(card, "heading", colors.text, 168)
    card.name:SetPoint("TOPLEFT", card, "TOPLEFT", 72, -44)
    card.detail = widgets.text(card, "small", colors.muted, 168)
    card.detail:SetPoint("TOPLEFT", card, "TOPLEFT", 72, -66)
    card.itemLevel = widgets.text(card, "small", colors.muted, 168)
    card.itemLevel:SetPoint("TOPLEFT", card, "TOPLEFT", 72, -82)

    card.divider = widgets.fill(card, colors.border, "ARTWORK")
    card.divider:SetPoint("TOPLEFT", card, "TOPLEFT", PAD, -108)
    card.divider:SetSize(BEST_WIDTH - (PAD * 2), 1)

    card.reasons = {}
    for index = 1, REASON_ROWS do
        local y = -122 - ((index - 1) * 24)
        local reason = widgets.text(card, "body", colors.text, BEST_WIDTH - (PAD * 2) - 14)
        reason:SetPoint("TOPLEFT", card, "TOPLEFT", PAD + 14, y)
        reason.dot = widgets.fill(card, colors.accent, "ARTWORK")
        reason.dot:SetPoint("TOPLEFT", card, "TOPLEFT", PAD, y - 4)
        reason.dot:SetSize(5, 5)
        card.reasons[index] = reason
    end

    card.note = widgets.text(card, "small", colors.accent, BEST_WIDTH - (PAD * 2))
    card.note:SetPoint("BOTTOMLEFT", card, "BOTTOMLEFT", PAD, PAD)
    card.empty = widgets.text(card, "body", colors.muted, BEST_WIDTH - (PAD * 2), "CENTER", true)
    card.empty:SetPoint("TOP", card, "TOP", 0, -150)
    return card
end

local function refreshBest(card, summary)
    local best = summary.hasSuggestion and summary.best or nil

    card.empty:SetShown(best == nil)
    if summary.anyTasks then
        card.empty:SetText("Every tracked character is up to date.")
    else
        card.empty:SetText("Add tasks to your characters and the best one to play appears here.")
    end
    card.icon:setClass(best and best.class or nil)
    card.divider:SetShown(best ~= nil)
    card.name:SetText(best and best.name or "")
    card.detail:SetText(best and format.character(best.level, best.specName, best.class) or "")
    local itemLevel = best and "Item level " .. format.itemLevel(best.equippedItemLevel) or ""
    card.itemLevel:SetText(best and best.server and itemLevel .. "  |  " .. best.server or itemLevel)
    card.note:SetText(best and summary.bestIsCurrent and "You are already on this character." or "")
    if best then
        card.name:SetTextColor(unpack(theme.classColor(best.class)))
    end

    for index, reason in ipairs(card.reasons) do
        local text = best and best.reasons[index]
        reason:SetText(text and format.sentence(text) or "")
        reason.dot:SetShown(text ~= nil)
    end
end

oma:registerPage("home", {
    create = function(page)
        page.hero = createHero(page)
        page.tasks = createTasks(page)
        page.best = createBest(page)
    end,
    refresh = function(page)
        local summary = oma:getHomeSummary()
        refreshHero(page.hero, summary.character)
        refreshTasks(page.tasks, summary)
        refreshBest(page.best, summary)
    end,
})
