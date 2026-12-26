local oma = myToons
local widgets = oma.widgets

local ICON = "Interface\\Icons\\INV_Misc_GroupLooking"
local DEFAULT_ANGLE = 200
-- How far the button's centre sits outside the minimap's edge.
local EDGE = 5

-- Addons that reshape the minimap say so through GetMinimapShape. Anything but square is treated as round.
local function isSquare()
    return GetMinimapShape ~= nil and GetMinimapShape() == "SQUARE"
end

local function place(button)
    local angle = math.rad(oma.db.settings.minimapAngle or DEFAULT_ANGLE)
    local x, y = math.cos(angle), math.sin(angle)
    local width, height = Minimap:GetWidth() / 2 + EDGE, Minimap:GetHeight() / 2 + EDGE
    if isSquare() then
        -- Stretch the circle until it touches the sides.
        local reach = math.max(math.abs(x), math.abs(y))
        x, y = x / reach, y / reach
    end
    button:ClearAllPoints()
    button:SetPoint("CENTER", Minimap, "CENTER", x * width, y * height)
end

local function followCursor(button)
    local centreX, centreY = Minimap:GetCenter()
    local cursorX, cursorY = GetCursorPosition()
    local scale = Minimap:GetEffectiveScale()
    local angle = math.deg(math.atan2(cursorY / scale - centreY, cursorX / scale - centreX))
    oma.db.settings.minimapAngle = angle % 360
    place(button)
end

local function showTooltip(button)
    local summary = oma:getHomeSummary()
    local lines = {}
    if summary.openCount > 0 then
        table.insert(lines, string.format("%d open task%s", summary.openCount, summary.openCount == 1 and "" or "s"))
    end
    if summary.hasSuggestion and not summary.bestIsCurrent then
        table.insert(lines, "Play next: " .. summary.best.name)
    end
    table.insert(lines, "Click to open or close, drag to move")
    widgets.tooltip(button, "myToons", lines)
end

local function createButton()
    local button = CreateFrame("Button", "myToonsMinimapButton", Minimap)
    button:SetSize(31, 31)
    button:SetFrameStrata("MEDIUM")
    button:SetFrameLevel(8)
    button:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")

    -- The game's own round minimap button art, so it matches the others.
    local background = button:CreateTexture(nil, "BACKGROUND")
    background:SetTexture("Interface\\Minimap\\UI-Minimap-Background")
    background:SetSize(24, 24)
    background:SetPoint("CENTER", button, "CENTER", 0, 0)
    local icon = button:CreateTexture(nil, "ARTWORK")
    icon:SetTexture(ICON)
    icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
    icon:SetSize(18, 18)
    icon:SetPoint("CENTER", button, "CENTER", 0, 0)
    local border = button:CreateTexture(nil, "OVERLAY")
    border:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
    border:SetSize(50, 50)
    border:SetPoint("TOPLEFT", button, "TOPLEFT", 0, 0)

    button:RegisterForDrag("LeftButton")
    button:SetScript("OnClick", function()
        oma:toggleWindow()
    end)
    button:SetScript("OnDragStart", function(self)
        widgets.hideTooltip()
        self:SetScript("OnUpdate", followCursor)
    end)
    button:SetScript("OnDragStop", function(self)
        self:SetScript("OnUpdate", nil)
    end)
    button:SetScript("OnEnter", showTooltip)
    button:SetScript("OnLeave", widgets.hideTooltip)
    return button
end

-- Shows or hides the button to match the setting. It is on unless turned off.
function oma:refreshMinimapButton()
    self.minimapButton = self.minimapButton or createButton()
    place(self.minimapButton)
    self.minimapButton:SetShown(not self.db.settings.hideMinimapButton)
end
