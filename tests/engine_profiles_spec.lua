package.path = "./?.lua;" .. package.path
local Profiles = require("ink_knight/engine_profiles")

local passed, failed = 0, 0
local function test(name, fn)
    local ok, err = pcall(fn)
    if ok then
        passed = passed + 1
    else
        failed = failed + 1
        print("FAILED: " .. name .. "\n  " .. tostring(err))
    end
end
local function eq(actual, expected)
    if actual ~= expected then
        error(string.format("expected %s, got %s", tostring(expected), tostring(actual)), 2)
    end
end

-- The answer of a real engine to "uci" (tests/engines): its "id name" and its options by name.
local function dump(name)
    local file = assert(io.open("tests/engines/" .. name .. ".uci", "rb"))
    local id, options = nil, {}
    for line in file:lines() do
        id = id or line:match("^id name (.+)$")
        local option = Profiles.parse_option(line)
        if option then
            options[option.name] = option
        end
    end
    file:close()
    return id, options
end

local function option_value(level, name)
    for _, pair in ipairs(level.options) do
        if pair[1] == name then
            return pair[2]
        end
    end
end

test("options are read with their values, spaces and all", function()
    local o = Profiles.parse_option("option name Skill Level type spin default 20 min -20 max 20")
    eq(o.name, "Skill Level")
    eq(o.type, "spin")
    eq(o.default, "20")
    eq(o.min, -20)
    eq(o.max, 20)
    o = Profiles.parse_option("option name NullMove Pruning type combo default Fail High var Always var Fail High var Never")
    eq(o.default, "Fail High")
    eq(#o.vars, 3)
    eq(o.vars[2], "Fail High")
    o = Profiles.parse_option("option name Debug Log File type string default ")
    eq(o.default, "")
    eq(o.type, "string")
    eq(Profiles.parse_option("id name Stockfish 15.1"), nil)
end)

test("each real engine is recognized by its own name", function()
    for file, profile in pairs({ stockfish = "stockfish", ["fairy-stockfish"] = "fairy-stockfish", gnuchess = "gnuchess", toga2 = "generic" }) do
        local id = dump(file)
        eq(Profiles.match(id, "engine").id, profile)
    end
end)

test("before it answers, an engine is known by its file name", function()
    eq(Profiles.match(nil, "/mnt/us/koreader/ink_knight/engines/lc0/lc0").id, "lc0")
    eq(Profiles.match(nil, "GnuChess").id, "gnuchess")
    eq(Profiles.match(nil, "crafty-25.2").xboard, true)
    eq(Profiles.match(nil, "stockfish_16_armv7").id, "stockfish")
    eq(Profiles.match(nil, "ethereal").id, "generic")
    -- Its own name wins over the file's.
    eq(Profiles.match("Stockfish 16", "lc0").id, "stockfish")
end)

test("Stockfish keeps the plugin's table, though it has UCI_Elo", function()
    local id, options = dump("stockfish")
    local profile = Profiles.match(id)
    eq(Profiles.strength(profile, options), "stockfish")
    local levels = Profiles.levels(profile, options)
    eq(#levels, 8)
    eq(option_value(levels[1], "Skill Level"), 0)
    eq(levels[1].limits.depth, 1)
    eq(option_value(levels[8], "Skill Level"), 20)
    eq(levels[8].limits.depth, nil)
    eq(levels[8].limits.milliseconds, 1500)
end)

test("Fairy-Stockfish's skill goes from -20 to 20", function()
    local id, options = dump("fairy-stockfish")
    local levels = Profiles.levels(Profiles.match(id), options)
    eq(option_value(levels[1], "Skill Level"), -20)
    eq(option_value(levels[8], "Skill Level"), 20)
end)

test("an unknown engine with UCI_Elo plays at ratings across its range", function()
    local options = { UCI_LimitStrength = { name = "UCI_LimitStrength", type = "check" }, UCI_Elo = { name = "UCI_Elo", min = 800, max = 3000 } }
    local profile = Profiles.match("Arasan 24", "arasan")
    eq(Profiles.strength(profile, options), "elo")
    local levels = Profiles.levels(profile, options)
    eq(levels[1].elo, 800)
    eq(levels[8].elo, 2400)
    eq(option_value(levels[3], "UCI_LimitStrength"), "true")
    eq(option_value(levels[3], "UCI_Elo"), levels[3].elo)
    for i = 2, 8 do
        assert(levels[i].elo > levels[i - 1].elo, "ratings go up")
    end
end)

test("engines with no way to play weaker are held by depth and time", function()
    for _, file in ipairs({ "gnuchess", "toga2" }) do
        local id, options = dump(file)
        local levels = Profiles.levels(Profiles.match(id), options)
        eq(#levels, 8)
        eq(levels[1].limits.depth, 1)
        eq(#levels[1].options, 0)
        eq(levels[8].limits.depth, nil)
    end
end)

test("lc0 with a Maia-1 net is that net's rating; other nets count positions", function()
    local profile = Profiles.match(nil, "lc0")
    local maia = Profiles.levels(profile, {}, "/x/maia-1500.pb.gz")
    eq(#maia, 1)
    eq(maia[1].elo, 1500)
    eq(maia[1].limits.nodes, 1)
    local net = Profiles.levels(profile, {}, "/x/t1-256x10.pb.gz")
    eq(#net, 8)
    eq(net[1].limits.nodes, 1)
    eq(net[8].limits.nodes, 128)
end)

test("full strength undoes the weakening an engine has", function()
    local _, options = dump("stockfish")
    local full = Profiles.full_strength(options)
    eq(full[1][1], "UCI_LimitStrength")
    eq(full[1][2], "false")
    eq(full[2][1], "Skill Level")
    eq(full[2][2], 20)
    eq(#Profiles.full_strength(select(2, dump("toga2"))), 0)
end)

test("only engines that search judge moves, unless engine.lua says otherwise", function()
    eq(Profiles.can_analyze(Profiles.match("Stockfish 15.1")), true)
    eq(Profiles.can_analyze(Profiles.match(nil, "crafty")), false)
    eq(Profiles.can_analyze(Profiles.GENERIC, { analysis = false }), false)
    eq(Profiles.can_analyze(Profiles.match(nil, "crafty"), { analysis = true }), true)
end)

print(string.format("engine profiles: %d passed, %d failed", passed, failed))
if failed > 0 then
    os.exit(1)
end
