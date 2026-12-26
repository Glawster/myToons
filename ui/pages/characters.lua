local oma = myToons
local theme = oma.theme
local widgets = oma.widgets
local format = oma.format
local colors = theme.colors

local PAD = theme.pad
local DETAIL_WIDTH = 268
local ROW_HEIGHT = 30
local HEADER_HEIGHT = 34
local TASK_ROW = 46
local MAX_SPECS = 4

-- x is the left edge of each column. Text columns start by sorting A to Z, number columns highest first.
local COLUMNS = {
    { key = "name", label = "Character", x = 42, width = 112 },
    { key = "server", label = oma.client.serverLabel, x = 156, width = 82 },
    { key = "level", label = "Level", x = 242, width = 36, highFirst = true },
    { key = "itemLevel", label = "Item lvl", x = 282, width = 46, highFirst = true },
    { key = "openTasks", label = "Tasks", x = 332, width = 36, highFirst = true },
    { key = "lastScan", label = "Scanned", x = 372, width = 48, highFirst = true },
}
local function shortAge(timestamp)
    local age = oma:describeAge(timestamp)
    return age and age:gsub(" ago", ""):gsub("just now", "Now"):gsub(" minutes?", "m"):gsub(" hours?", "h"):gsub(" days?", "d") or "Never"
end

-- Table ---------------------------------------------------------------------------------------

local function sortBy(page, column)
    if page.sortKey == column.key then
        page.descending = not page.descending
    else
        page.sortKey, page.descending = column.key, column.highFirst == true
    end
    oma:refreshWindow()
end

local function createHeader(page, card, column)
    local header = CreateFrame("Button", nil, card)
    header:SetSize(column.width, HEADER_HEIGHT)
    header:SetPoint("TOPLEFT", card, "TOPLEFT", column.x, 0)
    header.label = widgets.text(header, "small", colors.muted, column.width)
    header.label:SetPoint("LEFT", header, "LEFT", 0, 0)
    header.label:SetText(column.label)
    header.underline = widgets.fill(header, colors.accent, "ARTWORK")
    header.underline:SetPoint("BOTTOMLEFT", header, "BOTTOMLEFT", 0, 2)
    header.underline:SetSize(column.width - 8, 2)
    header:SetScript("OnClick", function()
        sortBy(page, column)
    end)
    header:SetScript("OnEnter", function(self)
        self.label:SetTextColor(unpack(colors.text))
    end)
    header:SetScript("OnLeave", function(self)
        self.label:SetTextColor(unpack(page.sortKey == column.key and colors.text or colors.muted))
    end)
    return header
end

local function createRow(page, list, width)
    local row = CreateFrame("Button", nil, list)
    row:SetSize(width, ROW_HEIGHT)
    row.highlight = widgets.fill(row, colors.raised)
    row.highlight:SetAllPoints(row)
    row.marker = widgets.fill(row, colors.accent, "ARTWORK")
    row.marker:SetPoint("LEFT", row, "LEFT", 0, 0)
    row.marker:SetSize(3, ROW_HEIGHT)
    row.icon = widgets.classIcon(row, 20)
    row.icon:SetPoint("LEFT", row, "LEFT", 14, 0)

    row.cells = {}
    for _, column in ipairs(COLUMNS) do
        local cell = widgets.text(row, "body", colors.text, column.width - 4)
        cell:SetPoint("LEFT", row, "LEFT", column.x, 0)
        row.cells[column.key] = cell
    end

    row:SetScript("OnClick", function(self)
        page.selectedKey = self.item.key
        oma:refreshWindow()
    end)
    row:SetScript("OnEnter", function(self)
        self.highlight:Show()
    end)
    row:SetScript("OnLeave", function(self)
        self.highlight:SetShown(self.item.key == page.selectedKey)
    end)
    return row
end

