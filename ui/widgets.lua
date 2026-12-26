local oma = myToons
local theme = oma.theme
local colors = theme.colors

-- Reusable flat controls. Pages position them; none of them knows about addon data.
local widgets = {}
oma.widgets = widgets

function widgets.fill(parent, color, layer, sublevel)
    local texture = parent:CreateTexture(nil, layer or "BACKGROUND", nil, sublevel or 0)
    texture:SetColorTexture(unpack(color))
    return texture
end

-- A one pixel border is the border colour showing around a slightly smaller fill.
function widgets.panel(parent, color, borderColor, frameType)
    local panel = CreateFrame(frameType or "Frame", nil, parent)
    panel.border = widgets.fill(panel, borderColor or colors.border, "BACKGROUND", -8)
    panel.border:SetAllPoints(panel)
    panel.background = widgets.fill(panel, color or colors.card, "BACKGROUND", -7)
    panel.background:SetPoint("TOPLEFT", panel, "TOPLEFT", 1, -1)
    panel.background:SetPoint("BOTTOMRIGHT", panel, "BOTTOMRIGHT", -1, 1)
    return panel
end

-- Text stays on one line and is cut short with dots unless wrap is set.
function widgets.text(parent, size, color, width, justify, wrap)
    local text = parent:CreateFontString(nil, "OVERLAY")
    text:SetFont(STANDARD_TEXT_FONT, theme.size[size or "body"], "")
    text:SetTextColor(unpack(color or colors.text))
    text:SetJustifyH(justify or "LEFT")
    text:SetJustifyV("TOP")
    text:SetWordWrap(wrap or false)
    if width then
        text:SetWidth(width)
    end
    return text
end

function widgets.tooltip(owner, title, lines)
    GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
    GameTooltip:SetText(title, unpack(colors.text, 1, 3))
    for _, line in ipairs(lines or {}) do
        GameTooltip:AddLine(line, colors.muted[1], colors.muted[2], colors.muted[3], true)
    end
    GameTooltip:Show()
end

function widgets.hideTooltip()
    GameTooltip:Hide()
end

function widgets.button(parent, label, width, onClick)
    local button = widgets.panel(parent, colors.raised, colors.border, "Button")
    button:SetSize(width, 26)
    button.label = widgets.text(button, "body", colors.text, nil, "CENTER")
    button.label:SetPoint("CENTER", button, "CENTER", 0, 0)
    button.label:SetText(label)
    button:SetScript("OnEnter", function(self)
        self.background:SetColorTexture(unpack(colors.hover))
    end)
    button:SetScript("OnLeave", function(self)
        self.background:SetColorTexture(unpack(colors.raised))
    end)
    button:SetScript("OnClick", onClick)
    return button
end

function widgets.checkBox(parent, onClick)
    local box = widgets.panel(parent, colors.window, colors.faint, "Button")
    box:SetSize(18, 18)
    box.tick = box:CreateTexture(nil, "ARTWORK")
    box.tick:SetTexture("Interface\\Buttons\\UI-CheckBox-Check")
    box.tick:SetSize(24, 24)
    box.tick:SetPoint("CENTER", box, "CENTER", 0, 0)
    box.tick:Hide()
    box:SetScript("OnClick", onClick)

    function box:setChecked(checked)
        self.tick:SetShown(checked and true or false)
    end

    -- A box that cannot be ticked blends into the card.
    function box:setEnabled(enabled)
        self.border:SetColorTexture(unpack(enabled and colors.faint or colors.border))
        self.background:SetColorTexture(unpack(enabled and colors.window or colors.card))
    end

    return box
end

