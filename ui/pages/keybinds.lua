local oma = myToons
local theme = oma.theme
local widgets = oma.widgets
local colors = theme.colors

local PAD = theme.pad
local STRIP_HEIGHT = 34
local PICKER_WIDTH = 210
local PICKER_ROWS = 10
local MOST_SPECS = 6
local KEY_SIZE = 40
local KEY_STEP = 44
local BOARD_HEIGHT = 264
local ROW_INDENT = { 0, 0, 22, 33, 44 }
local LIST_ROW = 26
local LIST_TOP = 36
local MENU_ROW = 24

local MODIFIERS = {
    { prefix = "", label = "No modifier" },
    { prefix = "SHIFT-", label = "Shift" },
    { prefix = "CTRL-", label = "Ctrl" },
    { prefix = "ALT-", label = "Alt" },
}

-- "SHIFT-F" as "Shift-F".
local function keyLabel(key)
    return (key:gsub("(%u)(%u+)%-", function(first, rest)
        return first .. rest:lower() .. "-"
    end))
end

local function actionLabel(action)
    return action.isMacro and action.name .. " (macro)" or action.name
end

-- Buttons wide enough for the game's font.
local FILTER_WIDTHS = {
    all = 38,
    builder = 58,
    spender = 62,
    cooldown = 70,
    interrupt = 66,
    defensive = 70,
    healing = 60,
    control = 60,
    movement = 76,
    utility = 56,
    unsorted = 66,
}

-- The filters: everything, each type of spell, and those without a type.
local FILTERS = { { label = "All" } }
for _, spellType in ipairs(oma.spellTypes) do
    table.insert(FILTERS, spellType)
end
table.insert(FILTERS, { key = "unsorted", label = "Unsorted" })

local function typeLabel(key)
    for _, filter in ipairs(FILTERS) do
        if filter.key == key then
            return filter.label
        end
    end
end

-- Choosing a character and one of its specs ------------------------------------------------------

local function createPickerMenu(page)
    -- Opens over the keyboard, so it has to sit above everything on the page.
    local menu = widgets.panel(page, colors.chrome, colors.faint)
    menu:SetPoint("TOPLEFT", page.picker, "BOTTOMLEFT", 0, -2)
    menu:SetFrameLevel(page:GetFrameLevel() + 50)
    menu:EnableMouse(true)
    menu:Hide()

    menu.list = widgets.list(menu, PICKER_WIDTH - 8, PICKER_ROWS * MENU_ROW, MENU_ROW, function(list)
        local row = CreateFrame("Button", nil, list)
        row:SetSize(PICKER_WIDTH - 14, MENU_ROW)
        row.highlight = widgets.fill(row, colors.raised)
        row.highlight:SetAllPoints(row)
        row.highlight:Hide()
        row.icon = widgets.classIcon(row, 18)
        row.icon:SetPoint("LEFT", row, "LEFT", 6, 0)
        row.name = widgets.text(row, "body", colors.text, PICKER_WIDTH - 50)
        row.name:SetPoint("LEFT", row, "LEFT", 32, 0)
        row:SetScript("OnClick", function(self)
            page.characterKey, page.specKey = self.layout.key, nil
            oma:refreshWindow()
        end)
        row:SetScript("OnEnter", function(self)
            self.highlight:Show()
            widgets.tooltip(self, self.layout.name, { "Keys saved " .. oma:describeAge(self.layout.savedAt) })
        end)
        row:SetScript("OnLeave", function(self)
            self.highlight:Hide()
            widgets.hideTooltip()
        end)
        return row
    end, function(row, layout)
        row.layout = layout
        row.icon:setClass(layout.class)
        row.name:SetText(layout.name)
        row.name:SetTextColor(unpack(theme.classColor(layout.class)))
    end)
    menu.list:SetPoint("TOPLEFT", menu, "TOPLEFT", 4, -4)
    page.pickerMenu = menu
end

