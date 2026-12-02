-- The chess engines the plugin can use: its own Stockfish, built for the Kindle (bin/, 32-bit ARM, so only there), and those the reader drops into the engines folder, <KOReader data>/ink_knight/engines, kept by updates of
-- the plugin. In that folder, each engine is either a lone executable or a folder holding its executable, its weights
-- (lc0) and, optionally, an engine.lua that returns a table of plain values:
--   { name = "My engine", binary = "file in the folder", args = { "--uci" }, options = { Hash = 16 }, analysis = true }
-- engine_profiles.lua knows the common engines, so most need no engine.lua.
--
-- Before an engine is offered, it is started once and must answer "readyok"; what it said of itself (its name, its
-- options) is kept in the settings with the binary's size and date, so it is not asked again until the file changes. A
-- no lasts this session only, since it may come from a busy moment.
local Profiles = require("ink_knight/engine_profiles")
local UciEngine = require("ink_knight/uci_engine")

local Engines = {}

-- The built-in engines, by id.
Engines.STOCKFISH = "stockfish"
Engines.STOCKFISH_BINARY = "bin/stockfish-armhf"
-- How long a first start may take to answer, and the pause between looks at what it said. On the Kindle Stockfish
-- answers in 0.6 s.
Engines.CHECK_SECONDS = 3
-- Small, as the searches are short: Stockfish takes about 30 MB in all on the Kindle with this.
Engines.HASH_MB = 8
-- The folder's own explanation, and files that are not engines.
Engines.README = "README.txt"
local DATA_FILE = { ["%.txt$"] = true, ["%.md$"] = true, ["%.lua$"] = true, ["%.pb%.gz$"] = true, ["%.pb$"] = true,
    ["%.onnx$"] = true, ["%.nnue$"] = true, ["%.bin$"] = true, ["%.json$"] = true, ["%.cfg$"] = true, ["%.ini$"] = true,
    ["%.dat$"] = true, ["%.so$"] = true, ["%.dll$"] = true, ["%.exe$"] = true, ["%.tar$"] = true, ["%.zip$"] = true,
    ["%.gz$"] = true, ["%.rtbw$"] = true, ["%.rtbz$"] = true }

-- What the plugin needs of KOReader, filled in on first use, so the tests can give their own.
Engines.env = {}

local function env()
    local e = Engines.env
    if not e.lfs then
        local ok, lfs = pcall(require, "libs/libkoreader-lfs")
        e.lfs = ok and lfs or require("lfs")
    end
    if not e.now then
        local util = require("ffi/util")
        e.now = function()
            local seconds, microseconds = util.gettime()
            return seconds + microseconds / 1000000
        end
        e.sleep = function(seconds) util.usleep(math.floor(seconds * 1000000)) end
    end
    return e
end

local function exists(path)
    local file = path and io.open(path, "rb")
    if file then
        file:close()
        return true
    end
    return false
end

local function quote(text)
    return "'" .. tostring(text):gsub("'", "'\\''") .. "'"
end

-- The ELF machine of this processor (32-bit ARM, 64-bit ARM, x86-64, x86), from LuaJIT.
local MACHINE = { arm = 40, arm64 = 183, x64 = 62, x86 = 3 }
local MACHINE_NAME = { [40] = "armhf", [183] = "arm64", [62] = "x86-64", [3] = "x86" }

-- The name of this processor as builds of engines name it ("armhf" on the Kindle).
function Engines.this_architecture(arch)
    return MACHINE_NAME[MACHINE[arch or (jit and jit.arch)]] or tostring(arch or (jit and jit.arch))
end

-- What a binary was built for: "ok", or the name of another processor's (a dropped engine for the wrong device), read
-- from its ELF header. A script or anything else is left to its check.
function Engines.architecture(path, arch)
    local file = io.open(path, "rb")
    if not file then
        return "ok"
    end
    local head = file:read(20) or ""
    file:close()
    if #head < 20 or head:sub(1, 4) ~= "\127ELF" then
        return "ok"
    end
    local machine = head:byte(19) + head:byte(20) * 256
    if head:byte(6) == 2 then
        machine = head:byte(19) * 256 + head:byte(20)
    end
    local here = MACHINE[arch or (jit and jit.arch)]
    if not here or machine == here then
        return "ok"
    end
    return MACHINE_NAME[machine] or tostring(machine)
end

