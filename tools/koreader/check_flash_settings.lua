-- The two settings of KOReader about flashes, on the real screens. "Avoid mandatory black flashes in UI": a board
-- that opens, a change of the whole board and the plugin closing go without a flash, and the flash that clears the
-- ghosting still comes after the count. "Flash buttons and menu items" turned off: a tap on a row of a page does
-- what it does without showing the row pressed.
-- Usage: OUTPUT_DIR=<folder> KOREADER_DIR=... tools/koreader/run_headless.sh tools/koreader/check_flash_settings.lua
local plugin_dir = assert(os.getenv("PLUGIN_DIR"))
require("setupkoenv")
local DataStorage = require("datastorage")
G_defaults = require("luadefaults"):open()
G_reader_settings = require("luasettings"):open(DataStorage:getDataDir() .. "/settings.reader.lua")
package.path = plugin_dir .. "/?.lua;" .. package.path
local Device = require("device")
require("document/canvascontext"):init(Device)
local UIManager = require("ui/uimanager")
UIManager:init()
local Home = require("ink_knight/ui/home")
local OfflineGame = require("ink_knight/ui/offline_game")
local Page = require("ink_knight/ui/page")

local failures = 0
local function check(condition, message)
    if not condition then
        failures = failures + 1
        print("FAILED: " .. message)
    end
end

-- Nothing scheduled runs: the minute of the status strip and the engine are not needed here.
UIManager.scheduleIn = function() end

-- The modes sent to the screen while fn runs, drawn at the end.
local function refreshes(fn)
    UIManager:forceRePaint()
    local modes = {}
    local real_refresh = UIManager._refresh
    UIManager._refresh = function(manager, mode, region, ...)
        modes[#modes + 1] = tostring(mode)
        return real_refresh(manager, mode, region, ...)
    end
    fn()
    UIManager:forceRePaint()
    UIManager._refresh = real_refresh
    return table.concat(modes, " ")
end
local function flashes(modes)
    return modes:find("full", 1, true) or modes:find("flash", 1, true)
end

local home = Home:new{ version = "0" }
UIManager:show(home)
home.settings:delSetting("two_player_game")
home.settings:delSetting("offline_game")

-- As KOReader comes: the board opens with a flash, and a change of the whole board flashes too.
G_reader_settings:delSetting("avoid_flashing_ui")
local game
local modes = refreshes(function() game = OfflineGame.open(home, { two_players = true }) end)
check(flashes(modes), "by default a board opens with a flash: " .. modes)
modes = refreshes(function() game:render("full") end)
check(flashes(modes), "by default a change of the whole board flashes: " .. modes)
UIManager:close(game.screen)

-- Avoiding flashes: no flash for the board opening nor for a change of the whole board, which is still sent whole.
G_reader_settings:saveSetting("avoid_flashing_ui", true)
modes = refreshes(function() game = OfflineGame.open(home, { two_players = true }) end)
check(modes ~= "" and not flashes(modes), "avoiding flashes, a board opens without one: " .. modes)
local screen = game.screen
local whole = 0
local real_refresh = UIManager._refresh
UIManager._refresh = function(manager, mode, region, ...)
    if region and region.w == screen.dimen.w and region.h == screen.dimen.h then
        whole = whole + 1
    end
    return real_refresh(manager, mode, region, ...)
end
modes = refreshes(function() game:render("full") end)
UIManager._refresh = real_refresh
check(modes ~= "" and not flashes(modes), "avoiding flashes, a change of the whole board has none: " .. modes)
check(whole > 0, "avoiding flashes, a change of the whole board still redraws all of it")
-- The count still clears the ghosting now and then.
local all = {}
for _ = 1, screen.refresh_count.limit + 1 do
    all[#all + 1] = refreshes(function() game:render("full") end)
end
check(flashes(table.concat(all, " ")), "avoiding flashes, the count still flashes after its limit: " .. table.concat(all, " | "))
UIManager:close(game.screen)

-- Flash buttons and menu items: by default the row shows pressed before what it does; turned off, it does not.
local function press_on(page)
    local seen
    local hit = { x = 10, y = 200, w = 100, h = 40, keep_open = true }
    hit.callback = function() seen = page.pressed_seen end
    local real_paint = page.paintTo
    page.paintTo = function(self, ...)
        if self.pressed then
            self.pressed_seen = true
        end
        return real_paint(self, ...)
    end
    page:press(hit)
    page.paintTo = real_paint
    return seen
end
G_reader_settings:delSetting("flash_ui")
local page = Page:new{ title = "Flash", rows = {} }
UIManager:show(page)
UIManager:forceRePaint()
check(press_on(page), "by default a tapped row shows pressed")
G_reader_settings:saveSetting("flash_ui", false)
page.pressed_seen = nil
check(not press_on(page), "with Flash buttons and menu items off, a tapped row does not show pressed")
UIManager:close(page)

-- Avoiding flashes, the plugin closes without one.
modes = refreshes(function() UIManager:close(home) end)
check(not flashes(modes), "avoiding flashes, the plugin closes without one: " .. modes)

if failures > 0 then
    print(failures .. " failed")
    os.exit(1)
end
print("flash settings: everything as expected")
os.exit(0)
