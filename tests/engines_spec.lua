package.path = "./?.lua;" .. package.path
local Engines = require("ink_knight/engines")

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

local function shell(command)
    local pipe = io.popen(command)
    local out = pipe:read("*a")
    pipe:close()
    return out
end

-- What engines.lua needs of KOReader, from the shell, so the test runs with a bare LuaJIT.
Engines.env = {
    lfs = {
        dir = function(path)
            local names = {}
            for name in shell("ls -A '" .. path .. "' 2>/dev/null"):gmatch("[^\n]+") do
                names[#names + 1] = name
            end
            local i = 0
            return function()
                i = i + 1
                return names[i]
            end
        end,
        attributes = function(path, what)
            local kind = shell("if [ -d '" .. path .. "' ]; then echo directory; elif [ -f '" .. path .. "' ]; then echo file; fi"):match("%S+")
            if what == "mode" then
                return kind
            elseif what == "modification" then
                return kind and tonumber(shell("stat -c %Y '" .. path .. "'"):match("%d+"))
            end
        end,
    },
    now = function()
        return tonumber(shell("date +%s.%N"))
    end,
    sleep = function(seconds)
        os.execute("sleep " .. seconds)
    end,
}

local root = shell("mktemp -d"):match("%S+")
local function write(path, text, executable)
    os.execute("mkdir -p '" .. path:match("^(.*)/") .. "'")
    local file = assert(io.open(path, "wb"))
    file:write(text)
    file:close()
    if executable then
        os.execute("chmod +x '" .. path .. "'")
    end
end

-- An ELF header for a processor: 32-bit, little endian, the machine at offset 18.
local function elf(machine)
    return "\127ELF\1\1\1" .. string.rep("\0", 11) .. string.char(machine % 256, math.floor(machine / 256)) .. string.rep("\0", 20)
end

-- A small UCI engine in shell, which says its name and options and answers isready; or one that never does.
local FAKE = [[#!/bin/sh
while read line; do
  case "$line" in
    uci) echo "id name Fake Engine 1.0"; echo "option name Hash type spin default 16 min 1 max 64";
         echo "option name UCI_LimitStrength type check default false";
         echo "option name UCI_Elo type spin default 1500 min 1000 max 2000"; echo "uciok";;
    isready) echo "readyok";;
    quit) exit 0;;
  esac
done
]]
local MUTE = "#!/bin/sh\nexec cat > /dev/null\n"

local settings_store = {}
local app = {
    plugin_dir = root .. "/plugin",
    settings = { readSetting = function(_, key) return settings_store[key] end },
    save_setting = function(_, key, value) settings_store[key] = value end,
    engine_dir = function() return root .. "/run" end,
    data_dir = function() return root .. "/data" end,
    option = function(_, key) return key == "analysis_engine" and "stockfish" or nil end,
}

local folder = root .. "/data/engines"
write(folder .. "/fake", FAKE, true)
write(folder .. "/mute", MUTE, true)
write(folder .. "/README.txt", "the folder's explanation")
write(folder .. "/x64-engine", elf(62), true)
write(folder .. "/stockfish-pi", elf(40), true)
write(folder .. "/lc0/lc0", FAKE, true)
write(folder .. "/lc0/maia-1500.pb.gz", "net")
write(folder .. "/lc0/maia-1900.pb.gz", "net")
write(folder .. "/lc0/LICENSE.txt", "license")
write(folder .. "/leela/lc0", FAKE, true)
write(folder .. "/crafty/crafty", MUTE, true)
write(folder .. "/mine/engine.lua", 'return { name = "My Engine", binary = "run-me", args = { "--uci", 3 }, options = { Hash = 32 }, analysis = false, evil = os }')
write(folder .. "/mine/run-me", FAKE, true)
write(folder .. "/mine/notes.md", "notes")
write(folder .. "/sneaky/engine.lua", 'os.execute("touch ' .. root .. '/pwned"); return { name = "Sneaky" }')
write(folder .. "/sneaky/eng", FAKE, true)

local function by_id(list)
    local out = {}
    for _, entry in ipairs(list) do
        out[entry.id] = entry
    end
    return out
end