local function createPicker(page)
    local picker = widgets.button(page, "", PICKER_WIDTH, function()
        page.pickerMenu:SetShown(not page.pickerMenu:IsShown())
    end)
    picker:SetSize(PICKER_WIDTH, 28)
    picker:SetPoint("TOPLEFT", page, "TOPLEFT", 0, 0)
    picker.icon = widgets.classIcon(picker, 20)
    picker.icon:SetPoint("LEFT", picker, "LEFT", 6, 0)
    picker.label:ClearAllPoints()
    picker.label:SetPoint("LEFT", picker, "LEFT", 34, 0)
    picker.label:SetWidth(PICKER_WIDTH - 58)
    picker.label:SetJustifyH("LEFT")
    -- A small arrow pointing down.
    for line = 0, 3 do
        local bar = widgets.fill(picker, colors.muted, "ARTWORK")
        bar:SetSize(8 - (line * 2), 1)
        bar:SetPoint("TOPRIGHT", picker, "TOPRIGHT", -10 - line, -13 - line)
    end
    page.picker = picker
    createPickerMenu(page)
end

local function specLabel(spec)
    if spec.name then
        return spec.name
    end
    return oma.client.hasSpecializations and "No spec chosen" or "Talents not known yet"
end

local function createSpecs(page)
    page.specs = {}
    for index = 1, MOST_SPECS do
        local button = widgets.panel(page, colors.window, colors.border, "Button")
        button:SetSize(28, 28)
        button:SetPoint("TOPLEFT", page, "TOPLEFT", PICKER_WIDTH + 12 + ((index - 1) * 32), 0)
        button.classIcon = widgets.classIcon(button, 24)
        button.classIcon:SetPoint("CENTER", button, "CENTER", 0, 0)
        button.icon = button:CreateTexture(nil, "ARTWORK")
        button.icon:SetSize(24, 24)
        button.icon:SetPoint("CENTER", button, "CENTER", 0, 0)
        button.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
        button:SetScript("OnClick", function(self)
            page.characterKey, page.specKey = self.characterKey, self.spec.key
            oma:refreshWindow()
        end)
        button:SetScript("OnEnter", function(self)
            local lines = { "Keys saved " .. oma:describeAge(self.spec.savedAt) }
            if not oma.client.hasSpecializations then
                table.insert(lines, 1, self.spec.key == 2 and "Second set of talents" or "First set of talents")
            end
            widgets.tooltip(self, specLabel(self.spec), lines)
        end)
        button:SetScript("OnLeave", widgets.hideTooltip)
        page.specs[index] = button
    end
    page.specName = widgets.text(page, "body", colors.muted, 180)
end

