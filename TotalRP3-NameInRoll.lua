-- Rewrite only the roller's displayed name; let WoW route the chat event.
local function isSecret(value)
    return issecretvalue and issecretvalue(value)
end

local function isText(value)
    return not isSecret(value) and type(value) == "string" and value ~= ""
end

local function buildRollPattern(template)
    if not isText(template) then return nil end
    local parts, seen, i, implicit, mode = { "^" }, {}, 1, 0
    while i <= #template do
        local c = template:sub(i, i)
        if c ~= "%" then
            parts[#parts + 1] = c:match("^[%^%$%(%)%%%.%[%]%*%+%-%?]$") and "%" .. c or c
            i = i + 1
        elseif template:sub(i + 1, i + 1) == "%" then
            parts[#parts + 1], i = "%%", i + 2
        else
            local tail = template:sub(i)
            local index, kind, nextIndex = tail:match("^%%(%d+)%$([sd])()")
            local style = index and "positional" or "plain"
            if mode and mode ~= style then return nil end
            mode = style
            if index then
                index = tonumber(index)
            else
                kind, nextIndex = tail:match("^%%([sd])()")
                implicit = implicit + 1
                index = implicit
            end
            if not kind or index < 1 or index > 4 or seen[index]
                or kind ~= (index == 1 and "s" or "d") then return nil end
            seen[index] = true
            parts[#parts + 1] = index == 1 and "().-()" or "%d+"
            i = i + nextIndex - 1
        end
    end
    if not (seen[1] and seen[2] and seen[3] and seen[4]) then return nil end
    parts[#parts + 1] = "$"
    return table.concat(parts)
end

local ROLL_PATTERN = buildRollPattern(RANDOM_ROLL_RESULT)

local function realmKey(realm)
    return isText(realm) and realm:gsub("[%s'%-]", ""):lower() or nil
end

local function rosterName(unit)
    local name, realm
    if UnitFullName then name, realm = UnitFullName(unit) else name, realm = UnitName(unit) end
    if not isText(name) or isSecret(realm) then return nil end
    return name, realmKey(realm) or realmKey(GetNormalizedRealmName and GetNormalizedRealmName())
end

local function findRoller(name)
    local short, realm = name:match("^([^-]+)%-(.+)$")
    short, realm = short or name, realmKey(realm)
    local found, ambiguous
    local function consider(unit)
        local unitName, unitRealm = rosterName(unit)
        if unitName == short and (not realm or unitRealm == realm) then
            if found then ambiguous = true else found = unit end
        end
    end
    consider("player")
    local raid = IsInRaid()
    if isSecret(raid) then return nil end
    local prefix = raid and "raid" or "party"
    for i = 1, raid and 40 or 4 do
        local unit = prefix .. i
        local exists = UnitExists(unit)
        if isSecret(exists) then return nil end
        if exists then
            local isPlayer = raid and UnitIsUnit(unit, "player")
            if isSecret(isPlayer) then return nil end
            if not isPlayer then consider(unit) end
        end
    end
    if not ambiguous then return found, short end
end

local function getRPName(unit, profile)
    local register = TRP3_API and TRP3_API.register
    if register and register.getUnitRPName then
        local ok, name = pcall(register.getUnitRPName, unit)
        if ok and isText(name) then return name end
    end
    if profile then
        for _, method in ipairs({ "GetFullName", "GetName" }) do
            if profile[method] then
                local ok, name = pcall(profile[method], profile)
                if ok and isText(name) then return name end
            end
        end
    end
end

local function getProfile(unit)
    local player = AddOn_TotalRP3 and AddOn_TotalRP3.Player
    if not player or not player.CreateFromUnit then return nil end
    local ok, profile = pcall(player.CreateFromUnit, unit)
    if ok then return profile end
end

local function getColor(unit, profile)
    if profile and profile.GetCustomColorForDisplay then
        local ok, hex = pcall(function()
            local color = profile:GetCustomColorForDisplay()
            return color and color:GenerateHexColor()
        end)
        if ok and isText(hex) and #hex == 8 and hex:match("^%x+$") then return "|c" .. hex end
    end
    local _, classFile = UnitClass(unit)
    if not isText(classFile) then return "|cffffffff" end
    local color = (CUSTOM_CLASS_COLORS and CUSTOM_CLASS_COLORS[classFile])
        or (RAID_CLASS_COLORS and RAID_CLASS_COLORS[classFile])
    if not color then return "|cffffffff" end
    local function channel(v) return math.floor(v * 255 + 0.5) end
    return ("|cff%02x%02x%02x"):format(channel(color.r), channel(color.g), channel(color.b))
end

local function RollFilter(_, _, msg, ...)
    if not ROLL_PATTERN or not isText(msg) then return false end
    local first, after = msg:match(ROLL_PATTERN)
    if not first or first == after then return false end
    local name = msg:sub(first, after - 1)
    local unit, shortName = findRoller(name)
    if not unit then return false end
    local profile = getProfile(unit)
    local rpName = getRPName(unit, profile)
    if not rpName or rpName == name or rpName == shortName then return false end

    local display = getColor(unit, profile) .. rpName:gsub("|", "||") .. "|r"
    return false, msg:sub(1, first - 1) .. display .. msg:sub(after), ...
end

ChatFrameUtil.AddMessageEventFilter("CHAT_MSG_SYSTEM", RollFilter)
