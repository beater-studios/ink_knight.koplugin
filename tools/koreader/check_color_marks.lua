-- The marks in color, on the real screens with no network: the arrows and circles, the last move, the check, the piece
-- picked, the stars, and the judgments of a review in its tag and its chart. On every style of board, a screen that
-- shows color has them in color and any other has no color at all in them. Saves each screen as a picture.
local plugin_dir = assert(os.getenv("PLUGIN_DIR"))
local out_dir = assert(os.getenv("OUTPUT_DIR"))
require("setupkoenv")
local DataStorage = require("datastorage")
G_defaults = require("luadefaults"):open()
G_reader_settings = require("luasettings"):open(DataStorage:getDataDir() .. "/settings.reader.lua")
package.path = plugin_dir .. "/?.lua;" .. package.path
local Device = require("device")
local Screen = Device.screen
-- The same time and battery on every picture, whatever the machine.
Device.hasBattery = function() return true end
Device.getPowerDevice = function() return { getCapacity = function() return 87 end } end
local real_time = os.time
os.time = function(date) return real_time(date or { year = 2026, month = 11, day = 6, hour = 14, min = 32 }) end
require("document/canvascontext"):init(Device)
local UIManager = require("ui/uimanager")
UIManager:init()
local BoardScreen = require("ink_knight/ui/board_screen")
local Chess = require("ink_knight/chess")
local Home = require("ink_knight/ui/home")
local ReviewScreen = require("ink_knight/ui/review_screen")

local failures = 0
local function check(ok, text)
    if not ok then
        failures = failures + 1
        print("FAILED: " .. text)
    end
end

local function save(widget, name)
    widget:paintTo(Screen.bb, 0, 0)
    Screen.bb:writePNG(out_dir .. "/" .. name .. ".png")
end

-- How many pixels of a rectangle of the screen each hue has. A light tint does not count.
local function hues(x, y, w, h)
    local count = { red = 0, green = 0, blue = 0, yellow = 0, orange = 0, any = 0 }
    for row = y, y + h - 1 do
        for column = x, x + w - 1 do
            local p = Screen.bb:getPixel(column, row):getColorRGB32()
            local r, g, b = p.r, p.g, p.b
            if r ~= g or g ~= b then
                count.any = count.any + 1
            end
            if math.max(r, g, b) - math.min(r, g, b) > 0x58 then
                local hue
                if b > r and b > g then
                    hue = "blue"
                elseif g > r then
                    hue = "green"
                elseif g < r * 0.35 then
                    hue = "red"
                elseif g < r * 0.72 then
                    hue = "orange"
                else
                    hue = "yellow"
                end
                count[hue] = count[hue] + 1
            end
        end
    end
    return count
end

local function square(name)
    return Chess.square_from_name(name)
end

local home = Home:new{ version = "0" }

local function screen_with_color(color)
    Device.hasColorScreen = function() return color end
    Screen.isColorEnabled = function() return color end
    home:apply_board_look()
end

local function on_square(screen, name)
    local x, y = screen:square_position(square(name))
    return hues(x, y, screen.square, screen.square)
end

-- The hue a mark should have in color, or no color at all without it. A colored board has hues of its own, so there only the one of the mark is asked for.
local function expect(screen, name, hue, color, what)
    local count = on_square(screen, name)
    if color then
        check(count[hue] > 40, string.format("%s: %s should have %s, not %d pixels of it", what, name, hue, count[hue]))
    else
        check(count.any == 0, string.format("%s: %s should be gray", what, name))
    end
end

local checked = Chess.parse_fen("4k3/8/8/8/7q/8/3P4/R3K2R w KQ - 0 1")
local game_position, game_last = Chess.from_moves(nil, "e2e4 e7e5 g1f3 b8c6")
local styles = { "plain", "newspaper", "crosshatch", "dotted", "contrast", "wood", "green", "blue" }

for _, color in ipairs({ true, false }) do
    for _, style in ipairs(styles) do
        home.settings:saveSetting("board_style", style)
        screen_with_color(color)
        local what = style .. (color and " in color" or " without color")
        local file = style .. (color and "_color" or "_gray")

        local playing = BoardScreen:new{ status_line = false, read_marks = true, state = {
            position = game_position, last_move = game_last, selected = square("f1"), targets = Chess.targets_from(game_position, square("f1")),
        } }
        save(playing, "picked_" .. file)
        check((playing.dithered == true) == color, what .. ": the board should ask for the color modes of the panel only in color")
        expect(playing, "b8", "yellow", color, what .. ", last move")
        expect(playing, "c6", "yellow", color, what .. ", last move")
        expect(playing, "f1", "green", color, what .. ", piece picked")
        expect(playing, "c4", "green", color, what .. ", target")
        UIManager:close(playing)

        local marks = BoardScreen:new{ status_line = false, state = {
            position = checked, check_square = square("e1"), stars = { [square("b5")] = true, [square("c5")] = true },
            shapes = {
                { brush = "red", from = square("h4"), to = square("f2") }, { brush = "green", from = square("a1"), to = square("a7") },
                { brush = "blue", from = square("c8"), to = square("g8") }, { brush = "yellow", from = square("h1"), to = square("h3") },
                { brush = "blue", from = square("e5") }, { brush = "pale_green", from = square("d2"), to = square("d4") },
            },
        } }
        save(marks, "marks_" .. file)
        expect(marks, "e1", "red", color, what .. ", check")
        expect(marks, "g3", "red", color, what .. ", red arrow")
        expect(marks, "a4", "green", color, what .. ", green arrow")
        expect(marks, "d3", "green", color, what .. ", pale green arrow")
        expect(marks, "f8", "blue", color, what .. ", blue arrow")
        expect(marks, "e5", "blue", color, what .. ", blue circle")
        expect(marks, "h2", "orange", color, what .. ", yellow arrow")
        expect(marks, "b5", "yellow", color, what .. ", star")
        expect(marks, "c5", "yellow", color, what .. ", star")
        UIManager:close(marks)
    end
