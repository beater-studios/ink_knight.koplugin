-- What the plugin knows of the chess engines a reader may drop into the engines folder (engines.lua), and the 8 levels
-- each offers as an opponent. An engine is recognized by its file name before it runs (some need arguments to speak
-- UCI at all) and by the name it gives itself ("id name") once it answered. One the plugin does not know still plays:
-- its levels come from the options it lists (UCI_Elo, Skill Level), or else from the depth and time of its search.
-- No KOReader here.
local Profiles = {}

-- The levels: what each tile of the offline menu asks of the engine.
Profiles.COUNT = 8

-- The plugin's Stockfish 11 levels, from a beginner to the full engine: Skill Level (worse moves the lower it is)
-- with less depth and time for the lower ones. Like the 8 of the computer of Lichess.
Profiles.STOCKFISH_LEVELS = {
    { skill = 0, depth = 1, milliseconds = 100 },
    { skill = 3, depth = 2, milliseconds = 150 },
    { skill = 6, depth = 3, milliseconds = 200 },
    { skill = 9, depth = 5, milliseconds = 300 },
    { skill = 11, depth = 7, milliseconds = 400 },
    { skill = 14, depth = 9, milliseconds = 600 },
    { skill = 17, depth = 12, milliseconds = 900 },
    { skill = 20, milliseconds = 1500 },
}

-- For an engine with no way to play weaker: only its depth and time held back.
local DEPTH_LADDER = {
    { depth = 1, milliseconds = 100 },
    { depth = 2, milliseconds = 150 },
    { depth = 3, milliseconds = 200 },
    { depth = 5, milliseconds = 300 },
    { depth = 7, milliseconds = 400 },
    { depth = 9, milliseconds = 600 },
    { depth = 12, milliseconds = 900 },
    { milliseconds = 1500 },
}

-- For a neural network engine (lc0 with a net that is not a Maia): the number of positions it looks at.
local NODE_LADDER = { 1, 2, 4, 8, 16, 32, 64, 128 }

-- A rating for an engine that takes one (UCI_Elo), so most tiles fall where people play: from its lowest to at most
-- this, unless its lowest is already higher.
local ELO_TOP = 2400

-- Each profile: id; name, shown when the engine gives none; files, Lua patterns for its file name (lower case);
-- names, patterns for its "id name"; and what differs from the rule for engines the plugin does not know:
--   strength: "stockfish", "lc0" or nil (from the options).
--   analysis: false when its evaluations cannot judge moves (Maia: a single look at the position, no search).
--   chess960: false when it does not play Chess960.
--   args: arguments it needs to speak UCI.
--   options: options set once, after "uci" (sent only when the engine lists them).
--   weights: patterns of the weight files it needs next to it (lc0); without one it cannot play.
--   check_seconds: how long its first start may take to answer, when longer than usual (loading a network).
--   xboard: it speaks only the xboard protocol, which the plugin does not.
--   slow: a note that it is heavy for an e-reader.
Profiles.LIST = {
    { id = "lc0", name = "Leela Chess Zero", files = { "^lc0" }, names = { "^Lc0" }, strength = "lc0", weights = { "%.pb%.gz$", "%.pb$", "%.onnx$" },
      options = { { "Threads", 1 }, { "MinibatchSize", 1 }, { "NNCacheSize", 20000 } }, check_seconds = 20, slow = true },
    -- Stockfish also has UCI_Elo, but from 1350 only: its Skill Level goes lower, as the plugin's own Stockfish plays.
    { id = "fairy-stockfish", name = "Fairy-Stockfish", files = { "^fairy" }, names = { "^Fairy%-Stockfish" }, strength = "stockfish", options = { { "UCI_Variant", "chess" } } },
    { id = "stockfish", name = "Stockfish", files = { "^stockfish" }, names = { "^Stockfish" }, strength = "stockfish" },
    { id = "rodent", name = "Rodent", files = { "^rodent" }, names = { "^Rodent" } },
    { id = "komodo", name = "Komodo", files = { "^komodo", "^dragon" }, names = { "^Komodo", "^Dragon" } },
    { id = "gnuchess", name = "GNU Chess", files = { "^gnuchess" }, names = { "^GNU Chess" }, args = { "--uci" } },
    { id = "crafty", name = "Crafty", files = { "^crafty" }, names = { "^Crafty" }, xboard = true },
    { id = "phalanx", name = "Phalanx", files = { "^phalanx" }, names = { "^Phalanx" }, xboard = true },
    { id = "sjeng", name = "Sjeng", files = { "^sjeng" }, names = { "^Sjeng" }, xboard = true },
}

Profiles.GENERIC = { id = "generic" }

local function matches(text, patterns)
    for _, pattern in ipairs(patterns or {}) do
        if text:find(pattern) then
            return true
        end
    end
    return false
end

-- The profile of an engine: by its "id name" when known (it wins), else by its file name; the generic one otherwise.
function Profiles.match(id_name, file_name)
    if id_name then
        for _, profile in ipairs(Profiles.LIST) do
            if matches(id_name, profile.names) then
                return profile
            end
        end
    end
    local file = (file_name or ""):lower():gsub("^.*/", "")
    for _, profile in ipairs(Profiles.LIST) do
        if matches(file, profile.files) then
            return profile
        end
    end
    return Profiles.GENERIC
