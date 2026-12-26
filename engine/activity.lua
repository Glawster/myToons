local oma = myToons

local MONTHS = {
    "January",
    "February",
    "March",
    "April",
    "May",
    "June",
    "July",
    "August",
    "September",
    "October",
    "November",
    "December",
}

-- Log messages are "event=name field=value ...". Values may hold spaces, so one ends where the next field starts.
local function field(message, name)
    local rest = message:match("%f[%w_]" .. name .. "=(.*)$")
    if not rest then
        return nil
    end
    return rest:match('^"(.-)"') or rest:match("^(.-)%s+[%a_]+=") or rest
end

local function characterName(key)
    local character = oma.db.characters[key]
    return character and character.name or key or "Unknown character"
end

-- "Mira finished: Fish". Earlier messages have no task name, so it is looked up while the task still exists.
local function aboutTask(message, action)
    local saved = oma.db.tasks[field(message, "id") or ""]
    local name = field(message, "task") or (saved and saved.name)
    local who = characterName(field(message, "char"))
    return string.format("%s %s%s", who, action, name and ": " .. name or " a task")
end

-- What each event means to a player. Events missing here are only shown as technical details.
local describe = {
    ["session.start"] = function(message)
        return "Logged in as " .. characterName(field(message, "char"))
    end,
    ["scan.complete"] = function(message)
        local itemLevel = tonumber(field(message, "ilvl"))
        local text = "Scanned " .. characterName(field(message, "char"))
        return itemLevel and string.format("%s, item level %d", text, itemLevel) or text
    end,
    ["keybind.scan"] = function(message)
        return "Saved keybinds for " .. characterName(field(message, "char"))
    end,
    ["character.renamed"] = function(message)
        local former = (field(message, "from") or ""):gsub("%-$", "")
        return string.format("%s is now listed as %s", former, field(message, "to") or "")
    end,
    ["task.create"] = function(message)
        if field(message, "source") == "template" then
            return nil
        end
        return aboutTask(message, "added a " .. (field(message, "reset") or "new") .. " task")
    end,
    ["task.complete"] = function(message)
        return aboutTask(message, "finished")
    end,
    ["task.reopen"] = function(message)
        return aboutTask(message, "unticked")
    end,
    ["task.remove"] = function(message)
        return aboutTask(message, "removed")
    end,
    ["task.restore"] = function(message)
        return aboutTask(message, "put back")
    end,
    ["tasks.reset"] = function(message)
        local period = field(message, "period")
        if period then
            return period == "weekly" and "New week: weekly tasks reset" or "New day: daily tasks reset"
        elseif field(message, "scope") == "all" then
            return "Tasks reset for every character"
        end
        return "Tasks reset for " .. characterName(field(message, "char"))
    end,
}

-- However it went, the message already says so in words.
for _, result in ipairs({ "done", "set", "waiting", "skipped", "failed" }) do
    describe["warbank." .. result] = function(message)
        return characterName(field(message, "char")) .. ", " .. (field(message, "text") or "Warbank")
    end
end

local function describeEntry(entry)
    local event = entry.msg:match("^event=(%S+)")
    local text = describe[event] and describe[event](entry.msg)
    if not text and entry.level == "ERROR" then
        text = "Something went wrong. Technical details say more."
    end
    return text, event
end

local function describeDay(day)
    if day == date("%Y-%m-%d") then
        return "Today"
    elseif day == date("%Y-%m-%d", time() - 86400) then
        return "Yesterday"
    end
    local year, month, number = day:match("(%d+)-(%d+)-(%d+)")
    local text = string.format("%d %s", number, MONTHS[tonumber(month)])
    return year == date("%Y") and text or text .. " " .. year
end

-- The log, newest first, with a heading for each day. In plain words unless technical is set.
function oma:getActivity(technical)
    local activity = {}
    local currentDay, lastText, loginTime
    for index = #self.db.logs, 1, -1 do
        local entry = self.db.logs[index]
        local text, event = describeEntry(entry)
        if technical then
            text = entry.level .. "  " .. entry.msg:gsub("^event=", "")
        elseif event == "session.start" then
            loginTime = entry.ts
        elseif event == "scan.complete" or event == "keybind.scan" then
            -- Every login scans, so only scans made at another time are worth a line.
            text = entry.ts ~= loginTime and text or nil
        end

        local day = entry.ts:sub(1, 10)
        if text and (technical or day ~= currentDay or text ~= lastText) then
            if day ~= currentDay then
                table.insert(activity, { heading = describeDay(day) })
                currentDay = day
            end
            table.insert(activity, { text = text, time = entry.ts:sub(12, 16), isError = entry.level == "ERROR" })
            lastText = text
        end
    end
    return activity
end
