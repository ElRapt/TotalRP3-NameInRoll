local addon = arg[1] or "TotalRP3-NameInRoll.lua"
local EN = "%s rolls %d (%d-%d)"
local roller = { "Alice", "", "MAGE" }
local count = 0

local function setup(opts)
    opts = opts or {}
    local roster = opts.roster or { player = roller }
    local mockNames = opts.names or { player = "Fantine Bell" }
    local filter
    RANDOM_ROLL_RESULT = opts.template or EN
    RAID_CLASS_COLORS = { MAGE = {r = 0.25, g = 0.5, b = 1} }
    CUSTOM_CLASS_COLORS = opts.classColors
    UnitExists = function(unit) return roster[unit] ~= nil end
    UnitFullName = function(unit) return unpack(roster[unit] or {}) end
    UnitName = UnitFullName
    UnitClass = function(unit) return "Mage", roster[unit][3] end
    IsInRaid = function() return opts.raid == true end
    UnitIsUnit = function(a, b) return roster[a] == roster[b] end
    GetNormalizedRealmName = function() return "KirinTor" end
    issecretvalue = opts.secret
    TRP3_API = opts.noTRP and nil or {
        register = {
            getUnitRPName = opts.getName or function(unit) return mockNames[unit] end,
        },
    }
    AddOn_TotalRP3 = opts.noTRP and nil or {
        Player = {
            CreateFromUnit = function(unit)
                local name = (opts.fallback or {})[unit]
                local hex = (opts.colors or {})[unit]
                return {
                    GetFullName = function() return name end,
                    GetCustomColorForDisplay = function()
                        if hex then return { GenerateHexColor = function() return hex end } end
                    end,
                }
            end,
        },
    }
    if opts.noTRP then TRP3_API, AddOn_TotalRP3 = nil, nil end
    DEFAULT_CHAT_FRAME = {
        AddMessage = function() error("Must not bypass native chat routing") end,
    }
    -- Retail can disable the deprecated global alias; only expose the current API.
    ChatFrame_AddMessageEventFilter = nil
    ChatFrameUtil = {
        AddMessageEventFilter = function(event, callback)
            assert(event == "CHAT_MSG_SYSTEM" and not filter)
            filter = callback
        end,
    }
    assert(loadfile(addon))()
    assert(filter)
    return function(tab, message, ...)
        return filter({ GetName = function() return tab end }, "CHAT_MSG_SYSTEM", message, ...)
    end
end

local function eq(actual, expected)
    assert(actual == expected, ("expected %s, got %s"):format(tostring(expected), tostring(actual)))
end
local function test(name, fn)
    local ok, err = pcall(fn)
    if not ok then error(name .. ": " .. tostring(err), 0) end
    count = count + 1
    print("ok - " .. name)
end
local function unchanged(filter, message)
    local suppress, output = filter("ChatFrame3", message)
    eq(suppress, false)
    eq(output, nil)
end
local function rewritten(filter, message, expected)
    local suppress, output = filter("ChatFrame3", message)
    eq(suppress, false)
    eq(output, expected)
end

test("returns the same replacement to each WoW chat tab and preserves event arguments", function()
    local filter = setup({colors = {player = "ffaabbcc"}})
    for _, tab in ipairs({"ChatFrame1", "ChatFrame3", "ChatFrame7"}) do
        local suppress, output, a, b, c = filter(tab, "Alice rolls 42 (1-100)", "author", nil, 12)
        eq(suppress, false)
        eq(output, "|cffaabbccFantine Bell|r rolls 42 (1-100)")
        eq(a, "author")
        eq(b, nil)
        eq(c, 12)
    end
end)

test("French text and exact numeric tokens survive the rewrite", function()
    local filter = setup({template = "%s obtient %d (%d-%d)."})
    rewritten(filter, "Alice obtient 007 (1-100).", "|cff4080ffFantine Bell|r obtient 007 (1-100).")
end)

test("positional placeholders and literal Lua-pattern punctuation", function()
    local filter = setup({template = "[%2$d] %1$s : %3$d-%4$d (+100%%)."})
    rewritten(filter, "[17] Alice : 1-30 (+100%).", "[17] |cff4080ffFantine Bell|r : 1-30 (+100%).")
    unchanged(filter, "[17] Alice : 1-30 (+100%)!")
end)

test("matches the exact realm and skips ambiguous or unknown rollers", function()
    local filter = setup({
        roster = {player = roller, party1 = {"Alice", "Les Sentinelles", "MAGE"}},
        names = {player = "Fantine", party1 = "Lena"},
    })
    rewritten(filter, "Alice-LesSentinelles rolls 4 (1-6)", "|cff4080ffLena|r rolls 4 (1-6)")
    rewritten(filter, "Alice-KirinTor rolls 4 (1-6)", "|cff4080ffFantine|r rolls 4 (1-6)")
    unchanged(filter, "Alice rolls 4 (1-6)")
    unchanged(filter, "Alice-Sargeras rolls 4 (1-6)")
    unchanged(filter, "Unknown rolls 4 (1-6)")
end)

test("raid aliases do not count as two copies of the local player", function()
    local filter = setup({roster = {player = roller, raid1 = roller, raid40 = {"Bob", "", "MAGE"}},
        names = {player = "Fantine", raid40 = "Alpaw"}, raid = true})
    rewritten(filter, "Alice rolls 1 (1-6)", "|cff4080ffFantine|r rolls 1 (1-6)")
    rewritten(filter, "Bob rolls 6 (1-6)", "|cff4080ffAlpaw|r rolls 6 (1-6)")
end)

test("falls back to the full profile name when the register API errors", function()
    local filter = setup({getName = function() error("profile not ready") end,
        fallback = {player = "Fantine Bell"}, classColors = {}, colors = {player = "invalid"}})
    rewritten(filter, "Alice rolls 3 (1-6)", "|cff4080ffFantine Bell|r rolls 3 (1-6)")
end)

test("passes through messages without a usable RP name", function()
    unchanged(setup({noTRP = true}), "Alice rolls 5 (1-6)")
    unchanged(setup({names = {player = "Alice"}}), "Alice rolls 5 (1-6)")
    unchanged(setup({names = {player = "Alice"}}), "Alice-KirinTor rolls 5 (1-6)")
end)

test("leaves unrelated and malformed system messages unchanged", function()
    local filter = setup()
    unchanged(filter, "Alice has joined the party.")
    unchanged(filter, "Alice rolls 4 (1-6) more text")
    unchanged(filter, "Alice rolls none (1-6)")
    unchanged(filter, nil)
    unchanged(setup({template = "%s rolls %d"}), "Alice rolls 5")
end)

test("leaves client-protected messages untouched", function()
    local message = "Alice rolls 5 (1-6)"
    unchanged(setup({secret = function(value) return value == message end}), message)
end)

test("uses a neutral color when class data is unavailable", function()
    local filter = setup({roster = {player = {"Alice", ""}}})
    rewritten(filter, "Alice rolls 1 (1-6)", "|cffffffffFantine Bell|r rolls 1 (1-6)")
end)

test("uses custom class color and renders pipe characters literally", function()
    local filter = setup({names = {player = "A|B"}, classColors = {MAGE = {r = 1, g = 0, b = 0}}})
    rewritten(filter, "Alice rolls 5 (1-6)", "|cffff0000A||B|r rolls 5 (1-6)")
end)

print(("%d regression tests passed"):format(count))