end

-- An "option name ... type ..." line of the answer to "uci": { name, type, default, min, max, vars }, or nil.
function Profiles.parse_option(line)
    local name, rest = line:match("^option name (.-) type (.*)$")
    if not name then
        return nil
    end
    -- The words after the type, each field running to the next keyword, as UCI has it (a value may hold spaces).
    local option = { name = name, vars = {} }
    local field, words = "type", {}
    local function close()
        local value = table.concat(words, " ")
        if field == "var" then
            option.vars[#option.vars + 1] = value
        elseif field == "min" or field == "max" then
            option[field] = tonumber(value)
        elseif value ~= "" or field == "default" then
            option[field] = value
        end
        words = {}
    end
    for word in rest:gmatch("%S+") do
        if word == "default" or word == "min" or word == "max" or word == "var" then
            close()
            field = word
        else
            words[#words + 1] = word
        end
    end
    close()
    return option
end

local function round(value, step)
    return math.floor(value / step + 0.5) * step
end

local function spread(low, high, count, step)
    local out = {}
    for i = 1, count do
        out[i] = round(low + (high - low) * (i - 1) / (count - 1), step)
    end
    return out
end

-- How an engine is made to play weaker: "maia1" (lc0 with a Maia net), "lc0", "stockfish" (the plugin's
-- table), "elo" (UCI_LimitStrength and UCI_Elo), "skill" (Skill Level) or "depth".
function Profiles.strength(profile, options, weights)
    options = options or {}
    if profile.strength == "lc0" then
        local name = weights and weights:lower():gsub("^.*/", "") or ""
        return name:find("^maia%-%d%d%d%d") and "maia1" or "lc0"
    elseif profile.strength == "stockfish" then
        return "stockfish"
    elseif options.UCI_LimitStrength and options.UCI_Elo and options.UCI_Elo.min and options.UCI_Elo.max then
        return "elo"
    elseif options["Skill Level"] and options["Skill Level"].max then
        return "skill"
    end
    return "depth"
end

-- The 8 levels of an engine: each { elo (the rating shown, when the level is one), options = { { name, value } },
-- limits = { milliseconds, depth, nodes } }. weights: the net of an lc0. A Maia-1 net is a single rating: one level.
function Profiles.levels(profile, options, weights)
    options = options or {}
    local kind = Profiles.strength(profile, options, weights)
    local levels = {}
    if kind == "maia1" then
        local elo = tonumber((weights:lower():gsub("^.*/", "")):match("^maia%-(%d%d%d%d)"))
        levels[1] = { elo = elo, options = {}, limits = { nodes = 1, milliseconds = 1000 } }
    elseif kind == "lc0" then
        for i, nodes in ipairs(NODE_LADDER) do
            levels[i] = { options = {}, limits = { nodes = nodes, milliseconds = 5000 } }
        end
    elseif kind == "elo" then
        local low = options.UCI_Elo.min
        local high = math.max(low, math.min(options.UCI_Elo.max, ELO_TOP))
        for i, elo in ipairs(spread(low, high, Profiles.COUNT, 50)) do
            elo = math.max(low, math.min(options.UCI_Elo.max, elo))
            levels[i] = { elo = elo, options = { { "UCI_LimitStrength", "true" }, { "UCI_Elo", elo } }, limits = { milliseconds = 1000 } }
        end
    elseif kind == "skill" or kind == "stockfish" then
        local option = options["Skill Level"] or { min = 0, max = 20 }
        for i, level in ipairs(Profiles.STOCKFISH_LEVELS) do
            local skill = round(option.min + (option.max - option.min) * level.skill / 20, 1)
            levels[i] = { options = { { "Skill Level", skill } }, limits = { milliseconds = level.milliseconds, depth = level.depth } }
        end
    else
        for i, level in ipairs(DEPTH_LADDER) do
            levels[i] = { options = {}, limits = { milliseconds = level.milliseconds, depth = level.depth } }
        end
    end
    -- The strongest level of an engine held by its time alone: the one the reader may give more time (engine_time).
    if kind == "stockfish" or kind == "skill" or kind == "depth" then
        levels[#levels].timed = true
    end
    return levels
end

-- What sets an engine back to its full strength, for a hint or an analysis after it played as an opponent.
function Profiles.full_strength(options)
    options = options or {}
    local out = {}
    if options.UCI_LimitStrength then
        out[#out + 1] = { "UCI_LimitStrength", "false" }
    end
    if options["Skill Level"] and options["Skill Level"].max then
        out[#out + 1] = { "Skill Level", options["Skill Level"].max }
    end
    return out
end

-- Whether an engine can serve for hints and the analysis of games: it searches and gives evaluations. engine_lua: the
-- reader's own say, from the engine's engine.lua, which wins.
function Profiles.can_analyze(profile, engine_lua)
    if engine_lua and engine_lua.analysis ~= nil then
        return engine_lua.analysis == true
    end
    return profile.analysis ~= false and not profile.xboard
end

return Profiles
