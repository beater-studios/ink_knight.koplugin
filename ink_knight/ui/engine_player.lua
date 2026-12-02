-- A chess engine for one screen that asks it for moves, as the opponent or for a hint: started on the first one, kept while the screen is open (starting it again would cost half a second on the Kindle each time), and read a little at a time between the frames, so the screen never freezes. Where the engine does not run, or once it stops answering, it says so and the screen goes on with the small engine.
local Chess = require("ink_knight/chess")
local Engines = require("ink_knight/engines")
local Profiles = require("ink_knight/engine_profiles")
local Sleep = require("ink_knight/sleep")

local EnginePlayer = {}
EnginePlayer.__index = EnginePlayer

-- The levels of the plugin's Stockfish as the opponent (engine_profiles.lua), which the offline menu counts.
EnginePlayer.LEVELS = Profiles.STOCKFISH_LEVELS

-- How long the strongest level may think on a move, by the reader's choice (the option engine_time, whose values are the keys here); normal is the time of the level. Only that level, and only for an engine held by its time there: the others are held by their depth and their weakening, so more time would change nothing in them.
EnginePlayer.THINK_MILLISECONDS = { normal = EnginePlayer.LEVELS[#EnginePlayer.LEVELS].milliseconds, long = 5000, longer = 15000 }

-- The levels of an engine (Stockfish by default): those of its options once checked, else the plugin's Stockfish table.
function EnginePlayer.levels(app, id)
    id = id or Engines.STOCKFISH
    return Engines.levels(app, id) or Profiles.levels(Profiles.match("Stockfish"), nil)
end

-- What to ask of an engine (Stockfish by default) for a move at a level: { milliseconds, depth, nodes, options, elo }, the time of the strongest one from the reader's choice.
function EnginePlayer.level_search(app, index, id)
    local levels = EnginePlayer.levels(app, id)
    local level = levels[index] or levels[#levels]
    local milliseconds = level.limits.milliseconds
    if level.timed then
        milliseconds = EnginePlayer.THINK_MILLISECONDS[app:option("engine_time")] or milliseconds
    end
    return { milliseconds = milliseconds, depth = level.limits.depth, nodes = level.limits.nodes, options = level.options, elo = level.elo }
end

local POLL_SECONDS = 0.1
-- Past the time asked for, this long without an answer means the engine is gone.
local GIVE_UP_SECONDS = 10
-- A pause this long between two looks at the engine means the device slept in between.
local STALL_SECONDS = 3

-- nil where the engine cannot be used. window: the screen whose timers it uses.
function EnginePlayer.new(app, window, id)
    if not id or not Engines.available(app, id) then
        return nil
    end
    return setmetatable({ app = app, window = window, id = id }, EnginePlayer)
end

-- The one for hints and analysis of a screen (owner.engine_player, created on the first call): the analysis engine, or nil where none runs or once it stopped answering: then the screen goes on with the small engine.
function EnginePlayer.of(owner, app, window)
    if owner.engine_player == nil then
        owner.engine_player = EnginePlayer.new(app, window, Engines.analysis_id(app)) or false
    end
    local player = owner.engine_player
    return player and player:usable() and player or nil
end

-- The opponent of a screen, one engine by its id: the hint's own player when the same engine (one process, not two, on a device with little memory), else owner.opponent_player.
function EnginePlayer.opponent(owner, app, window, id)
    local hints = EnginePlayer.of(owner, app, window)
    if hints and hints.id == id then
        return hints
    end
    if owner.opponent_player == nil or (owner.opponent_player and owner.opponent_player.id ~= id) then
        if owner.opponent_player then
            owner.opponent_player:close()
        end
        owner.opponent_player = EnginePlayer.new(app, window, id) or false
    end
    local player = owner.opponent_player
    return player and player:usable() and player or nil
end

-- Whether it can still be asked: false once the engine could not start or stopped answering.
function EnginePlayer:usable()
    return not self.failed and not self.closed
end

-- Asks for the best move of a position: initial_fen (nil for the usual start) and moves (UCI, separated by spaces) after it, so the engine sees the repetitions; or only fen. opts: milliseconds, depth and nodes (no limit by default), options ({ name, value } of a level; by default those that give the engine its full strength, for a hint). on_done(move, result) gets the move of the position and what the engine said ({ cp or mate for the side to move, depth }), or nothing when the engine failed; a search asked again or cancelled never calls it.
function EnginePlayer:best_move(opts, on_done)
    self:cancel()
    if not self:usable() then
        on_done(nil)
        return
    end
    if not self.engine then
        self.engine = Engines.start(self.app, self.id)
        if not self.engine then
            self.failed = true
            on_done(nil)
            return
        end
    end
    local fen = opts.fen or Chess.to_fen(Chess.start_position(opts.initial_fen))
    local position = Chess.from_moves(opts.fen or opts.initial_fen, opts.moves or "")
    self.engine:set_chess960(position.chess960 == true)
    for _, pair in ipairs(opts.options or Engines.full_strength(self.app, self.id)) do
        self.engine:set_option(pair[1], pair[2])
    end
    self.engine:search(fen, opts.moves, { milliseconds = opts.milliseconds, depth = opts.depth, nodes = opts.nodes })
    local asked = {}
    self.asked = asked
    local deadline = os.time() + math.ceil(opts.milliseconds / 1000) + GIVE_UP_SECONDS
    local looked_at = os.time()
    local function step()
        if self.asked ~= asked or self.closed then
            return
        end
        -- The time the device slept does not count: the engine slept too, and a search of several seconds asked right before the device was put to sleep would otherwise be taken for an engine that stopped.
        local now = os.time()
        if now - looked_at > STALL_SECONDS then
            deadline = deadline + (now - looked_at)
        end
        looked_at = now
        local result = self.engine:poll()
        if result then
            self.asked = nil
            on_done(result.best and Chess.parse_uci(position, result.best) or nil, result)
            return
        end
        if self.engine.ended or os.time() > deadline then
            self.asked = nil
            self:fail()
            on_done(nil)
            return
        end
        Sleep.schedule(self.window, POLL_SECONDS, step)
    end
    self.tick = step
    Sleep.schedule(self.window, POLL_SECONDS, step)
end

-- Drops the search under way, for a position that is gone (a move taken back, the game left).
function EnginePlayer:cancel()
    if self.asked then
        self.asked = nil
        if self.tick then
            Sleep.unschedule(self.window, self.tick)
        end
        if self.engine then
            self.engine:cancel()
        end
    end
end

function EnginePlayer:fail()
    self.failed = true
    if self.engine then
        self.engine:stop()
        self.engine = nil
    end
end

function EnginePlayer:close()
    self:cancel()
    self.closed = true
    if self.engine then
        self.engine:stop()
        self.engine = nil
    end
end

return EnginePlayer
