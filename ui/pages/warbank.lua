-- What looks out of place in the warbank, to tick and move out, with the buttons that sort the rest.
local oma = myToons
local warbank = oma.warbank
local theme, widgets = oma.theme, oma.widgets

-- Forever has no warbank.
if not oma.client.hasWarbank then
    return
end

local colors = theme.colors

local PAD = theme.pad
local ROW_HEIGHT = 26
local LIST_TOP = 90
local COLUMNS = {
    { key = "name", label = "Item", x = 70, width = 196 },
    { key = "count", label = "Count", x = 274, width = 52 },
    { key = "reason", label = "Why", x = 334, width = 258 },
    { key = "value", label = "Vendor", x = 600, width = 92 },
}

local page = { ticked = {}, lines = {} }
warbank.page = page

local function moneyText(copper)
    local gold, silver = math.floor(copper / 10000), math.floor(copper / 100) % 100
    if gold > 0 then
        return gold .. "g" .. (silver > 0 and " " .. silver .. "s" or "")
    end
    return silver > 0 and silver .. "s" or copper > 0 and copper .. "c" or "-"
end

-- Say what a button does when the mouse is over it.
local function addTip(button, title, text)
    button:SetScript("OnEnter", function(self)
        self.background:SetColorTexture(unpack(colors.hover))
        widgets.tooltip(self, title, { text })
    end)
    button:SetScript("OnLeave", function(self)
        self.background:SetColorTexture(unpack(colors.raised))
        widgets.hideTooltip()
    end)
end

local function createRow(frame, list, width)
    local row = CreateFrame("Frame", nil, list)
    row:SetSize(width, ROW_HEIGHT)
    row:EnableMouse(true)
    row.highlight = widgets.fill(row, colors.raised)
    row.highlight:SetAllPoints(row)
    row.highlight:Hide()
    row.tick = widgets.checkBox(row, function()
        local key = row.line.key
        if row.line.waitsFor then
            local what = row.line.isToDisenchant and " to take it out and disenchant it." or " and use Reagents there."
            oma:setStatus("Log in to " .. row.line.waitsFor .. what)
            return
        end
        page.ticked[key] = not page.ticked[key] or nil
        page.refresh(frame)
    end)
    row.tick:SetPoint("LEFT", row, "LEFT", PAD, 0)
    row.icon = row:CreateTexture(nil, "ARTWORK")
    row.icon:SetSize(18, 18)
    row.icon:SetPoint("LEFT", row, "LEFT", 44, 0)
    for _, column in ipairs(COLUMNS) do
        local color = (column.key == "name" or column.key == "reason") and colors.text or colors.muted
        row[column.key] = widgets.text(row, "body", color, column.width)
        row[column.key]:SetPoint("LEFT", row, "LEFT", column.x, 0)
    end
    row:SetScript("OnEnter", function(self)
        self.highlight:Show()
        -- The game's own tip for the item, then why it is listed.
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetHyperlink(self.line.link)
        GameTooltip:AddLine(" ")
        GameTooltip:AddLine(self.line.reason, colors.accent[1], colors.accent[2], colors.accent[3], true)
        if self.line.note then
            GameTooltip:AddLine(self.line.note, colors.muted[1], colors.muted[2], colors.muted[3], true)
        end
        GameTooltip:AddLine(self.line.count .. " in the warbank", unpack(colors.muted, 1, 3))
        GameTooltip:Show()
    end)
    row:SetScript("OnLeave", function(self)
        self.highlight:Hide()
        widgets.hideTooltip()
    end)
    return row
end

local function fillRow(row, line)
    row.line = line
    row.tick:setChecked(page.ticked[line.key])
    row.tick:setEnabled(not line.waitsFor)
    row.icon:SetTexture(line.icon)
    row.name:SetText(line.name)
    row.count:SetText(line.count)
    row.reason:SetText(line.reason)
    row.value:SetText(moneyText(line.value))
end

local function tickAll(frame)
    local all = not page.isAllTicked
    for _, line in ipairs(page.lines) do
        page.ticked[line.key] = all and not line.waitsFor or nil
    end
    page.refresh(frame)
end

-- Shared with the typed command, so both ask first.
function oma:askWarbankTidy()
    self:confirm("Let the game tidy the warbank? This cannot be undone.", "Tidy", warbank.tidy)
end

