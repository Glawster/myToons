local oma = myToons

function oma:getCurrentCharacterKey()
    local name, realm = self.client.playerIdentity()

    if not name or not realm then
        return nil
    end

    -- Forever's surname is already part of the name, and it has no realm to add.
    if realm == "" then
        return name
    end
    return name .. "-" .. realm
end

-- Forever characters were first saved as "First-", without the surname. Move this one's records to its full name.
function oma:adoptFormerCharacterKey()
    local key = self:getCurrentCharacterKey()
    local former = self.client.firstName and (self.client.firstName .. "-")
    if not key or not former or not self.db.characters[former] then
        return
    end

    self.db.characters[key] = self.db.characters[key] or self.db.characters[former]
    self.db.characters[former] = nil
    for _, task in pairs(self.db.tasks) do
        if task.character == former then
            task.character = key
        end
    end
    for _, snapshot in ipairs(self.db.keybinds.snapshots) do
        if snapshot.character == former then
            snapshot.character = key
        end
    end
    self:log("INFO", string.format("event=character.renamed from=%q to=%q", former, key))
end

function oma:registerCharacter()
    local key = self:getCurrentCharacterKey()
    if not key then
        return
    end

    self.db.characters[key] = self.db.characters[key] or {}

    local char = self.db.characters[key]
    char.name, char.realm = self.client.playerIdentity()
    char.server = self.client.server() or char.server
    char.class = select(2, UnitClass("player"))
    char.level = UnitLevel("player")
    char.lastLogin = time()
end