local function fillRow(page, row, item)
    row.item = item
    local selected = item.key == page.selectedKey
    row.highlight:SetShown(selected)
    row.marker:SetShown(selected)
    row.icon:setClass(item.class)
    row.cells.name:SetText(item.name)
    row.cells.name:SetTextColor(unpack(theme.classColor(item.class)))
    row.cells.server:SetText(item.server)
    row.cells.server:SetTextColor(unpack(colors.muted))
    row.cells.level:SetText(item.level)
    row.cells.itemLevel:SetText(format.itemLevel(item.itemLevel))
    row.cells.openTasks:SetText(item.openTasks > 0 and item.openTasks or "-")
    row.cells.lastScan:SetText(item.isCurrent and "Now" or shortAge(item.lastScan))
    row.cells.lastScan:SetTextColor(unpack(item.isCurrent and colors.accent or colors.muted))
end

local function createTable(page)
    local width = oma.pageSize.width - DETAIL_WIDTH - PAD
    local card = widgets.panel(page)
    card:SetPoint("TOPLEFT", page, "TOPLEFT", 0, 0)
    card:SetSize(width, oma.pageSize.height)

    card.headers = {}
    for _, column in ipairs(COLUMNS) do
        card.headers[column.key] = createHeader(page, card, column)
    end
    local line = widgets.fill(card, colors.border, "ARTWORK")
    line:SetPoint("TOPLEFT", card, "TOPLEFT", 1, -HEADER_HEIGHT)
    line:SetSize(width - 2, 1)

    card.list = widgets.list(card, width - 2, oma.pageSize.height - HEADER_HEIGHT - 6, ROW_HEIGHT, function(list)
        return createRow(page, list, width - 2)
    end, function(row, item)
        fillRow(page, row, item)
    end)
    card.list:SetPoint("TOPLEFT", card, "TOPLEFT", 1, -HEADER_HEIGHT - 2)
    return card
end

-- Details -------------------------------------------------------------------------------------

local function createSpecBadge(card, index)
    local badge = widgets.panel(card, colors.raised, colors.border)
    badge:SetSize(55, 20)
    badge:SetPoint("TOPLEFT", card, "TOPLEFT", PAD + ((index - 1) * 60), -148)
    badge.label = widgets.text(badge, "small", colors.text, 51, "CENTER")
    badge.label:SetPoint("CENTER", badge, "CENTER", 0, 0)
    badge:EnableMouse(true)
    badge:SetScript("OnEnter", function(self)
        local spec = self.spec
        widgets.tooltip(self, spec.name, { spec.scanned and "Keybinds scanned" or "Keybinds not scanned yet" })
    end)
    badge:SetScript("OnLeave", widgets.hideTooltip)
    return badge
end

local function createDetail(page)
    local inner = DETAIL_WIDTH - (PAD * 2)
    local card = widgets.panel(page)
    card:SetPoint("TOPRIGHT", page, "TOPRIGHT", 0, 0)
    card:SetSize(DETAIL_WIDTH, oma.pageSize.height)

    card.icon = widgets.classIcon(card, 44)
    card.icon:SetPoint("TOPLEFT", card, "TOPLEFT", PAD, -PAD)
    card.name = widgets.text(card, "heading", colors.text, inner - 56)
    card.name:SetPoint("TOPLEFT", card, "TOPLEFT", PAD + 56, -PAD - 4)
    card.detail = widgets.text(card, "small", colors.muted, inner - 56)
    card.detail:SetPoint("TOPLEFT", card, "TOPLEFT", PAD + 56, -PAD - 27)
    card.professions = widgets.text(card, "small", colors.muted, inner)
    card.professions:SetPoint("TOPLEFT", card, "TOPLEFT", PAD, -72)

    card.level = widgets.progress(card, "", inner)
    card.level:SetPoint("TOPLEFT", card, "TOPLEFT", PAD, -96)
    card.specTitle = widgets.text(card, "small", colors.faint)
    card.specTitle:SetPoint("TOPLEFT", card, "TOPLEFT", PAD, -130)
    card.specTitle:SetText("KEYBIND SCANS")
    card.specs = {}
    for index = 1, MAX_SPECS do
        card.specs[index] = createSpecBadge(card, index)
    end

    local taskTitle = widgets.text(card, "small", colors.faint)
    taskTitle:SetPoint("TOPLEFT", card, "TOPLEFT", PAD, -178)
    taskTitle:SetText("TASKS")
    card.tasks = widgets.list(card, DETAIL_WIDTH - 2, TASK_ROW * 4, TASK_ROW, function(list)
        return oma.taskRow.create(list, DETAIL_WIDTH - 2, TASK_ROW)
    end, function(row, task)
        oma.taskRow.fill(row, task, task.resetType == "weekly" and "Weekly" or "Daily")
    end)
    card.tasks:SetPoint("TOPLEFT", card, "TOPLEFT", 1, -198)
    card.empty = widgets.text(card, "body", colors.muted, inner, "CENTER")
    card.empty:SetPoint("TOP", card, "TOP", 0, -240)
    card.empty:SetText("No tasks")

    card.scan = widgets.button(card, "Scan this character", inner, function()
        oma:scanFromWindow()
    end)
    card.scan:SetPoint("BOTTOM", card, "BOTTOM", 0, PAD)
    card.note = widgets.text(card, "small", colors.faint, inner, "CENTER", true)
    card.note:SetPoint("BOTTOM", card, "BOTTOM", 0, PAD + 4)
    card.note:SetText("Log in to this character to scan it.")
    return card
