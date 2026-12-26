local oma = myToons

-- One place for the colours, spacing and type sizes every page uses.
local theme = {
    space = 8,
    pad = 16,

    colors = {
        window = { 0.07, 0.08, 0.10, 0.97 },
        chrome = { 0.05, 0.055, 0.07, 1 },
        card = { 0.11, 0.12, 0.15, 1 },
        raised = { 0.16, 0.175, 0.21, 1 },
        hover = { 0.21, 0.23, 0.28, 1 },
        border = { 0.20, 0.22, 0.27, 1 },
        text = { 0.93, 0.94, 0.96, 1 },
        muted = { 0.62, 0.65, 0.71, 1 },
        faint = { 0.42, 0.45, 0.51, 1 },
        accent = { 0.18, 0.80, 0.55, 1 },
        error = { 0.95, 0.38, 0.35, 1 },
    },

    priority = {
        critical = { 0.95, 0.38, 0.35, 1 },
        high = { 0.96, 0.65, 0.25, 1 },
        medium = { 0.36, 0.65, 0.95, 1 },
        low = { 0.42, 0.45, 0.51, 1 },
    },

    -- What a spell is for, on the Keybinds page.
    spellType = {
        builder = { 0.36, 0.65, 0.95, 1 },
        spender = { 0.95, 0.38, 0.35, 1 },
        cooldown = { 0.96, 0.60, 0.25, 1 },
        interrupt = { 0.96, 0.85, 0.30, 1 },
        defensive = { 0.70, 0.50, 0.95, 1 },
        healing = { 0.55, 0.85, 0.30, 1 },
        control = { 0.95, 0.50, 0.75, 1 },
        movement = { 0.30, 0.85, 0.90, 1 },
        utility = { 0.62, 0.65, 0.71, 1 },
        unsorted = { 0.30, 0.32, 0.38, 1 },
    },

    size = { small = 11, body = 13, heading = 16, title = 22 },
}

oma.theme = theme

-- Used when the client has no localised class name for a token.
local CLASS_NAMES = {
    DEATHKNIGHT = "Death Knight",
    DEMONHUNTER = "Demon Hunter",
}

function theme.classColor(class)
    local color = class and RAID_CLASS_COLORS and RAID_CLASS_COLORS[class]
    if color then
        return { color.r, color.g, color.b, 1 }
    end
    return theme.colors.text
end

function theme.className(class)
    if not class then
        return "Unknown class"
    end
    local localised = LOCALIZED_CLASS_NAMES_MALE and LOCALIZED_CLASS_NAMES_MALE[class]
    return localised or CLASS_NAMES[class] or (class:sub(1, 1) .. class:sub(2):lower())
end
