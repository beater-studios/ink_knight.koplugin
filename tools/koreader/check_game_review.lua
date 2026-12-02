-- Goes through the analysis of a game played without internet, on the real screens: a game between two people where
-- black allows a mate, the analysis started from the finished game, canceled, started again, the review opened with
-- the blunder marked and the better move named, a second tap that opens the same review at once, and in a game
-- against the engine only the reader's moves looked at. With INK_KNIGHT_STOCKFISH naming a Stockfish, the same game
-- analyzed by it, and a game without the analysis of the site analyzed by the plugin's engine, which says so.
-- Usage: OUTPUT_DIR=<folder> KOREADER_DIR=... tools/koreader/run_headless.sh tools/koreader/check_game_review.lua
local plugin_dir = assert(os.getenv("PLUGIN_DIR"))
local out_dir = assert(os.getenv("OUTPUT_DIR"))
require("setupkoenv")
local DataStorage = require("datastorage")
G_defaults = require("luadefaults"):open()
G_reader_settings = require("luasettings"):open(DataStorage:getDataDir() .. "/settings.reader.lua")
package.path = plugin_dir .. "/?.lua;" .. package.path
-- As main.lua does: a game of Lichess keeps the device awake.
require("ink_knight/awake").install("ink_knight")
local Device = require("device")
local Screen = Device.screen
require("document/canvascontext"):init(Device)
local UIManager = require("ui/uimanager")
UIManager:init()
local Chess = require("ink_knight/chess")
local Home = require("ink_knight/ui/home")
local OfflineGame = require("ink_knight/ui/offline_game")

local failures = 0
local function check(condition, message)
    if not condition then
        failures = failures + 1
        print("FAILED: " .. message)
    end
end