local function refreshPicker(page, layouts, shown)
    page.pickerMenu:Hide()
    page.picker.icon:setClass(shown and shown.class)
    page.picker.label:SetText(shown and shown.name or "No keys saved yet")
    page.picker.label:SetTextColor(unpack(theme.classColor(shown and shown.class)))
    page.pickerMenu:SetSize(PICKER_WIDTH, (math.max(1, math.min(#layouts, PICKER_ROWS)) * MENU_ROW) + 8)
    page.pickerMenu.list:setItems(layouts)

    local specs = shown and shown.specs or {}
    page.specName:SetText("")
    for index, button in ipairs(page.specs) do
        local spec = specs[index]
        button.spec = spec
        button.characterKey = shown and shown.key
        button:SetShown(spec ~= nil)
        if spec then
            local chosen = spec.key == shown.specKey
            button.border:SetColorTexture(unpack(chosen and colors.accent or colors.border))
            button.icon:SetShown(spec.icon ~= nil)
            button.icon:SetTexture(spec.icon)
            button.classIcon:setClass(not spec.icon and shown.class or nil)
            if chosen then
                page.specName:SetText(specLabel(spec))
            end
        end
    end
    page.specName:ClearAllPoints()
    page.specName:SetPoint("TOPLEFT", page, "TOPLEFT", PICKER_WIDTH + 20 + (math.min(#specs, MOST_SPECS) * 32), -8)
end

-- Keyboard ------------------------------------------------------------------------------------

local function describeKey(page, tile)
    local lines = {}
    if tile.action then
        table.insert(lines, typeLabel(tile.action.spellType or "unsorted"))
    end
    local role = page.prefix == "" and oma:getKeyRole(tile.base)
    if role then
        table.insert(lines, "Your layout: " .. role.label)
    end
    if not tile.action and not tile.gameUse then
        table.insert(lines, "Nothing on this key")
    end
    return lines
end

local function createKey(page, card, base)
    local tile = widgets.panel(card, colors.window, colors.border, "Button")
    tile:SetSize(KEY_SIZE, KEY_SIZE)
    tile.base = base
    tile.icon = tile:CreateTexture(nil, "ARTWORK")
    tile.icon:SetPoint("TOPLEFT", tile, "TOPLEFT", 2, -2)
    tile.icon:SetSize(KEY_SIZE - 4, KEY_SIZE - 4)
    -- Trims the frame that is part of every game icon.
    tile.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
    tile.stripe = widgets.fill(tile, colors.border, "OVERLAY")
    tile.stripe:SetPoint("BOTTOMLEFT", tile, "BOTTOMLEFT", 1, 1)
    tile.stripe:SetSize(KEY_SIZE - 2, 3)
    tile.shade = widgets.fill(tile, { 0, 0, 0, 0.65 }, "ARTWORK", 1)
    tile.shade:SetPoint("TOPLEFT", tile, "TOPLEFT", 2, -2)
    tile.shade:SetSize(#base > 1 and 22 or 13, 14)
    tile.label = widgets.text(tile, "small", colors.text)
    tile.label:SetPoint("TOPLEFT", tile, "TOPLEFT", 4, -3)
    tile.label:SetText(base)

    tile:SetScript("OnClick", function()
        page.selectedKey = page.prefix .. base
        page.listsType = false
        oma:refreshWindow()
    end)
    tile:SetScript("OnEnter", function(self)
        local title = keyLabel(page.prefix .. base)
        if self.action then
            title = title .. ": " .. actionLabel(self.action)
        elseif self.gameUse then
            title = title .. ": " .. self.gameUse
        end
        widgets.tooltip(self, title, describeKey(page, self))
    end)
    tile:SetScript("OnLeave", widgets.hideTooltip)
    return tile
end

-- Doubles as the key to the colours.
local function createFilters(page, card)
    page.filters = {}
    local x = 13
    for index, filter in ipairs(FILTERS) do
        local width = FILTER_WIDTHS[filter.key or "all"]
        local button = widgets.panel(card, colors.card, colors.card, "Button")
        button:SetSize(width - 2, 22)
        button:SetPoint("BOTTOMLEFT", card, "BOTTOMLEFT", x, 6)
        x = x + width
        button.label = widgets.text(button, "small", colors.muted, width - 4, "CENTER")
        button.label:SetPoint("CENTER", button, "CENTER", 0, 1)
        button.label:SetText(filter.label)
        if filter.key then
            local swatch = widgets.fill(button, theme.spellType[filter.key], "ARTWORK")
            swatch:SetPoint("BOTTOMLEFT", button, "BOTTOMLEFT", 6, 2)
            swatch:SetSize(width - 14, 2)
        end
        button:SetScript("OnClick", function()
            page.filter = filter.key
            page.listsType = filter.key ~= nil
            oma:refreshWindow()
        end)
        button:SetScript("OnEnter", function(self)
            self.label:SetTextColor(unpack(colors.text))
        end)
        button:SetScript("OnLeave", function(self)
            self.label:SetTextColor(unpack(page.filter == filter.key and colors.text or colors.muted))
        end)
        button.filter = filter.key
        page.filters[index] = button
    end
end

local function refreshFilters(page)
    for _, button in ipairs(page.filters) do
        local chosen = button.filter == page.filter
        button.border:SetColorTexture(unpack(chosen and colors.accent or colors.card))
        button.label:SetTextColor(unpack(chosen and colors.text or colors.muted))
    end
end

local function createKeyboard(page)
    local card = widgets.panel(page)
    card:SetPoint("TOPLEFT", page, "TOPLEFT", 0, -STRIP_HEIGHT)
    card:SetSize(oma.pageSize.width, BOARD_HEIGHT)

    page.tiles = {}
    for rowIndex, row in ipairs(oma.keyRows) do
        for index, base in ipairs(row) do
            local tile = createKey(page, card, base)
            local x = PAD + ROW_INDENT[rowIndex] + ((index - 1) * KEY_STEP)
            tile:SetPoint("TOPLEFT", card, "TOPLEFT", x, -12 - ((rowIndex - 1) * KEY_STEP))
            page.tiles[base] = tile
        end
    end

    page.modifiers = {}
    for index, modifier in ipairs(MODIFIERS) do
        local button = widgets.button(card, modifier.label, 92, function()
            page.prefix = modifier.prefix
            oma:refreshWindow()
        end)
        button:SetPoint("TOPRIGHT", card, "TOPRIGHT", -12, -56 - ((index - 1) * 31))
        page.modifiers[modifier.prefix] = button
    end
    createFilters(page, card)
end

local function refreshKeyboard(page, shown)
    for prefix, button in pairs(page.modifiers) do
        button.border:SetColorTexture(unpack(prefix == page.prefix and colors.accent or colors.border))
    end

    for base, tile in pairs(page.tiles) do
        local key = page.prefix .. base
        local action = shown and shown.keys[key]
        tile.action = action and oma:matchesSpellType(action, page.filter) and action or nil
        -- Other bindings, such as movement, are only known for the character being played.
        tile.gameUse = shown and shown.isCurrent and oma.client.bindingLabel(key) or nil

        -- With a filter on, only the matching spells are drawn.
        tile.icon:SetShown(tile.action ~= nil)
        tile.shade:SetShown(tile.action ~= nil)
        if tile.action then
            tile.icon:SetTexture(tile.action.icon)
        end
        tile.background:SetColorTexture(unpack(tile.gameUse and not tile.action and colors.raised or colors.window))
        tile.border:SetColorTexture(unpack(key == page.selectedKey and colors.accent or colors.border))
        tile.label:SetTextColor(unpack(tile.action and colors.text or colors.faint))
        tile.stripe:SetShown(tile.action ~= nil)
        if tile.action then
            tile.stripe:SetColorTexture(unpack(theme.spellType[tile.action.spellType or "unsorted"]))
        end
    end
end

-- The chosen key on every character, and abilities that move about ------------------------------

local function createListRow(list, width, nameWidth)
    local row = CreateFrame("Button", nil, list)
    row:SetSize(width, LIST_ROW)
    row.highlight = widgets.fill(row, colors.raised)
    row.highlight:SetAllPoints(row)
    row.highlight:Hide()
    row.icon = row:CreateTexture(nil, "ARTWORK")
    row.icon:SetSize(18, 18)
    row.icon:SetPoint("LEFT", row, "LEFT", PAD, 0)
    row.name = widgets.text(row, "body", colors.text, nameWidth)
    row.name:SetPoint("LEFT", row, "LEFT", PAD + 26, 0)
    row.value = widgets.text(row, "small", colors.muted, width - nameWidth - (PAD * 2) - 32)
    row.value:SetPoint("LEFT", row, "LEFT", PAD + 32 + nameWidth, 0)
    row:SetScript("OnLeave", function(self)
        self.highlight:Hide()
        widgets.hideTooltip()
    end)
    return row
end

local function createCard(page, side, title)
    local width = (oma.pageSize.width - 12) / 2
    local height = oma.pageSize.height - STRIP_HEIGHT - BOARD_HEIGHT - 12
    local card = widgets.panel(page)
    card:SetSize(width, height)
    card:SetPoint(side, page, side, 0, 0)
    card.title = widgets.cardTitle(card, title)
    card.title:ClearAllPoints()
    card.title:SetPoint("TOPLEFT", card, "TOPLEFT", PAD, -12)
    card.empty = widgets.text(card, "body", colors.muted, width - (PAD * 2), "CENTER", true)
    card.empty:SetPoint("TOP", card, "TOP", 0, -64)
    return card, width, height - LIST_TOP - 6
end

-- Choosing what the selected spell is for ------------------------------------------------------

local function chooseType(page, spellType)
    local name = page.typeMenu.name
    page.typeMenu:Hide()
    oma:runWindowAction(
        spellType and name .. " is now " .. typeLabel(spellType) or name .. " is sorted automatically",
        function()
            oma:setSpellType(name, spellType)
        end
    )
end

local function createTypeMenu(page)
    -- Opens upwards over the keyboard, so it has to sit above everything on the page.
    local menu = widgets.panel(page, colors.chrome, colors.faint)
    menu:SetSize(120, (#oma.spellTypes + 1) * MENU_ROW + 8)
    menu:SetPoint("BOTTOMRIGHT", page.typeButton, "TOPRIGHT", 0, 4)
    menu:SetFrameLevel(page:GetFrameLevel() + 50)
    menu:EnableMouse(true)
    menu:Hide()

    local function addChoice(index, label, spellType)
        local choice = widgets.button(menu, label, 112, function()
            chooseType(page, spellType)
        end)
        choice:SetSize(112, MENU_ROW - 2)
        choice:SetPoint("TOPLEFT", menu, "TOPLEFT", 4, -4 - ((index - 1) * MENU_ROW))
    end
    for index, spellType in ipairs(oma.spellTypes) do
        addChoice(index, spellType.label, spellType.key)
    end
    addChoice(#oma.spellTypes + 1, "Automatic", nil)
    page.typeMenu = menu
end

local function refreshTypeButton(page, shown)
    local action = not page.listsType and shown and shown.keys[page.selectedKey]
    page.typeMenu:Hide()
    page.typeButton:SetShown(action ~= nil and action ~= false)
    if action then
        page.typeMenu.name = action.name
        page.typeButton.label:SetText(typeLabel(action.spellType or "unsorted"))
    end
end

local function createKeyCard(page)
    local card, width, height = createCard(page, "BOTTOMLEFT", "")
    card.empty:SetText("No character uses this key.")
    card.list = widgets.list(card, width - 2, height, LIST_ROW, function(list)
        local row = createListRow(list, width - 2, 118)
        row:SetScript("OnClick", function(self)
            page.characterKey, page.specKey = self.item.layout.key, self.item.layout.specKey
            if self.item.key then
                page.selectedKey = self.item.key
                page.prefix = self.item.key:match("^(%u+%-)") or ""
            end
            oma:refreshWindow()
        end)
        row:SetScript("OnEnter", function(self)
            self.highlight:Show()
        end)
        return row
    end, function(row, item)
        row.item = item
        row.icon:SetShown(item.action ~= nil)
        row.name:SetText(item.layout.name)
        row.name:SetTextColor(unpack(theme.classColor(item.layout.class)))
        if not item.action then
            row.value:SetText("None on a key")
            return
        end
        row.icon:SetTexture(item.action.icon)
        local label = actionLabel(item.action)
        row.value:SetText(item.key and keyLabel(item.key) .. "  " .. label or label)
    end)
    card.list:SetPoint("TOPLEFT", card, "TOPLEFT", 1, -LIST_TOP)
    page.keyCard = card

    page.typeButton = widgets.button(card, "", 92, function()
        page.typeMenu:SetShown(not page.typeMenu:IsShown())
    end)
    page.typeButton:SetPoint("TOPRIGHT", card, "TOPRIGHT", -PAD, -6)
    createTypeMenu(page)
end

local function describeFinding(item)
    local lines = {}
    if item.suggestedKey then
        table.insert(
            lines,
            string.format("%s is the %s key in your layout.", item.suggestedKey, typeLabel(item.spellType):lower())
        )
        table.insert(lines, item.occupant and "It has " .. item.occupant .. " on it now." or "It is free.")
        return lines
    end
    table.insert(lines, "Your characters keep this on different keys.")
    for _, place in ipairs(item.places) do
        table.insert(lines, keyLabel(place.key) .. ": " .. table.concat(place.names, ", "))
    end
    return lines
end

-- What does not fit the layout on the shown character, then abilities that characters keep on different keys.
local function createMovedCard(page)
    local card, width, height = createCard(page, "BOTTOMRIGHT", "Worth a look")
    card.list = widgets.list(card, width - 2, height, LIST_ROW, function(list)
        local row = createListRow(list, width - 2, 118)
        row:SetScript("OnClick", function(self)
            local key = self.item.key or self.item.places[1].key
            page.prefix = key:match("^(%u+%-)") or ""
            page.selectedKey = key
            page.listsType = false
            oma:refreshWindow()
        end)
        row:SetScript("OnEnter", function(self)
            self.highlight:Show()
            widgets.tooltip(self, self.item.name, describeFinding(self.item))
        end)
        return row
    end, function(row, item)
        row.item = item
        row.icon:SetTexture(item.icon)
        row.name:SetText(item.name)
        row.value:SetTextColor(unpack(item.suggestedKey and colors.accent or colors.muted))
        if item.suggestedKey then
            row.value:SetText(string.format("On %s, try %s", keyLabel(item.key), item.suggestedKey))
            return
        end
        local places = {}
        for _, place in ipairs(item.places) do
            local who = item.users > 3 and "x" .. #place.names or table.concat(place.names, ", ")
            table.insert(places, keyLabel(place.key) .. " " .. who)
        end
        row.value:SetText(table.concat(places, " | "))
    end)
    card.list:SetPoint("TOPLEFT", card, "TOPLEFT", 1, -LIST_TOP)
    page.movedCard = card
end

local function refreshCards(page, layouts, shown)
    local uses = {}
    if page.listsType then
        uses = oma:getSpellTypeUses(layouts, page.filter)
        page.keyCard.title:SetText(string.upper(typeLabel(page.filter)) .. " ON EACH CHARACTER")
    else
        for _, layout in ipairs(layouts) do
            if layout.keys[page.selectedKey] then
                table.insert(uses, { layout = layout, action = layout.keys[page.selectedKey] })
            end
        end
        page.keyCard.title:SetText(keyLabel(page.selectedKey) .. " ON EACH CHARACTER")
    end
    page.keyCard.list:setItems(uses)
    page.keyCard.empty:SetShown(#uses == 0)

    local moved = {}
    for _, item in ipairs(shown and oma:getLayoutAdvice(shown) or {}) do
        if oma:matchesSpellType(item, page.filter) then
            local occupant = shown.keys[item.suggestedKey]
            item.occupant = occupant and occupant.name
            table.insert(moved, item)
        end
    end
    for _, ability in ipairs(oma:getMovedAbilities(layouts)) do
        if oma:matchesSpellType(ability, page.filter) then
            table.insert(moved, ability)
        end
    end
    page.movedCard.list:setItems(moved)
    page.movedCard.empty:SetShown(#moved == 0)
    page.movedCard.empty:SetText(
        shown and not shown.isComplete and "Log in to this character to check it against your layout."
            or "Everything fits your layout, and shared abilities are on the same keys."
    )
end

oma:registerPage("keybinds", {
    create = function(page)
        page.prefix, page.selectedKey = "", "1"
        createPicker(page)
        createSpecs(page)
        createKeyboard(page)
        createKeyCard(page)
        createMovedCard(page)
    end,
    -- Reads the bars again each time the page is opened, so there is nothing to press.
    open = function()
        oma:captureKeybindingSnapshot()
    end,
    refresh = function(page)
        local layouts = oma:getKeyLayouts(page.characterKey, page.specKey)
        local shown = layouts[1]
        for _, layout in ipairs(layouts) do
            if layout.key == page.characterKey then
                shown = layout
            end
        end
        refreshPicker(page, layouts, shown)
        refreshFilters(page)
        refreshKeyboard(page, shown)
        refreshTypeButton(page, shown)
        refreshCards(page, layouts, shown)
    end,
})