local function createButtons(card)
    local tidy = widgets.button(card, "Tidy", 60, function()
        oma:askWarbankTidy()
    end)
    tidy:SetPoint("TOPRIGHT", card, "TOPRIGHT", -PAD, -12)
    addTip(tidy, "Tidy", "The game's own clean up: merges stacks and closes the gaps.")
    local tabs = widgets.button(card, "Sort tabs", 80, warbank.sortTabs)
    tabs:SetPoint("RIGHT", tidy, "LEFT", -theme.space, 0)
    addTip(
        tabs,
        "Sort tabs",
        "Moves each item to the tab set up for it. Right-click a warbank tab to choose what it holds."
    )
    local reagents = widgets.button(card, "Reagents", 80, warbank.reagents)
    reagents:SetPoint("RIGHT", tabs, "LEFT", -theme.space, 0)
    addTip(
        reagents,
        "Reagents",
        "Materials only this character can use go to its own bank. Ones in its bank that other characters can use too "
            .. "come to the warbank."
    )
    local move = widgets.button(card, "Move ticked", 100, function()
        if next(page.ticked) then
            warbank.moveOut(page.ticked)
        else
            oma:setStatus("Tick what to move first.")
        end
    end)
    move:SetPoint("RIGHT", reagents, "LEFT", -theme.space, 0)
    addTip(
        move,
        "Move ticked",
        "Takes what is ticked out of the warbank: materials only this character can use to its own bank, and the rest to "
            .. "your bags. Nothing is sold or deleted."
    )
end

function page.create(frame)
    local width, height = oma.pageSize.width, oma.pageSize.height
    local card = widgets.panel(frame)
    card:SetAllPoints(frame)
    widgets.cardTitle(card, "Warbank")
    createButtons(card)
    frame.summary = widgets.text(card, "small", colors.muted, width - (PAD * 2))
    frame.summary:SetPoint("TOPLEFT", card, "TOPLEFT", PAD, -42)

    frame.tickAll = widgets.checkBox(card, function()
        tickAll(frame)
    end)
    frame.tickAll:SetPoint("TOPLEFT", card, "TOPLEFT", PAD + 1, -LIST_TOP + 22)
    for _, column in ipairs(COLUMNS) do
        local heading = widgets.text(card, "small", colors.faint, column.width)
        heading:SetPoint("TOPLEFT", card, "TOPLEFT", column.x + 1, -LIST_TOP + 20)
        heading:SetText(column.label:upper())
    end
    frame.list = widgets.list(card, width - 2, height - LIST_TOP - 6, ROW_HEIGHT, function(list)
        return createRow(frame, list, width - 2)
    end, fillRow)
    frame.list:SetPoint("TOPLEFT", card, "TOPLEFT", 1, -LIST_TOP)
    frame.empty = widgets.text(card, "body", colors.muted, width - (PAD * 2), "CENTER")
    frame.empty:SetPoint("TOP", card, "TOP", 0, -200)
end

function page.refresh(frame)
    local closed = warbank.closedReason({ Enum.BankType.Account })
    local loading, leftOut = 0, 0
    page.lines = {}
    if not closed then
        page.lines, loading, leftOut = warbank.clutter()
    end
    -- Forget ticks for what is no longer there. Keep them while the bank is closed or still loading.
    if not closed and loading == 0 then
        local there = {}
        for _, line in ipairs(page.lines) do
            there[line.key] = page.ticked[line.key]
        end
        for key in pairs(page.ticked) do
            page.ticked[key] = there[key]
        end
    end
    -- Lines waiting for another character cannot be ticked, so they do not count.
    local canTick, isTicked = 0, 0
    for _, line in ipairs(page.lines) do
        canTick = canTick + (line.waitsFor and 0 or 1)
        isTicked = isTicked + (page.ticked[line.key] and 1 or 0)
    end
    page.isAllTicked = canTick > 0 and isTicked == canTick
    frame.tickAll:setChecked(page.isAllTicked)
    frame.list:setItems(page.lines)
    local known = warbank.professionsKnown()
    local characters = known .. (known == 1 and " character." or " characters.")
    local left = leftOut > 0 and " Left out for flipping: " .. leftOut .. "." or ""
    frame.summary:SetText(#page.lines .. " to look at. Professions known for " .. characters .. left)
    frame.empty:SetShown(#page.lines == 0)
    frame.empty:SetText(
        closed and "Open the warbank at a bank to see what could go."
            or loading > 0 and "Loading items."
            or "Nothing looks out of place."
    )
end

oma:registerPage("warbank", {
    create = page.create,
    refresh = page.refresh,
    open = warbank.flipsLoad,
})
