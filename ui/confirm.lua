local oma = myToons
local theme = oma.theme
local widgets = oma.widgets
local colors = theme.colors

local function createConfirm(window)
    -- The shade covers the whole window, so nothing behind it can be clicked while the question is open.
    local shade = CreateFrame("Frame", nil, window)
    shade:SetAllPoints(window)
    shade:SetFrameLevel(window:GetFrameLevel() + 100)
    shade:EnableMouse(true)
    widgets.fill(shade, { 0, 0, 0, 0.6 }):SetAllPoints(shade)

    local card = widgets.panel(shade)
    card:SetSize(380, 140)
    card:SetPoint("CENTER", shade, "CENTER", 0, 0)
    shade.message = widgets.text(card, "body", colors.text, 340, "CENTER", true)
    shade.message:SetPoint("TOP", card, "TOP", 0, -28)

    shade.accept = widgets.button(card, "", 150, function()
        shade:Hide()
        shade.action()
    end)
    shade.accept:SetPoint("BOTTOMLEFT", card, "BOTTOMLEFT", 32, 20)
    local cancel = widgets.button(card, "Cancel", 150, function()
        shade:Hide()
    end)
    cancel:SetPoint("BOTTOMRIGHT", card, "BOTTOMRIGHT", -32, 20)

    -- Closing the window with Escape also drops the question.
    shade:SetScript("OnHide", function(self)
        self:Hide()
    end)
    return shade
end

-- Asks before something that cannot be undone. label names what the button does.
function oma:confirm(message, label, action)
    local window = self:ensureWindow()
    window.confirm = window.confirm or createConfirm(window)
    window.confirm.message:SetText(message)
    window.confirm.accept.label:SetText(label)
    window.confirm.action = action
    window.confirm:Show()
end