end

-- A review with a judgment of each kind.
local function reviewed()
    local judged = { [3] = "Inaccuracy", [5] = "Mistake", [6] = "Blunder" }
    local scores = { 30, 20, -40, 10, -180, 420, 400 }
    local moves = {}
    for uci in ("e2e4 e7e5 d1h5 b8c6 f1c4 g8f6 h5f7"):gmatch("%S+") do
        local index = #moves + 1
        moves[index] = { uci = uci, san = uci, white_cp = scores[index], white_score = scores[index], judgment = judged[index] }
    end
    local side = { inaccuracy = 1, mistake = 1, blunder = 1, accuracy = 80, acpl = 40 }
    return { moves = moves, white = "Helena", black = "Nuno", summary = { white = side, black = side } }
end

home.settings:saveSetting("board_style", "plain")
for _, color in ipairs({ true, false }) do
    screen_with_color(color)
    local file = color and "_color" or "_gray"
    local review = ReviewScreen.open(home, reviewed())
    for index, hue in pairs({ [3] = "yellow", [5] = "orange", [6] = "red" }) do
        review:go(index)
        save(review.screen, "review_" .. hue .. file)
        local rect = review.screen.status_rect
        local count = hues(rect.x, rect.y, rect.w, rect.h)
        check(color and count[hue] > 300 or not color and count.any == 0, string.format("review%s: the tag of move %d should %s", file, index, color and "be " .. hue or "be gray"))
    end
    -- The minute going by, on the time and the battery, of the board and of the first page, which has no color of its own.
    local real_dirty, real_top = UIManager.setDirty, UIManager.getTopmostVisibleWidget
    for name, window in pairs({ review = review.screen, home = home }) do
        local minute_mode
        UIManager.getTopmostVisibleWidget = function() return window end
        UIManager.setDirty = function(_, widget, mode)
            if widget == window and type(mode) == "function" then
                minute_mode = mode()
            end
        end
        home:on_minute()
        check(minute_mode == (color and "ui" or "fast"), name .. file .. ": the time should not go by with " .. tostring(minute_mode))
    end
    -- And the clocks of a game, on both plates, and the half of the chess clock that runs, which is well with "fast" on any screen.
    local ClockScreen = require("ink_knight/ui/clock_screen")
    local chess_clock = ClockScreen:new{ app = home, preset = "5+3" }
    chess_clock.clock.active = next(chess_clock.halves)
    for name, window in pairs({ plates = review.screen, chess_clock = chess_clock }) do
        local sent = {}
        UIManager.setDirty = function(_, widget, mode)
            if widget == window and type(mode) == "function" then
                sent[#sent + 1] = mode()
            end
        end
        if name == "plates" then window:refresh("clock") else window:redraw("time") end
        local expected = color and name == "plates" and "ui" or "fast"
        check(#sent == (name == "plates" and 2 or 1) and sent[1] == expected and sent[#sent] == expected, name .. file .. ": the clock should not change with " .. table.concat(sent, ", "))
    end
    UIManager.setDirty, UIManager.getTopmostVisibleWidget = real_dirty, real_top
    UIManager:close(chess_clock)
    -- Where the chart is drawn, to find its legend.
    local EvalChart = require("ink_knight/ui/eval_chart")
    local real_row, chart_legend_y = EvalChart.row, nil
    EvalChart.row = function(...)
        local row = real_row(...)
        local scale, draw = select(4, ...), row.draw
        row.draw = function(bb, x, y, w, h)
            chart_legend_y = y + h - math.floor(28 * scale + 0.5) + math.ceil(2 * scale)
            return draw(bb, x, y, w, h)
        end
        return row
    end
    review:show_summary()
    EvalChart.row = real_row
    local page = home.pages[#home.pages]
    save(page, "summary" .. file)
    check((page.dithered == true) == color, "summary" .. file .. ": the page should ask for the color modes of the panel only in color")
    local count = hues(0, 0, Screen:getWidth(), Screen:getHeight())
    if color then
        -- The legend, at the foot of the chart, has the colors of its marks too: both hues below the frame of the chart.
        local scale = math.min(Screen:getWidth() / 600, Screen:getHeight() / 800)
        local legend = hues(0, math.floor(chart_legend_y), Screen:getWidth(), math.floor(28 * scale))
        check(legend.red > 40 and legend.orange > 30, string.format("summary: the legend should have a red dot and an orange ring, not %d and %d pixels", legend.red, legend.orange))
        check(count.red > 40 and count.orange > 30, "summary: the chart should have a red blunder and an orange mistake")
    else
        check(count.any == 0, "summary: without color the page should be gray")
    end
    -- Closing it over the board flashes the screen in color, so nothing of it stays, and is one more quiet update without.
    local modes = {}
    local set_dirty = UIManager.setDirty
    UIManager.setDirty = function(manager, widget, mode, ...)
        if mode then
            modes[#modes + 1] = type(mode) == "function" and mode() or mode
        end
        return set_dirty(manager, widget, mode, ...)
    end
    require("ink_knight/ui/page").refresh_mode()
    UIManager:close(page)
    UIManager.setDirty = set_dirty
    check(modes[1] == (color and "full" or "ui"), "summary" .. file .. ": closing it over the board sent " .. tostring(modes[1]))
    UIManager:close(review.screen)
end

if failures > 0 then
    print(failures .. " failed")
    os.exit(1)
end
print("color marks: everything as expected")
os.exit(0)