end

local function refreshProgress(card, item)
    local progress = oma:getLevelProgress(item.character)
    card.level:SetShown(progress ~= nil)
    if progress then
        local label = "To level " .. (item.level + 1)
        local rested = oma:describeRested(item.character, item.isCurrent)
        if rested then
            label = label .. ", " .. rested:gsub(" of a level", "")
        end
        card.level.label:SetText(label)
        card.level:setProgress(progress * 100, 100)
        card.level.value:SetText(string.format("%d%%", progress * 100))
    end
end

local function refreshSpecs(card, item)
    local specs = oma:getSpecScans(item.key, item.class)
    card.specTitle:SetShown(#specs > 0)
    for index, badge in ipairs(card.specs) do
        local spec = specs[index]
        badge.spec = spec
        badge:SetShown(spec ~= nil)
        if spec then
            badge.label:SetText(spec.name)
            badge.label:SetTextColor(unpack(spec.scanned and colors.accent or colors.faint))
        end
    end
end

local function refreshDetail(card, item)
    local character = item.character
    card.icon:setClass(item.class)
    card.name:SetText(item.name)
    card.name:SetTextColor(unpack(theme.classColor(item.class)))
    card.detail:SetText(format.character(item.level, character.specName, item.class))
    card.professions:SetText(format.professions(character.professions))
    refreshProgress(card, item)
    refreshSpecs(card, item)

    local tasks = oma:getTasksForCharacter(item.key)
    card.tasks:setItems(tasks)
    card.empty:SetShown(#tasks == 0)
    card.scan:SetShown(item.isCurrent)
    card.note:SetShown(not item.isCurrent)
end

local function findSelected(rows, selectedKey)
    local current
    for _, item in ipairs(rows) do
        if item.key == selectedKey then
            return item
        end
        if item.isCurrent then
            current = item
        end
    end
    return current or rows[1]
end

-- Opens the page on one character.
function oma:showCharacter(key)
    self:showPage("characters")
    self.window.pageFrames.characters.selectedKey = key
    self:refreshWindow()
end

oma:registerPage("characters", {
    create = function(page)
        page.sortKey, page.descending = "level", true
        page.table = createTable(page)
        page.detail = createDetail(page)
    end,
    refresh = function(page)
        local rows = oma:getCharacterRows(page.sortKey, page.descending)
        local selected = findSelected(rows, page.selectedKey)
        page.selectedKey = selected and selected.key

        for key, header in pairs(page.table.headers) do
            local sorted = key == page.sortKey
            header.underline:SetShown(sorted)
            header.label:SetTextColor(unpack(sorted and colors.text or colors.muted))
        end
        page.table.list:setItems(rows)
        page.detail:SetShown(selected ~= nil)
        if selected then
            refreshDetail(page.detail, selected)
        end
    end,
})