local queue = {}
UIManager.scheduleIn = function(_, _, callback)
    queue[#queue + 1] = callback
end
local function run_queue(limit)
    for _ = 1, limit or 100000 do
        if #queue == 0 then
            return
        end
        local pending = queue
        queue = {}
        for _, callback in ipairs(pending) do
            callback()
        end
    end
end

local home = Home:new{ version = "0" }
UIManager:show(home)
local s = home.strings
local notices = {}
local real_info = home.info
home.info = function(self, text, ...)
    notices[#notices + 1] = text
    return real_info(self, text, ...)
end
home.settings:delSetting("two_player_game")
home.settings:delSetting("offline_game")

local function play(game, from, to)
    game:on_square(Chess.square_from_name(from))
    game:on_square(Chess.square_from_name(to))
end
local function ids(screen)
    local list = {}
    for _, button in ipairs(screen.state.buttons or {}) do
        list[#list + 1] = button.id
    end
    return table.concat(list, " ")
end
local function top_board()
    local stack = UIManager._window_stack
    for index = #stack, 1, -1 do
        local widget = stack[index].widget
        if widget.on_square then
            return widget
        end
    end
end

-- 1.e4 e5 2.Qh5 Nc6 3.Bc4 Nf6?? 4.Qxf7#
local game = OfflineGame.open(home, { two_players = true })
for _, move in ipairs({ { "e2", "e4" }, { "e7", "e5" }, { "d1", "h5" }, { "b8", "c6" }, { "f1", "c4" }, { "g8", "f6" }, { "h5", "f7" } }) do
    play(game, move[1], move[2])
end
check(game:is_over() and game.ending == "mate", "the game should end in mate")
check(ids(game.screen):find("analyze", 1, true), "a finished game offers the analysis: " .. ids(game.screen))

-- Started and canceled: back to the finished game.
game.screen.on_button("analyze")
check(game.screen.state.status == string.format(s.analysis_progress, 1, 7), "the progress should show the seven moves: " .. tostring(game.screen.state.status))
check(ids(game.screen) == "back analysis_cancel", "while analyzing, back or cancel: " .. ids(game.screen))
game.screen.on_button("analysis_cancel")
run_queue()
check(game.analysis == nil and game.screen.state.status == s.local_mate_w, "cancel should go back to the finished game")

-- Started again and finished: the review opens with the blunder of black.
game.screen.on_button("analyze")
run_queue()
local review = top_board()
check(review and review ~= game.screen, "the review should open")
local reviewed = game.review_game
local knight = reviewed.moves[6]
check(knight.judgment == "Blunder", "Nf6 should be a blunder: " .. tostring(knight.judgment))
check(knight.best ~= nil and knight.best ~= "Nf6", "a better move should be named: " .. tostring(knight.best))
check(reviewed.moves[1].judgment == nil, "1.e4 is fine")
check(notices[#notices] and notices[#notices]:find(s.color_black, 1, true), "the notice should sum up both sides: " .. tostring(notices[#notices]))
review:paintTo(Screen.bb, 0, 0)
Screen.bb:writePNG(out_dir .. "/game_review_start.png")
-- On the blunder, the review says it and names the better move.
for _ = 1, 6 do
    review.on_button("next")
end
check(review.state.status:find(s.judgments.Blunder, 1, true) and review.state.status:find(knight.best, 1, true),
    "the review should mark the blunder and name the better move: " .. tostring(review.state.status))
-- The panel: which move it is, the move without a sign, since the judgment is in its solid tag, the better move with its arrow, the score in words.
local panel = review.state.panel
check(panel and panel.title == string.format(s.review_move_title, 3, s.color_black:lower()) and panel.move == "Nf6" and panel.tag == s.judgments.Blunder and panel.tag_solid, "the panel shows the move and its judgment: " .. tostring(panel and panel.title) .. " " .. tostring(panel and panel.move))
check(panel and panel.detail == string.format(s.review_better_arrow, knight.best), "the panel names the better move on its arrow: " .. tostring(panel and panel.detail))
check(panel and panel.evaluation == string.format(s.eval_white_mate, 1), "the panel says the score in words: " .. tostring(panel and panel.evaluation))
local arrow = review.state.shapes and review.state.shapes[1]
check(arrow and arrow.from == Chess.square_from_name("g7") and arrow.to == Chess.square_from_name("g6"), "the arrow shows the better move")
review:paintTo(Screen.bb, 0, 0)
Screen.bb:writePNG(out_dir .. "/game_review_blunder.png")
-- The small engine gives counts in a notice, not the figures of a summary: More does not offer one.
review.on_button("more")
local more = home.pages[#home.pages]
local offers_summary = false
for _, line in ipairs(more and more.lines or {}) do
    if line.text == s.review_summary then offers_summary = true end
end
check(not offers_summary, "More should not offer a summary the small engine did not make")
if more then UIManager:close(more) end
UIManager:close(review)

-- A second tap opens the same review at once, without searching again.
game.screen.on_button("analyze")
check(game.analysis == nil and game.search == nil and top_board() ~= game.screen, "the second tap should open the review without searching again")
UIManager:close(top_board())
UIManager:close(game.screen)

-- Against the engine, only the reader's moves are looked at.
local versus = OfflineGame.open(home, { level = 1, color_choice = "white" })
play(versus, "e2", "e4")
run_queue(400)
play(versus, "d2", "d4")
run_queue(400)
versus.resigned, versus.resigned_color = true, "w"
versus:render()
versus.screen.on_button("analyze")
check(versus.analysis and #versus.analysis.list == 2, "only the reader's two moves: " .. tostring(versus.analysis and #versus.analysis.list))
versus.screen.on_button("analysis_cancel")
UIManager:close(versus.screen)

-- As black, resigning before a move of one's own: nothing to look at, and a notice says so.
local early = OfflineGame.open(home, { level = 1, color_choice = "black" })
run_queue(400)
early.resigned, early.resigned_color = true, "b"
early:render()
early.screen.on_button("analyze")
check(early.analysis == nil and notices[#notices] == s.analysis_nothing, "nothing to analyze should say so: " .. tostring(notices[#notices]))
UIManager:close(early.screen)

-- The end of a game of Lichess, with a fake connection: the card over the board when it ends with the board open,
-- the review it opens, and the summary of Lichess with the reader's side, the chart and the reader's first mistake.
local LiveGame = require("ink_knight/ui/live_game")
local ReviewScreen = require("ink_knight/ui/review_screen")
local rapidjson = require("rapidjson")
local MATE_MOVES = "e2e4 e7e5 d1h5 b8c6 f1c4 g8f6 h5f7"
local function export_of(with_analysis)
    local players = { white = { user = { id = "me", name = "Me" } }, black = { user = { id = "rival", name = "Rival" } } }
    local game = { id = "abcd1234", variant = "standard", status = "mate", winner = "white", moves = "e4 e5 Qh5 Nc6 Bc4 Nf6 Qxf7#", players = players }
    if with_analysis then
        players.white.analysis = { inaccuracy = 0, mistake = 0, blunder = 0, acpl = 12, accuracy = 96 }
        players.black.analysis = { inaccuracy = 0, mistake = 1, blunder = 1, acpl = 230, accuracy = 55,
            phases = nil }
        game.analysis = { { eval = 20 }, { eval = 25 }, { eval = 10 }, { eval = 90, judgment = { name = "Mistake" } }, { eval = 80 },
            { mate = 1, judgment = { name = "Blunder" } } }
    end
    return game
end
local export_body
local stream_line
local real_net, real_closed = home.net, home.game_closed
home.my_id = "me"
home.game_closed = function() end
local fake_net = {
    stream = function(_, _, on_line) stream_line = on_line; return {} end,
    close_stream = function() end,
    request = function(_, request, callback)
        check(request.path:find("/game/export/", 1, true), "the review asks Lichess for the game: " .. tostring(request.path))
        callback(200, export_body)
    end,
}
home.net = fake_net
local function feed(event)
    stream_line(rapidjson.encode(event))
end
local ended = LiveGame.open(home, "abcd1234")
feed({ type = "gameFull", speed = "rapid", rated = true, clock = { initial = 600000, increment = 0 },
    white = { id = "me", name = "Me" }, black = { id = "rival", name = "Rival" },
    state = { moves = "e2e4 e7e5 d1h5 b8c6 f1c4 g8f6", status = "started", wtime = 500000, btime = 500000 } })
check(ended.screen.state.card == nil, "a game under way has no card")
-- A change of the whole screen goes with a flash, which waits for the update before it on the Kindle; one without
-- a flash, right after another, lost the bar of buttons there.
UIManager:forceRePaint()
local refreshes = {}
local real_refresh = UIManager._refresh
UIManager._refresh = function(manager, mode, region, ...)
    refreshes[#refreshes + 1] = tostring(mode)
    return real_refresh(manager, mode, region, ...)
end
feed({ type = "gameState", moves = MATE_MOVES, status = "mate", winner = "white", wtime = 490000, btime = 480000 })
UIManager:forceRePaint()
UIManager._refresh = real_refresh
check(table.concat(refreshes, " "):find("full", 1, true), "the card comes with a full refresh: " .. table.concat(refreshes, " "))
local card = ended.screen.state.card
check(card and card.title == "1-0" and card.text == s.ending_win_mate, "a game that ends with its board open gets the card: " .. tostring(card and card.text))
check(card and card.buttons[1].id == "review" and card.buttons[1].primary, "the review comes first on the card")
check(card and card.detail == string.format(s.game_card_moves, 4), "the card counts the moves: " .. tostring(card and card.detail))
-- A rated game asks Lichess for its export, and the card adds how much the rating moved once it comes.
local rated = export_of(false)
rated.players.white.ratingDiff = 8
export_body = rapidjson.encode(rated)
ended:fetch_rating_diff()
card = ended.screen.state.card
check(card and card.detail == string.format(s.game_card_moves, 4) .. " · " .. string.format(s.rating_diff_card, "+8"), "the card adds the change of rating: " .. tostring(card and card.detail))
export_body = nil
check(ids(ended.screen) == "back rematch review more", "the bar of a finished game: " .. ids(ended.screen))
ended.screen:paintTo(Screen.bb, 0, 0)
Screen.bb:writePNG(out_dir .. "/end_card.png")
-- A tap beside the card's buttons does nothing; one on "See the board" closes it.
local layout = ended.screen:card_layout()
ended.screen:onTap(nil, { pos = { x = layout.x + 4, y = layout.y + 4 } })
check(ended.screen.state.card ~= nil, "a tap beside the buttons leaves the card")
local see = layout.buttons[#layout.buttons]
ended.screen:onTap(nil, { pos = { x = see.x + 2, y = see.y + 2 } })
check(ended.screen.state.card == nil, "See the board closes the card")
-- The review of a game Lichess analyzed opens on its summary.
export_body = rapidjson.encode(export_of(true))
local pages_before = #home.pages
ended.screen.on_button("review")
local lichess_summary = home.pages[#home.pages]
check(#home.pages == pages_before + 1 and lichess_summary.title == s.review_summary, "a game Lichess analyzed opens on its summary")
if lichess_summary then
    local texts, chart, buttons = {}, nil, nil
    for _, line in ipairs(lichess_summary.lines) do
        texts[#texts + 1] = tostring(line.text)
        if line.kind == "drawing" then chart = line end
        if line.kind == "buttons" then buttons = line end
    end
    check(texts[1] == s.review_lichess_analysis, "the summary says the analysis is Lichess's")
    check(table.concat(texts, "|"):find(string.format(s.review_you, "Me"), 1, true), "the reader's side is marked")
    check(chart and chart.points == 7, "the chart has a point per move")
    check(buttons and buttons.items[1].disabled and buttons.items[1].text == s.no_mistake_of_mine, "white made no mistake, and the button says so")
    lichess_summary:paintTo(Screen.bb, 0, 0)
    Screen.bb:writePNG(out_dir .. "/end_summary_lichess.png")
    local review = top_board()
    -- A tap on the chart goes to the nearest move, even a little to the right of its point.
    local chart_hit
    for _, hit in ipairs(lichess_summary.hits) do
        if hit.h == lichess_summary:px(150) then chart_hit = hit end
    end
    check(chart_hit, "the chart answers taps")
    if chart_hit then
        lichess_summary:onTap(nil, { pos = { x = chart_hit.x + math.floor(chart_hit.w * 6 / 7 + chart_hit.w / 21), y = chart_hit.y + 10 } })
    end
    check(review.state.status:find("Nf6", 1, true), "the chart goes to the move tapped: " .. tostring(review.state.status))
    check(review.state.panel.source == s.lichess_tag, "every move says the analysis is Lichess's: " .. tostring(review.state.panel.source))
    check(review.coordinates == true, "the review always shows the coordinates")
    UIManager:close(review)
end
-- A game from a position is read from it.
local from_position = home:open_review_of({ id = "abcd1236", variant = "fromPosition", initialFen = "4k3/8/8/8/8/8/4P3/4K3 w - - 0 1",
    moves = "e4 Kd7 Kd2", status = "draw", players = export_of(false).players }, {})
check(from_position.available == 3, "a game from a position is read from it: " .. from_position.available)
UIManager:close(from_position.screen)
-- On the last move, a better move and the result both show: the result in place of the evaluation.
local ending = ReviewScreen.open(home, { moves = { { uci = "e2e4", san = "e4" }, { uci = "f7f6", san = "f6", judgment = "Mistake", best_uci = "e7e5", white_score = 80 } },
    white = "A", black = "B", result_text = s.white_wins })
ending:go(2)
local ending_panel = ending.screen.state.panel
check(ending_panel.detail == string.format(s.review_better_arrow, "e5") and ending_panel.evaluation == s.white_wins, "the last move keeps the result beside the better move: " .. tostring(ending_panel.evaluation))
UIManager:close(ending.screen)
-- Seen from black, the button goes to the reader's first mistake.
home.my_id = "rival"
export_body = rapidjson.encode(export_of(true))
home:review_finished_game("abcd1234", true)
local black_summary = home.pages[#home.pages]
local black_review = top_board()
for _, line in ipairs(black_summary and black_summary.lines or {}) do
    if line.kind == "buttons" then
        check(line.items[1].text == s.my_first_mistake and not line.items[1].disabled, "black has a first mistake to go to")
        line.items[1].callback()
    end
end
if black_summary then UIManager:close(black_summary) end
check(black_review.state.status:find("Nc6", 1, true), "the first mistake of black is Nc6: " .. tostring(black_review.state.status))
UIManager:close(black_review)
home.my_id = "me"
-- Without an analysis and without the plugin's engine, the review just opens.
export_body = rapidjson.encode(export_of(false))
pages_before = #home.pages
ended.screen.on_button("review")
if not os.getenv("INK_KNIGHT_STOCKFISH") then
    check(#home.pages == pages_before and top_board() ~= ended.screen, "with no engine, the review just opens")
end
while #home.pages > pages_before do
    UIManager:close(home.pages[#home.pages])
end
if top_board() ~= ended.screen then
    UIManager:close(top_board())
end
UIManager:close(ended.screen)
-- A game that had already ended when its board opened gets no card, as in correspondence.
local old = LiveGame.open(home, "abcd1235")
feed({ type = "gameFull", speed = "correspondence", white = { id = "me", name = "Me" }, black = { id = "rival", name = "Rival" },
    state = { moves = MATE_MOVES, status = "mate", winner = "white" } })
check(old.screen.state.card == nil and ids(old.screen):find("review", 1, true), "a game already over opens without the card, with Review on the bar: " .. ids(old.screen))
UIManager:close(old.screen)
home.net = real_net

-- With a Stockfish: the same game analyzed by it, every move judged as Lichess judges them, and a summary with figures.
if os.getenv("INK_KNIGHT_STOCKFISH") then
    local util = require("ffi/util")
    local ReviewScreen = require("ink_knight/ui/review_screen")
    home.plugin_dir = plugin_dir
    -- The engine is started by "sh", which on a Mac is bash. The Kindle's is busybox, a POSIX shell that treats the
    -- input of a job in the background differently, as dash does: when the Mac has dash, "sh" becomes dash here.
    local dash = io.open("/bin/dash", "rb")
    if dash then
        dash:close()
        local shim = out_dir .. "/posix_sh"
        os.execute("mkdir -p '" .. shim .. "' && ln -sf /bin/dash '" .. shim .. "/sh'")
        local ffi = require("ffi")
        require("ffi/posix_h")
        ffi.C.setenv("PATH", shim .. ":" .. os.getenv("PATH"), 1)
        print("engine started by dash, a POSIX shell like the Kindle's")
    end
    -- First of all, the engine answers: one that gets no input quits at once, and every analysis below would wait for it to the limit.
    local Engines = require("ink_knight/engines")
    local Profiles = require("ink_knight/engine_profiles")
    local EngineAnalysis = require("ink_knight/ui/engine_analysis")
    local function check_binary(binary)
        return Engines.check(home, { binary = binary, args = {}, profile = Profiles.GENERIC }) and true or false
    end
    if not check_binary(os.getenv("INK_KNIGHT_STOCKFISH")) then
        print("FAILED: the engine should answer readyok; nothing else with Stockfish is checked")
        os.exit(1)
    end
    -- A binary that cannot be the engine is refused at once, each, from the line its shell writes, so a device where it does not run keeps the small one without waiting.
    local function refused_quickly(binary, what)
        local started_at = util.getTimestamp()
        local works = check_binary(binary)
        local took = util.getTimestamp() - started_at
        check(works == false and took < 1, string.format("%s is refused at once: %s in %.2f s", what, tostring(works), took))
    end
    refused_quickly("/usr/bin/true", "a program that ends at once")
    local not_executable = out_dir .. "/not_executable"
    local file = io.open(not_executable, "wb")
    file:write("not a program\n")
    file:close()
    os.execute("chmod 600 '" .. not_executable .. "'")
    refused_quickly(not_executable, "a file that cannot run")
    -- The real one passes, and the answer is kept with the binary, so it is not asked again.
    check(EngineAnalysis.available(home) == true, "the Stockfish of the check runs")
    local kept = (home.settings:readSetting("engine_checks") or {})[os.getenv("INK_KNIGHT_STOCKFISH") .. "\0"]
    check(kept and kept.size and kept.size > 0 and kept.modified and kept.options and kept.options["Skill Level"], "a yes is kept with the binary, its size, its date and its options")
    local function wait(done, seconds)
        local deadline = os.time() + (seconds or 60)
        while not done() and os.time() < deadline do
            run_queue(1)
            util.usleep(50000)
        end
        check(done(), "the analysis should finish")
    end
    local deep = OfflineGame.open(home, { two_players = true })
    for _, move in ipairs({ { "e2", "e4" }, { "e7", "e5" }, { "d1", "h5" }, { "b8", "c6" }, { "f1", "c4" }, { "g8", "f6" }, { "h5", "f7" } }) do
        play(deep, move[1], move[2])
    end
    -- Every search asked of the engine is noted, to see the order of the analysis.
    local searches = {}
    local UciEngine = require("ink_knight/uci_engine")
    local real_search = UciEngine.search
    UciEngine.search = function(engine, fen, moves, limits)
        searches[#searches + 1] = { moves = moves or "", depth = limits.depth, only = limits.only, milliseconds = limits.milliseconds }
        return real_search(engine, fen, moves, limits)
    end
    deep.screen.on_button("analyze")
    check(deep.analysis and deep.analysis.runner, "with a Stockfish, it should analyze")
    check(deep.screen.state.status == string.format(s.engine_progress, 1, 8), "the progress counts positions from 1: " .. tostring(deep.screen.state.status))
    wait(function() return deep.review_game ~= nil end)
    UciEngine.search = real_search
    -- Each of the 7 positions with a move searched once to the depth of the level, in order; the last one is mate and needs no search. A move searched alone comes right after the search of its position, is the move played from it, and never goes deeper.
    local played_moves = { "e2e4", "e7e5", "d1h5", "b8c6", "f1c4", "g8f6", "h5f7" }
    local level = EngineAnalysis.LEVELS.normal
    local full, alone, in_order = 0, 0, true
    for index, search in ipairs(searches) do
        if search.only then
            alone = alone + 1
            local before = searches[index - 1]
            in_order = in_order and before ~= nil and not before.only and before.moves == search.moves
                and search.only == played_moves[full] and search.depth <= level.depth
        else
            in_order = in_order and search.moves == table.concat(played_moves, " ", 1, full) and search.depth == level.depth
            full = full + 1
        end
        in_order = in_order and search.milliseconds == level.milliseconds
    end
    check(full == 7 and alone <= 7 and in_order, string.format("each position searched once, then its move alone when it is not the best: %d and %d searches", full, alone))
    print(string.format("analysis: %d positions searched, %d moves searched alone", full, alone))
    local judged = deep.review_game and deep.review_game.moves[6]
    check(judged and judged.judgment == "Blunder" and judged.best ~= nil, "Stockfish should call Nf6 a blunder and name a better move: " .. tostring(judged and judged.judgment))
    check(deep.review_game and deep.review_game.summary and deep.review_game.summary.black.blunder >= 1, "the summary should count black's blunder")
    check(judged and judged.white_cp ~= nil, "the offline analysis keeps the scores for the chart")
    -- The summary opens by itself after the analysis, as at the end of a Lichess game, with the reader's side marked.
    local deep_summary = home.pages[#home.pages]
    check(deep_summary and deep_summary.title == s.review_summary, "the summary opens after the analysis of an offline game")
    if deep_summary and deep_summary.title == s.review_summary then
        UIManager:close(deep_summary)
    end
    local deep_review = top_board()
    deep_review.on_button("more")
    local deep_more = home.pages[#home.pages]
    check(deep_more and deep_more.lines[1].text == s.review_summary, "a summary with figures comes first in More: " .. tostring(deep_more and deep_more.title) .. " " .. tostring(deep_more and deep_more.lines[1] and deep_more.lines[1].text))
    UIManager:close(deep_more)
    UIManager:close(deep_review)
    -- Opened again, the review comes on its board, without the summary over it.
    local pages_now = #home.pages
    deep.screen.on_button("analyze")
    check(#home.pages == pages_now, "the review opened again comes without the summary")
    UIManager:close(top_board())
    UIManager:close(deep.screen)
    -- A game of Lichess the site did not analyze: the plugin's engine analyzes it, and the review says so.
    local online = ReviewScreen.open(home, { moves = {
        { uci = "e2e4", san = "e4" }, { uci = "e7e5", san = "e5" }, { uci = "d1h5", san = "Qh5" }, { uci = "b8c6", san = "Nc6" },
        { uci = "f1c4", san = "Bc4" }, { uci = "g8f6", san = "Nf6" }, { uci = "h5f7", san = "Qxf7#" } }, white = "A", black = "B" })
    online:more_menu()
    local online_more = home.pages[#home.pages]
    local offer
    for _, line in ipairs(online_more.lines) do
        if line.text == s.analyze_plugin then offer = line end
    end
    check(offer and offer.detail == s.analyze_plugin_detail, "a game without analysis offers the plugin's engine, saying what it is")
    UIManager:close(online_more)
    online:analyze_here()
    check(online.screen.state.status:find(s.engine_progress:match("^[^%%]+"), 1, true), "the progress should name the plugin's engine: " .. tostring(online.screen.state.status))
    wait(function() return online.analysis == nil end)
    check(online.game.summary and online.game.summary.source == "plugin" and online.game.intro == s.review_plugin_analysis, "the analysis should be the plugin's, and say so")
    local summary_page = home.pages[#home.pages]
    check(summary_page and summary_page.lines[1].text == s.review_plugin_analysis, "the summary should say whose analysis it is")
    summary_page:paintTo(Screen.bb, 0, 0)
    Screen.bb:writePNG(out_dir .. "/plugin_analysis_summary.png")
    UIManager:close(summary_page)
    UIManager:close(online.screen)
    -- Closing a screen in the middle of an analysis ends its Stockfish.
    local function engines_running()
        local list = io.popen("pgrep -x " .. os.getenv("INK_KNIGHT_STOCKFISH"):match("[^/]+$") .. " | wc -l")
        local count = tonumber(list:read("*a"))
        list:close()
        return count or 0
    end
    local left = OfflineGame.open(home, { two_players = true })
    for _, move in ipairs({ { "e2", "e4" }, { "e7", "e5" }, { "g1", "f3" }, { "b8", "c6" } }) do
        play(left, move[1], move[2])
    end
    left.resigned, left.resigned_color = true, "w"
    left:render()
    left.screen.on_button("analyze")
    check(engines_running() == 1, "one Stockfish while it analyzes: " .. engines_running())
    UIManager:close(left.screen)
    util.usleep(300000)
    check(engines_running() == 0, "no Stockfish left after the screen closed: " .. engines_running())
    -- A Stockfish that dies in the middle: the analysis ends with a notice instead of waiting forever.
    local dying = ReviewScreen.open(home, { moves = { { uci = "e2e4", san = "e4" }, { uci = "e7e5", san = "e5" } }, white = "A", black = "B" })
    dying:analyze_here()
    -- Killed by its own pid once it has one: the shell starts it a moment after the screen asks.
    local engine_pid
    wait(function()
        local file = dying.analysis and io.open(dying.analysis.engine.pid_path, "rb")
        engine_pid = file and tonumber(file:read("*a"))
        if file then
            file:close()
        end
        return engine_pid ~= nil
    end, 5)
    check(engine_pid, "the engine should write its pid")
    os.execute(string.format("kill -9 %d", engine_pid or 0))
    local killed_at = os.time()
    wait(function() return dying.analysis == nil end, 30)
    check(os.time() - killed_at <= 3, "a dead engine is noticed at once, from the line its shell writes: " .. (os.time() - killed_at) .. " s")
    check(dying.game.summary == nil, "a dead engine should leave no summary")
    check(notices[#notices] == s.engine_stopped, "a dead engine should end the analysis with a notice: " .. tostring(notices[#notices]))
    UIManager:close(dying.screen)
    -- At the end of a game Lichess did not analyze: the plugin's engine offered first, with the time it takes.
    home:save_setting("analyze_always", false)
    home.net = fake_net
    export_body = rapidjson.encode(export_of(false))
    home:review_finished_game("abcd1234", false)
    local offer_page = home.pages[#home.pages]
    local end_review = top_board()
    check(offer_page and offer_page.title == s.review_game, "a game without analysis offers the plugin's engine")
    local primary, always
    for _, line in ipairs(offer_page and offer_page.lines or {}) do
        if line.kind == "primary" then primary = line end
        if line.kind == "toggle" then always = line end
    end
    check(primary and primary.text == s.analyze_plugin and always and always.on == false, "the offer has the engine first and the option off")
    -- How deep it analyzes is chosen there too, and the time the offer tells follows it.
    local function offer_line(kind, text)
        for _, line in ipairs(offer_page.lines) do
            if (not kind or line.kind == kind) and (not text or line.text == text) then
                return line
            end
        end
    end
    local EngineLevels = require("ink_knight/ui/engine_analysis")
    local function time_line(level)
        return string.format(s.analyze_plugin_explain, EngineLevels.time_text(s, EngineLevels.seconds_for(home, 7, level)))
    end
    local level_row = offer_line(nil, s.analysis_level)
    check(level_row and level_row.value == s.analysis_level_names.normal and offer_line("text", time_line("normal")), "the offer has the depth of the analysis, normal at first, with its time")
    level_row.callback()
    local levels_page = home.pages[#home.pages]
    local function level_line(level)
        for _, line in ipairs(levels_page.lines) do
            if line.text == s.analysis_level_names[level] then
                return line
            end
        end
    end
    check(level_line("normal").tag == s.in_use and level_line("quick").tag == nil and level_line("deep").detail ~= nil, "the level in use is marked, and each has its time")
    levels_page:paintTo(Screen.bb, 0, 0)
    Screen.bb:writePNG(out_dir .. "/analysis_levels.png")
    level_line("deep").callback()
    UIManager:close(levels_page)
    check(home:option("analysis_level") == "deep" and offer_line(nil, s.analysis_level).value == s.analysis_level_names.deep and offer_line("text", time_line("deep")), "choosing deep changes the option and the time the offer tells")
    home:save_setting("analysis_level", "normal")
    offer_page:reload()
    offer_page:paintTo(Screen.bb, 0, 0)
    Screen.bb:writePNG(out_dir .. "/end_offer.png")
    primary.callback()
    check(end_review.state.progress and end_review.state.progress.total == 8, "the analysis shows its progress as a bar")
    end_review:paintTo(Screen.bb, 0, 0)
    Screen.bb:writePNG(out_dir .. "/end_progress.png")
    wait(function() return home.pages[#home.pages] and home.pages[#home.pages].title == s.review_summary end)
    local plugin_summary = home.pages[#home.pages]
    check(plugin_summary.lines[1].text == s.review_plugin_analysis, "the summary says the analysis is the plugin's")
    plugin_summary:paintTo(Screen.bb, 0, 0)
    Screen.bb:writePNG(out_dir .. "/end_summary_plugin.png")
    UIManager:close(plugin_summary)
    check(end_review.state.panel.source == s.engine_tag, "every move of the plugin's analysis carries the tag")
    end_review:paintTo(Screen.bb, 0, 0)
    Screen.bb:writePNG(out_dir .. "/end_review_tag.png")
    -- The option goes on from More, and then the next review analyzes at once.
    end_review.on_button("more")
    local more = home.pages[#home.pages]
    local toggle
    for _, line in ipairs(more.lines) do
        if line.kind == "toggle" then toggle = line end
    end
    check(toggle and toggle.text == s.analyze_always, "More of the reader's game has the option")
    toggle.callback()
    check(home:option("analyze_always") == true, "the option turns on from More")
    UIManager:close(more)
    UIManager:close(end_review)
    pages_before = #home.pages
    home:review_finished_game("abcd1234", false)
    local auto_review = top_board()
    check(#home.pages == pages_before and auto_review.state.progress ~= nil, "with the option on, the analysis starts with no question")
    UIManager:close(auto_review)
    check(engines_running() == 0, "no Stockfish left after the reviews: " .. engines_running())
    home:save_setting("analyze_always", false)
    -- Hints from Stockfish, kept open while the screen is: in an offline game, a mate in one is found.
    local scholar = OfflineGame.open(home, { initial_fen = "r1bqkb1r/pppp1ppp/2n2n2/4p2Q/2B1P3/8/PPPP1PPP/RNB1K1NR w KQkq - 4 4", color_choice = "white", level = 1 })
    scholar:on_button("hint")
    check(scholar.hinting, "the hint should be searching")
    wait(function() return not scholar.hinting end, 15)
    check(scholar.hint_text == string.format(s.hint_status, "Qxf7#"), "Stockfish finds the mate: " .. tostring(scholar.hint_text))
    check(scholar.engine_player and scholar.engine_player.engine ~= nil, "the hint came from Stockfish, kept open for the next one")
    check(engines_running() == 1, "one Stockfish for the game: " .. engines_running())
    UIManager:close(scholar.screen)
    check(engines_running() == 0, "no Stockfish left after the game: " .. engines_running())
    -- One that dies in the middle of a hint: the small engine gives it, and the next ones. From the start, where the search takes all its time.
    local opening = OfflineGame.open(home, { color_choice = "white", level = 1 })
    opening:on_button("hint")
    local hint_pid
    wait(function()
        local player = opening.engine_player
        local file = player and player.engine and io.open(player.engine.pid_path, "rb")
        hint_pid = file and tonumber(file:read("*a"))
        if file then
            file:close()
        end
        return hint_pid ~= nil
    end, 5)
    os.execute(string.format("kill -9 %d", hint_pid or 0))
    wait(function() return not opening.hinting end, 30)
    check(opening.hint_text ~= nil and not opening.engine_player:usable(), "the small engine gives the hint once Stockfish is gone: " .. tostring(opening.hint_text))
    UIManager:close(opening.screen)
    check(engines_running() == 0, "no Stockfish left after the game: " .. engines_running())
    -- The analysis of a position: offline, from the editor, only the plugin's engine, on request; online, its button only where the cloud of Lichess has no evaluation.
    local function line_of(page, kind, text)
        for _, line in ipairs(page and page.lines or {}) do
            if (not kind or line.kind == kind) and (not text or line.text == text) then
                return line
            end
        end
    end
    local mate_in_one = Chess.parse_fen("r1bqkb1r/pppp1ppp/2n2n2/4p2Q/2B1P3/8/PPPP1PPP/RNB1K1NR w KQkq - 4 4")
    home.net = nil
    -- From the editor, which offers it offline with Stockfish.
    home.settings:saveSetting("editor_fen", Chess.to_fen(mate_in_one))
    local editor = require("ink_knight/ui/editor_screen").open(home)
    editor:done()
    local analysis_row = line_of(home.pages[#home.pages], nil, s.analysis)
    check(analysis_row ~= nil, "offline, the editor offers the analysis with the plugin's Stockfish")
    if analysis_row then
        analysis_row.callback()
    end
    local offline_page = home.pages[#home.pages]
    local button = line_of(offline_page, "secondary", s.analyze_plugin)
    check(button and not line_of(offline_page, "metric") and engines_running() == 0, "offline, the page offers the engine and waits for the tap")
    button.callback()
    check(line_of(offline_page, "text", s.analysis_engine_thinking), "the page says the engine is analyzing")
    wait(function() return line_of(offline_page, "metric") ~= nil end, 15)
    local found = line_of(offline_page, "metric")
    check(found and found.value == "#1" and found.detail == string.format(s.analysis_line, "Qxf7#") and found.text == s.analysis_engine,
        "the engine finds the mate, marked as the plugin's: " .. tostring(found and found.value) .. " " .. tostring(found and found.detail) .. " " .. tostring(found and found.text))
    offline_page:paintTo(Screen.bb, 0, 0)
    Screen.bb:writePNG(out_dir .. "/position_engine_offline.png")
    UIManager:close(offline_page)
    home:close_pages()
    UIManager:close(editor.screen)
    check(engines_running() == 0, "no Stockfish left after the analysis page: " .. engines_running())
    -- A Stockfish that dies in the middle: the page says so and offers the button again, which starts another.
    home.net = nil
    ReviewScreen.analyze(home, Chess.parse_fen(Chess.START_FEN), "white")
    local retry_page = home.pages[#home.pages]
    line_of(retry_page, "secondary", s.analyze_plugin).callback()
    local search_pid
    wait(function()
        local player = retry_page and home.pages[#home.pages] == retry_page and retry_page
        for _, line in ipairs(player and player.lines or {}) do
            if line.text == s.analysis_engine_thinking then
                local list = io.popen("pgrep -n -x " .. os.getenv("INK_KNIGHT_STOCKFISH"):match("[^/]+$"))
                search_pid = tonumber(list:read("*a"))
                list:close()
            end
        end
        return search_pid ~= nil
    end, 5)
    os.execute(string.format("kill -9 %d", search_pid or 0))
    wait(function() return line_of(retry_page, "text", s.analysis_engine_failed) ~= nil end, 30)
    local again = line_of(retry_page, "secondary", s.analyze_plugin)
    check(line_of(retry_page, "text", s.analysis_engine_failed) and again, "a dead engine is said, with the button to try again")
    if again then
        again.callback()
        wait(function() return line_of(retry_page, "metric") ~= nil end, 15)
        check(line_of(retry_page, "metric") ~= nil, "trying again starts another Stockfish and finds the evaluation")
    end
    UIManager:close(retry_page)
    check(engines_running() == 0, "no Stockfish left after trying again: " .. engines_running())
    -- With few pieces, the result of perfect play leaves no room for a short search.
    home.net = { request = function(_, request, callback)
        if request.path:find("tablebase", 1, true) or request.path:find("/standard", 1, true) then
            callback(200, '{"category":"draw","moves":[{"san":"Kd7","category":"draw"}]}')
        elseif request.path:find("/api/cloud-eval", 1, true) then
            callback(404, "{}")
        else
            callback(200, '{"moves":[]}')
        end
    end }
    ReviewScreen.analyze(home, Chess.parse_fen("4k3/8/4K3/4P3/8/8/8/8 b - - 0 1"), "black")
    local ending_page = home.pages[#home.pages]
    check(line_of(ending_page, "text", s.analysis_end_draw) or line_of(ending_page, "section", s.analysis_end_section), "the result of perfect play is there")
    check(not line_of(ending_page, "secondary", s.analyze_plugin), "with the result of perfect play, no button for the engine")
    UIManager:close(ending_page)
    local function lichess_net(cloud)
        return { request = function(_, request, callback)
            if request.path:find("/api/cloud-eval", 1, true) then
                callback(cloud and 200 or 404, cloud or '{"error":"No cloud evaluation available for that position"}')
            else
                callback(200, '{"moves":[]}')
            end
        end }
    end
    home.net = lichess_net(nil)
    ReviewScreen.analyze(home, mate_in_one, "white")
    local online_page = home.pages[#home.pages]
    check(line_of(online_page, "text", s.analysis_no_eval) and line_of(online_page, "secondary", s.analyze_plugin) and engines_running() == 0,
        "online, without a cloud evaluation, the engine waits for its button")
    online_page:paintTo(Screen.bb, 0, 0)
    Screen.bb:writePNG(out_dir .. "/position_engine_button.png")
    UIManager:close(online_page)
    home.net = lichess_net('{"depth":40,"pvs":[{"moves":"h5f7","mate":1}]}')
    ReviewScreen.analyze(home, mate_in_one, "white")
    online_page = home.pages[#home.pages]
    check(line_of(online_page, "metric") and not line_of(online_page, "secondary", s.analyze_plugin), "online, with the cloud evaluation, no button for the engine")
    UIManager:close(online_page)
    home.net = real_net
    -- The time of the computer: only the strongest level takes the reader's choice, and while it thinks for long its plate says so and what cannot be used is drawn as such.
    local EnginePlayer = require("ink_knight/ui/engine_player")
    check(EnginePlayer.level_search(home, 8).milliseconds == 1500 and EnginePlayer.level_search(home, 7).milliseconds == 900, "at first every level has its own time")
    home:save_setting("engine_time", "longer")
    check(EnginePlayer.level_search(home, 8).milliseconds == 15000 and EnginePlayer.level_search(home, 7).milliseconds == 900, "very long gives the strongest level 15 s")
    home:save_setting("engine_time", "long")
    check(EnginePlayer.level_search(home, 8).milliseconds == 5000 and EnginePlayer.level_search(home, 7).milliseconds == 900 and EnginePlayer.level_search(home, 8).depth == nil,
        "long gives the strongest level 5 s, and leaves the others as they are")
    local function button_of(game, id)
        for _, button in ipairs(game.screen.state.buttons) do
            if button.id == id then
                return button
            end
        end
    end
    local function note_of(game)
        return game.screen.state.top.note and game.screen.state.top.note.text
    end
    local BoardScreen = require("ink_knight/ui/board_screen")
    local updates = 0
    local real_board_refresh = BoardScreen.refresh
    BoardScreen.refresh = function(...)
        updates = updates + 1
        return real_board_refresh(...)
    end
    local slow = OfflineGame.open(home, { level = 8, engine = "stockfish", color_choice = "black" })
    BoardScreen.refresh = real_board_refresh
    check(updates == 1, "a game the computer opens with a long wait is drawn once, already with the wait: " .. updates)
    check(slow.thinking and button_of(slow, "hint").disabled == true and button_of(slow, "undo").disabled == true and note_of(slow) == s.thinking_note,
        "while the computer thinks for long, its plate says so, and the hint and an undo with nothing to take back are out of use")
    -- A tap on a button out of use does nothing.
    local hint_rect
    for _, rect in ipairs(slow.screen:button_rects()) do
        if rect.id == "hint" then hint_rect = rect end
    end
    local pressed
    local real_button = slow.screen.on_button
    slow.screen.on_button = function(id) pressed = id end
    slow.screen:onTap(nil, { pos = { x = hint_rect.x + 5, y = hint_rect.y + 5 } })
    slow.screen.on_button = real_button
    check(pressed == nil, "a tap on a button out of use reaches no one: " .. tostring(pressed))
    slow.screen:paintTo(Screen.bb, 0, 0)
    Screen.bb:writePNG(out_dir .. "/long_think.png")
    wait(function() return not slow.thinking end, 15)
    check(not slow.thinking and button_of(slow, "hint").disabled == nil and button_of(slow, "undo").disabled == nil and note_of(slow) == nil
        and slow.screen.state.top.detail:find(string.format(s.played_move, ""), 1, true), "once it moved, the buttons are back and the plate says the move: " .. tostring(slow.screen.state.top.detail))
    -- The reader answers and takes the move back while the computer thinks for long: the wait ends at once, with nothing left of it.
    local answer = Chess.legal_moves(slow.position)[1]
    slow:on_square(answer.from)
    slow:on_square(Chess.target_square(slow.position, answer))
    check(slow.thinking and slow.long_think and button_of(slow, "undo").disabled == nil, "after the reader's move the computer thinks for long again, and undo can take that move back")
    slow.screen.on_button("undo")
    check(not slow.thinking and not slow.long_think and button_of(slow, "hint").disabled == nil and note_of(slow) == nil, "undo during a long wait ends it and leaves nothing of it")
    UIManager:close(slow.screen)
    -- With one move to play there is nothing to think about: the computer answers at once, with no long wait.
    local forced = OfflineGame.open(home, { level = 8, engine = "stockfish", color_choice = "white", initial_fen = "7k/8/8/8/8/8/5Q2/6K1 w - - 0 1" })
    local started_at = util.getTimestamp()
    play(forced, "f2", "f8")
    check(forced.thinking and not forced.long_think and note_of(forced) == nil, "a forced move is no long wait")
    wait(function() return not forced.thinking end, 15)
    check(util.getTimestamp() - started_at < 2, string.format("the only move comes at once: %.1f s", util.getTimestamp() - started_at))
    UIManager:close(forced.screen)
    home:save_setting("engine_time", "normal")
    local quick = OfflineGame.open(home, { level = 8, engine = "stockfish", color_choice = "black" })
    check(quick.thinking and button_of(quick, "hint").disabled == nil and note_of(quick) == nil, "a short wait leaves the bar and the plate as they are")
    wait(function() return not quick.thinking end, 15)
    UIManager:close(quick.screen)
    home.settings:delSetting("offline_game")
    check(engines_running() == 0, "no Stockfish left after these games: " .. engines_running())
    -- The opponent: 8 levels where Stockfish runs, its moves, the kind of engine kept with the game.
    check(#home:level_tiles(function() end) == 8, "with Stockfish, the offline games have 8 levels")
    local versus = OfflineGame.open(home, { level = 8, engine = "stockfish", color_choice = "black" })
    check(versus.thinking and versus.screen.state.top.name == "Stockfish" and versus.screen.state.top.detail == string.format(s.offline_level, 8, 8), "Stockfish plays white at level 8 of 8: " .. tostring(versus.screen.state.top.name) .. ", " .. tostring(versus.screen.state.top.detail))
    wait(function() return not versus.thinking end, 15)
    local function count_moves(text)
        local n = 0
        for _ in text:gmatch("%S+") do n = n + 1 end
        return n
    end
    check(count_moves(versus.moves) == 1 and versus.engine_player and versus.engine_player.engine ~= nil, "Stockfish made the first move: " .. versus.moves)
    local saved_game = home.settings:readSetting("offline_game")
    check(saved_game and saved_game.engine == "stockfish" and saved_game.level == 8, "the game is kept with its engine")
    -- A move taken back while it thinks: its answer never lands, nor counts for the next search.
    local reply = Chess.legal_moves(versus.position)[1]
    versus:on_square(reply.from)
    versus:on_square(Chess.target_square(versus.position, reply))
    check(versus.thinking, "Stockfish thinks after the reader's move")
    versus:on_button("undo")
    check(count_moves(versus.moves) == 1 and not versus.thinking, "the dropped search plays nothing: " .. versus.moves)
    -- At once, with the dropped search still answering: the next move must get its own answer.
    reply = Chess.legal_moves(versus.position)[2]
    versus:on_square(reply.from)
    versus:on_square(Chess.target_square(versus.position, reply))
    wait(function() return not versus.thinking end, 15)
    check(count_moves(versus.moves) == 3, "the next search answers its own position: " .. versus.moves)
    -- Stockfish gone in the middle of its turn: the small engine goes on, at the closest of its levels, and says so.
    reply = Chess.legal_moves(versus.position)[1]
    versus:on_square(reply.from)
    versus:on_square(Chess.target_square(versus.position, reply))
    local file = io.open(versus.engine_player.engine.pid_path, "rb")
    local opponent_pid = file and tonumber(file:read("*a"))
    if file then
        file:close()
    end
    os.execute(string.format("kill -9 %d", opponent_pid or 0))
    wait(function() return not versus.thinking end, 30)
    check(count_moves(versus.moves) == 5 and versus.engine_kind == nil and versus.level == 4, "the small engine took over at level 4: " .. versus.moves)
    check(notices[#notices] == string.format(s.engine_fallback, "Stockfish", 4, 4), "the reader is told: " .. tostring(notices[#notices]))
    check(home.settings:readSetting("offline_game").engine == nil, "and the game is kept with it")
    UIManager:close(versus.screen)
    check(engines_running() == 0, "no Stockfish left after the game: " .. engines_running())
    home.settings:delSetting("offline_game")
    -- In practice, a chapter of mate against the engine: the hint from Stockfish, and none left after.
    local PracticeScreen = require("ink_knight/ui/practice_screen")
    local sections = require("ink_knight/data/practice")
    local practice = PracticeScreen.open(home, sections[1].studies[1], 1)
    practice.screen.on_button("hint")
    wait(function() return not practice.hinting end, 15)
    check(practice.hint_move ~= nil and practice.engine_player and practice.engine_player.engine ~= nil, "the practice hint comes from Stockfish")
    UIManager:close(practice.screen)
    check(engines_running() == 0, "no Stockfish left after the practice: " .. engines_running())
    -- The long endgames, judged by Stockfish: in the lists where it runs, a good move answered, a blunder failed with the better move named.
    local Practice = require("ink_knight/practice")
    local engine_chapters = 0
    for _, section in ipairs(home:practice_sections()) do
        for _, study in ipairs(section.studies) do
            for _, chapter in ipairs(study.chapters) do
                engine_chapters = engine_chapters + (chapter.engine and 1 or 0)
            end
        end
    end
    check(engine_chapters == 8, "with Stockfish, the 8 long endgames are in the practice: " .. engine_chapters)
    local _, back_rank_study, back_rank_index = Practice.find(sections, "MhmGZ37h")
    local endgame = PracticeScreen.open(home, back_rank_study, back_rank_index)
    wait(function() return endgame.before and endgame.before.done end, 15)
    check(endgame.before and endgame.before.best and endgame.before.score, "Stockfish looks at the position while the reader thinks")
    endgame:play_goal(endgame.before.best)
    check(endgame.thinking, "the move is being judged")
    wait(function() return not endgame.thinking end, 20)
    check(endgame.state.status == "playing" and endgame.state.played == 1 and Practice.is_player_turn(endgame.state), "a good move is answered: " .. tostring(endgame.state.status) .. " " .. tostring(endgame.state.reason))
    endgame.screen:paintTo(Screen.bb, 0, 0)
    Screen.bb:writePNG(out_dir .. "/practice_engine_chapter.png")
    -- A hint and a move before the look at the position is done: both wait for it instead of starting it again.
    endgame:start(back_rank_index)
    endgame.screen.on_button("hint")
    check(endgame.hinting and not endgame.before.done, "the hint waits for the look under way")
    wait(function() return not endgame.hinting end, 15)
    check(endgame.hint_move ~= nil, "the hint is the best move of the look")
    endgame:start(back_rank_index)
    endgame:play_goal(Chess.parse_uci(endgame.state.position, "a8a7"))
    wait(function() return not endgame.thinking end, 20)
    check(endgame.state.played == 1 and (endgame.state.status ~= "playing" or Practice.is_player_turn(endgame.state)), "a move before the look is judged and answered: " .. tostring(endgame.state.status) .. " " .. tostring(endgame.state.reason))
    -- Again, with the rook given away.
    endgame:start(back_rank_index)
    wait(function() return endgame.before and endgame.before.done end, 15)
    endgame:play_goal(Chess.parse_uci(endgame.state.position, "a8a2"))
    wait(function() return not endgame.thinking end, 20)
    check(endgame.state.status == "failed" and endgame.state.reason == "mistake" and endgame.state.better ~= nil, "giving the rook away fails, naming the better move: " .. tostring(endgame.state.reason) .. " " .. tostring(endgame.state.better))
    -- Stockfish gone while it judges: the chapter ends, saying so.
    endgame:start(back_rank_index)
    wait(function() return endgame.before and endgame.before.done end, 15)
    local file = io.open(endgame.engine_player.engine.pid_path, "rb")
    local judge_pid = file and tonumber(file:read("*a"))
    if file then
        file:close()
    end
    os.execute(string.format("kill -9 %d", judge_pid or 0))
    endgame:play_goal(Chess.parse_uci(endgame.state.position, "a8a7"))
    wait(function() return not endgame.thinking end, 20)
    check(endgame.state.status == "failed" and endgame.state.reason == "engine" and endgame.screen.state.status == s.practice_failed_engine, "without Stockfish the chapter ends, saying so: " .. tostring(endgame.screen.state.status))
    UIManager:close(endgame.screen)
    -- One where the opponent starts: its first move comes from Stockfish.
    local _, queen_study, queen_index = Practice.find(sections, "RB7tMeRo")
    local queen = PracticeScreen.open(home, queen_study, queen_index)
    wait(function() return not queen.thinking end, 20)
    check(queen.state.position.turn == "b" and queen.state.status == "playing", "Stockfish played white's first move")
    UIManager:close(queen.screen)
    check(engines_running() == 0, "no Stockfish left after the endgames: " .. engines_running())
end

-- What each side has more than the other, in the band of the review: drawn without a fault, with the longest names, changing with the position and never the size of the names.
do
    local logger = require("logger")
    local faults = 0
    local real_warn = logger.warn
    logger.warn = function(...)
        if tostring((...)):find("could not draw", 1, true) then
            faults = faults + 1
        end
        return real_warn(...)
    end
    local uneven = ReviewScreen.open(home, { initial_fen = "r4rk1/pp3ppp/2n1p3/3p4/3P4/2N2N2/PP3PPP/R4RK1 w - - 0 20",
        moves = { { uci = "c3d5", san = "Nxd5" }, { uci = "e6d5", san = "exd5" } }, white = "Alessandra_Vasconcel", black = "Maximiliana_Hortensia", score = "1-0" })
    local function shown()
        local material = uneven.screen:shown_material()
        return material and (material.w.pieces .. "+" .. tostring(material.w.lead) .. " " .. material.b.pieces .. "+" .. tostring(material.b.lead)) or "level"
    end
    check(shown() == "n+2 p+nil", "at the start white has a knight more and black a pawn more: " .. shown())
    uneven.screen:paintTo(Screen.bb, 0, 0)
    uneven:go(1)
    check(shown() == "n+3 +nil", "after the knight takes the pawn white leads by a knight: " .. shown())
    uneven.screen:paintTo(Screen.bb, 0, 0)
    Screen.bb:writePNG(out_dir .. "/review_material.png")
    uneven:go(2)
    check(shown() == "level", "with the knight taken back nothing shows: " .. shown())
    uneven.screen:paintTo(Screen.bb, 0, 0)
    check(faults == 0, "the band with the material should draw without a fault: " .. faults)
    logger.warn = real_warn
    UIManager:close(uneven.screen)
end

home.settings:delSetting("two_player_game")
home.settings:delSetting("offline_game")
home.settings:delSetting("analyze_always")
home.settings:delSetting("engine_check")
home.net, home.game_closed = real_net, real_closed
if failures > 0 then
    print(failures .. " failed")
    os.exit(1)
end
print("game review: everything as expected")
os.exit(0)
