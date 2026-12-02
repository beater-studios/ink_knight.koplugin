-- A chess engine as a process of its own, spoken to in UCI: the plugin's Stockfish, or one the reader put
-- in the engines folder (engines.lua). The commands go to its input through a pipe, and what it says goes to a file the
-- screen reads a little at a time, so a search never freezes the interface; it runs at the lowest priority (nice 19),
-- since the Kindle has a single core. No KOReader here.
local UciEngine = {}
UciEngine.__index = UciEngine

-- The line the shell adds to the output once the engine ended, however it ended.
UciEngine.ENDED = "ink_knight: the engine ended"

local function quote(text)
    return "'" .. tostring(text):gsub("'", "'\\''") .. "'"
end

-- The size of a file, or nil, so a binary replaced by an update is told from the one before.
function UciEngine.size(path)
    local file = io.open(path, "rb")
    if not file then
        return nil
    end
    local size = file:seek("end")
    file:close()
    return size
end

-- Each process has files of its own, so two analyses at once never read each other's.
local started = 0

-- dir: a private folder for its output. opts, optional: args, a list of arguments for the binary; setup, a list of
-- { name, value } options sent once after "uci", before "isready"; known, the names of the options the engine has (from
-- its check, engines.lua), so set_option never sends it one it lacks. Returns the process, or nil when it cannot start.
function UciEngine.start(binary, dir, opts)
    opts = opts or {}
    os.execute("mkdir -p " .. quote(dir) .. " && chmod 700 " .. quote(dir))
    -- What a session that ended without stopping its engines left, and the names of earlier versions.
    if started == 0 then
        os.execute("rm -f " .. quote(dir) .. "/stockfish.out " .. quote(dir) .. "/stockfish.pid " .. quote(dir) .. "/stockfish-*.out " .. quote(dir) .. "/stockfish-*.pid " .. quote(dir) .. "/engine-*.out " .. quote(dir) .. "/engine-*.pid")
    end
    started = started + 1
    local base = string.format("%s/engine-%d", dir, started)
    local self = setmetatable({ out_path = base .. ".out", pid_path = base .. ".pid", offset = 0, partial = "", known = opts.known }, UciEngine)
    local command = quote(binary)
    for _, arg in ipairs(opts.args or {}) do
        command = command .. " " .. quote(arg)
    end
    os.remove(self.out_path)
    os.remove(self.pid_path)
    -- The engine runs beside the shell, which keeps reading the pipe after it ends: a write to an engine that died never meets a closed pipe, whose signal would close KOReader. The pid is the engine's own (nice runs it in place), and its file goes once the shell sees it end, so a number the system gives to another process is never killed. The shell then writes ENDED on a line of its own, even after a line the engine left unfinished when it was killed, which tells an engine that died at once from one still thinking. The pipe reaches it through descriptor 3: a POSIX shell such as busybox's on the Kindle, unlike bash, gives a job in the background /dev/null as its input before any redirection, so "<&0" would hand it /dev/null and it would quit at once. What else KOReader has open (pipes, sockets) is closed first where /proc lists it, so the engine holds none of it; numbers of two digits only where the shell can close them (busybox can, dash cannot, and would end at the attempt). Only the job's "Killed", after stop(), is kept out of KOReader's log.
    local script = string.format("exec 3<&0; big=; (eval 'exec 10<&-') 2>/dev/null && big=1; "
        .. "for fd in /proc/$$/fd/*; do n=${fd##*/}; [ \"$n\" -gt 3 ] 2>/dev/null || continue; "
        .. "[ ${#n} -gt 1 ] && [ -z \"$big\" ] && continue; eval \"exec $n<&-\"; done; "
        .. "nice -n 19 %s <&3 3<&- > %s 2>&1 & echo $! > %s; wait $! 2>/dev/null; rm -f %s; { echo; echo %s; } >> %s; cat > /dev/null",
        command, quote(self.out_path), quote(self.pid_path), quote(self.pid_path), quote(UciEngine.ENDED), quote(self.out_path))
    self.pipe = io.popen("sh -c " .. quote(script), "w")
    if not self.pipe then
        return nil
    end
    self:send("uci")
    for _, pair in ipairs(opts.setup or {}) do
        self:set_option(pair[1], pair[2])
    end
    self:send("isready")
    return self
end

function UciEngine:send(line)
    if self.pipe then
        self.pipe:write(line, "\n")
        self.pipe:flush()
    end
end

