local oma = myToons
local theme = oma.theme
local widgets = oma.widgets
local format = oma.format
local colors = theme.colors

local PAD = theme.pad
local TOP = 44
local ROW_HEIGHT = 58
local SCORE_X = 292
local SCORE_WIDTH = 396

local function sentences(reasons)
    local result = {}
    for _, reason in ipairs(reasons) do
        table.insert(result, format.sentence(reason))
    end
    return result
end

local function createRow(list, width)
    local row = CreateFrame("Button", nil, list)
    row:SetSize(width, ROW_HEIGHT)
    row.highlight = widgets.fill(row, colors.raised)
    row.highlight:SetAllPoints(row)
    row.marker = widgets.fill(row, colors.accent, "ARTWORK")
    row.marker:SetPoint("LEFT", row, "LEFT", 0, 0)
    row.marker:SetSize(3, ROW_HEIGHT)

    row.rank = widgets.text(row, "body", colors.muted, 26, "RIGHT")
    row.rank:SetPoint("LEFT", row, "LEFT", 8, 0)
    row.icon = widgets.classIcon(row, 34)
    row.icon:SetPoint("LEFT", row, "LEFT", 48, 0)
    row.name = widgets.text(row, "body", colors.text, 114)
    row.name:SetPoint("TOPLEFT", row, "TOPLEFT", 94, -13)
    row.server = widgets.text(row, "small", colors.faint, 66, "RIGHT")
    row.server:SetPoint("TOPLEFT", row, "TOPLEFT", 212, -14)
    row.detail = widgets.text(row, "small", colors.muted, 180)
    row.detail:SetPoint("TOPLEFT", row, "TOPLEFT", 94, -32)

    row.track = widgets.fill(row, colors.border, "ARTWORK")
    row.track:SetPoint("TOPLEFT", row, "TOPLEFT", SCORE_X, -17)
    row.track:SetSize(SCORE_WIDTH, 6)
    row.bar = widgets.fill(row, colors.accent, "ARTWORK", 1)
    row.bar:SetPoint("TOPLEFT", row, "TOPLEFT", SCORE_X, -17)
    row.bar:SetSize(SCORE_WIDTH, 6)
    row.reasons = widgets.text(row, "small", colors.muted, SCORE_WIDTH)
    row.reasons:SetPoint("TOPLEFT", row, "TOPLEFT", SCORE_X, -32)

    row:SetScript("OnClick", function(self)
        oma:showCharacter(self.entry.key)
    end)
    row:SetScript("OnEnter", function(self)
        self.highlight:Show()
        widgets.tooltip(self, self.entry.name, sentences(self.entry.reasons))
    end)
    row:SetScript("OnLeave", function(self)
        self.highlight:SetShown(self.isBest)
        widgets.hideTooltip()
    end)
    return row
end

local function fillRow(row, entry, rank)
    row.entry = entry
    row.isBest = rank == 1 and (entry.progress ~= nil or entry.score > 0)
    row.highlight:SetShown(row.isBest)
    row.marker:SetShown(row.isBest)
    row.rank:SetText(rank)
    row.icon:setClass(entry.class)
    row.name:SetText(entry.name)
    row.name:SetTextColor(unpack(theme.classColor(entry.class)))
    row.server:SetText(entry.server or "")
    row.detail:SetText(format.character(entry.level, entry.specName, entry.class))
    row.reasons:SetText(table.concat(sentences(entry.reasons), "  |  "))

    row.bar:SetShown(entry.share > 0)
    if entry.share > 0 then
        row.bar:SetWidth(SCORE_WIDTH * entry.share)
    end
end

oma:registerPage("alts", {
    create = function(page)
        local width, height = oma.pageSize.width, oma.pageSize.height
        local card = widgets.panel(page)
        card:SetAllPoints(page)
        widgets.cardTitle(card, "Who to play next")
        local basis = widgets.text(card, "small", colors.muted, 480, "RIGHT")
        basis:SetPoint("TOPRIGHT", card, "TOPRIGHT", -PAD, -PAD)
        basis:SetText(
            oma.client.ratesLevelling and "Closest to the next level first, then open tasks at the top level"
                or "Ranked by open tasks, crafting cooldowns, item level and how recent the scan is"
        )

        page.list = widgets.list(card, width - 2, height - TOP, ROW_HEIGHT, function(list)
            return createRow(list, width - 2)
        end, fillRow)
        page.list:SetPoint("TOPLEFT", card, "TOPLEFT", 1, -TOP)
    end,
    refresh = function(page)
        page.list:setItems(oma:getAltScores())
    end,
})
