local addonName = ...

myToons = myToons or {}
local oma = myToons

oma.name = addonName
oma.keybindDefaultMaxSnapshots = 120

oma.eventFrame = CreateFrame("Frame")

local function dispatchEvent(_, event, ...)
    if type(oma[event]) == "function" then
        oma[event](oma, ...)
    end
end

oma.eventFrame:SetScript("OnEvent", dispatchEvent)
oma.eventFrame:RegisterEvent("ADDON_LOADED")
oma.eventFrame:RegisterEvent("PLAYER_LOGIN")
oma.eventFrame:RegisterEvent("PLAYER_ENTERING_WORLD")
oma.eventFrame:RegisterEvent("PLAYER_LOGOUT")
oma.eventFrame:RegisterEvent("PLAYER_XP_UPDATE")
oma.eventFrame:RegisterEvent("PLAYER_UPDATE_RESTING")

function oma:ADDON_LOADED(name)
    if name ~= addonName then
        return
    end

    myToonsDB = myToonsDB or {}
    myToonsDB.characters = myToonsDB.characters or {}
    myToonsDB.tasks = myToonsDB.tasks or {}
    myToonsDB.resets = myToonsDB.resets or {}
    myToonsDB.warband = myToonsDB.warband or {}
    myToonsDB.layouts = myToonsDB.layouts or {}
    myToonsDB.keybinds = myToonsDB.keybinds or {}
    local keybindsDB = myToonsDB.keybinds
    keybindsDB.snapshots = keybindsDB.snapshots or {}
    keybindsDB.maxSnapshots = keybindsDB.maxSnapshots or self.keybindDefaultMaxSnapshots
    myToonsDB.settings = myToonsDB.settings or {}
    myToonsDB.uiState = myToonsDB.uiState or {}

    self.db = myToonsDB
    myToonsDB.logs = myToonsDB.logs or {}
    if self.trimLogs then
        self:trimLogs()
    end
end

function oma:PLAYER_LOGIN()
    local charKey = self:getCurrentCharacterKey() or "unknown"
    self:adoptFormerCharacterKey()
    self:registerCharacter()
    self:scanCurrentCharacter()
    self:rescanEquipmentLater()
    self:captureExperience()
    self:initialiseResets()
    self:refreshTaskResets()
    self:ensureTemplateTasks()
    self:refreshMinimapButton()
    -- The two games have different events for this, and the client file is not loaded yet when the others are set up.
    self.eventFrame:RegisterEvent(self.client.specEvent)
    self:log("INFO", string.format("event=session.start char=%s", charKey))
end

function oma:PLAYER_ENTERING_WORLD()
    self:registerCharacter()
end

function oma:PLAYER_LOGOUT()
    self:stampLogout()
end

function oma:PLAYER_XP_UPDATE()
    self:captureExperience()
end

function oma:PLAYER_UPDATE_RESTING()
    self:captureExperience()
end

-- Retail and Forever each send one of these. The bars are filled a moment after the change.
local SPEC_CHANGE_SECONDS = 2

local function captureNewSpec()
    C_Timer.After(SPEC_CHANGE_SECONDS, function()
        oma:registerCharacter()
        oma:captureKeybindingSnapshot()
        oma:refreshWindow()
    end)
end

function oma:PLAYER_SPECIALIZATION_CHANGED(unit)
    if unit == nil or unit == "player" then
        captureNewSpec()
    end
end

function oma:ACTIVE_TALENT_GROUP_CHANGED()
    captureNewSpec()
end

SLASH_MYTOONS1 = "/alts"

SlashCmdList["MYTOONS"] = function(msg)
    oma:handleSlash(msg or "")
end

function oma:handleSlash(msg)
    local command, rest = msg:match("^(%S+)%s*(.-)$")
    command = command and string.lower(command) or ""

    if command == "" then
        self:toggleWindow()

    elseif command == "chars" or command == "char" or command == "ui" then
        self:showPage("characters")

    elseif command == "tasks" or command == "next" then
        self:showPage("tasks")

    elseif command == "scan" then
        self:showPage("characters")
        self:scanFromWindow()

    elseif command == "done" or command == "undo" then
        self:showPage("tasks")
        self:runWindowAction(command == "done" and "Task done" or "Task reopened", function()
            return self:markTaskByVisibleIndex(rest, command == "done")
        end)

    elseif command == "daily" or command == "weekly" then
        self:showPage("tasks")
        self:runWindowAction("Added " .. command .. " task: " .. rest, function()
            return self:createTask(rest, command)
        end)

    elseif command == "reset" then
        self:showPage("tasks")
        if string.lower(rest) == "all" then
            self:askResetAllTasks()
        else
            self:resetCurrentTasks()
        end

    elseif command == "rank" or command == "best" then
        self:showPage("alts")

    elseif command == "keybinds" then
        self:showPage("keybinds")

    elseif command == "warbank" and self.pages.warbank then
        self:showPage("warbank")
        rest = string.lower(rest)
        if rest == "sort" then
            self.warbank.sortTabs()
        elseif rest == "reagents" then
            self.warbank.reagents()
        elseif rest == "tidy" then
            self:askWarbankTidy()
        elseif rest ~= "" then
            self:setStatus("Use /alts warbank, or add sort, reagents or tidy.", true)
        end

    elseif command == "logs" then
        self:showPage("settings")

    elseif command == "debug" then
        self:toggleTechnicalDetails()

    elseif command == "logreset" then
        self:showPage("settings")
        self:askClearLog()

    elseif command == "help" then
        self:showPage("home")

    else
        self:showPage("home")
        self:setStatus("There is no /alts " .. command .. " command. Everything is in this window.", true)
    end
end