-- Label on the left, "done of total" on the right, bar underneath.
function widgets.progress(parent, label, width)
    local progress = CreateFrame("Frame", nil, parent)
    progress:SetSize(width, 26)
    progress.label = widgets.text(progress, "small", colors.muted)
    progress.label:SetPoint("TOPLEFT", progress, "TOPLEFT", 0, 0)
    progress.label:SetText(label)
    progress.value = widgets.text(progress, "small", colors.text, nil, "RIGHT")
    progress.value:SetPoint("TOPRIGHT", progress, "TOPRIGHT", 0, 0)
    progress.track = widgets.fill(progress, colors.raised, "BACKGROUND")
    progress.track:SetPoint("BOTTOMLEFT", progress, "BOTTOMLEFT", 0, 2)
    progress.track:SetSize(width, 6)
    progress.bar = widgets.fill(progress, colors.accent, "ARTWORK")
    progress.bar:SetPoint("BOTTOMLEFT", progress, "BOTTOMLEFT", 0, 2)
    progress.bar:SetSize(width, 6)

    function progress:setProgress(done, total)
        self.value:SetText(string.format("%d of %d", done, total))
        -- A zero-width texture is drawn at its natural size, so hide it instead.
        self.bar:SetShown(done > 0 and total > 0)
        if done > 0 and total > 0 then
            self.bar:SetWidth(width * done / total)
        end
    end

    return progress
end

function widgets.classIcon(parent, size)
    local icon = parent:CreateTexture(nil, "ARTWORK")
    icon:SetSize(size, size)

    function icon:setClass(class)
        self:SetShown(class ~= nil)
        if class then
            oma.client.setClassIcon(self, class)
        end
    end

    return icon
end

function widgets.cardTitle(card, label)
    local title = widgets.text(card, "small", colors.faint)
    title:SetPoint("TOPLEFT", card, "TOPLEFT", theme.pad, -theme.pad)
    title:SetText(string.upper(label))
    return title
end

-- A single-line text box. getText() trims; the hint shows while it is empty.
function widgets.textBox(parent, width, hint, maxLetters)
    local box = widgets.panel(parent, colors.window, colors.border, "EditBox")
    box:SetSize(width, 26)
    box:SetFont(STANDARD_TEXT_FONT, theme.size.body, "")
    box:SetTextColor(unpack(colors.text))
    box:SetTextInsets(theme.space, theme.space, 0, 0)
    box:SetAutoFocus(false)
    box:SetMaxLetters(maxLetters or 60)
    box.hint = widgets.text(box, "body", colors.faint)
    box.hint:SetPoint("LEFT", box, "LEFT", theme.space, 0)
    box.hint:SetText(hint)
    box:SetScript("OnEscapePressed", box.ClearFocus)
    box:SetScript("OnEnterPressed", box.ClearFocus)
    box:SetScript("OnTextChanged", function(self)
        self.hint:SetShown(self:GetText() == "")
    end)
    return box
end

-- A scrolling column of rows. createRow(list) builds one row; fillRow(row, item, index) shows an item in it. Only
-- as many rows as fit are ever built.
function widgets.list(parent, width, height, rowHeight, createRow, fillRow)
    local list = CreateFrame("Frame", nil, parent)
    list:SetSize(width, height)
    list.items = {}
    list.offset = 0
    list.rows = {}

    local visibleRows = math.floor(height / rowHeight)
    for index = 1, visibleRows do
        local row = createRow(list)
        row:SetPoint("TOPLEFT", list, "TOPLEFT", 0, -((index - 1) * rowHeight))
        list.rows[index] = row
    end

    list.thumb = widgets.fill(list, colors.faint, "OVERLAY")
    list.thumb:Hide()

    function list:draw()
        local hidden = math.max(0, #self.items - visibleRows)
        self.offset = math.max(0, math.min(self.offset, hidden))
        for index, row in ipairs(self.rows) do
            local item = self.items[index + self.offset]
            row:SetShown(item ~= nil)
            if item then
                fillRow(row, item, index + self.offset)
            end
        end

        self.thumb:SetShown(hidden > 0)
        if hidden > 0 then
            local track = visibleRows * rowHeight
            local size = math.max(20, track * visibleRows / #self.items)
            self.thumb:SetSize(3, size)
            self.thumb:ClearAllPoints()
            self.thumb:SetPoint("TOPRIGHT", self, "TOPRIGHT", 0, -((track - size) * self.offset / hidden))
        end
    end

    function list:setItems(items)
        self.items = items
        self:draw()
    end

    list:EnableMouseWheel(true)
    list:SetScript("OnMouseWheel", function(self, delta)
        self.offset = self.offset - delta
        self:draw()
    end)
    return list
end