-- The complete lines it wrote since the last call.
function UciEngine:read_lines()
    local file = io.open(self.out_path, "rb")
    if not file then
        return {}
    end
    file:seek("set", self.offset)
    local chunk = file:read("*a") or ""
    file:close()
    self.offset = self.offset + #chunk
    local text = self.partial .. chunk
    local lines = {}
    local last = 1
    for line, stop in text:gmatch("([^\n]*)\n()") do
        lines[#lines + 1] = line
        last = stop
    end
    self.partial = text:sub(last)
    return lines
end

-- Starts a search of the position after moves (UCI, separated by spaces) from fen; with the moves the engine sees the
-- repetitions. poll() gives the result. limits: milliseconds, the time it may take; depth and nodes, optional limits
-- besides (for the weaker levels of an opponent, the analysis of a game, a neural network looking at a single
-- position), whichever comes first ending the search; only, a move (UCI) of the position, the only one searched, for
-- the score of a move played from the same position and depth as its best one.
function UciEngine:search(fen, moves, limits)
    self.result = { depth = 0 }
    self.searching = true
    local go = "go"
    if limits.depth then
        go = go .. " depth " .. math.floor(limits.depth)
    end
    if limits.nodes then
        go = go .. " nodes " .. math.floor(limits.nodes)
    end
    go = go .. " movetime " .. math.floor(limits.milliseconds)
    if limits.only then
        go = go .. " searchmoves " .. limits.only
    end
    self:send("position fen " .. fen .. (moves and moves ~= "" and (" moves " .. moves) or ""))
    self:send(go)
end

-- Whether the process still runs, asked of the system only when a search takes too long.
function UciEngine:alive()
    local file = io.open(self.pid_path, "rb")
    local pid = file and tonumber(file:read("*a"))
    if file then
        file:close()
    end
    if not pid then
        return false
    end
    local result = os.execute(string.format("kill -0 %d 2>/dev/null", pid))
    return result == 0 or result == true
end

-- Chess960, for a game that is one: castling then goes as the king taking its rook, as the plugin writes it. Not sent to
-- an engine that does not have the option, for the standard game it always plays.
function UciEngine:set_chess960(on)
    if on or not self.known or self.known.UCI_Chess960 then
        self:set_option("UCI_Chess960", on and "true" or "false")
    end
end

-- What a line of "info" says about the best line: depth, score (centipawns or mate, for the side to move) and the
-- first moves.
function UciEngine.read_info(line, into)
    if not line:match("^info ") or line:find(" upperbound", 1, true) or line:find(" lowerbound", 1, true) then
        return false
    end
    local multipv = tonumber(line:match(" multipv (%d+)"))
    if multipv and multipv ~= 1 then
        return false
    end
    local depth = tonumber(line:match(" depth (%d+)"))
    local cp = tonumber(line:match(" score cp (%-?%d+)"))
    local mate = tonumber(line:match(" score mate (%-?%d+)"))
    local pv = line:match(" pv (.+)$")
    if not depth or not (cp or mate) or not pv then
        return false
    end
    -- The line Stockfish 11 sends when the time runs out has only the first move of a depth it did not finish; the longer line of the depth before stays when it starts with the same move.
    local kept = into.pv
    if kept and not pv:find(" ", 1, true) and kept:sub(1, #pv + 1) == pv .. " " then
        pv = kept
    end
    into.depth, into.cp, into.mate, into.pv = depth, cp, mate, pv
    return true
end

-- Drops the search under way: the engine stops, and the bestmove it still sends for it is skipped, with what came before it. Not a readyok after the stop: Stockfish answers isready at once, while the search it stopped answers later, so the readyok can come first.
function UciEngine:cancel()
    if self.searching then
        self:send("stop")
        self.searching = false
        self.dropped = (self.dropped or 0) + 1
    end
end

-- A UCI option, such as "Skill Level", sent only when it changes, and only when the engine has it (where its options
-- are known).
function UciEngine:set_option(name, value)
    if self.known and not self.known[name] then
        return
    end
    self.options = self.options or {}
    if self.options[name] ~= value then
        self.options[name] = value
        self:send("setoption name " .. name .. " value " .. tostring(value))
    end
end

-- nil while it thinks; then { best, cp or mate, depth, pv } for the side to move, best being nil when the position has
-- no move.
function UciEngine:poll()
    if not self.searching then
        return nil
    end
    -- Every line read is looked at, so the end of an engine that died right after answering is not lost with the rest of the batch.
    local answer
    for _, line in ipairs(self:read_lines()) do
        if line == UciEngine.ENDED then
            self.ended = true
        elseif (self.dropped or 0) > 0 then
            if line:match("^bestmove ") then
                self.dropped = self.dropped - 1
            end
        elseif not answer and not UciEngine.read_info(line, self.result) then
            local best = line:match("^bestmove (%S+)")
            if best then
                self.searching = false
                self.result.best = best ~= "(none)" and best or nil
                answer = self.result
            end
        end
    end
    return answer
end

-- Ends the process: asked to quit, then killed if it has not, so closing never waits on it.
function UciEngine:stop()
    if not self.pipe then
        return
    end
    self:send("quit")
    local file = io.open(self.pid_path, "rb")
    local pid = file and tonumber(file:read("*a"))
    if file then
        file:close()
    end
    if pid then
        os.execute(string.format("kill -9 %d 2>/dev/null", pid))
    end
    self.pipe:close()
    self.pipe = nil
    os.remove(self.out_path)
    os.remove(self.pid_path)
end

return UciEngine
