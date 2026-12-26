local oma = myToons
local theme = oma.theme
local widgets = oma.widgets
local colors = theme.colors

local WIDTH = 900
local HEIGHT = 560
local TITLE_HEIGHT = 40
local STATUS_HEIGHT = 30
local MENU_WIDTH = 160
local MENU_ROW = 34
local STATUS_SECONDS = 8

local MENU = {
    { key = "home", label = "Home" },
    { key = "characters", label = "Characters" },
    { key = "tasks", label = "Tasks" },
    { key = "alts", label = "Alts" },
    { key = "keybinds", label = "Keybinds" },
    { key = "settings", label = "Settings" },
}
if oma.client.hasWarbank then
    table.insert(MENU, #MENU, { key = "warbank", label = "Warbank" })
end

oma.pageSize = {
    width = WIDTH - MENU_WIDTH - (theme.pad * 2),
    height = HEIGHT - TITLE_HEIGHT - STATUS_HEIGHT - (theme.pad * 2),
}

oma.pages = {}

-- page.create(parent) builds the page once; page.refresh(frame) fills it from the saved data. The optional
-- page.open() runs each time the page is brought up.
function oma:registerPage(key, page)
    self.pages[key] = page
end

local function windowState()
    oma.db.uiState = oma.db.uiState or {}
    oma.db.uiState.window = oma.db.uiState.window or {}
    return oma.db.uiState.window
end

local function restorePosition(frame)
    local state = windowState()
    frame:ClearAllPoints()
    if state.point then
        frame:SetPoint(state.point, UIParent, state.relativePoint, state.x, state.y)
    else
        frame:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
    end
end

local function savePosition(frame)
    frame:StopMovingOrSizing()
    local state = windowState()
    local point, _, relativePoint, x, y = frame:GetPoint(1)
    state.point, state.relativePoint, state.x, state.y = point, relativePoint, x, y
end

local function createTitleBar(frame)
    local bar = CreateFrame("Frame", nil, frame)
    bar:SetPoint("TOPLEFT", frame, "TOPLEFT", 1, -1)
    bar:SetSize(WIDTH - 2, TITLE_HEIGHT - 1)
    widgets.fill(bar, colors.chrome):SetAllPoints(bar)

    local title = widgets.text(bar, "heading", colors.text)
    title:SetPoint("LEFT", bar, "LEFT", theme.pad, 0)
    title:SetText("myToons")

    -- The bar is the drag handle for the whole window.
    bar:EnableMouse(true)
    bar:RegisterForDrag("LeftButton")
    bar:SetScript("OnDragStart", function()
        frame:StartMoving()
    end)
    bar:SetScript("OnDragStop", function()
        savePosition(frame)
    end)

    local close = widgets.button(bar, "Close", 60, function()
        frame:Hide()
    end)
    close:SetPoint("RIGHT", bar, "RIGHT", -theme.space, 0)
end

local function createMenuRow(menu, entry, index)
    local row = CreateFrame("Button", nil, menu)
    row:SetSize(MENU_WIDTH, MENU_ROW)
    row:SetPoint("TOPLEFT", menu, "TOPLEFT", 0, -theme.space - ((index - 1) * MENU_ROW))
    row.highlight = widgets.fill(row, colors.raised)
    row.highlight:SetAllPoints(row)
    row.highlight:Hide()
    row.marker = widgets.fill(row, colors.accent, "ARTWORK")
    row.marker:SetPoint("TOPLEFT", row, "TOPLEFT", 0, 0)
    row.marker:SetSize(3, MENU_ROW)
    row.marker:Hide()
    row.label = widgets.text(row, "body", colors.muted)
    row.label:SetPoint("LEFT", row, "LEFT", theme.pad, 0)
    row.label:SetText(entry.label)

    row:SetScript("OnEnter", function(self)
        self.highlight:Show()
    end)
    row:SetScript("OnLeave", function(self)
        self.highlight:SetShown(oma.window.currentPage == entry.key)
    end)
    row:SetScript("OnClick", function()
        oma:showPage(entry.key)
    end)

    return row
end

local function createMenu(frame)
    local menu = CreateFrame("Frame", nil, frame)
    menu:SetPoint("TOPLEFT", frame, "TOPLEFT", 1, -TITLE_HEIGHT)
    menu:SetSize(MENU_WIDTH, HEIGHT - TITLE_HEIGHT - 1)
    widgets.fill(menu, colors.chrome):SetAllPoints(menu)

    frame.menuRows = {}
    for index, entry in ipairs(MENU) do
        frame.menuRows[entry.key] = createMenuRow(menu, entry, index)
    end
end

local function createStatusLine(frame)
    local status = CreateFrame("Frame", nil, frame)
    status:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -theme.pad, 1)
    status:SetSize(oma.pageSize.width, STATUS_HEIGHT)
    status.text = widgets.text(status, "body", colors.accent, oma.pageSize.width - 80)
    status.text:SetPoint("LEFT", status, "LEFT", 0, 0)
    status.undo = widgets.button(status, "Undo", 60, function()
        local undo = status.undoAction
        oma:setStatus("")
        if undo then
            undo()
        end
    end)
    status.undo:SetPoint("RIGHT", status, "RIGHT", 0, 0)
    status.undo:Hide()
    frame.status = status