test("the folder's engines are found, data files and the README left out", function()
    local found = by_id(Engines.scan(folder, "arm"))
    assert(found["user:fake"] and found["user:mute"], "lone executables")
    eq(found["user:README.txt"], nil)
    eq(found["user:mine"].binary, folder .. "/mine/run-me")
    eq(found["user:mine"].name, "My Engine")
end)

test("a binary for another processor is told as such", function()
    local found = by_id(Engines.scan(folder, "arm"))
    eq(found["user:x64-engine"].problem, "architecture")
    eq(found["user:x64-engine"].arch_name, "x86-64")
    eq(found["user:stockfish-pi"].problem, nil)
    eq(Engines.architecture(folder .. "/fake", "arm"), "ok", "a script is left to its check")
end)

test("an lc0 is one engine for each of its nets, a Maia-1 net named by its rating", function()
    local found = by_id(Engines.scan(folder, "arm"))
    local maia = found["user:lc0/maia-1500.pb.gz"]
    assert(maia, "one engine per net")
    eq(maia.name, "Maia-1 1500")
    eq(maia.args[1], "--weights=" .. folder .. "/lc0/maia-1500.pb.gz")
    assert(found["user:lc0/maia-1900.pb.gz"])
    eq(found["user:leela"].problem, "weights", "an lc0 with no net cannot play")
end)

test("xboard engines are listed as such", function()
    eq(by_id(Engines.scan(folder, "arm"))["user:crafty"].problem, "xboard")
end)

test("engine.lua gives plain values only, and runs with nothing at hand", function()
    local mine = by_id(Engines.scan(folder, "arm"))["user:mine"]
    eq(mine.args[1], "--uci")
    eq(mine.args[2], "3")
    eq(mine.engine_lua.options[1][1], "Hash")
    eq(mine.engine_lua.options[1][2], "32")
    eq(mine.engine_lua.analysis, false)
    eq(mine.engine_lua.evil, nil)
    local sneaky = by_id(Engines.scan(folder, "arm"))["user:sneaky"]
    eq(sneaky.engine_lua, nil, "an engine.lua that fails is ignored")
    eq(io.open(root .. "/pwned", "rb"), nil, "engine.lua cannot run commands")
end)

test("the plugin's own engines only where they run, or as the environment names them", function()
    write(app.plugin_dir .. "/bin/stockfish-armhf", elf(40), true)
    eq(#Engines.builtins(app.plugin_dir, "x64"), 0)
    local arm = by_id(Engines.builtins(app.plugin_dir, "arm"))
    assert(arm.stockfish, "Stockfish on ARM")
end)

test("an engine that answers is checked once: its name and options kept", function()
    local entry = by_id(Engines.scan(folder, "arm"))["user:fake"]
    local info = Engines.check(app, entry)
    assert(info, "the fake engine answers")
    eq(info.name, "Fake Engine 1.0")
    eq(info.options.UCI_Elo.min, 1000)
    local saved = settings_store.engine_checks
    local count = 0
    for _ in pairs(saved) do
        count = count + 1
    end
    eq(count, 1)
    -- Its levels come from its options: ratings from 1000 to 2000.
    local levels = Engines.levels(app, entry)
    eq(levels[1].elo, 1000)
    eq(levels[8].elo, 2000)
end)

test("an engine that never answers is given up on, and not kept", function()
    Engines.CHECK_SECONDS = 0.5
    local entry = by_id(Engines.scan(folder, "arm"))["user:mute"]
    eq(Engines.check(app, entry), false)
    Engines.CHECK_SECONDS = 3
end)

test("prepare checks them one after the other, without waiting", function()
    Engines.forget(app)
    local timers = {}
    local finished = false
    Engines.list = function() return Engines.scan(folder, "arm") end
    Engines.prepare(app, function(_, fn) timers[#timers + 1] = fn end, function() finished = true end)
    local turns = 0
    while #timers > 0 and turns < 2000 do
        turns = turns + 1
        table.remove(timers, 1)()
    end
    eq(finished, true)
    local mine = by_id(Engines.scan(folder, "arm"))["user:mine"]
    eq(Engines.check(app, mine, true).name, "Fake Engine 1.0")
end)

os.execute("rm -rf '" .. root .. "'")
print(string.format("engines: %d passed, %d failed", passed, failed))
if failed > 0 then
    os.exit(1)
end
