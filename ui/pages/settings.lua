local oma = myToons
local theme = oma.theme
local widgets = oma.widgets
local colors = theme.colors

local PAD = theme.pad
local ROW_HEIGHT = 26
-- The enchanter has a line of its own, where there is a warbank for it to matter.
local ENCHANTER_TOP = 50
local LIST_TOP = oma.client.hasWarbank and 88 or 54

function oma:toggleTechnicalDetails()
    local settings = self.db.settings
    settings.technicalDetails = not settings.technicalDetails
    self:showPage("settings")
end

-- Shared with the typed command, so both ask first.
function oma:askClearLog()
    self:confirm("Clear all recent activity?", "Clear", function()
        self:runWindowAction("Activity cleared", function()
            self:resetLogs()
        end)
    end)
end

local function enchanterName()
    local key, isChosen = oma.warbank.enchanter()
    if not key then
        return "Nobody yet"
    end
    return isChosen and key or "Best skill: " .. key
end

local function createEnchanter(page, card)
    local label = widgets.text(card, "small", colors.muted, 150)
    label:SetPoint("TOPLEFT", card, "TOPLEFT", PAD, -ENCHANTER_TOP - 7)
    label:SetText("Enchanter for old gear")
    page.enchanter = widgets.button(card, "", 280, function()
        if #oma.warbank.enchanters() == 0 then
            oma:setStatus("No character with Enchanting has been scanned yet.", true)
            return
        end
        oma:runWindowAction("Enchanter changed", function()
            oma.warbank.nextEnchanter()
        end)
        oma:setStatus("Enchanter: " .. enchanterName())
    end)
    page.enchanter:SetPoint("TOPLEFT", card, "TOPLEFT", PAD + 150, -ENCHANTER_TOP)
    page.enchanter:SetScript("OnEnter", function(self)
        self.background:SetColorTexture(unpack(colors.hover))
        widgets.tooltip(self, "Enchanter", {
            "Old gear on the Warbank page is marked for this character to disenchant. Click for your next enchanter.",
        })
    end)
    page.enchanter:SetScript("OnLeave", function(self)
        self.background:SetColorTexture(unpack(colors.raised))
        widgets.hideTooltip()
    end)
end

local function createRow(list, width)
    local row = CreateFrame("Frame", nil, list)
    row:SetSize(width, ROW_HEIGHT)
    row:EnableMouse(true)
    row.highlight = widgets.fill(row, colors.raised)
    row.highlight:SetAllPoints(row)
    row.highlight:Hide()
    row.heading = widgets.text(row, "small", colors.faint, width - (PAD * 2))
    row.heading:SetPoint("LEFT", row, "LEFT", PAD, 0)
    row.text = widgets.text(row, "body", colors.text, width - (PAD * 3))
    row.text:SetPoint("LEFT", row, "LEFT", PAD * 2, 0)

    row:SetScript("OnEnter", function(self)
        if self.item.text then
            self.highlight:Show()
            widgets.tooltip(self, self.item.time, { self.item.text })
        end
    end)
    row:SetScript("OnLeave", function(self)
        self.highlight:Hide()
        widgets.hideTooltip()
    end)
    return row
end

local function fillRow(row, item)
    row.item = item
    row.heading:SetText(item.heading and item.heading:upper() or "")
    row.text:SetText(item.text or "")
    row.text:SetTextColor(unpack(item.isError and colors.error or colors.text))
end

oma:registerPage("settings", {
    create = function(page)
        local width, height = oma.pageSize.width, oma.pageSize.height
        local card = widgets.panel(page)
        card:SetAllPoints(page)
        widgets.cardTitle(card, "Recent activity")

        local clear = widgets.button(card, "Clear", 80, function()
            oma:askClearLog()
        end)
        clear:SetPoint("TOPRIGHT", card, "TOPRIGHT", -PAD, -12)
        local label = widgets.text(card, "small", colors.muted, 130)
        label:SetPoint("TOPRIGHT", card, "TOPRIGHT", -PAD - 96, -19)
        label:SetText("Show technical details")
        page.technical = widgets.checkBox(card, function()
            oma:toggleTechnicalDetails()
        end)
        page.technical:SetPoint("RIGHT", label, "LEFT", -theme.space, 0)
        local minimapLabel = widgets.text(card, "small", colors.muted, 90)
        minimapLabel:SetPoint("RIGHT", page.technical, "LEFT", -PAD, 0)
        minimapLabel:SetText("Minimap button")
        page.minimap = widgets.checkBox(card, function()
            oma.db.settings.hideMinimapButton = not oma.db.settings.hideMinimapButton
            oma:refreshMinimapButton()
            oma:refreshWindow()
        end)
        page.minimap:SetPoint("RIGHT", minimapLabel, "LEFT", -theme.space, 0)

        if oma.client.hasWarbank then
            createEnchanter(page, card)
        end

        page.list = widgets.list(card, width - 2, height - LIST_TOP - 6, ROW_HEIGHT, function(list)
            return createRow(list, width - 2)
        end, fillRow)
        page.list:SetPoint("TOPLEFT", card, "TOPLEFT", 1, -LIST_TOP)
        page.empty = widgets.text(card, "body", colors.muted, width - (PAD * 2), "CENTER")
        page.empty:SetPoint("TOP", card, "TOP", 0, -200)
        page.empty:SetText("Nothing to show yet.")
    end,
    refresh = function(page)
        local technical = oma.db.settings.technicalDetails
        local activity = oma:getActivity(technical)
        page.technical:setChecked(technical)
        page.minimap:setChecked(not oma.db.settings.hideMinimapButton)
        if page.enchanter then
            page.enchanter.label:SetText(enchanterName())
        end
        page.list:setItems(activity)
        page.empty:SetShown(#activity == 0)
    end,
})
