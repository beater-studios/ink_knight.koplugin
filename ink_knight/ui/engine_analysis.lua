-- A game analyzed on the device by the analysis engine (the plugin's Stockfish, or the reader's choice, engines.lua): each position searched in turn, and the move played from it searched alone when it is not the best one, a little at a time between the frames of the screen, then each move judged as Lichess judges it (engine_review.lua). Only where such an engine runs; elsewhere the offline games keep the small engine.
local UIManager = require("ui/uimanager")

local Chess = require("ink_knight/chess")
local EngineReview = require("ink_knight/engine_review")
local Engines = require("ink_knight/engines")
local Sleep = require("ink_knight/sleep")

local EngineAnalysis = {}
EngineAnalysis.__index = EngineAnalysis

-- How deep each position is searched, by the level the reader chose (the option analysis_level, whose values are the keys here); how long a move takes at each on the Kindle, its two searches counted (measured on 2026-11-18: 32, 67 and 109 s for a game of 53 moves, both sides counted, and 1.27 s a move at normal over 6 games); and the longest a search may take, a few times what the Kindle needs, so a slower device is held to a few seconds for each move instead of to a depth it cannot reach in time. A depth and not a time, so every position is searched alike and the same game gets the same marks; with 0.7 s for each, as before, two analyses of a game differed.
EngineAnalysis.LEVELS = {
    quick = { depth = 10, seconds = 0.6, milliseconds = 2500 },
    normal = { depth = 12, seconds = 1.25, milliseconds = 5000 },
    deep = { depth = 14, seconds = 2, milliseconds = 8000 },
}

function EngineAnalysis.level(app)
    return EngineAnalysis.LEVELS[app:option("analysis_level")]
end

-- A length of time in words: "about 35 seconds", "about 2 minutes".
function EngineAnalysis.time_text(s, seconds)
    if seconds < 55 then
        return string.format(s.about_seconds, math.max(5, math.floor(seconds / 5 + 0.5) * 5))
    end
    local minutes = math.floor(seconds / 60 + 0.5)
    return minutes <= 1 and s.about_minute or string.format(s.about_minutes, minutes)
end