-- The engine.lua of a folder: a table of plain values, read with no access to anything (no functions, no globals),
-- or nil.
function Engines.read_engine_lua(path)
    local chunk = loadfile(path)
    if not chunk then
        return nil
    end
    setfenv(chunk, {})
    local ok, value = pcall(chunk)
    if not ok or type(value) ~= "table" then
        return nil
    end
    local out = {}
    if type(value.name) == "string" then
        out.name = value.name
    end
    if type(value.binary) == "string" and not value.binary:find("/", 1, true) then
        out.binary = value.binary
    end
    if type(value.analysis) == "boolean" then
        out.analysis = value.analysis
    end
    if type(value.args) == "table" then
        out.args = {}
        for _, arg in ipairs(value.args) do
            if type(arg) == "string" or type(arg) == "number" then
                out.args[#out.args + 1] = tostring(arg)
            end
        end
    end
    if type(value.options) == "table" then
        out.options = {}
        for name, v in pairs(value.options) do
            if type(name) == "string" and (type(v) == "string" or type(v) == "number" or type(v) == "boolean") then
                out.options[#out.options + 1] = { name, tostring(v) }
            end
        end
        table.sort(out.options, function(a, b) return a[1] < b[1] end)
    end
    return out
end

local function is_data(name)
    local lower = name:lower()
    if lower:sub(1, 1) == "." then
        return true
    end
    for pattern in pairs(DATA_FILE) do
        if lower:find(pattern) then
            return true
        end
    end
    return false
end

local function sorted_entries(lfs, dir)
    local names = {}
    local ok, iter, state = pcall(lfs.dir, dir)
    if not ok then
        return names
    end
    for name in iter, state do
        if name ~= "." and name ~= ".." then
            names[#names + 1] = name
        end
    end
    table.sort(names)
    return names
end

-- The engine of a folder: the binary named by its engine.lua, else the one file that is not data, else the one a
-- profile knows by name.
local function binary_of(lfs, dir, engine_lua)
    if engine_lua and engine_lua.binary then
        return dir .. "/" .. engine_lua.binary
    end
    local candidates, known = {}, nil
    for _, name in ipairs(sorted_entries(lfs, dir)) do
        local path = dir .. "/" .. name
        if lfs.attributes(path, "mode") == "file" and not is_data(name) then
            candidates[#candidates + 1] = path
            if not known and Profiles.match(nil, name) ~= Profiles.GENERIC then
                known = path
            end
        end
    end
    return known or (#candidates == 1 and candidates[1]) or nil
end

-- The weight files of a folder that a profile asks for (an lc0's nets), sorted.
local function weights_of(lfs, dir, profile)
    local found = {}
    for _, name in ipairs(sorted_entries(lfs, dir)) do
        local lower = name:lower()
        for _, pattern in ipairs(profile.weights or {}) do
            if lower:find(pattern) then
                found[#found + 1] = dir .. "/" .. name
                break
            end
        end
    end
    return found
end

-- The engines of the folder, each { id, name, binary, args, setup, profile, folder, weights, engine_lua, problem }:
-- problem, when it cannot be used, is "architecture" (with arch_name), "weights", "xboard" or "no_binary". An lc0 is
-- one engine for each of its nets: a Maia-1 net plays as a human of its rating, another as a network.
function Engines.scan(folder, arch)
    local lfs = env().lfs
    local list = {}
    for _, name in ipairs(sorted_entries(lfs, folder)) do
        local path = folder .. "/" .. name
        local mode = lfs.attributes(path, "mode")
        local entry
        if mode == "file" and not is_data(name) then
            entry = { id = "user:" .. name, folder = folder, binary = path, file_name = name }
        elseif mode == "directory" and name:sub(1, 1) ~= "." then
            local engine_lua = exists(path .. "/engine.lua") and Engines.read_engine_lua(path .. "/engine.lua") or nil
            local binary = binary_of(lfs, path, engine_lua)
            entry = { id = "user:" .. name, folder = path, binary = binary, engine_lua = engine_lua, file_name = binary and binary:match("[^/]+$") or name }
            if not binary then
                entry.problem = "no_binary"
            end
        end
        if entry then
            entry.profile = Profiles.match(nil, entry.file_name)
            entry.name = entry.engine_lua and entry.engine_lua.name or nil
            entry.args = entry.engine_lua and entry.engine_lua.args or entry.profile.args
            if entry.binary and not entry.problem then
                local built_for = Engines.architecture(entry.binary, arch)
                if built_for ~= "ok" then
                    entry.problem, entry.arch_name = "architecture", built_for
                end
            end
            if not entry.problem and entry.profile.xboard then
                entry.problem = "xboard"
            end
            if entry.profile.weights and not entry.problem then
                local nets = weights_of(lfs, entry.folder, entry.profile)
                if #nets == 0 then
                    entry.problem = "weights"
                    list[#list + 1] = entry
                else
                    for _, net in ipairs(nets) do
                        local one = {}
                        for k, v in pairs(entry) do
                            one[k] = v
                        end
                        local net_name = net:match("[^/]+$")
                        one.id = entry.id .. "/" .. net_name
                        one.weights = net
                        one.args = { "--weights=" .. net }
                        for _, arg in ipairs(entry.args or {}) do
                            one.args[#one.args + 1] = arg
                        end
                        local maia = net_name:lower():match("^maia%-(%d%d%d%d)")
                        one.name = one.name or (maia and ("Maia-1 " .. maia)) or nil
                        list[#list + 1] = one
                    end
                end
            else
                list[#list + 1] = entry
            end
        end
    end
    return list
end

-- The plugin's own engines, where they run (32-bit ARM), or where the environment names another for the checks on a
-- computer: INK_KNIGHT_STOCKFISH.
function Engines.builtins(plugin_dir, arch)
    arch = arch or (jit and jit.arch)
    local list = {}
    local named = os.getenv("INK_KNIGHT_STOCKFISH")
    local stockfish = named and named ~= "" and named or (arch == "arm" and plugin_dir .. "/" .. Engines.STOCKFISH_BINARY)
    if stockfish and exists(stockfish) then
        list[#list + 1] = { id = Engines.STOCKFISH, name = "Stockfish", binary = stockfish, builtin = true, profile = Profiles.match("Stockfish"), args = {} }
    end
    return list
end

-- The folder of the reader's engines, made with its README the first time.
function Engines.folder(app)
    -- Joined in parts: the package check reads "/engines" as a file of the plugin, whose engines/ holds the sources.
    return table.concat({ app:data_dir(), "engines" }, "/")
end

function Engines.ensure_folder(app, readme)
    local folder = Engines.folder(app)
    local lfs = env().lfs
    if lfs.attributes(folder, "mode") ~= "directory" then
        os.execute("mkdir -p " .. quote(folder))
    end
    local path = folder .. "/" .. Engines.README
    if readme and not exists(path) then
        local file = io.open(path, "wb")
        if file then
            file:write(readme)
            file:close()
        end
    end
    return folder
end

-- Every engine, the plugin's first; looked for once per session (Engines.forget to look again).
local listed = setmetatable({}, { __mode = "k" })

function Engines.list(app)
    local cached = listed[app]
    -- Looked at again if the plugin's folder became known since (the plugin's engines are in it).
    if not cached or cached.plugin_dir ~= app.plugin_dir then
        local list = app.plugin_dir and Engines.builtins(app.plugin_dir) or {}
        for _, entry in ipairs(Engines.scan(Engines.folder(app))) do
            list[#list + 1] = entry
        end
        cached = { plugin_dir = app.plugin_dir, list = list }
        listed[app] = cached
    end
    return cached.list
end

function Engines.get(app, id)
    for _, entry in ipairs(Engines.list(app)) do
        if entry.id == id then
            return entry
        end
    end
    return nil
end

-- The answers of the checks of this session, by key, and the checks under way.
local checked = {}
local probes = {}

-- What tells a binary (and its arguments) from another: a check holds until one of them changes.
local function key_of(entry)
    local lfs = env().lfs
    return {
        binary = entry.binary, args = table.concat(entry.args or {}, " "),
        size = UciEngine.size(entry.binary), modified = lfs.attributes(entry.binary, "modification"),
    }
end

local function key_text(key)
    return key.binary .. "\0" .. key.args
end

local function saved_check(app, key)
    local saved = app.settings:readSetting("engine_checks")
    local entry = type(saved) == "table" and saved[key_text(key)]
    if type(entry) == "table" and entry.size == key.size and entry.modified == key.modified and type(entry.options) == "table" then
        return entry
    end
    return nil
end

local function keep(app, entry, key, info)
    checked[key_text(key)] = info or false
    if info then
        local saved = app.settings:readSetting("engine_checks")
        saved = type(saved) == "table" and saved or {}
        saved[key_text(key)] = { size = key.size, modified = key.modified, name = info.name, options = info.options }
        app:save_setting("engine_checks", saved)
    else
        local ok, logger = pcall(require, "logger")
        if ok then
            logger.warn(string.format("Ink Knight: the engine %s did not answer on this device; asked again next session", tostring(entry.binary)))
        end
    end
end

-- What an engine said so far, read into probe: its name, its options and whether it is ready.
local function hear(probe)
    for _, line in ipairs(probe.engine:read_lines()) do
        probe.name = probe.name or line:match("^id name (.+)$")
        local option = Profiles.parse_option(line)
        if option then
            probe.options[option.name] = { type = option.type, min = option.min, max = option.max, default = option.default }
        end
        probe.ready = probe.ready or line == "readyok"
        probe.ended = probe.ended or line == UciEngine.ENDED
    end
    if probe.ready then
        return true
    elseif probe.ended or env().now() >= probe.deadline then
        return false
    end
    return nil
end

local function start_probe(app, entry)
    if not entry.binary or entry.problem then
        return nil
    end
    -- A copy over USB or from a zip may lose the execute bit.
    os.execute("chmod +x " .. quote(entry.binary) .. " 2>/dev/null")
    local engine = UciEngine.start(entry.binary, app:engine_dir(), { args = entry.args })
    if not engine then
        return nil
    end
    local seconds = entry.profile and entry.profile.check_seconds or Engines.CHECK_SECONDS
    return { engine = engine, options = {}, deadline = env().now() + seconds }
end

local function finish(app, entry, key, probe, ready)
    probes[key_text(key)] = nil
    probe.engine:stop()
    keep(app, entry, key, ready and { name = probe.name, options = probe.options } or nil)
end

-- The check of an engine: { name, options } once it answered, false when it does not run here, nil before it was
-- checked (only with peek). Asked by everything that would use it; the first time, the engine is started to see (at
-- most its check time), usually already done in the background by prepare.
function Engines.check(app, id, peek)
    local entry = type(id) == "table" and id or Engines.get(app, id)
    if not entry or entry.problem or not entry.binary then
        return false
    end
    local key = key_of(entry)
    local text = key_text(key)
    local probe = probes[text]
    if probe then
        if peek then
            local ready = hear(probe)
            if ready == nil then
                return nil
            end
            finish(app, entry, key, probe, ready)
        else
            local ready = hear(probe)
            while ready == nil do
                env().sleep(0.02)
                ready = hear(probe)
            end
            finish(app, entry, key, probe, ready)
        end
    elseif checked[text] == nil then
        local saved = saved_check(app, key)
        if saved then
            checked[text] = { name = saved.name, options = saved.options }
        elseif peek then
            return nil
        else
            probe = start_probe(app, entry)
            if not probe then
                keep(app, entry, key, nil)
            else
                local ready = hear(probe)
                while ready == nil do
                    env().sleep(0.02)
                    ready = hear(probe)
                end
                finish(app, entry, key, probe, ready)
            end
        end
    end
    return checked[text]
end

function Engines.available(app, id)
    return Engines.check(app, id) and true or false
end

-- Starts the checks of the engines without waiting for them, one after the other (the Kindle has a single core), so
-- the first page that needs one (the levels of the offline menu) opens at once: called when the plugin opens, the
-- plugin's engines first. schedule(seconds, fn): KOReader's timer, not a window's, so a check ends even if the plugin
-- closes first and the engine never stays running. done(), optional, once all were heard.
function Engines.prepare(app, schedule, done)
    local queue = {}
    for _, entry in ipairs(Engines.list(app)) do
        queue[#queue + 1] = entry
    end
    local function next_one()
        while #queue > 0 do
            local entry = table.remove(queue, 1)
            if not entry.problem then
                local key = key_of(entry)
                local text = key_text(key)
                if probes[text] then
                    -- Under way from another call (the one of the plugin's start, and Look again meanwhile): this one
                    -- waits for it, so done means every engine was heard.
                    local function later()
                        if probes[text] then
                            schedule(0.1, later)
                        else
                            next_one()
                        end
                    end
                    schedule(0.1, later)
                    return
                end
                if checked[text] == nil then
                    local saved = saved_check(app, key)
                    if saved then
                        checked[text] = { name = saved.name, options = saved.options }
                    else
                        local probe = start_probe(app, entry)
                        if not probe then
                            keep(app, entry, key, nil)
                        else
                            probes[text] = probe
                            local function look()
                                if probes[text] ~= probe then
                                    -- Finished meanwhile by a page that could not wait.
                                    return next_one()
                                end
                                local ready = hear(probe)
                                if ready == nil then
                                    schedule(0.1, look)
                                else
                                    finish(app, entry, key, probe, ready)
                                    next_one()
                                end
                            end
                            schedule(0.1, look)
                            return
                        end
                    end
                end
            end
        end
        if done then
            done()
        end
    end
    next_one()
end

-- Forgets what was found and checked: the folder is looked at again, and the engines asked again.
function Engines.forget(app, entry)
    if entry then
        local text = key_text(key_of(entry))
        checked[text] = nil
        local saved = app.settings:readSetting("engine_checks")
        if type(saved) == "table" then
            saved[text] = nil
            app:save_setting("engine_checks", saved)
        end
    end
    listed[app] = nil
end

-- The name to show for an engine: its own (engine.lua, or the plugin's for its own engines), else what it calls
-- itself, else its profile's, else its file's.
function Engines.display_name(app, entry)
    if entry.name then
        return entry.name
    end
    local info = Engines.check(app, entry, true)
    if info and info.name then
        return info.name
    end
    return entry.profile and entry.profile.name or entry.file_name or entry.id
end

-- The profile of a checked engine: by what it calls itself, which wins over its file name.
function Engines.profile(app, entry)
    local info = Engines.check(app, entry, true)
    if entry.builtin then
        return entry.profile
    end
    return Profiles.match(info and info.name, entry.file_name)
end

-- What to start an engine with: its arguments, the options of its profile and engine.lua, Threads 1 and a small
-- Hash (only those it has), and the names of its options.
function Engines.start(app, id)
    local entry = type(id) == "table" and id or Engines.get(app, id)
    local info = entry and Engines.check(app, entry)
    if not info then
        return nil
    end
    local profile = Engines.profile(app, entry)
    local setup = { { "Threads", 1 }, { "Hash", Engines.HASH_MB } }
    for _, pair in ipairs(profile.options or {}) do
        setup[#setup + 1] = pair
    end
    for _, pair in ipairs(entry.engine_lua and entry.engine_lua.options or {}) do
        setup[#setup + 1] = pair
    end
    local known = {}
    for name in pairs(info.options or {}) do
        known[name] = true
    end
    return UciEngine.start(entry.binary, app:engine_dir(), { args = entry.args, setup = setup, known = known })
end

-- The 8 levels of an engine as an opponent (engine_profiles.lua).
function Engines.levels(app, id)
    local entry = type(id) == "table" and id or Engines.get(app, id)
    local info = entry and Engines.check(app, entry)
    if not info then
        return nil
    end
    return Profiles.levels(Engines.profile(app, entry), info.options, entry.weights)
end

-- What sets an engine back to its full strength.
function Engines.full_strength(app, id)
    local info = Engines.check(app, id)
    return Profiles.full_strength(info and info.options)
end

function Engines.can_analyze(app, entry)
    return Profiles.can_analyze(Engines.profile(app, entry), entry.engine_lua)
end

-- Whether an engine plays Chess960: its profile does not say no, and it has the option.
function Engines.plays_chess960(app, entry)
    local info = Engines.check(app, entry, true)
    return Engines.profile(app, entry).chess960 ~= false and info and info.options and info.options.UCI_Chess960 ~= nil
end

-- The engine for hints and the analysis of games: the reader's choice when it runs here and can analyze, else the
-- plugin's Stockfish; nil where none runs.
function Engines.analysis_id(app)
    local chosen = app:option("analysis_engine")
    if chosen ~= Engines.STOCKFISH then
        local entry = Engines.get(app, chosen)
        if entry and Engines.can_analyze(app, entry) and Engines.available(app, entry) then
            return chosen
        end
    end
    return Engines.available(app, Engines.STOCKFISH) and Engines.STOCKFISH or nil
end

-- The engines that can be chosen as the opponent now: those whose check answered (prepare checks them all when the
-- plugin opens; a page never waits for the reader's engines).
function Engines.opponents(app)
    local out = {}
    for _, entry in ipairs(Engines.list(app)) do
        if not entry.problem and Engines.check(app, entry, true) then
            out[#out + 1] = entry
        end
    end
    return out
end

return Engines