end

function oma:ensureWindow()
    if self.window then
        return self.window
    end

    -- Named so the game can close it with Escape.
    local frame = CreateFrame("Frame", "myToonsWindow", UIParent)
    frame:Hide()
    frame:SetSize(WIDTH, HEIGHT)
    frame:SetFrameStrata("HIGH")
    frame:SetToplevel(true)
    frame:SetClampedToScreen(true)
    frame:SetMovable(true)
    frame:EnableMouse(true)
    widgets.fill(frame, colors.border, "BACKGROUND", -8):SetAllPoints(frame)
    local background = widgets.fill(frame, colors.window, "BACKGROUND", -7)
    background:SetPoint("TOPLEFT", frame, "TOPLEFT", 1, -1)
    background:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -1, 1)

    frame.pageFrames = {}
    self.window = frame
    restorePosition(frame)
    createTitleBar(frame)
    createMenu(frame)
    createStatusLine(frame)

    table.insert(UISpecialFrames, "myToonsWindow")
    return frame
end

-- A brief confirmation under the page. undoAction adds an Undo button until the message clears.
function oma:setStatus(message, isError, undoAction)
    local status = self:ensureWindow().status
    status.text:SetText(message)
    status.text:SetTextColor(unpack(isError and colors.error or colors.accent))
    status.undoAction = undoAction
    status.undo:SetShown(undoAction ~= nil)

    -- Only the newest message may clear the line.
    status.serial = (status.serial or 0) + 1
    local serial = status.serial
    if message ~= "" and not isError then
        C_Timer.After(STATUS_SECONDS, function()
            if status.serial == serial then
                oma:setStatus("")
            end
        end)
    end
end

-- Runs a button's action, redraws the page, then reports the result.
function oma:runWindowAction(message, action, undoAction)
    local ok, result, reason = pcall(action)

    self:refreshWindow()
    if not ok then
        self:log("ERROR", string.format("event=window.action_failed action=%q error=%q", message, tostring(result)))
        self:setStatus("Something went wrong: " .. tostring(result), true)
        return false
    end
    if result == false then
        self:setStatus(reason or "That did not work.", true)
        return false
    end

    self:setStatus(message, false, undoAction)
    return true
end

function oma:scanFromWindow()
    self:runWindowAction("Scan complete", function()
        return self:scanCurrentCharacter()
    end)
end

function oma:refreshWindow()
    local frame = self.window
    if frame and frame:IsShown() and frame.currentPage then
        self.pages[frame.currentPage].refresh(frame.pageFrames[frame.currentPage])
    end
end

function oma:showPage(key)
    if not self.pages[key] then
        key = "home"
    end

    local frame = self:ensureWindow()
    if not frame.pageFrames[key] then
        local pageFrame = CreateFrame("Frame", nil, frame)
        pageFrame:SetPoint("TOPLEFT", frame, "TOPLEFT", MENU_WIDTH + theme.pad, -TITLE_HEIGHT - theme.pad)
        pageFrame:SetSize(self.pageSize.width, self.pageSize.height)
        self.pages[key].create(pageFrame)
        frame.pageFrames[key] = pageFrame
    end

    for pageKey, pageFrame in pairs(frame.pageFrames) do
        pageFrame:SetShown(pageKey == key)
    end
    for rowKey, row in pairs(frame.menuRows) do
        local selected = rowKey == key
        row.highlight:SetShown(selected)
        row.marker:SetShown(selected)
        local color = selected and colors.text or colors.muted
        row.label:SetTextColor(unpack(color))
    end

    if frame.confirm then
        frame.confirm:Hide()
    end
    frame.currentPage = key
    windowState().page = key
    frame:Show()
    if self.pages[key].open then
        self.pages[key].open()
    end
    self:refreshWindow()
end

function oma:toggleWindow()
    if self.window and self.window:IsShown() then
        self.window:Hide()
        return
    end
    self:showPage(windowState().page or "home")
end