-- About how long the analysis of a game of so many moves (of both sides) takes, in seconds, at a level (the reader's by default).
function EngineAnalysis.seconds_for(app, moves, level)
    return (moves + 1) * (level and EngineAnalysis.LEVELS[level] or EngineAnalysis.level(app)).seconds
end
local POLL_SECONDS = 0.1
-- A search with no answer after this long is looked into: an engine that stopped (killed for memory, or never started)
-- ends the analysis, checked every few seconds; past the last limit it ends anyway, so it never waits forever.
local CHECK_AFTER_SECONDS, CHECK_EVERY_SECONDS, GIVE_UP_SECONDS = 15, 2, 60

-- Starts the checks of the engines without waiting for them, so the first page that needs one (the levels of the
-- offline menu) opens at once: called when the plugin opens. Not the timers of a window: a check ends even if the
-- plugin closes first, so the engine never stays running.
function EngineAnalysis.prepare(app, done)
    Engines.prepare(app, function(seconds, fn) UIManager:scheduleIn(seconds, fn) end, done)
end

-- Whether an engine for hints and analysis runs here, asked by everything that would use one (engines.lua checks it
-- once, and keeps a yes until the binary changes).
function EngineAnalysis.available(app)
    return Engines.analysis_id(app) ~= nil
end

-- opts: app, window (the screen whose timers it uses), initial_fen, moves (UCI, as a list), on_progress(position, total),
-- counted from 1, on_done(result): result is { moves = { { judgment, eval_text, best, best_uci, white_cp, white_score,
-- white_mate } }, summary = { white, black } },
-- or nil when the engine stopped answering.
function EngineAnalysis.start(opts)
    local id = Engines.analysis_id(opts.app)
    local engine = id and Engines.start(opts.app, id)
    if not engine then
        return nil
    end
    for _, pair in ipairs(Engines.full_strength(opts.app, id)) do
        engine:set_option(pair[1], pair[2])
    end
    local self = setmetatable({ opts = opts, engine = engine, positions = {}, movers = {}, scores = {}, played = {}, best = {}, index = 0, level = EngineAnalysis.level(opts.app) }, EngineAnalysis)
    local position = Chess.start_position(opts.initial_fen)
    self.positions[0] = position
    self.start_fen = Chess.to_fen(position)
    if position.chess960 then
        engine:set_chess960(true)
    end
    for i, uci in ipairs(opts.moves) do
        local after = Chess.apply_uci(position, uci)
        if not after then
            break
        end
        self.movers[i] = position.turn
        self.positions[i] = after
        position = after
    end
    self.total = #self.movers + 1
    self.tick = function() self:step() end
    self:next_position()
    return self
end

function EngineAnalysis:next_position()
    local position = self.positions[self.index]
    if not position then
        self:finish()
        return
    end
    self.opts.on_progress(self.index + 1, self.total)
    local ending = Chess.ending(position)
    if ending == "mate" or ending == "stalemate" then
        self.scores[self.index] = EngineReview.final_score(ending)
        self.index = self.index + 1
        Sleep.schedule(self.opts.window, 0, self.tick)
        return
    end
    self:search(nil, self.level.depth)
end

-- Searches the position of now: all its moves, or only one, the move played from it, to the depth the search of all reached, so the two scores compare even when the time cut that one short. From the start with the moves played, so the engine sees the repetitions.
function EngineAnalysis:search(only, depth)
    self.only = only
    self.engine:search(self.start_fen, table.concat(self.opts.moves, " ", 1, self.index), { milliseconds = self.level.milliseconds, depth = depth, only = only })
    self.searched_at = os.time()
    Sleep.schedule(self.opts.window, POLL_SECONDS, self.tick)
end

function EngineAnalysis:step()
    if self.cancelled then
        return
    end
    if self.engine.searching then
        local result = self.engine:poll()
        if not result then
            local now = os.time()
            local waited = now - self.searched_at
            -- An engine that ended is known at once from its output; one that hangs, by asking the system.
            local dead = self.engine.ended == true
            if not dead and waited > CHECK_AFTER_SECONDS and now - (self.checked_at or 0) >= CHECK_EVERY_SECONDS then
                self.checked_at = now
                dead = not self.engine:alive()
            end
            if dead or waited > GIVE_UP_SECONDS then
                self:cancel()
                self.opts.on_done(nil)
                return
            end
            Sleep.schedule(self.opts.window, POLL_SECONDS, self.tick)
            return
        end
        local score = { cp = result.cp, mate = result.mate }
        local move = self.movers[self.index + 1] and self.opts.moves[self.index + 1]
        if self.only then
            -- The move played, searched alone: its score from the same position and depth as the best one.
            self.played[self.index + 1] = score
        else
            self.scores[self.index] = score
            self.best[self.index + 1] = result.best
            if move and result.best == move then
                self.played[self.index + 1] = score
            elseif move then
                self:search(move, math.max(1, math.min(self.level.depth, tonumber(result.depth) or self.level.depth)))
                return
            end
        end
        self.index = self.index + 1
    end
    self:next_position()
end

function EngineAnalysis:finish()
    self.engine:stop()
    local judged, summary = EngineReview.judge(self.scores, self.movers, self.played)
    local moves = {}
    for i = 1, #self.movers do
        local entry = judged[i] or {}
        local best = self.best[i]
        if entry.judgment and best and best ~= self.opts.moves[i] then
            local move = Chess.parse_uci(self.positions[i - 1], best)
            entry.best = move and Chess.to_san(self.positions[i - 1], move) or nil
            entry.best_uci = move and best or nil
        end
        moves[i] = entry
    end
    self.opts.on_done({ moves = moves, summary = { white = summary.w, black = summary.b, source = "plugin" } })
end

function EngineAnalysis:cancel()
    if not self.cancelled then
        self.cancelled = true
        Sleep.unschedule(self.opts.window, self.tick)
        self.engine:stop()
    end
end

return EngineAnalysis
